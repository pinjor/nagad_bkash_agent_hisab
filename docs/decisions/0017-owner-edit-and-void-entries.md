# ADR-0017: The owner edits and বাতিল entries; nothing is erased

- **Status:** Accepted · **Date:** 2026-12-27 · **Decided by:** the owner
- **Design:** [owner edit and বাতিল](../superpowers/specs/2026-12-27-owner-edit-and-void-design.md)

**Context.** A mistyped amount or pocket could not be fixed; the only undo was the opening balance within 10 seconds (KI-11). The team asked for edit and delete for the shop owner, and the owner added: "make sure we are considering every possible use case and sequence. there should be no anomalies with data later. like calculations are not matching". The server also paired loan money with its loan by guessing (KI-07), and a refused repayment could still move money (KI-02).

**Decision** (owner, 2026-12-27: "yes, use বাতিল, allow deleting people, all six, go ahead"). This ADR covers the foundations and the first of the six places, a রিপোর্ট entry. খাতা follows in ADR-0018, তথ্য and the opening balance in ADR-0019.
- **Owner only**, on the web and in HISAB360; the server refuses staff (`forbidden`). **Online only**, never queued; and only once this device's outbox is empty (the client syncs first).
- **মুছুন means বাতিল.** The row is kept and marked; it stops counting everywhere and stays visible in রিপোর্ট as বাতিল.
- **Edits are in place**, with an audit row in `ledger_edits` per change, written in the same database transaction. The shop row is locked for every owner change and for every sync, so changes and syncs are applied one at a time.
- **No change may take the shop total below zero** (refused when the new total is below zero and lower than before).
- **Exact links.** A LEND/BORROW money entry carries `loan_id`, a REPAY_* entry `loan_event_id` (additive outbox fields). Sync accepts a loan or repayment together with its money entry, or refuses both. Old clients still sync: the server pairs their rows by an exact match.
- রিপোর্ট asks for বাতিল lines (`voided=1`), shows them faded with a badge and leaves them out of every count and total.

**Consequences.**
- API (additive): `POST /api/transactions/{id}/edit`, `GET /api/edits`, `voided=1` on `GET /api/reports/days` (lines gain `status` and `edited`), and an audited, total-checked `POST /api/transactions/{id}/void`. The opening undo keeps its old behaviour.
- Schema (idempotent): link, audit and edit columns, the `ledger_edits` table, and one-link-per-loan/event unique indexes. Old rows were linked only where the match was exact and one to one.
- HISAB360's local database goes to schema v3 (`loan_id`, `loan_event_id` on outbox transactions). Builds before this one keep working; they get the exact-match pairing and can't edit.
- An owner on an offline second device can still queue a loan repayment that races an edit made elsewhere; the server re-checks every repayment against the loan's current remaining amount when it arrives (KI-01 stays).
