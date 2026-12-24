---
name: hisab-parity-check
description: Use after any change to money parsing/formatting, search, date windows, ledger merge, sync review/purge, or any business rule, in either the web or HISAB360, to prove both clients still behave identically.
---

# Web ↔ HISAB360 parity check

`docs/reference/fixtures/parity-cases.json` is the contract. The web test (`src/test/parity-fixture.test.ts`) and the Dart tests (`mobile/test/core/*_test.dart`) both run it.

## Checklist
1. List the affected rules and requirements: grep `docs/product/business-rules.md` for BR-NN and `docs/product/SRS.md` for the FR-IDs that cite them.
2. If behaviour changes on purpose, it needs the owner's OK and an ADR (ADR-0007). Update the BR text and its `file:line` citations.
3. Add or update fixture cases **from the web's real output**: run the web function, then paste the result. Never write the result you wish for.
4. Run `npx vitest run src/test/parity-fixture.test.ts`. It must pass against the web code.
5. Change the Dart side to match, then run `cd mobile && flutter test`. It must pass.
6. Tick the matching rows in `docs/mobile/parity-checklist.md`, and update `docs/architecture/sync-protocol.md` if sync changed.
7. Run the full `npm test` and `flutter test`, then commit both sides in one commit.
