# The database image (ADR-0021): the same postgres:16-alpine as before, plus pgBackRest for
# continuous, encrypted, offsite backups. Same libc and on-disk format, so the data volume is unchanged.
FROM postgres:16-alpine
RUN apk add --no-cache pgbackrest \
 && mkdir -p /var/lib/pgbackrest \
 && chown postgres:postgres /var/lib/pgbackrest
COPY --chmod=0755 hisab-pgbackrest-archive hisab-pgbackrest hisab-pgbackrest-setup hisab-pgbackrest-restore /usr/local/bin/
