# Backup and restore

> Written 2026-12-27 for ADR-0021. Commands run on the VM in `/var/www/hisab` as root unless noted.

There are three copies of the shop's data:

| Copy | Where | How fresh | Kept | Who can delete it |
|---|---|---|---|---|
| Offsite backup (pgBackRest repo 1) | the backup bucket, encrypted | about a minute behind | any moment of the last 30 days | nobody, until its 30-day lock runs out |
| Monthly backup (repo 2) | the same bucket, folder `hisab-monthly` | the 1st of each month | 12 months | nobody for 30 days, then whoever holds the key |
| Local dump | `/root/backups` on the VM | last night | 14 days | anyone on the VM |

The owner's Excel file (সেটিংস → ডাটা ব্যাকআপ, ADR-0020) is a fourth copy, held by the shop owner. It is for reading and checking, not for restoring.

## Setting it up (owner, once)

Do these in order. Steps 1–4 happen before the merge, so the first deploy already has the settings.

1. **Storage.** Create a Backblaze B2 account (any S3-compatible provider with Object Lock works). Create a **private** bucket with **Object Lock enabled** (B2 lets you turn this on only when creating the bucket). In the bucket settings, set the default retention to **Compliance, 30 days**, and add a lifecycle rule that deletes hidden (old) versions 31 days after they're hidden. B2 keeps every version forever by default, so without the rule, expired backups keep using storage. Note the bucket's S3 endpoint (`s3.<region>.backblazeb2.com`) and its region (the `<region>` part).
2. **Key.** Create an application key that is limited to this one bucket, with read and write access. Note its key ID and the key itself; B2 shows the key only once.
3. **Passphrase.** Run `openssl rand -base64 48`. Keep the result in a password manager **and** on paper somewhere outside the shop. **If it is lost, every backup is unreadable. Nobody can recover it.**
4. **`.env`.** Add these to `/var/www/hisab/.env`, and also keep a copy of them with the passphrase. A new VM needs them to restore.
   ```sh
   PGBACKREST_REPO1_S3_BUCKET=<bucket name>
   PGBACKREST_REPO1_S3_ENDPOINT=s3.<region>.backblazeb2.com
   PGBACKREST_REPO1_S3_REGION=<region>
   PGBACKREST_REPO1_S3_KEY=<key ID>
   PGBACKREST_REPO1_S3_KEY_SECRET=<key>
   PGBACKREST_REPO1_CIPHER_PASS=<passphrase>
   ```
   If you add or change these after the deploy, run `docker compose up -d postgres` so the database container picks them up. It restarts for a few seconds.
5. **Deploy.** Merge to `main`. The deploy builds the new Postgres image and restarts Postgres once, for a few seconds. Phones keep their entries and send them again.
6. **Switch it on.**
   ```sh
   docker exec -u postgres hisab-postgres hisab-pgbackrest-setup
   ```
   It creates the backup folders in both repos, starts sending WAL offsite, and checks the whole path. It ends with `pgBackRest is set up; WAL now goes offsite.`
7. **Alerts.** On healthchecks.io, create two checks: `hisab nightly` (period 1 day, grace 2 hours) and `hisab restore test` (period 7 days, grace 1 day). Point their notifications at the owner's email or phone. Add their ping URLs to `.env`:
   ```sh
   BACKUP_HC_NIGHTLY=https://hc-ping.com/<uuid>
   BACKUP_HC_RESTORE_TEST=https://hc-ping.com/<uuid>
   ```
8. **Schedule.** `cp ops/backup/cron.example /etc/cron.d/hisab-backup`. Remove the old `pg_dump` line from `crontab -e`, because `nightly.sh` makes that dump now. Check the VM's clock with `timedatectl`; the times in the file assume Asia/Dhaka.
9. **First run, watched.** Run `ops/backup/nightly.sh`, then `ops/backup/restore-test.sh`. The first must end with the backup list and exit 0. The second must print every table with matching counts and `restore test ok`. Both checks on healthchecks.io turn green.

## Checking it

- `docker exec -u postgres hisab-postgres hisab-pgbackrest info`: lists the backups in each repo, with the WAL range.
- `docker exec -u postgres hisab-postgres hisab-pgbackrest check`: proves a fresh WAL segment reaches the store.
- `docker exec hisab-postgres psql -U "$POSTGRES_USER" -d "$POSTGRES_DB" -c "select archived_count, failed_count, last_failed_time from pg_stat_archiver"`: `failed_count` that keeps rising means WAL isn't reaching the store. Up to 2 GiB waits on the VM; after that, Postgres drops WAL to protect its disk and the backup chain needs a new full backup.
- `/var/log/hisab-backup.log` holds the scripts' output.

If healthchecks.io reports a failure, read its log (the scripts send it), then run `check` above.

## Restoring

Both restores below write into an **empty** data volume; `hisab-pgbackrest-restore` refuses a volume that isn't empty. Find the volume's real name first: `docker volume ls | grep postgres_data`, usually `hisab_hisab_postgres_data`.

### The VM is lost: full restore on a new VM

1. Install Docker, clone the repo to `/var/www/hisab`, and put back `.env` from the owner's safe copy.
2. `docker compose build postgres`
3. `docker compose run --rm --no-deps postgres hisab-pgbackrest-restore` restores the latest backup and replays every archived change.
4. `docker compose up -d`. Postgres finishes recovery, then the app starts.
5. Run step 6 of the setup again only if `check` fails. Run `ops/backup/nightly.sh` so a fresh backup starts the new history. Point DNS and the proxy at the new VM.

### Bad data: back to a moment

Use this to undo a mistake or an attack at a known time. It replaces everything after that moment.

1. Choose the moment, in Dhaka time, for example `2026-12-27 10:42:00+06`. `ledger_edits` shows when each owner edit happened.
2. Stop the app and the database: `docker compose stop web postgres`.
3. Keep the current data aside. Don't delete it.
   ```sh
   docker volume create hisab_postgres_before_restore
   docker run --rm -v hisab_hisab_postgres_data:/from -v hisab_postgres_before_restore:/to alpine cp -a /from/. /to/
   docker run --rm -v hisab_hisab_postgres_data:/d alpine sh -c 'find /d -mindepth 1 -delete'
   ```
4. Restore to the moment:
   ```sh
   docker compose run --rm --no-deps postgres hisab-pgbackrest-restore --type=time "--target=2026-12-27 10:42:00+06" --target-action=promote
   docker compose up -d
   ```
5. Check the data in the app, then run `ops/backup/nightly.sh`. Remove `hisab_postgres_before_restore` only when you're sure.

Entries made after the moment are gone from the server. Phones that hadn't sent them yet send them again; ones already sent are lost. The owner's latest Excel file may still show them.

## After a hack

1. **Stop the damage:** `docker compose stop web`.
2. **Don't trust the VM.** Build a new one if you can, and restore onto it (full restore above). If the bad changes are known, restore to a moment before them instead.
3. **Change every secret:** the database password, the B2 key (create a new one and delete the old), the GitHub deploy key (`STAGE_KEY`), the VM's SSH keys, and every owner and staff PIN.
4. The locked backups are still there: a key holder couldn't delete or change any of the last 30 days. If the passphrase may have leaked, the attacker could read old backups (the same data they could already reach). Start fresh repos with a new passphrase: new `PGBACKREST_REPO1_CIPHER_PASS`, a new `PGBACKREST_REPO1_PATH` and `PGBACKREST_REPO2_PATH` in `.env`, then run step 6 of the setup again. Keep the old repos until their backups are no longer needed.

## Testing the backup locally

`bash ops/backup/test/run.sh` (Docker, about four minutes) runs the whole setup on a laptop against RustFS. RustFS stands in for B2, with TLS and Object Lock. It checks:
- archiving while not set up
- setup, backups and a point-in-time restore
- that a locked version refuses deletion
- `nightly.sh` and `restore-test.sh`, including their failure pings

It prints `backup test ok`. Run it after any change to `ops/postgres/` or `ops/backup/`.
