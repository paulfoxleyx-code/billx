# BillX Cloud Backup Backend API Contract

> **Scope note:** This document defines the contract for the future backend implementation. `billx backend/` is intentionally untouched on `feature/excel-backup-restore`.

All endpoints live under `/api/v1/backups` and accept HTTPS requests authenticated with a valid user Bearer JWT.

---

## 1. Authentication & Authorization Rules

- **Authentication:** Every endpoint requires `Authorization: Bearer <jwt>`. Missing or invalid tokens MUST return `401 Unauthorized`. Account identity (`accountId`) MUST be resolved exclusively from verified JWT claims — never from client-supplied headers or JSON fields.
- **Server-side Pro enforcement:** Active subscription tier MUST be checked server-side from authoritative billing/entitlement records on every request (and NOT trusted from any client header/flag). Accounts on a Free or expired tier MUST receive `403 Forbidden`:
  ```json
  {
    "error": "NOT_PRO",
    "message": "Cloud backup requires an active BillX Pro subscription."
  }
  ```
- **Object isolation:** Users may list, download, or delete only backups owned by their `accountId`. Accessing another account's backup ID MUST return `404 Not Found` (or `403 Forbidden`).

---

## 2. Storage, Validation, & Security Requirements

| Requirement | Rule |
| --- | --- |
| **Max file size** | `25 MB` (`26,214,400` bytes). Reject oversized payloads before buffering cleanly with `413 Payload Too Large` (`TOO_LARGE`). |
| **MIME type check** | Reject uploads unless part `file` declares `application/vnd.openxmlformats-officedocument.spreadsheetml.sheet` (or explicitly validated fallback with strict zip verification). |
| **Magic-bytes verification** | Inspect the first 4 bytes of uploaded `file` for the ZIP local file header `50 4B 03 04` (`PK\x03\x04`) and verify valid `.xlsx` workbook zip structure before persisting. Non-zip/spoofed uploads MUST return `400 Bad Request` (`INVALID_FILE`). |
| **Backing storage** | Persist `.xlsx` payloads in durable object storage (e.g. S3, GCS, Cloudflare R2) keyed safely (`backups/{accountId}/{backupId}.xlsx`). **NEVER** store backup binaries in an in-memory map/store. |
| **Encryption at rest** | Enable server-side encryption at rest on object storage (AES-256 / SSE-KMS) and TLS in transit (`HTTPS`). Never log uploaded payloads or customer PII. |
| **Retention cap** | Keep at most the **latest 10 backups** per `accountId` ordered by `exportedAt` / `uploadedAt` descending. When an 11th distinct backup succeeds, atomically prune excess oldest metadata records and delete their object-storage blobs. |
| **Idempotency** | Deduplicate by `(accountId, meta.sha256)`. Re-uploading a matching SHA-256 checksum for the same account MUST return `200 OK` with the existing backup metadata without storing duplicate objects or consuming another retention slot. |

---

## 3. Endpoints

### 3.1 `POST /api/v1/backups`

Uploads a full-snapshot `.xlsx` backup and its JSON metadata as `multipart/form-data`.

**Request (`multipart/form-data`):**
- `file` *(required, binary)*: `.xlsx` workbook bytes (max 25 MB, ZIP magic bytes `PK\x03\x04`).
- `meta` *(required, JSON string / `application/json` part)*:
  ```json
  {
    "fileName": "BillX_Backup_Sunrise_Mart_2026-12-07.xlsx",
    "sha256": "e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855",
    "appVersion": "1.0.0+4",
    "schemaVersion": 2,
    "exportedAt": "2026-12-07T11:30:00.000Z",
    "sizeBytes": 184320
  }
  ```
- **Server checksum verification:** Server computes SHA-256 of the stored stream and rejects mismatches against `meta.sha256` with `400 Bad Request` (`CHECKSUM_MISMATCH`).

**Success Responses:**
- `201 Created` (new backup stored) or `200 OK` (idempotent hit on matching `(accountId, sha256)`):
  ```json
  {
    "id": "bkp_01JEF9Z7Q8W4R5N6M7P8Q9R0ST",
    "fileName": "BillX_Backup_Sunrise_Mart_2026-12-07.xlsx",
    "sha256": "e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855",
    "appVersion": "1.0.0+4",
    "schemaVersion": 2,
    "sizeBytes": 184320,
    "exportedAt": "2026-12-07T11:30:00.000Z",
    "uploadedAt": "2026-12-07T11:30:04.210Z",
    "deduplicated": false
  }
  ```

---

### 3.2 `GET /api/v1/backups`

Lists the **latest 10 backups** for the authenticated Pro account, newest first.

**Response (`200 OK`):**
```json
{
  "items": [
    {
      "id": "bkp_01JEF9Z7Q8W4R5N6M7P8Q9R0ST",
      "fileName": "BillX_Backup_Sunrise_Mart_2026-12-07.xlsx",
      "sha256": "e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855",
      "appVersion": "1.0.0+4",
      "schemaVersion": 2,
      "sizeBytes": 184320,
      "exportedAt": "2026-12-07T11:30:00.000Z",
      "uploadedAt": "2026-12-07T11:30:04.210Z"
    }
  ]
}
```

---

### 3.3 `GET /api/v1/backups/{id}/download`

Downloads the raw `.xlsx` snapshot binary for backup `{id}`.

- **Response (`200 OK`):**
  - `Content-Type: application/vnd.openxmlformats-officedocument.spreadsheetml.sheet`
  - `Content-Disposition: attachment; filename="BillX_Backup_....xlsx"`
  - `X-Backup-SHA256: <sha256>`
  - Raw `.xlsx` stream from object storage.
- Returns `401`, `403`, or `404` when unauthenticated, non-Pro, or missing/unowned.

---

### 3.4 `DELETE /api/v1/backups/{id}`

Deletes backup `{id}` from both object storage and database metadata.

- **Response (`204 No Content`)** on success, `404 Not Found` if missing or owned by a different account.

---

## 4. Client Error Mapping (`CloudBackupUploadStatus`)

Future HTTP client repository implementations MUST map network/HTTP outcomes directly to [CloudBackupRepository](../lib/features/account/domain/repositories/cloud_backup_repository.dart):

| Condition / HTTP Status | `CloudBackupUploadStatus` |
| --- | --- |
| `200 OK` / `201 Created` | `success` |
| Socket / DNS / timeout / unreachable host | `offline` |
| `401 Unauthorized` | `unauthorized` |
| `403 Forbidden` | `notPro` |
| `413 Payload Too Large` (or client > 25 MB) | `tooLarge` |
| `400 Bad Request` / `5xx Server Error` | `serverError` |
