# ADR-0006: Apply the whole schema at startup

- **Status:** Accepted (inferred); to be superseded by migrations · **Date:** 2026-11-18

**Context.** There was no migration tool.

**Decision.** `db()` runs all of `server/sql/001_init.sql` (only `if not exists` and `on conflict` statements) on the first query of each process.

**Consequences.**
- No migration step is needed for additive changes.
- No history, no rollback, and seed inserts re-run each start (KI-09).
- Destructive or data-moving changes are unsafe. Use the `hisab-db-migration` skill until a migration runner replaces this ADR.
