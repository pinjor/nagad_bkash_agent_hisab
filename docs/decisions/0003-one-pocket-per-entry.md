# ADR-0003: One pocket per entry

- **Status:** Accepted; confirmed by the owner on 2026-12-24 · **Date:** 2026-11-18

**Context.** A real MFS cash-in moves money between two pockets (cash up, e-money down). The app records an entry against a single pocket. The two-leg writer (`pocket_to`) exists but no screen uses it.

**Decision.** Keep one pocket per entry. The owner remembers that the shop uses the app this way.

**Consequences.**
- Simple entry.
- Pocket balances reflect what staff type, not real MFS mechanics.
- The balance check uses the total of all pockets (KI-05).
- Two-sided entries are a P2 roadmap item, and need a new ADR.
