# Runbook

> Last verified against commit 62565df on 2026-12-24.

All commands run on the VM in `/var/www/hisab`, unless marked "local". First load the env with `set -a; . ./.env; set +a`.

## The site is down / the page doesn't load
1. **Check** `docker compose ps`. Both containers should be `Up`, and postgres `healthy`.
2. **Check** `docker compose logs --tail=200 web`. Look for `DATABASE_URL missing`, `SQL schema file missing` or Postgres connection errors.
3. **Fix:** `docker compose up -d` (restart). If the image is broken, roll back ([deployment.md](deployment.md#rolling-back)).
4. **Check** `curl -s localhost:${APP_HOST_PORT:-7011}/api/app/version`. If this works but the public URL doesn't, the problem is the reverse proxy or TLS on the host.

## The header shows `সার্ভার ধীর` or `অফলাইন`
- `অফলাইন` = the phone has no network. Nothing to fix on the server; entries wait on the phone.
- `সার্ভার ধীর` = the last sync or refresh failed:
  1. Check the site is up (above).
  2. `docker compose logs --tail=100 web | grep -i error`.
  3. A 401 means the session expired (30 days) or the user was changed. Log out and log in again on the phone.

## The pending count (`ফোনে N`) never goes down
This is usually KI-01: the server refused a row for a reason other than `admin_only`, so the row stays on the phone.
1. On the phone's browser: open DevTools → Application → IndexedDB → `amar-hisab` → `transactions`/`loans`/`loan_events`.
2. Find the cause. The most common one is `over_balance`: a CASH_OUT or LEND larger than the shop's total.
   - On the VM: `docker compose logs web` doesn't log the reasons.
   - Reproduce instead: export the outbox from DevTools and POST it to `/api/sync` with that user's token. The response lists the reasons.
3. Decide with the owner whether the entry should exist. To discard it, delete those rows from IndexedDB, together with the legs that have the same `txn_id`.

HISAB360 keeps the same rows in its SQLite outbox. The Plan 3 screens show a pending list.

## Data is lost or wrong, or the server was hacked

Don't try fixes on the live database first. Follow [backup.md](backup.md): a full restore for a lost VM, a restore to a moment for bad data, and the steps after a hack. A backup alert from healthchecks.io: see [backup.md § Checking it](backup.md#checking-it).

## The owner forgot their PIN
The PIN is visible in plain text to a logged-in owner (সেটিংস → পিন → 👁) and in `users.pin_note` (SR-01). If nobody is logged in:

```sh
docker exec -i hisab-postgres psql -U "$POSTGRES_USER" -d "$POSTGRES_DB" -c "select name, phone, role, pin_note from users where active;"
```

To set a new PIN without the app:

```sh
# compute hash+salt with the app's own function (inside the web container)
docker exec -i hisab-web node -e '
const { pbkdf2Sync, randomBytes } = require("node:crypto");
const salt = randomBytes(16).toString("hex");
const hash = pbkdf2Sync(process.argv[1], salt, 100000, 32, "sha256").toString("hex");
console.log(hash, salt);' 1234
# then
docker exec -i hisab-postgres psql -U "$POSTGRES_USER" -d "$POSTGRES_DB" \
  -c "update users set pin_hash='<hash>', pin_salt='<salt>', pin_note='1234' where phone='01XXXXXXXXX' and active;"
```

## A staff member forgot their PIN
Use the কর্মচারী page → the person → পিন → বদলান (owner, online).

## Re-create the first owner (empty database only)
`OPENING_*` only works while **no admin exists**.
1. Set `OPENING_PHONE`, `OPENING_PIN`, `OPENING_NAME`, `OPENING_SHOP_NAME` in `.env`.
2. `docker compose up -d --force-recreate web`.
3. Hit any `/api` URL so the schema and seeding run.
4. The log shows `Opening owner created from OPENING_PHONE.`

To start completely fresh (this **deletes all data**): back up first, then `docker compose down`, `docker volume rm hisab_hisab_postgres_data`, `docker compose up -d`.

## Logs
```sh
docker compose logs -f web            # app (500 errors are printed with stack traces)
docker compose logs -f postgres
```

## Run psql
```sh
docker exec -it hisab-postgres psql -U "$POSTGRES_USER" -d "$POSTGRES_DB"
```

Useful queries:

```sql
-- pocket balances
select l.pocket_id, sum(l.amount_paisa)/100.0 as taka from txn_legs l join transactions t on t.id=l.txn_id where t.status='active' group by 1 order by 1;
-- today's entries
select created_at, txn_type, amount_paisa/100.0, phone, party from transactions where date=(now() at time zone 'Asia/Dhaka')::date order by created_at;
-- open loans
select p.name, l.direction, l.principal_paisa/100.0, l.status from loans l join people p on p.id=l.person_id where l.status<>'closed';
```

## Force an app update (HISAB360)
Set `ANDROID_MIN_BUILD=<build number>` in `.env`, then run `docker compose up -d --force-recreate web`. Phones below that build see a full-screen `নতুন আপডেট আছে`.
