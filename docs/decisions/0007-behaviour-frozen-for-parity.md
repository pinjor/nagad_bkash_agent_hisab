# ADR-0007: Freeze web behaviour; HISAB360 mirrors it

- **Status:** Accepted · **Date:** 2026-12-24 · **Decided by:** the owner

**Context.** The web serves the business now. An Android app must offer every web feature.

**Decision.**
- No change to web behaviour or business rules.
- HISAB360 reproduces them exactly, including the known issues, so both clients agree.
- The current behaviour is pinned in `docs/reference/fixtures/parity-cases.json`, and both test suites run it.
- Only small visual fixes are allowed in HISAB360 (KI-10, KI-12, KI-13).
- Backend changes must be additive.

**Consequences.**
- Bugs are kept on purpose (`docs/quality/known-issues.md`).
- Any future rule change must update the fixture and both clients together (`hisab-parity-check`).
