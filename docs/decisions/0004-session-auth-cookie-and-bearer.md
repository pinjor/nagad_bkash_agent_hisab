# ADR-0004: Opaque session tokens, sent as a cookie or Bearer header

- **Status:** Accepted (inferred) · **Date:** 2026-11-18

**Context.** The web needs a session that survives reloads, and native clients can't rely on cookies.

**Decision.**
- `/api/login` creates a random 32-byte token stored in `sessions` (30 days).
- The token is returned in the body and set as the `hisab_session` HttpOnly cookie.
- `readToken` accepts `Authorization: Bearer` first, then the cookie.
- PINs are PBKDF2-SHA256-hashed (100k iterations).

**Consequences.**
- HISAB360 works with no server change.
- `JWT_SECRET` is unused.
- Weaknesses (SR-01, SR-02, SR-03, SR-06) are deferred by ADR-0008.
