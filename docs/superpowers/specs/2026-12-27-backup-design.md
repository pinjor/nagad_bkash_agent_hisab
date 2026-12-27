# Backup: the platform's copies and the owner's own copy

- **Date:** 2026-12-27 · **Status:** approved by the owner ("yes, go with the download button, go ahead")
- **ADRs:** 0020 (owner export), 0021 (platform backup)

## Why

আমার হিসাব holds a shop's money: pockets, loans, customer records. Today everything lives in one Postgres container on one VM. The deployment guide has a manual `pg_dump` and a suggested nightly cron that writes the dump **onto the same VM**. A dead disk, a lost VM, or an intruder takes the data and the backups together. The owner asked for backups that are regular and always on, which survive a crash or a hack, and for the shop owner to hold the original data themselves.

## Goals

- Lose at most a few minutes of data, whatever happens to the VM.
- Copies live with another company, are encrypted, and can't be deleted or changed for 30 days, even by someone with full control of our server.
- Restore to any moment in the last 30 days; keep one copy per month for a year.
- Prove the backups work: an automatic restore test every week, and an alert when a backup or a test is missed.
- The shop owner downloads all their data as one Excel file whenever they want, and is reminded when it's been a while.

**Non-goals:** photos in the Excel file (they stay in the server and platform backups); restoring from the Excel file (it's the owner's record, not an import format); a backup button for staff; automatic copies to the owner's Google Drive or email (option 2, not chosen).

**Anti-goals:** a backup that has never been restored; a backup an intruder can delete; PINs, PIN hashes or login tokens in the owner's file; a deploy that changes the database's base image or libc (text index order would break).

## Approaches considered

- **Owner copy:** (1) download button, (2) automatic weekly copy to Google Drive or email, (3) a daily encrypted file on the phone. The owner chose **(1)**: no outside accounts, works today; its weakness (only when pressed) is covered by the reminder.
- **Platform copy:** (a) nightly `pg_dump` uploaded offsite (simple, but up to a day lost); (b) continuous archiving with **pgBackRest** inside our own Postgres image; (c) WAL-G (needs a glibc image, so a base-image switch). **(b)** is the industry norm for "minutes, not a day" and keeps `postgres:16-alpine` (pgBackRest 2.58 installs from Alpine's packages; checked 2026-12-27). The existing local nightly `pg_dump` stays as the second, independent copy (3-2-1).

## Part 1: the owner's Excel file (ADR-0020)

**API.** `GET /api/export`, owner only (`forbidden` 403 for staff), returns
`application/vnd.openxmlformats-officedocument.spreadsheetml.sheet` with
`Content-Disposition: attachment; filename="hisab-backup-YYYY-MM-DD.xlsx"` (Dhaka date), and sets
`shops.last_export_at = now()` (new column, idempotent DDL). `GET /api/me` gains `last_export_at`
(ISO string or null; owner only, `null` for staff). Both additive.

**Workbook** (one sheet each; header row bold; money as numbers in taka with two decimals so Excel can sum; times as text `YYYY-MM-DD HH:mm` in Dhaka time; every row, including বাতিল ones, with its state):

| Sheet | Columns |
|---|---|
| সারাংশ | দোকান, ফাইল তৈরির সময়, each pocket's balance (active legs) and the total, the row count of each sheet, the note `ছবি এই ফাইলে নেই, সার্ভারের ব্যাকআপে আছে` and `হিসাব শিটে একটি পকেটের চালু সারির টাকা যোগ করলে সেই পকেটের ব্যালেন্স হয়` |
| হিসাব | one row per leg, oldest first: তারিখ, সময়, ধরন, পকেট, টাকা (signed: + in, − out), ফোন, নাম / বিবরণ, অবস্থা (চালু / বাতিল), বাতিলের কারণ, এডিট হয়েছে, কে লিখেছে, হিসাব আইডি |
| মানুষ | নাম, ফোন, কবে যোগ, কে যোগ করেছে, মুছে ফেলা হয়েছে |
| ধার | মানুষ, ধরন (দিয়েছি / নিয়েছি), মোট, ফেরত হয়েছে, বাকি, পকেট, কবে খোলা, কবে ফেরত আশা, অবস্থা (চালু / আংশিক / শোধ / বাতিল), কে লিখেছে, ধার আইডি |
| ফেরত | মানুষ, ধার আইডি, টাকা, কখন, কে, অবস্থা (চালু / বাতিল) |
| তথ্য | তারিখ, ফোন, নাম, ঠিকানা, মন্তব্য, হিসাবের ধরন, টাকা, হিসাবের অবস্থা, ছবি, কে লিখেছে |
| কর্মচারী | নাম, ফোন, ভূমিকা (মালিক / কর্মচারী), অবস্থা (চালু / বন্ধ) — never PINs |
| বদলের ইতিহাস | কখন, কে, কী (হিসাব / ধার / ফেরত / মানুষ / তথ্য / শুরুর হিসাব), কাজ (এডিট / বাতিল), আগে, পরে (JSON text), আইডি |

**Writer.** A small `.xlsx` writer in `src/server/xlsx.ts` (zip of XML parts, deflate from `node:zlib`, our own CRC-32). No new npm dependency: production builds with `bun install --frozen-lockfile` and `bun.lock` can't be updated here.

**Web** (সেটিংস, owner only): a row **ডাটা ব্যাকআপ** with subtitle `শেষ ব্যাকআপ: {সময়}` or `এখনো ব্যাকআপ নেওয়া হয়নি`, and a button **ডাউনলোড করুন** (`তৈরি হচ্ছে…` while busy). It syncs first; if rows still wait it says `এই ফোনের কিছু হিসাব এখনো পাঠানো হয়নি, সেগুলো এই ফাইলে নেই` and still downloads. Offline: `ব্যাকআপ নিতে ইন্টারনেট লাগবে`. Failure: `ব্যাকআপ নেওয়া যায়নি`. Done: `ব্যাকআপ ফাইল তৈরি হয়েছে`. The browser saves the file.

**HISAB360:** the same row and copy. The file is written to the app's temporary folder and handed to Android's share sheet (new dependency `share_plus`), so the owner saves it to Files, Drive or WhatsApp.

**Reminder** (both clients, owner only, home): when `last_export_at` is null — `এখনো ডাটা ব্যাকআপ নেওয়া হয়নি`; when older than 7 days — `৭ দিনের বেশি ডাটা ব্যাকআপ নেওয়া হয়নি`; with **ব্যাকআপ নিন**, which opens সেটিংস. It disappears after a download.

## Part 2: the platform's backup (ADR-0021)

- **Our own Postgres image** `ops/postgres/Dockerfile`: `FROM postgres:16-alpine` + `apk add pgbackrest` + a wrapper `hisab-pgbackrest-archive`. Compose builds it instead of pulling the image; same data volume, same libc.
- **Continuous archiving:** `archive_mode=on`, `archive_timeout=60s`, `archive_command='hisab-pgbackrest-archive %p'`. The wrapper exits 0 while pgBackRest isn't configured (`PGBACKREST_REPO1_S3_BUCKET` empty), so deploying before the owner's setup changes nothing. Configured, it runs `pgbackrest archive-push` (async, `archive-push-queue-max=2GiB` so an unreachable store can never fill the disk).
- **Store:** S3-compatible object storage at another company; recommended Backblaze B2, bucket with Object Lock (compliance, 30 days default retention) and versioning. Encrypted by pgBackRest (`aes-256-cbc`, passphrase from `.env`, never in the repo).
- **Schedule** (host cron, `ops/backup/*.sh`): nightly full backup to repo 1 (kept 35 days → any-moment restore for 30); a full backup to repo 2 on the 1st of each month (kept 12); the existing local `pg_dump` (kept 14) stays; weekly restore test.
- **Restore test** `ops/backup/restore-test.sh`: restores the latest backup into a throwaway container from the same image, starts it, checks the restored row counts against the live database (equal or slightly behind), then removes it.
- **Alerts:** healthchecks.io checks pinged by the scripts (start / success / fail); a missed or failed ping emails or messages the owner.
- **Runbook:** `docs/operations/backup.md` — setup, full restore, point-in-time restore, what to do after a hack (rotate secrets, restore to before the intrusion).
- **Local proof:** `ops/backup/test/run.sh` runs RustFS (an S3 stand-in with Object Lock; MinIO images are no longer publicly pullable) and our image, writes rows, archives, backs up, restores to a moment between two writes, and checks the result.

**Owner steps** (stop and ask): create the storage account, bucket and key; generate and store the encryption passphrase (lost passphrase = unreadable backups); fill `.env`; merge (the deploy restarts Postgres once, a few seconds); run `stanza-create`; install the cron lines; create the healthchecks; watch the first restore test.

## Left to the builder

Exact layouts follow the existing settings rows and home banners. Column widths, sheet order within the table above, and script internals are the builder's calls. Parts ship in order: 1, then 2, each with tests, docs, CHANGELOG and its ADR.
