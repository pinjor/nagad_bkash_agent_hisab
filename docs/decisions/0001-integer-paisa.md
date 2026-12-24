# ADR-0001: Store all money as integer paisa

- **Status:** Accepted (inferred from the code at handover) · **Date:** 2026-11-13

**Context.** The ledger adds and subtracts amounts in Taka with up to 2 decimals. Floating-point numbers drift (for example 0.1 + 0.2).

**Decision.** Every amount is an integer number of paisa (৳1 = 100) in Postgres (`bigint`), on the wire, and on the device. The UI turns typed text into paisa with `toPaisa` and formats it back with `taka`.

**Consequences.**
- No rounding errors.
- The server refuses non-integers (`validPaisa`).
- Every new field holding money must be named `*_paisa`.
