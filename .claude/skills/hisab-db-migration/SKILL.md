---
name: hisab-db-migration
description: Use when changing the PostgreSQL schema or data (server/sql/001_init.sql, new tables, columns, indexes, constraints, or data fixes), because the whole file re-runs on every server start and production has no migration history.
---

# Changing the Hisab database

`server/sql/001_init.sql` runs in full on each process's first query (ADR-0006, KI-09). Anything in it must be safe to run again and again on a live database.

## Checklist
1. **Back up production first.** Use the command in `docs/operations/deployment.md` §Backup (`docker exec hisab-postgres pg_dump ... | gzip > ~/backups/...`) and check the file is not empty.
2. **Idempotent and additive SQL only:** `create table if not exists`, `alter table ... add column if not exists`, `create index if not exists`, inserts with `on conflict do nothing`. New columns are nullable or have a default, so the old code keeps working.
3. **No destructive change** (drop, rename, type change, `not null` on existing data, data rewrite) without the owner's OK and an ADR. Run such changes once by hand with `psql` inside a transaction, never through `001_init.sql`.
4. Money columns are `bigint` named `*_paisa`. Every table holding shop data has `shop_id`.
5. Test locally against a fresh database (`docker compose down -v && docker compose up -d postgres`) **and** against a copy of the production dump, by restoring with the steps in deployment.md §Restore.
6. Update `docs/architecture/data-model.md` (the column table and the Postgres↔Dexie↔drift mapping). If the client stores the field, update the Dexie version in `src/features/foundations/db.ts` and the drift schema version + migration in `mobile/lib/core/db/`.
7. Run `npm test`. Add a `CHANGELOG.md` line. Commit on a branch.
