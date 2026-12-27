# ADR-0020: The owner downloads all shop data as one Excel file

- **Status:** Accepted · **Date:** 2026-12-27 · **Decided by:** the owner
- **Design:** [backup](../superpowers/specs/2026-12-27-backup-design.md) · the platform's own backup is [ADR-0021](0021-platform-backup.md)

**Context.** The owner asked that shop owners hold their original data themselves, in case the platform ever crashes or is hacked. Three options were weighed: a download button, an automatic weekly copy to Google Drive or email, or a daily encrypted file on the phone.

**Decision** (owner, 2026-12-27: "yes, go with the download button, go ahead").
- `GET /api/export`, owner only, returns one `.xlsx` named `hisab-backup-YYYY-MM-DD.xlsx` (Dhaka date): সারাংশ, হিসাব (one row per pocket leg, signed taka, every state), মানুষ, ধার, ফেরত, তথ্য, কর্মচারী, বদলের ইতিহাস. বাতিল and deleted rows are included and labelled. It never contains PINs, PIN hashes, session tokens or photos.
- সেটিংস → **ডাটা ব্যাকআপ** shows when it was last taken and **ডাউনলোড করুন**. It syncs first and says so when rows on this device aren't in the file yet. The web saves the file through the browser; HISAB360 hands it to Android's share sheet.
- Home reminds the owner when it was never taken or is over 7 days old (`shops.last_export_at`, returned by `/api/me`).
- The file is written by our own small `.xlsx` writer (`src/server/xlsx.ts`), checked with openpyxl, because production installs from a frozen `bun.lock` that can't be updated here.

**Consequences.**
- API (additive): `GET /api/export`; `last_export_at` on `GET /api/me`. Schema (idempotent): `shops.last_export_at`.
- HISAB360 adds the `share_plus` dependency.
- The file holds customer phones, names and addresses; once downloaded it is in the owner's hands (their phone, Drive or WhatsApp). The app says nothing more about where to keep it.
- It is a record to read and check, not an import format: restoring the platform uses ADR-0021.
