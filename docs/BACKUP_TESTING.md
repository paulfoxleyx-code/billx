# Manual Physical-Device QA Checklist: Excel Backup & Restore

Run this checklist on physical devices prior to production release. Recommended Android matrix:
- **Android 9 (API 28)** — tests legacy public `Documents/BillX` path & `WRITE_EXTERNAL_STORAGE` (`maxSdkVersion="28"`).
- **Android 10 (API 29)** — tests Scoped Storage MediaStore transition (`Documents/BillX/` without storage runtime permission).
- **Android 13 / 14+ (API 33+)** — tests modern Scoped Storage, notification channel prompt behavior, and OS document picker.

---

## 0. Test Data Seed Setup
Before running tests below, populate realistic business state:
- [ ] Business profile, store name, GST/tax ID, bank details, UPI ID, 58mm/80mm thermal settings, barcode settings, Malayalam + English product names, and a store logo (`> 512 px` image).
- [ ] Seed at least 5 products (one with leading-zero barcode `0001234567890`), 3 parties (one with leading-zero phone `0048219001`, one negative credit balance), 3 invoices + payments, 1 quote, stock changes, and verify next invoice & barcode counters are > 1.

---

## 1. Save To..., Uninstall / Reinstall, & Exact Restore
1. Open **Dashboard -> Excel Backup** (or tap card -> **Backup & Sync** -> **Save to...**).
2. [ ] Verify buttons disable with a progress spinner while exporting.
3. [ ] Verify first manual save displays SnackBar with `"Saved to ..."` AND the one-time notice: `"This file contains your customers and sales. Keep it safe."`
4. [ ] Repeat **Save to...** once more -> verify the first-save notice does **not** repeat.
5. [ ] Open the device **Files** app and confirm `BillX_Backup_<store>_<date>.xlsx` exists in the chosen folder (and on Android 9, confirming `"WRITE_EXTERNAL_STORAGE"` was requested only on API <= 28; Android 10+/13+ prompted zero runtime storage permissions).
6. [ ] Open/inspect the `.xlsx` in Google Sheets / Excel / LibreOffice on phone or PC (re-save a copy cleanly via LibreOffice/Excel if testing third-party re-save tolerance).
7. [ ] **Uninstall BillX completely**, confirm app sandbox DB is gone, and **reinstall fresh**.
8. [ ] On **WelcomePage**, tap **Restore from backup**, pick the `.xlsx` file, and complete restore.
   - [ ] Verify if `.xlsx` is greyed out on older Android OEM pickers, **Browse all files** allows selection and validates the `.xlsx` zip header.
9. [ ] Verify app lands directly on Dashboard (onboarding marked completed) and every product, party (leading-zero phones/barcodes, negative balance), invoice, item, payment, stock movement, quote, store profile, bank/UPI setting, and store logo matches 100%.
10. [ ] Create 1 new invoice and generate 1 new product barcode -> verify counters continue strictly above the pre-uninstall `INV` / `barcode` numbers without collision.
11. [ ] Verify PIN lock and Bluetooth printer MAC pairing did **not** leak across devices.

---

## 2. Daily Scheduled Auto-Save (App Swiped Away)
> **Pre-condition:** Confirm `workmanager` has been added on an unrestricted network (`flutter pub add workmanager` + wired per [DECISIONS.md](./DECISIONS.md) Decision #37).
1. Go to **Account -> Backup & export**:
   - [ ] Confirm **Auto-save daily** defaults to **ON** and time defaults to **5:00 PM**.
   - [ ] Set time to ~2–3 minutes ahead of current device clock.
2. [ ] Swipe BillX completely away from the Android Recents switcher.
3. [ ] Wait ~3–5 minutes past scheduled time (`requiresStorageNotLow: true`).
4. [ ] Open device **Files -> Documents -> BillX/** -> confirm a fresh `BillX_Backup_*.xlsx` was created silently with **zero** notification on success.
5. [ ] Trigger a second auto-save on the same calendar day (e.g. via logout) -> confirm only **one** daily auto-save file exists for today (same-day file replaced), and verify > 14 days of auto-saves prune oldest owned auto-saves to 14 while leaving manual `"Save to..."` copies untouched.

---

## 3. Battery Saver ON & Start/Resume Catch-Up
1. Disable/delay scheduled run or move device clock forward past the configured auto-save time with **Battery Saver ON** (and OEM background optimization active).
2. [ ] Launch BillX or resume BillX from background.
3. [ ] Confirm Dashboard opens cleanly with **zero UI freeze/jank**, background catch-up writes today's auto-save silently to `Documents/BillX/`, and `Last saved: Today ...` updates automatically on Dashboard, `SyncPage`, and `Backup & export`.
4. [ ] Re-resume again right away -> confirm duplicate catch-up is skipped cleanly (no extra file save).

---

## 4. Storage Full / Permission Failure Handling
1. Simulate **Storage Full** (fill device storage cleanly or test legacy Android <= 28 with storage permission denied).
2. [ ] Manual **Save to...** displays failure SnackBar (`storage full` / `permission not allowed`), leaving UI responsive and existing backups intact.
3. [ ] Trigger background backup failure -> verify OS notification appears **only on failure** under notification channel **`billx_backup_channel`**.
4. [ ] Tap **Log Out** on **ConfirmLogoutPage** while backup storage fails -> confirm blocking progress closes into `"Backup failed. Log out anyway?"` (`Cancel` / `Log out anyway`).
   - [ ] Tapping **Cancel** keeps user signed in.
   - [ ] Tapping **Log out anyway** signs out without erasing local DB data.
5. [ ] Tap **Log Out** cleanly after freeing storage -> confirm blocking progress runs backup first, logs out, and preserves local DB business data for same-number re-login.

---

## 5. Airplane Mode (Offline Verification)
1. Enable **Airplane Mode** (Wi-Fi and mobile data OFF).
2. [ ] Perform **Save to...**, **Restore from backup**, **start/resume catch-up**, and **ConfirmLogoutPage pre-logout backup** -> verify 100% succeed offline without network errors.
3. [ ] (Debug Pro build with `ENABLE_CLOUD_UPLOAD=true`): tap **Upload to cloud** -> verify clean `"No internet connection"` / offline feedback and **Cancel** button functionality on active upload dialog.

---

## 6. Negative & Tamper Smoke Check on Device
- [ ] Rename a `.txt` or `.csv` file to `bad_backup.xlsx` and attempt **Restore** -> confirm clear invalid-file error dialog and zero modification to existing local data.

---

## 7. iPhone / iOS Device Verification (Additional Notes)
- [ ] Confirm **Files app -> On My iPhone -> BillX -> BillX Backups** exposes only auto-saved `.xlsx` files (`UIFileSharingEnabled = true`), never `billx_database.sqlite` (stored strictly inside `Application Support`).
- [ ] Confirm saving manually via **Save to...** into **iCloud Drive** survives deleting the BillX iOS app (while sandbox `Documents/BillX Backups` is deleted by iOS on uninstall).
- [ ] Confirm no iOS background tasks or `UIBackgroundModes` are enabled; catch-up runs cleanly on launch/resume/logout.
