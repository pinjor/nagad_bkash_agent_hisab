# ADR-0018: The owner edits and বাতিল people, loans and repayments in খাতা

- **Status:** Accepted · **Date:** 2026-12-27 · **Decided by:** the owner
- **Design:** [owner edit and বাতিল](../superpowers/specs/2026-12-27-owner-edit-and-void-design.md) · builds on [ADR-0017](0017-owner-edit-and-void-entries.md)

**Context.** ADR-0017 set the rules for owner changes and covered a রিপোর্ট entry. A loan's money can't be changed from রিপোর্ট, because the loan, its repayments and their money entries must stay in step: the pocket totals, today's lend and borrow, each loan's remaining amount and its status. The owner asked to be able to delete people too.

**Decision** (owner, 2026-12-27: "yes, use বাতিল, allow deleting people, all six, go ahead"). The ADR-0017 rules apply: owner only, online only, after this device has synced, nothing erased, every change audited in `ledger_edits`, and no change may take the shop total below zero. On one person's খাতা page:
- **মানুষ এডিট**: name (1–80) and phone (empty, or BR-30). The money entries of their loans and repayments take the new name, and so do rows that sync later.
- **মানুষ মুছুন** (asks first, naming how many loans and repayments go with them): every loan and repayment of the person becomes বাতিল, their money goes back to the pockets (one total check for all of it), and the person leaves the lists. Rows that sync later for that person are stored বাতিল and reported accepted, so no phone is left with stuck rows.
- **ধার এডিট**: amount (not below what was already repaid; `below_repaid`), pocket (the loan's allowed pockets) and due date (or none). The money entry, its leg, the loan and its open event change together, and the status is worked out again: equal to what was repaid closes it, more opens it again.
- **ধার মুছুন** (asks first): the loan, its repayments and all their money entries become বাতিল.
- **ফেরত মুছুন** (asks first): the repayment and its money entry become বাতিল; the remaining amount grows back and a closed loan opens again.
- A loan or repayment whose money entry the server can't find (rows from before ADR-0017 that didn't pair exactly) can still have its due date changed; its amount, pocket or বাতিল is refused as `unlinked`.
- Staff see no এডিট or মুছুন, and nothing is offered for a person, loan or repayment still waiting to sync from this device.

**Consequences.**
- API (additive): `POST /api/people/{id}/edit`, `POST /api/people/{id}/delete`, `POST /api/loans/{id}/edit`, `POST /api/loans/{id}/void`, `POST /api/loan-events/{id}/void`.
- Schema (idempotent, from ADR-0017): `people.deleted_at`/`deleted_by`, `loans.voided_at`/`voided_by`/`void_reason`, `loan_events.voided_at`. `GET /api/people` and `GET /api/loans` leave out deleted people and বাতিল loans; বাতিল repayments leave a loan's history.
- A borrow whose money was already spent can't be made বাতিল (`over_balance`), and neither can a person who has one.
