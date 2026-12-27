#!/usr/bin/env bash
# Nightly backup (ADR-0021), run by cron on the VM as root: see ops/backup/cron.example and
# docs/operations/backup.md.
#   1. a full pgBackRest backup to repo 1 (offsite, encrypted, Object Lock; kept 35 days)
#   2. on the 1st of the month (Dhaka), a full backup to repo 2 as well (kept 12)
#   3. the local pg_dump in $HISAB_DUMP_DIR (kept 14 days), as before
# Every step runs even if an earlier one failed; any failure pings the healthcheck's /fail with
# the log, success pings it plainly. BACKUP_HC_NIGHTLY is the ping URL (empty: no pings).
set -uo pipefail
cd "$(dirname "$0")/../.."
set -a; . "${HISAB_ENV_FILE:-./.env}"; set +a

C=${HISAB_PG_CONTAINER:-hisab-postgres}
DUMP_DIR=${HISAB_DUMP_DIR:-/root/backups}
HC=${BACKUP_HC_NIGHTLY:-}
log=$(mktemp)
trap 'rm -f "$log"' EXIT
status=0

ping() {
  [ -n "$HC" ] || return 0
  if [ -n "${2:-}" ]; then curl -fsS -m 10 --retry 3 --data-binary "@$2" "$HC$1"; else curl -fsS -m 10 --retry 3 -X POST "$HC$1"; fi >/dev/null || true
}
step() {
  local name=$1; shift
  echo "== $name ($(date '+%F %T %z'))" >>"$log"
  if "$@" >>"$log" 2>&1; then echo "ok" >>"$log"; else echo "FAILED: $name" >>"$log"; status=1; fi
}
pgbr() { docker exec -u postgres "$C" hisab-pgbackrest "$@"; }
local_dump() {
  local file
  file="$DUMP_DIR/hisab-$(TZ=Asia/Dhaka date +%F).sql.gz"
  mkdir -p "$DUMP_DIR" &&
    docker exec "$C" pg_dump -U "$POSTGRES_USER" -d "$POSTGRES_DB" --no-owner | gzip >"$file.part" &&
    gzip -t "$file.part" && mv "$file.part" "$file" &&
    find "$DUMP_DIR" -name 'hisab-*.sql.gz' -mtime +14 -delete &&
    ls -l "$file"
}

ping /start
step "offsite full backup (repo 1)" pgbr --repo=1 --type=full backup
if [ "$(TZ=Asia/Dhaka date +%d)" = 01 ] || [ "${HISAB_BACKUP_MONTHLY:-}" = 1 ]; then
  step "monthly full backup (repo 2)" pgbr --repo=2 --type=full backup
fi
step "local dump" local_dump
step "backup list" pgbr info

cat "$log"
tail -c 10000 "$log" >"$log.tail"
if [ "$status" = 0 ]; then ping "" "$log.tail"; else ping /fail "$log.tail"; fi
rm -f "$log.tail"
exit "$status"
