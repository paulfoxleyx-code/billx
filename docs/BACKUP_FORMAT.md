# BillX Excel (`.xlsx`) Backup Format Specification

This document specifies the canonical OOXML (`.xlsx`) snapshot format implemented by [excel_backup_schema.dart](../lib/core/backup/excel/excel_backup_schema.dart), [excel_backup_exporter.dart](../lib/core/backup/excel/excel_backup_exporter.dart), and [excel_backup_importer.dart](../lib/core/backup/excel/excel_backup_importer.dart).

Every export captures a **full snapshot** of local business records and merchant settings (never deltas). Any single valid `.xlsx` file restores an entire BillX installation in Replace mode.

---

## 1. File Naming & Storage Destinations

- **File name format:** `BillX_Backup_<business-slug>_<yyyy-MM-dd>.xlsx` (slug normalized strictly to ASCII `[A-Za-z0-9_-]`).
- **Auto-backup locations:**
  - **Android 10+ (API >= 29):** `Documents/BillX/` via `MediaStore.Files` (`packages/billx_storage`, survives app uninstall).
  - **Android 7–9 (API 24–28):** Public `Documents/BillX/` using runtime `WRITE_EXTERNAL_STORAGE` (`maxSdkVersion="28"`).
  - **iOS:** App sandbox `Documents/BillX Backups/` (visible in Files app; deleted if user uninstalls app unless manually saved elsewhere).
  - **Manual `"Save to..."`:** OS file save picker (`file_picker`), user-selected folder (Downloads, Documents, SD card, iCloud Drive, etc.), exempt from 14-day auto-retention pruning.

---

## 2. Workbook Sheet Structure

All sheets start with a bold frozen header row (`row 1`), autofilter / column sizing, and strict UTF-8 XML encoding.

### 2.1 `Info` (`key`, `value`)
| Key | Type | Example / Notes |
| --- | --- | --- |
| `format` | text | Always `"billx-backup"` |
| `formatVersion` | integer | Current `1` |
| `appVersion` | text | App version string (e.g. `1.0.0+4`) |
| `schemaVersion` | integer | Drift SQLite schema version (`AppDatabase.currentSchemaVersion = 2`) |
| `exportedAt` | text | UTC ISO-8601 timestamp (`YYYY-MM-DDTHH:MM:SS.sssZ`) |
| `businessName` | text | Active store/owner display name |
| `rows.<SheetName>` | integer | Exported row count per table sheet (soft-deleted rows included) |

### 2.2 `Business` (`key`, `value`)
Stores portable merchant profile & preferences:
- `profile.*`: `name`, `storeName`, `initials`, `phoneNumber`, `email`, `gstin`, `address`, `upiId`, `domain`, `role`, `additionalPhoneNumbersJson`
- `business.*` & `onboarding.*`: `business.type`, `business.category`, `business.isCustomCategory`, `business.language`, `onboarding.isCompleted`, `onboarding.step`, `onboarding.hasSeenFormatSetupPopup`
- `tax.*`: `country`, `state`, `city`, `registration`, `id`, `pricingMode`, optional `customRate`
- `invoice.*` & `printing.*` & `logo.*`: `invoice.layout`, `invoice.printPhone`, `invoice.printEmail`, `invoice.printAddress`, `printing.billingType`, `printing.paperSize`, `printing.interface`, `printing.printGstBreakdown`, `printing.printQrCode`, `printing.receiptFooter`, `printing.printCopies`, `printing.thermalLayout`, `logo.showOnInvoice`, `logo.showOnThermal`
- `barcode.*`: `enabled`, `defaultType`, `autoGenerateOnNewProduct`, `code128Prefix`, `labelSize`, `customWidthMm`, `customHeightMm`, `showName`, `showPrice`, `showCodeText`, `showBusinessName`, `defaultCopies`
- `bank.*`, `upi.*`, `payments.*`: bank details, UPI display settings, and enabled payment methods.

**Strictly Excluded Keys (Never Exported or Imported):**
PIN hashes/salts (`billx_pin_hash_v1`, `billx_pin_salt_v1`, `pin`, `pinHash`, `pinSalt`), auth tokens/flags (`billx_is_authenticated`, `billx_last_auth_phone_v1`, `authToken`, `jwt`, `fcmToken`, `apiKey`), Bluetooth printer pairing (`billx_pref_thermal_printer_mac`, `billx_pref_thermal_printer_name`, `billx_pref_thermal_auto_reconnect`), quick-bill drafts, first-launch prompt flags, local auto-save schedule settings (`billx_pref_auto_backup_*`), and device `BackupStatus` (`billx_excel_backup_status_v1`).

### 2.3 `_Assets` (`assetKey`, `mimeType`, `chunkIndex`, `totalChunks`, `data`)
- Stores the store logo downscaled (`<= 512 px` max dimension, ~200 KB budget) and split into base64 text chunks of **at most 30,000 characters** per cell.

### 2.4 Relational Drift Data Sheets (Exported in FK Parent-Before-Child Order)
Every row uses its stable `uuid` as identity and references parent rows strictly via `*Uuid` columns (never local integer/text PK `id`). Soft-deleted rows (`deletedAt != null`) are included so restores are exact.

1. **`Products`** (`sqlTableName: products`):
   `uuid` (text), `name` (text), `price` (money), `mrp` (money?), `unit` (text), `stockQuantity` (integer), `category` (text), `subCategory` (text?), `gstRate` (decimal), `itemCode` (text?), `hsnSac` (text?), `isService` (boolean), `durationMinutes` (integer?), `specialist` (text?), `lowStockThreshold` (integer), `description` (text?), `iconEmoji` (text?), `imagePath` (text?), `archivedAt` (isoTimestamp?), `barcode` (text?), `barcodeType` (text?), `createdAt` (isoTimestamp), `updatedAt` (isoTimestamp), `deletedAt` (isoTimestamp?).
2. **`Parties`** (`sqlTableName: parties`):
   `uuid` (text), `name` (text), `businessName` (text?), `phoneNumber` (text), `balance` (money), `businessAddress` (text?), `taxId` (text?), `taxIdType` (text?), `countryCode` (text?), `stateCode` (text?), `email` (text?), `pinCode` (text?), `paymentTerms` (text?), `createdAt` (isoTimestamp), `updatedAt` (isoTimestamp), `deletedAt` (isoTimestamp?).
3. **`Invoices`** (`sqlTableName: invoices`):
   `uuid` (text), `series` (text), `financialYear` (text), `invoiceNumber` (text), `partyUuid` (text?), `clientName` (text), `invoiceDate` (excelDate), `dueDate` (excelDate?), `subtotal` (money), `discountTotal` (money), `taxTotal` (money), `total` (money), `amountPaid` (money), `currency` (text), `paymentMethod` (text), `status` (text), `notes` (text?), `businessNameSnapshot` (text), `businessTaxIdSnapshot` (text), `businessAddressSnapshot` (text), `businessPhoneSnapshot` (text), `customerNameSnapshot` (text), `customerPhoneSnapshot` (text), `customerAddressSnapshot` (text), `customerTaxIdSnapshot` (text), `createdAt` (isoTimestamp), `updatedAt` (isoTimestamp), `deletedAt` (isoTimestamp?).
4. **`InvoiceItems`** (`sqlTableName: invoice_items`):
   `uuid` (text), `invoiceUuid` (text), `productUuid` (text?), `descriptionSnapshot` (text), `unitSnapshot` (text), `hsnSacSnapshot` (text?), `quantity` (integer), `isService` (boolean), `unitPrice` (money), `discount` (money), `gstRate` (decimal), `taxAmount` (money), `lineTotal` (money), `createdAt` (isoTimestamp), `updatedAt` (isoTimestamp), `deletedAt` (isoTimestamp?).
5. **`Payments`** (`sqlTableName: payments`):
   `uuid` (text), `invoiceUuid` (text), `partyUuid` (text?), `amount` (money), `currency` (text), `method` (text), `paidAt` (isoTimestamp), `reference` (text?), `notes` (text?), `createdAt` (isoTimestamp), `updatedAt` (isoTimestamp), `deletedAt` (isoTimestamp?).
6. **`StockMovements`** (`sqlTableName: stock_movements`):
   `uuid` (text), `productUuid` (text), `invoiceUuid` (text?), `delta` (integer), `reason` (text), `balanceAfter` (integer), `createdAt` (isoTimestamp), `updatedAt` (isoTimestamp), `deletedAt` (isoTimestamp?).
7. **`Quotes`** (`sqlTableName: quotes`):
   `uuid` (text), `series` (text), `financialYear` (text), `quoteNumber` (text), `partyUuid` (text?), `clientName` (text), `quoteDate` (excelDate), `validUntil` (excelDate?), `subtotal` (money), `discountTotal` (money), `taxTotal` (money), `total` (money), `currency` (text), `status` (text), `convertedInvoiceUuid` (text?), `notes` (text?), `createdAt` (isoTimestamp), `updatedAt` (isoTimestamp), `deletedAt` (isoTimestamp?).
8. **`QuoteItems`** (`sqlTableName: quote_items`):
   `uuid` (text), `quoteUuid` (text), `productUuid` (text?), `descriptionSnapshot` (text), `unitSnapshot` (text), `quantity` (integer), `unitPrice` (money), `gstRate` (decimal), `lineTotal` (money), `createdAt` (isoTimestamp), `updatedAt` (isoTimestamp), `deletedAt` (isoTimestamp?).
9. **`DocumentSeries`** (`sqlTableName: document_series`):
   `uuid` (text), `series` (text), `financialYear` (text), `lastNumber` (integer), `createdAt` (isoTimestamp), `updatedAt` (isoTimestamp), `deletedAt` (isoTimestamp?).

---

## 3. Cell Encoding Rules

- **Money (`money`):** Converted in `ExcelMoneyCodec` between integer minor units (`*Minor`) and major numbers rounded cleanly to 2 decimals.
- **Calendar Dates (`excelDate`):** Written as Excel serial numbers (`1900` date system); importer also tolerates ISO-8601 date strings if a spreadsheet editor reformats a column.
- **Timestamps (`isoTimestamp`):** Stored as UTC ISO-8601 text (`Z`).
- **Identifiers, Phones, Codes, Barcodes (`text`):** Always stored as shared/inline text strings (`t="s"` / `t="inlineStr"`), preserving leading zeros (`0048219001`, `0001234567890`).
- **Formula Safety:** User strings beginning with `=`, `+`, `-`, `@` (for example customer `=SUM(1,1)`) are written strictly as literal string values and never as `<f>` formula nodes.

---

## 4. Versioning & Compatibility Rules

- **Additive changes keep `formatVersion`:** Adding new optional `Business` keys, new `_Assets` entries, new nullable columns, or new optional sheets **MUST NOT** bump `ExcelBackupSchema.formatVersion` (`1`). Older importers ignore unknown optional keys; newer importers default missing optional fields cleanly.
- **Breaking changes bump `formatVersion`:** Renaming/removing required sheets or headers, changing money/date/relation units, or changing UUID identity semantics **MUST** increment `ExcelBackupSchema.formatVersion`.
- **`schemaVersion` gate:** `Info.schemaVersion` is checked against `AppDatabase.currentSchemaVersion`. Backups generated by a newer database schema version (`file.schemaVersion > current`) are refused with an explicit upgrade-required message.
- **Manual spreadsheet tolerance:** `Info` row-count mismatches produce non-fatal inspection warnings (`warnings`) rather than blocking restores if structural, type, UUID uniqueness, and FK checks pass. Fatal errors roll back cleanly without mutating local data.

---

## 5. Short User Guide: After Reinstalling BillX

1. **Before uninstalling (or periodically):** Open **Dashboard -> Excel Backup -> Save to...** (or rely on Android's auto-save in `Documents/BillX/`). Copy an extra copy to cloud storage or another device if switching phones or resetting your device.
2. **Reinstall & open BillX:** On the Welcome screen, tap **Restore from backup** (or sign in and go to **Account -> Backup & export -> Restore from Excel backup (.xlsx)**).
3. **Select your `.xlsx` file:** Pick your latest `BillX_Backup_*.xlsx` file from `Documents/BillX/` or Downloads/Drive.
   - *Tip:* If `.xlsx` files appear greyed out on an older Android file picker, tap **"Browse all files if .xlsx is hidden"**; BillX validates the `.xlsx` structure before restoring.
4. **Confirm restore:** If the fresh install already has local records, confirm the replace warning (BillX saves an automatic safety snapshot before replacing).
5. **Continue billing normally:** Your products, customers, invoices, payments, stock ledger, quotes, logo, tax/invoice settings, and next invoice/barcode numbers resume seamlessly from where they left off. You only need to re-set your App PIN or Bluetooth printer pairing if using them on this device.
