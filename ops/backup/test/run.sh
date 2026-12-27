#!/usr/bin/env bash
# Local proof of the platform backup (ADR-0021): our Postgres image, continuous archiving to an
# S3-compatible store with Object Lock (RustFS stands in for Backblaze B2), a full backup, a
# point-in-time restore, the nightly and restore-test scripts. Everything it makes is named hbt-*
# and removed at the end. Needs Docker. Run from the repo root: bash ops/backup/test/run.sh
set -euo pipefail
export MSYS_NO_PATHCONV=1
cd "$(dirname "$0")/../../.."

P=hbt
IMAGE=$P-postgres
KEY=hbtkey
SECRET=hbt-secret-only-for-this-test
fail() { echo "FAIL: $*" >&2; exit 1; }
# quiet NAME CMD...: run CMD, show its output only when it fails
quiet() { local name=$1 out; shift; out=$("$@" 2>&1) || { echo "$out" | tail -20 >&2; fail "$name"; }; }
HC_PORT=18765
work=$(mktemp -d)
hc_pid=
cleanup() {
  [ -z "$hc_pid" ] || kill "$hc_pid" 2>/dev/null || true
  docker rm -f $P-store $P-pg-a $P-pg $P-restore $P-rt >/dev/null 2>&1 || true
  docker volume rm -f $P-certs $P-store-data $P-pgdata $P-pgbr $P-restore-data $P-a-data $P-rt-data >/dev/null 2>&1 || true
  docker network rm $P >/dev/null 2>&1 || true
}
trap 'cleanup; rm -rf "$work"' EXIT
cleanup

echo "== build our image"
docker build -q -t $IMAGE ops/postgres >/dev/null

echo "== S3 store (RustFS) with TLS and an Object Lock bucket"
docker network create $P >/dev/null
docker volume create $P-certs >/dev/null
docker run --rm -v $P-certs:/c alpine:3 sh -c "apk add -q --no-cache openssl >/dev/null && openssl req -x509 -newkey rsa:2048 -nodes -keyout /c/rustfs_key.pem -out /c/rustfs_cert.pem -days 2 -subj /CN=store -addext subjectAltName=DNS:store >/dev/null 2>&1 && chmod 644 /c/*.pem"
docker run -d --name $P-store --network $P --network-alias store -v $P-certs:/tls:ro -v $P-store-data:/data \
  -e RUSTFS_ACCESS_KEY=$KEY -e RUSTFS_SECRET_KEY=$SECRET -e RUSTFS_TLS_PATH=/tls rustfs/rustfs >/dev/null
s3() { docker run --rm --network $P -e AWS_ACCESS_KEY_ID=$KEY -e AWS_SECRET_ACCESS_KEY=$SECRET -e AWS_DEFAULT_REGION=us-east-1 \
  amazon/aws-cli --endpoint-url https://store:9000 --no-verify-ssl "$@" 2>/dev/null; }
for _ in $(seq 30); do s3 s3api list-buckets >/dev/null && break; sleep 1; done
s3 s3api create-bucket --bucket hisab --object-lock-enabled-for-bucket >/dev/null || fail "bucket"
s3 s3api put-object-lock-configuration --bucket hisab \
  --object-lock-configuration '{"ObjectLockEnabled":"Enabled","Rule":{"DefaultRetention":{"Mode":"COMPLIANCE","Days":1}}}' >/dev/null || fail "lock config"

repo_env=(
  -e PGBACKREST_REPO1_S3_BUCKET=hisab -e PGBACKREST_REPO1_S3_ENDPOINT=store -e PGBACKREST_REPO1_STORAGE_PORT=9000
  -e PGBACKREST_REPO1_S3_REGION=us-east-1 -e PGBACKREST_REPO1_S3_KEY=$KEY -e PGBACKREST_REPO1_S3_KEY_SECRET=$SECRET
  -e PGBACKREST_REPO1_S3_URI_STYLE=path -e PGBACKREST_REPO1_STORAGE_VERIFY_TLS=n
  -e PGBACKREST_REPO1_CIPHER_PASS=hbt-cipher-only-for-this-test
  # compose passes every name, unset ones as empty strings; the wrapper must drop those
  -e PGBACKREST_REPO1_STORAGE_CA_FILE= -e PGBACKREST_REPO2_S3_BUCKET=
)
pg_args=(postgres -c archive_mode=on -c "archive_command=/usr/local/bin/hisab-pgbackrest-archive %p" -c archive_timeout=60)
# the same settings docker-compose.yml starts production with
for setting in archive_mode=on "archive_command=/usr/local/bin/hisab-pgbackrest-archive %p" archive_timeout=60; do
  grep -qF -- "- $setting" docker-compose.yml || fail "docker-compose.yml lacks $setting"
done
psql_in() { docker exec "$1" psql -U postgres -d postgres -Atqc "$2"; }
wait_ready() { for _ in $(seq 60); do docker exec "$1" pg_isready -U postgres -q 2>/dev/null && psql_in "$1" "select 1" >/dev/null 2>&1 && return 0; sleep 1; done; fail "$1 not ready"; }

echo "== A: not configured yet, archiving reports success and nothing piles up"
docker run -d --name $P-pg-a --network $P -e POSTGRES_HOST_AUTH_METHOD=trust -v $P-a-data:/var/lib/postgresql/data $IMAGE "${pg_args[@]}" >/dev/null
wait_ready $P-pg-a
psql_in $P-pg-a "create table t (v text); insert into t values ('a'); select pg_switch_wal();" >/dev/null
sleep 3
read -r archived failed < <(psql_in $P-pg-a "select archived_count, failed_count from pg_stat_archiver" | tr '|' ' ')
[ "$archived" -ge 1 ] && [ "$failed" -eq 0 ] || fail "unconfigured archive: archived=$archived failed=$failed"
docker rm -f $P-pg-a >/dev/null

echo "== B: configured, setup, full backup, point-in-time restore"
docker run -d --name $P-pg --network $P -e POSTGRES_HOST_AUTH_METHOD=trust "${repo_env[@]}" \
  -v $P-pgdata:/var/lib/postgresql/data -v $P-pgbr:/var/lib/pgbackrest $IMAGE "${pg_args[@]}" >/dev/null
wait_ready $P-pg
quiet setup docker exec -u postgres $P-pg hisab-pgbackrest-setup
psql_in $P-pg "create table money (v text); insert into money values ('before');" >/dev/null
quiet "full backup" docker exec -u postgres $P-pg hisab-pgbackrest --type=full backup
quiet "monthly backup" docker exec -u postgres $P-pg hisab-pgbackrest --repo=2 --type=full backup
psql_in $P-pg "insert into money values ('A');" >/dev/null
sleep 1.5
target=$(psql_in $P-pg "select now()")
sleep 1.5
psql_in $P-pg "insert into money values ('B'); select pg_switch_wal();" >/dev/null
quiet check docker exec -u postgres $P-pg hisab-pgbackrest check
docker exec -u postgres $P-pg hisab-pgbackrest info | grep -q "full backup" || fail "info"
docker exec $P-pg sh -c "ls /var/lib/pgbackrest/enabled" >/dev/null || fail "enabled flag"

docker run --rm --network $P "${repo_env[@]}" -v $P-restore-data:/var/lib/postgresql/data $IMAGE \
  hisab-pgbackrest-restore --type=time "--target=$target" --target-action=promote >/dev/null || fail "restore"
docker run -d --name $P-restore --network $P -e POSTGRES_HOST_AUTH_METHOD=trust "${repo_env[@]}" \
  -v $P-restore-data:/var/lib/postgresql/data $IMAGE postgres >/dev/null
for _ in $(seq 60); do [ "$(psql_in $P-restore "select pg_is_in_recovery()" 2>/dev/null)" = "f" ] && break; sleep 1; done
rows=$(psql_in $P-restore "select string_agg(v, ',' order by v) from money")
[ "$rows" = "A,before" ] || fail "point-in-time restore gave '$rows', wanted 'A,before'"
docker rm -f $P-restore >/dev/null

echo "== the lock: a stored version can't be deleted"
read -r obj version < <(s3 s3api list-object-versions --bucket hisab --prefix hisab/archive/hisab/archive.info \
  --query 'Versions[0].[Key,VersionId]' --output text)
[ -n "${version:-}" ] && [ "$version" != None ] || fail "no object version found"
s3_err() { docker run --rm --network $P -e AWS_ACCESS_KEY_ID=$KEY -e AWS_SECRET_ACCESS_KEY=$SECRET -e AWS_DEFAULT_REGION=us-east-1 \
  amazon/aws-cli --endpoint-url https://store:9000 --no-verify-ssl "$@" 2>&1; }
if out=$(s3_err s3api delete-object --bucket hisab --key "$obj" --version-id "$version"); then fail "a locked version was deleted"; fi
# refused because of the lock, not for some other reason (a wrong key would also fail)
echo "$out" | grep -q "COMPLIANCE retention" || fail "delete failed, but not because of the lock: $out"

echo "== C: nightly.sh and restore-test.sh, with a stand-in for healthchecks.io"
# on Windows (Git Bash) temp files must have paths docker.exe understands too
if command -v cygpath >/dev/null; then export TMPDIR=$(cygpath -m "$work"); else export TMPDIR=$work; fi
pings=$TMPDIR/pings.log
: >"$pings"
python ops/backup/test/hc_listener.py $HC_PORT "$pings" &
hc_pid=$!
cat >"$TMPDIR/env" <<ENV
POSTGRES_USER=postgres
POSTGRES_DB=postgres
BACKUP_HC_NIGHTLY=http://127.0.0.1:$HC_PORT/nightly
BACKUP_HC_RESTORE_TEST=http://127.0.0.1:$HC_PORT/restore
ENV
export HISAB_ENV_FILE=$TMPDIR/env HISAB_PG_CONTAINER=$P-pg HISAB_DUMP_DIR=$TMPDIR/dumps HISAB_RESTORE_TEST_NAME=$P-rt
for _ in $(seq 20); do curl -fs "http://127.0.0.1:$HC_PORT/ready" >/dev/null && break; sleep 0.5; done
pinged() { grep -qx "$1" "$pings" || { cat "$pings" >&2; fail "no ping '$1'"; }; }

quiet nightly env HISAB_BACKUP_MONTHLY=1 bash ops/backup/nightly.sh
pinged "POST /nightly/start"; pinged "POST /nightly"
ls "$TMPDIR"/dumps/hisab-*.sql.gz >/dev/null 2>&1 || fail "no local dump"
gunzip -c "$TMPDIR"/dumps/hisab-*.sql.gz | grep -q "CREATE TABLE public.money" || fail "the local dump lacks the money table"
[ "$(docker exec -u postgres $P-pg hisab-pgbackrest --repo=2 info --output=json | grep -o '"label"' | wc -l)" -ge 2 ] ||
  fail "the monthly repo should hold two full backups"

quiet "restore test" bash ops/backup/restore-test.sh
pinged "POST /restore/start"; pinged "POST /restore"
docker ps -a --format '{{.Names}}' | grep -qx $P-rt && fail "restore-test.sh left its container behind"

echo "== C: failures ping /fail"
: >"$pings"
docker network disconnect $P $P-store
if bash ops/backup/nightly.sh >"$TMPDIR/n.out" 2>&1; then fail "nightly.sh passed with the store unreachable"; fi
docker network connect --alias store $P $P-store
pinged "POST /nightly/fail"
grep -q "FAILED: offsite full backup" "$TMPDIR/n.out" || fail "nightly.sh did not name the failed step"
grep -q "== local dump" "$TMPDIR/n.out" && grep -A3 "== local dump" "$TMPDIR/n.out" | grep -q "^ok" ||
  fail "the local dump must still run when the offsite backup fails"

# rows that never reach the store: the restored copy trails by 100 and the check must say so
docker exec $P-pg rm /var/lib/pgbackrest/enabled
psql_in $P-pg "insert into money select 'late' from generate_series(1, 100); select pg_switch_wal();" >/dev/null
if bash ops/backup/restore-test.sh >"$TMPDIR/r.out" 2>&1; then fail "restore-test.sh passed with 100 rows missing"; fi
grep -q "money 103 3  <- too far apart" "$TMPDIR/r.out" || { cat "$TMPDIR/r.out" >&2; fail "restore-test.sh did not report the gap"; }
pinged "POST /restore/fail"

echo "backup test ok"
