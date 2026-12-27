#!/usr/bin/env bash
# Weekly restore test (ADR-0021), run by cron on the VM as root: see docs/operations/backup.md.
# Restores the latest offsite backup (repo 1, replaying archived WAL to its end) into a throwaway
# container from the same image, then compares the row count of every table with the live
# database. A restored table may trail the live one by a little (writes since the last archived
# WAL) but never by more than max(5 rows, 1%). The live database is only read.
# BACKUP_HC_RESTORE_TEST is the ping URL (empty: no pings).
set -uo pipefail
cd "$(dirname "$0")/../.."
set -a; . "${HISAB_ENV_FILE:-./.env}"; set +a

C=${HISAB_PG_CONTAINER:-hisab-postgres}
HC=${BACKUP_HC_RESTORE_TEST:-}
NAME=${HISAB_RESTORE_TEST_NAME:-hisab-restore-test}
log=$(mktemp)
envfile=$(mktemp)
chmod 600 "$envfile"
cleanup() {
  docker rm -f "$NAME" >/dev/null 2>&1
  docker volume rm -f "$NAME-data" >/dev/null 2>&1
  rm -f "$log" "$log.tail" "$envfile"
}
trap cleanup EXIT

ping() {
  [ -n "$HC" ] || return 0
  if [ -n "${2:-}" ]; then curl -fsS -m 10 --retry 3 --data-binary "@$2" "$HC$1"; else curl -fsS -m 10 --retry 3 -X POST "$HC$1"; fi >/dev/null || true
}
say() { echo "$*" | tee -a "$log"; }
finish() {
  tail -c 10000 "$log" >"$log.tail"
  if [ "$1" = 0 ]; then ping "" "$log.tail"; else ping /fail "$log.tail"; fi
  exit "$1"
}
die() { say "FAILED: $*"; finish 1; }
q() { docker exec "$1" psql -U "$POSTGRES_USER" -d "$POSTGRES_DB" -AtqX -c "$2"; }

ping /start
cleanup
trap cleanup EXIT
image=$(docker inspect -f '{{.Config.Image}}' "$C") || die "no container $C"
network=$(docker inspect -f '{{range $k, $v := .NetworkSettings.Networks}}{{$k}} {{end}}' "$C" | awk '{print $1}')
# the same store settings and key the live database uses
docker exec "$C" env | grep '^PGBACKREST_' >"$envfile"
say "== restore the latest backup with $image"
docker run --rm --network "$network" --env-file "$envfile" -v "$NAME-data:/var/lib/postgresql/data" "$image" \
  hisab-pgbackrest-restore >>"$log" 2>&1 || die "restore"
# It reads the archived WAL it replays from the store (restore_command), so it gets the same
# settings and network. Started without archive_mode, it never writes into the store.
docker run -d --name "$NAME" --network "$network" --env-file "$envfile" -v "$NAME-data:/var/lib/postgresql/data" \
  "$image" postgres >/dev/null ||
  die "start the restored copy"
for _ in $(seq 120); do [ "$(q "$NAME" 'select pg_is_in_recovery()' 2>/dev/null)" = f ] && break; sleep 2; done
[ "$(q "$NAME" 'select pg_is_in_recovery()' 2>/dev/null)" = f ] || die "the restored copy did not open"

counts_sql=$(q "$C" "select string_agg(format('select %L, count(*) from %I.%I', table_name, table_schema, table_name), ' union all ' order by table_name) from information_schema.tables where table_schema = 'public' and table_type = 'BASE TABLE'") ||
  die "list tables"
[ -n "$counts_sql" ] || die "the live database has no tables"
restored=$(q "$NAME" "$counts_sql") || die "count rows in the restored copy"
live=$(q "$C" "$counts_sql") || die "count rows in the live database"
say "== rows: table live restored"
bad=0
while IFS='|' read -r table n; do
  r=$(printf '%s\n' "$restored" | awk -F'|' -v t="$table" '$1 == t {print $2}')
  allowed=$(( n / 100 > 5 ? n / 100 : 5 ))
  if [ -z "$r" ] || [ $(( n - r )) -gt "$allowed" ] || [ $(( r - n )) -gt "$allowed" ]; then
    say "$table $n ${r:-missing}  <- too far apart"; bad=1
  else
    say "$table $n $r"
  fi
done <<<"$live"
[ "$bad" = 0 ] || die "the restored copy does not match the live database"
say "restore test ok"
finish 0
