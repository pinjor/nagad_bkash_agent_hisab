# Deployment

> Last verified against commit 62565df on 2026-12-24.

## ⚠ Pushing to `main` deploys to the live server

`.github/workflows/deploy.yml` runs on **every push to `main`** and on manual dispatch. There is no staging gate and no review requirement (SR-08). Do your work on a branch and merge to `main` only when it should go live.

## What the workflow does

1. It SSHes to the VM with `appleboy/ssh-action`, using the repository secrets `STAGE_HOST`, `STAGE_USER`, `STAGE_KEY` (port 22, 30-minute timeout).
2. `cd /var/www/hisab`
3. `git fetch origin && git checkout main && git reset --hard origin/main`. **Local changes on the VM are discarded.**
4. It fails if `/var/www/hisab/.env` is missing.
5. `docker compose config --quiet` (validation)
6. `docker compose build` (see the Dockerfile below)
7. `docker compose up -d --remove-orphans`
8. `docker compose ps`, then `docker image prune -f`

**Image (`Dockerfile`):**
- Stage `oven/bun:1` runs `bun install --frozen-lockfile` and `bun run build`, which produces `.output/`.
- Stage `node:22-bookworm-slim` copies `.output/` and `server/sql/`, runs as user `node`, and starts with `node .output/server/index.mjs` on port 3000.
- `bun.lock` is the lockfile that counts. A local `package-lock.json` is not used by the build.

**Containers (`docker-compose.yml`, project `hisab`):**
- `hisab-postgres`: our image `hisab-postgres:16` (postgres:16-alpine plus pgBackRest, built from `ops/postgres/`, ADR-0021), volumes `hisab_postgres_data` and `hisab_pgbackrest`, `127.0.0.1:${POSTGRES_HOST_PORT:-3318}`, with a healthcheck. It starts with `archive_mode=on`, which sends nothing until backups are set up.
- `hisab-web`: the app, on `${APP_HOST_PORT:-7011}:3000`. It waits until Postgres is healthy.

The reverse proxy and TLS for `hisab.apptriangle.com` are configured on the host, outside this repo. The proxy must accept request bodies of at least 3 MB (nginx: `client_max_body_size 3m;`) for তথ্য photo uploads (`PUT /api/photos/{id}`, ADR-0013); a smaller limit refuses them with 413. Photos live in Postgres, so the backup below already includes them.

The schema is applied by the app on its first database query after start (KI-09). There is no separate migration step.

## Deploying safely

1. On your branch: `npm test`, `npm run docs:check`, `npm run build`.
2. **Back up the database** on the VM (below).
3. Merge to `main` (or push). Watch the GitHub Actions run.
4. Check:
   - `curl -s https://hisab.apptriangle.com/api/app/version` returns JSON
   - you can log in on the web
   - the header shows no `সার্ভার ধীর`

## Rolling back

```sh
ssh <user>@<host>
cd /var/www/hisab
git log --oneline -5                 # pick the last good commit
git reset --hard <good-sha>
docker compose up -d --build
```

The next push to `main` will deploy `main` again, so also revert the bad commit on GitHub (`git revert <bad-sha>` + push).

## Backup

The platform's backups are continuous and offsite (ADR-0021). Setup, checks and restores are in [backup.md](backup.md). Once it is set up, `ops/backup/nightly.sh` also makes the local dump below every night, so the cron line below is only for a VM where backups aren't set up yet.

A dump taken by hand before a risky deploy:

```sh
cd /var/www/hisab
set -a; . ./.env; set +a
docker exec hisab-postgres pg_dump -U "$POSTGRES_USER" -d "$POSTGRES_DB" --no-owner | gzip > ~/backups/hisab-$(date +%F-%H%M).sql.gz
ls -lh ~/backups | tail -3
```

Without the offsite backup, keep at least the last 7 dumps and copy them off the VM. The old cron line (daily at 02:30 Dhaka time):

```cron
30 2 * * * cd /var/www/hisab && set -a && . ./.env && set +a && docker exec hisab-postgres pg_dump -U "$POSTGRES_USER" -d "$POSTGRES_DB" --no-owner | gzip > /root/backups/hisab-$(date +\%F).sql.gz && find /root/backups -name 'hisab-*.sql.gz' -mtime +14 -delete
```

## Restore

To restore from the offsite backup, to the latest state or to any moment of the last 30 days, see [backup.md](backup.md). To load a local dump instead: this **replaces all data**. Stop the app first.

```sh
cd /var/www/hisab
set -a; . ./.env; set +a
docker compose stop web
docker exec -i hisab-postgres psql -U "$POSTGRES_USER" -d postgres -c "drop database \"$POSTGRES_DB\";" -c "create database \"$POSTGRES_DB\";"
gunzip -c ~/backups/hisab-YYYY-MM-DD-HHMM.sql.gz | docker exec -i hisab-postgres psql -U "$POSTGRES_USER" -d "$POSTGRES_DB"
docker compose start web
```

Phones may still hold outbox rows created after the backup. They sync again by id and are accepted if they are still valid.

## HISAB360 releases

Mobile releases don't deploy the server. They go through Google Play; see the `hisab-release-android` skill and `docs/mobile/HISAB360.md`. After a release, set `ANDROID_LATEST_BUILD` (and, to force an update, `ANDROID_MIN_BUILD`) in the server `.env`, then run `docker compose up -d --force-recreate web` so the container picks up the new values.
