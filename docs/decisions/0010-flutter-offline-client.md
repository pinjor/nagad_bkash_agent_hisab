# ADR-0010: HISAB360 is a full offline Flutter client (approach A)

- **Status:** Accepted · **Date:** 2026-12-24 · **Decided by:** the owner

**Context.** Three options were considered:
- A: a full offline client
- B: an online-only client, which loses offline entry
- C: a WebView wrapper, which has fragile offline and a Play rejection risk

**Decision.**
- A: Flutter (Dart 3), with Riverpod, drift/SQLite, dio, go_router and flutter_secure_storage.
- It uses the same API and the same sync protocol, with the merge logic ported and proven against the parity fixture.
- The only backend addition is `GET /api/app/version`.
- Android first (minSdk 24, the Flutter 3.47 minimum); iOS later from the same code.

**Consequences.**
- More work (about 4–6 weeks).
- Two implementations of the sync and merge logic must be kept in step; the fixture and the `hisab-parity-check` skill enforce this.
