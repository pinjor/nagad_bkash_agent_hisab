# ADR-0008: Defer security fixes until the scale-up

- **Status:** Accepted · **Date:** 2026-12-24 · **Decided by:** the owner

**Context.** The handover review found high-severity issues: plaintext PINs and no login rate limit (`docs/security/known-risks.md`). The owner says the system is single-shop and holds no real data yet.

**Decision.** Don't change security behaviour now. Fix SR-01 to SR-06 at the scale-up, or before real money or a second shop goes on the system.

**Consequences.**
- Accounts can be taken over by PIN guessing until this is fixed.
- The register is reviewed whenever real data or users are added.
