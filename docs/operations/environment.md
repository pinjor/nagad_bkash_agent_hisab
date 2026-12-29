# Environment Variables

> Last verified against commit 62565df on 2026-12-24.

The values live in `.env`, next to `docker-compose.yml`, on each machine. `.env` is git-ignored and **must never be committed**. This page lists names only.

`docker-compose.yml` passes the whole `.env` to the `web` container (`env_file`) and also maps the variables below. The `PGBACKREST_*` names are also mapped into the `postgres` container. Because of `env_file`, the web container sees them too (accepted in ADR-0021). "Read by" names the code or tool that uses the value.

| Variable | Read by | Required | Default | Purpose |
|---|---|---|---|---|
| `DATABASE_URL` | src/server/db.ts | **yes** | — | Postgres URL. In docker it points at host `postgres:5432`. Missing → every `/api` call returns 500 |
| `POSTGRES_USER` | postgres container, healthcheck | **yes** | — | Database user created on first start |
| `POSTGRES_PASSWORD` | postgres container | **yes** | — | Database password |
| `POSTGRES_DB` | postgres container, healthcheck | **yes** | — | Database name |
| `POSTGRES_HOST_PORT` | docker-compose ports | no | `3318` | Host port bound to `127.0.0.1` for admin access |
| `PGHOST` `PGPORT` `PGUSER` `PGPASSWORD` `PGDATABASE` | psql tools in the container | no | compose sets them from `POSTGRES_*` | Convenience for `psql` inside `hisab-web`; not read by app code |
| `APP_HOST_PORT` | docker-compose ports | no | `7011` | Host port the reverse proxy forwards to |
| `APP_INTERNAL_PORT` | docker-compose | no | `3000` | Container port; also sets `PORT`/`NITRO_PORT` |
| `HOST` `PORT` `NITRO_HOST` `NITRO_PORT` | Nitro node-server runtime | no | `0.0.0.0` / `3000` | Listen address inside the container |
| `NODE_ENV` | Node/Nitro | no | `production` in compose | |
| `TZ` | both containers | no | `Asia/Dhaka` | Process time zone. The SQL uses Asia/Dhaka explicitly anyway |
| `OPENING_PHONE` | src/server/opening.ts | no | empty | First owner's phone (`01XXXXXXXXX`). Used **only while no admin exists**; afterwards it is ignored (SR-10) |
| `OPENING_PIN` | src/server/opening.ts | no | empty | First owner's 4-digit PIN; same rule as above |
| `OPENING_NAME` | src/server/opening.ts | no | `মালিক` | First owner's name |
| `OPENING_SHOP_NAME` | src/server/opening.ts | no | `আমার দোকান` | First shop's name |
| `ANDROID_MIN_BUILD` | src/server/app-version.ts | no | `1` | HISAB360 builds below this are blocked with `নতুন আপডেট আছে` |
| `ANDROID_LATEST_BUILD` | src/server/app-version.ts | no | `1` (never below min) | HISAB360 builds below this show an update banner |
| `ANDROID_STORE_URL` | src/server/app-version.ts | no | Play listing of `com.apptriangle.hisab360` | Must start with `https://` |
| `HISAB_ALLOW_RESET` | src/server/reset.ts | no | empty: off | `1` turns on the owner's testing-only **সব ডাটা মুছুন** (ADR-0024). Any other value is off. Set in `docker-compose.yml` (`web.environment`) since 2026-12-29. **Remove it before the Play Store release** |
| `PGBACKREST_REPO1_S3_BUCKET` | postgres container (ops/postgres/hisab-pgbackrest) | for backups | empty: backups off | The backup bucket (ADR-0021, [backup.md](backup.md)) |
| `PGBACKREST_REPO1_S3_ENDPOINT` | postgres container | for backups | — | The bucket's S3 endpoint, e.g. `s3.<region>.backblazeb2.com` |
| `PGBACKREST_REPO1_S3_REGION` | postgres container | for backups | — | The bucket's region |
| `PGBACKREST_REPO1_S3_KEY` | postgres container | for backups | — | Key ID, limited to the backup bucket |
| `PGBACKREST_REPO1_S3_KEY_SECRET` | postgres container | for backups | — | The key. Secret |
| `PGBACKREST_REPO1_CIPHER_PASS` | postgres container | for backups | empty: backups off | Encryption passphrase. Secret; **a lost passphrase makes every backup unreadable**, so the owner keeps a copy outside the VM |
| `BACKUP_HC_NIGHTLY` | ops/backup/nightly.sh | no | empty: no alerts | healthchecks.io ping URL for the nightly backup |
| `BACKUP_HC_RESTORE_TEST` | ops/backup/restore-test.sh | no | empty: no alerts | healthchecks.io ping URL for the weekly restore test |
| `APP_URL` | nothing (compose passes it) | no | — | Public URL. **Unused** by code; the origin is hard-coded in `src/app-origin.ts` |
| `NUXT_PUBLIC_SITE_URL` | nothing | no | — | **Unused** leftover (KI-14) |
| `JWT_SECRET` | nothing | no | — | **Unused**; sessions are opaque tokens (KI-14, SR-10) |
| `INIT_DB` | nothing | no | `true` | **Unused**; the schema always runs (KI-09) |

## Local development

```sh
# create .env with at least the four required rows above (there is no .env.example yet)
docker compose up -d postgres
# DATABASE_URL=postgres://<user>:<password>@localhost:3318/<db>
npm run dev
```

HISAB360 has no server secrets. Its API base URL comes from `mobile/env/dev.json` or `mobile/env/prod.json` (`API_BASE`), passed with `--dart-define-from-file`.
