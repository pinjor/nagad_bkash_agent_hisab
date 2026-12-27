# ADR-0021: The platform backs up continuously to locked offsite storage

- **Status:** Accepted · **Date:** 2026-12-27 · **Decided by:** the owner (design), the builder (tools)
- **Design:** [backup](../superpowers/specs/2026-12-27-backup-design.md) · runbook [backup.md](../operations/backup.md) · the owner's own file is [ADR-0020](0020-owner-backup-file.md)

**Context.** Until now the only backup was an optional nightly `pg_dump` on the same VM. If the VM's disk died, up to a day of entries was lost; if the VM was hacked, the attacker could delete the dumps along with the database. This is money data, so professional practice applies: copies at another company, encrypted, that nobody (not even someone holding our keys) can delete early, a way back to any moment, and restores that are actually tested.

**Decision.**
- **Our own Postgres image** (`ops/postgres/`): `postgres:16-alpine` plus pgBackRest 2.58 from Alpine, same data volume, same libc. pgBackRest over WAL-G: it is packaged for Alpine, encrypts repositories itself, and has `check`, `info` and point-in-time restore built in.
- **Continuous archiving:** every finished WAL segment goes offsite, and `archive_timeout=60` closes one at least every minute while there is activity. A crash loses at most about a minute of entries, and phones resend what the server hadn't yet saved.
- **Two repositories** in one S3-compatible bucket at another company (recommended: Backblaze B2): repo 1 gets a full backup every night, kept 35 days, so any moment of the last 30 days can be restored; repo 2 gets a full backup on the 1st of each month, kept 12. Both are encrypted with AES-256 by a passphrase that lives only in `.env` and in the owner's safe place.
- **Object Lock** (compliance mode, 30 days) and versioning on the bucket: a stolen key or a hacked VM can't delete or overwrite a backup before its lock runs out.
- **Off until set up:** the archive command (`hisab-pgbackrest-archive`) reports success without sending anything until the owner runs `hisab-pgbackrest-setup`, so deploying this changes nothing for the shop.
- **Schedule** (host cron, `ops/backup/`): `nightly.sh` at 02:30 (offsite full backup, the monthly one on the 1st, the local `pg_dump` kept 14 days); `restore-test.sh` every Sunday (restores the latest backup into a throwaway container and compares every table's row count with the live database).
- **Alerts:** both scripts ping healthchecks.io (start, success, fail with the log). A failed or missing ping tells the owner.
- **Proof:** `ops/backup/test/run.sh` runs all of it locally against RustFS, which stands in for B2: archiving while not set up, setup, backups, a point-in-time restore between two writes, a locked version refusing deletion, both scripts' success and failure pings.

**Consequences.**
- Production starts Postgres from the image compose builds (`hisab-postgres:16`). The first deploy restarts Postgres once (a few seconds).
- New `.env` names (values never in the repo): `PGBACKREST_REPO1_S3_BUCKET`, `PGBACKREST_REPO1_S3_ENDPOINT`, `PGBACKREST_REPO1_S3_REGION`, `PGBACKREST_REPO1_S3_KEY`, `PGBACKREST_REPO1_S3_KEY_SECRET`, `PGBACKREST_REPO1_CIPHER_PASS`, `BACKUP_HC_NIGHTLY`, `BACKUP_HC_RESTORE_TEST`.
- Compose gives the whole `.env` to the web container too, so it can see the storage key and passphrase. Accepted: the web container already holds the database password; the key should be limited to this one bucket; Object Lock stops early deletion. A separate env file would need a newer Compose than the VM may have, and a failed `docker compose config` would fail the deploy.
- **A lost passphrase makes every backup unreadable.** The owner keeps it outside the VM (a password manager and on paper).
- Storage costs a few dollars a year at today's size. That needs a lifecycle rule that removes hidden versions once their lock has passed; B2 keeps them forever by default.
- The weekly restore test needs free disk on the VM about the size of the database, for a few minutes.
- Owner steps, in order: create the account, bucket and key; make the passphrase; fill `.env`; merge; run setup; install cron; create the two checks; watch the first restore test. See the runbook.
