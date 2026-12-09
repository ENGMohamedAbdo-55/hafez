# Hafez (حافظ) — Backup & Restore Specification

## Archive Format (`.hafezbackup`)
A portable ZIP archive containing:
- `manifest.json`:
  - `formatVersion`: integer (`1`)
  - `appVersion`: string (`1.0.0+1`)
  - `createdAt`: UTC ISO-8601 timestamp
  - `dataSha256`: SHA-256 hex digest of `data.json`
  - `counts`: record counts per Hive box
- `data.json`:
  - Serialized JSON arrays for `categories`, `assets`, `warranties`, `maintenance`, `reminders`, `documents`, and `settings`
  - All media paths (`imagePath`, `filePath`) are normalized to portable archive-relative paths (`media/images/<name>`, `media/documents/<name>`)
- `media/images/` & `media/documents/`:
  - Embedded binary copies of all existing referenced asset photos and document files

## Safety & Integrity Guarantees
1. **Path Traversal Guard**: Every ZIP entry name is checked against null bytes, leading slashes, drive letters, `..` / `.` segments, and canonical containment inside the temporary staging directory.
2. **Full Pre-Validation**: `manifest.json`, `formatVersion`, and `SHA-256(data.json)` plus JSON model deserialization are validated **before** modifying any Hive box.
3. **Atomic Snapshot Rollback**: Existing Hive box contents are snapshotted in memory before writing restored records. Any write/copy error triggers an immediate rollback preserving existing user data.
4. **Post-Restore Reconciliation**: Restored media files are relocated into `hafez_media/` with updated local paths, and `AppServices.reconcileNotifications()` resynchronizes all local notifications.
