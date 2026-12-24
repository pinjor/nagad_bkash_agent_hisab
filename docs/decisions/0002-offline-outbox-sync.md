# ADR-0002: Offline outbox with a server-authoritative sync

- **Status:** Accepted (inferred) · **Date:** 2026-11-18

**Context.** Shops lose connectivity often. Entries must never wait for the network, and the owner must see one truth across phones.

**Decision.**
- Clients write append-only rows with client-generated UUIDs to a local outbox and upload it whole to `POST /api/sync`.
- The server validates and inserts idempotently (`on conflict do nothing`). It is the only source of truth.
- Clients delete accepted rows and show the server copy plus pending rows.

**Consequences.**
- Offline entry works, and re-sending is safe.
- There are no conflict-resolution rules, because rows are never edited.
- Corrections must become new rows (voids).
- Rows the server refuses need a user-facing path, which doesn't exist yet (KI-01).
- The protocol is documented in `docs/architecture/sync-protocol.md`, and both clients must match it.
