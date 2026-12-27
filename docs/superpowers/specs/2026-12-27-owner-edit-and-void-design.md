# Owner edit and বাতিল: design

- **Date:** 2026-12-27 · **Decided by:** the owner ("yes, use বাতিল, allow deleting people, all six, go ahead. make sure we are considering every possible use case and sequence. there should be no anomalies with data later.")
- **ADRs:** 0017 (entries, sync bundles, the rules below), 0018 (খাতা), 0019 (তথ্য and শুরুর হিসাব).

## Intent

The shop owner can correct mistakes: এডিট and মুছুন wherever a record is shown. Staff can't. মুছুন never erases: the record becomes **বাতিল**, stops counting everywhere, and stays visible as বাতিল in রিপোর্ট. Every number on every screen and device must still add up afterwards. That last point is the main goal, so most of this document is about the invariants and the sequences that could break them.

## Goals, non-goals

- **Goals:** the six places the owner approved (below). The same on the web and in HISAB360. Owner only, also enforced by the server. A full audit trail.
- **Non-goals:** no hard delete; no undo of a বাতিল (write the record again); staff never edit; no change of an entry's type (টাকা ঢুকেছে ↔ বের হয়েছে) or date; no edits while offline.
- **Anti-goals:** any state where a pocket, a loan's বাকি, a report total, a staff total or a phone's view disagrees with the records.

## Approaches considered

1. **In-place edit + বাতিল flag + audit table** (chosen). Edits change the row; the old values go to `ledger_edits`. বাতিল sets the existing `status = 'void'` (transactions) or a new `voided_at` (loans, repayments) and `deleted_at` (people). Queries already filter `status = 'active'` for transactions.
2. **Reversal entries** (accounting style: a correction is a new opposite entry). Every report would show two extra lines per correction and the loan model has no "negative repayment". Rejected: confusing for the shop and harder to keep loans consistent.
3. **Void + rewrite as a new record** for edits. The entry gets a new id and time, breaking its তথ্য record and photos link, and reports show both. Rejected.

## Who, when

- **Owner only.** The buttons are shown only to `admin`; every route answers `forbidden` (403) to staff.
- **Online only.** Never queued. Offline the button says `বদলাতে ইন্টারনেট লাগবে`.
- **This device's outbox must be empty.** Before any edit or বাতিল the client runs a sync; if anything is still waiting it refuses with `আগে এই ফোনের হিসাব পাঠানো হোক, তারপর আবার চেষ্টা করুন` and changes nothing. (So the owner's own pending rows can never clash with the change.)
- **After success** the client refreshes its server snapshot at once, so balances update immediately. Other devices catch up at their next sync (every 15 s).

## Data model (additive, idempotent DDL in `001_init.sql`)

- `transactions`: `+ loan_id uuid`, `+ loan_event_id uuid` (the loan or repayment this money entry belongs to), `+ voided_by uuid`, `+ edited_at timestamptz`, `+ edited_by uuid`. (`status`, `void_reason`, `voided_at` exist.)
- `loans`: `+ voided_at`, `+ voided_by`, `+ void_reason`, `+ edited_at`, `+ edited_by`. Status stays `open | partial | closed`; a loan is বাতিল when `voided_at is not null`.
- `loan_events`: `+ voided_at`, `+ voided_by`.
- `people`: `+ deleted_at`, `+ deleted_by`, `+ edited_at`, `+ edited_by`.
- `txn_info`: `+ edited_at`, `+ edited_by`.
- New `ledger_edits (id, shop_id, entity, entity_id, action 'edit'|'void', before jsonb, after jsonb, actor_id, at)`, indexed by `(shop_id, entity, entity_id)`.
- **Backfill of links**, run on every start but only touching unlinked rows: a LEND/BORROW transaction is linked to the loan with the same shop, `created_at = opened_at`, `amount = principal` and matching direction; a REPAY transaction to the repayment with the same shop, `created_at = at`, amount and direction. Both clients and the server write those values from one clock reading, so the match is exact. A link is written only when exactly one candidate exists on both sides.

## Invariants (the tests check every one after every step)

- **I1 Pockets** = sum of the legs of active transactions. Nothing else moves a pocket.
- **I2 Loan money:** a loan has exactly one linked LEND/BORROW transaction. It is active ⇔ the loan is not বাতিল. Its amount = principal; its one leg = −principal (lend) / +principal (borrow) in the loan's pocket. The loan's `open` event amount = principal.
- **I3 Repayment money:** a repayment has exactly one linked REPAY_IN/REPAY_OUT transaction. It is active ⇔ the repayment and its loan are not বাতিল. Amounts equal; the leg is +amount (lend) / −amount (borrow).
- **I4 Loan state:** remaining = principal − active repayments, 0 ≤ remaining ≤ principal. `closed` ⇔ remaining = 0 (`closed_at` set), `partial` ⇔ 0 < remaining < principal, `open` ⇔ remaining = principal (`closed_at` null).
- **I5 People:** a deleted person has no active loans.
- **I6 Open totals:** `lend_open` / `borrow_open` and counts = remaining over active, not closed loans.
- **I7 Counting:** home today, রিপোর্ট, staff stats, the তথ্য list and খাতা read only active rows, with their edited values. বাতিল rows appear only where marked বাতিল.
- **I8 Shop total:** an owner change may not take the total of all pockets below zero. Precisely: refused as `over_balance` when the new total < 0 **and** the new total < the old total. (A change that raises the total is always allowed.)
- **I9 Atomic and audited:** one owner action = one database transaction, including its `ledger_edits` rows. All or nothing.
- **I10 Sync bundles:** a money entry that belongs to a loan or repayment is accepted or refused together with it (fixes KI-02, replaces the KI-07 amount guess).
- **I11 Late rows for deleted things:** a row that arrives by sync after its person was deleted, or its loan or repayment was made বাতিল, is stored as **বাতিল** and reported as **accepted**, so the phone purges it (no stuck rows, no KI-01 for this case). The audit trail keeps it.
- **I12 Names:** the `party` of a loan's or repayment's money entry is the person's current name: set by the server on insert, and rewritten when the person is renamed.

## The six places

| # | Place (web and app) | এডিট | মুছুন (বাতিল) |
|---|---|---|---|
| 1 | খাতা person page | নাম (1–80), ফোন (empty or BR-30) | person + every active loan as in 2 |
| 2 | a loan card on the person page | amount (> 0 and ≥ repaid), pocket, due date (or none) | loan + its money + its repayments and their money |
| 3 | a repayment line in যা হয়েছে | — | repayment + its money; the loan's বাকি goes back up |
| 4 | an entry (টাকা ঢুকেছে / বের হয়েছে) in রিপোর্ট | amount, pocket, ফোন or ওষুধ (name, qty) / মোবাইল (model), checked as BR-13 | entry; its তথ্য record shows বাতিল |
| 5 | a তথ্য record | নাম (1–80), ঠিকানা (≤ 200), মন্তব্য (≤ 300); the phone is fixed (photos belong to it) | follows its entry |
| 6 | শুরুর হিসাব (সেটিংস, owner) | each pocket's amount (≥ 0) | — (the existing 10-second undo stays) |

রিপোর্ট lines of type LEND, BORROW and REPAY show `খাতা থেকে বদলান` instead of buttons: loans are changed in খাতা only.

### Detailed rules

- **Entry edit** (single-leg CASH_IN / CASH_OUT / FLEXI only; anything else `not_editable`): set amount, phone, party; move its one leg to the new pocket with ±amount. A তথ্য record keeps its own phone. I8 applies.
- **Entry বাতিল:** status `void`, `void_reason = 'মালিক বাতিল করেছেন'`. I8 applies (bাতিল of a টাকা ঢুকেছে lowers the total).
- **Loan edit:** principal ≥ active repaid (`below_repaid`), > 0. Updates the loan, its `open` event and its money entry (amount and leg: pocket and signed amount); recomputes status (I4). I8 applies (a bigger lend or a smaller borrow lowers the total).
- **Loan বাতিল:** the loan, its money entry, every repayment and their money entries. I8 on the combined change.
- **Repayment বাতিল:** the repayment and its money entry; loan status recomputed. I8 applies (removing a REPAY_IN lowers the total).
- **Person edit:** name and phone; rewrites `party` on the money entries of their loans and repayments (I12).
- **Person delete:** as loan বাতিল for every active loan, then `deleted_at`. I8 on the combined change. The confirmation names how many loans and repayments go with them.
- **Unlinked legacy loans** (no money entry found by the backfill): an amount/pocket edit or a বাতিল is refused as `unlinked` rather than changing only half the records.
- **Opening edit:** updates the active OPENING transaction's legs (adds a leg for a pocket that had none) and its amount = sum. I8 applies.
- **Already বাতিল / deleted:** every route answers `already_void` (409); nothing changes.

## Sync (all clients; additive)

- New clients send `loan_id` on a loan's LEND/BORROW transaction and `loan_event_id` on a repayment's REPAY transaction. For older clients (HISAB360 build 1, an old web tab) the server finds the same link inside the batch by the exact match above.
- `applySync` processes **bundles**: people first; then transactions in payload order, where a linked transaction brings its loan (with `open` event and legs) or its repayment (with legs):
  - loan bundle: person missing → all `missing_person`; person deleted → all stored বাতিল, accepted (I11); LEND over the shop total → all `over_balance`; else all inserted.
  - repayment bundle: loan বাতিল → stored বাতিল, accepted (I11); amount > remaining → all `bad_repayment` (KI-02 fixed); else inserted.
  - plain transactions as today.
- Rows that arrive alone (an older batch) keep today's handling.
- `party` of linked money entries is set from the person's current name (I12).

## Reads (additive)

- `GET /api/reports/days?voided=1` also returns বাতিল lines with `status: 'void'`; every line gets `status` and `edited`. Without the parameter, nothing changes for older clients. New clients pass it, grey বাতিল lines with a `বাতিল` badge, and leave them out of every total.
- `GET /api/people`, `/api/loans`, `/api/balances`, today, staff stats and তথ্য read only active rows (deleted people and বাতিল loans disappear from খাতা on every client, including older builds).
- `GET /api/edits?entity=&id=` (owner): the change history shown in a detail view: what changed, by whom, when.

## Write routes (owner; additive)

`POST /api/transactions/{id}/edit`, `POST /api/transactions/{id}/void` (exists; now audited and I8-checked, except an OPENING undo, which keeps today's behaviour), `POST /api/loans/{id}/edit`, `POST /api/loans/{id}/void`, `POST /api/loan-events/{id}/void`, `POST /api/people/{id}/edit`, `POST /api/people/{id}/delete`, `POST /api/info/{txn_id}/edit`, `POST /api/opening/edit`. Errors: `forbidden` 403, `bad_*` 400, `already_void` / `over_balance` / `below_repaid` / `unlinked` / `not_editable` 409.

## Copy (Bangla, both clients)

- Buttons `এডিট`, `মুছুন`; sheets `হিসাব এডিট`, `ধার এডিট`, `মানুষ এডিট`, `তথ্য এডিট`, `শুরুর হিসাব এডিট`; save `সেভ করুন`; done `বদলানো হয়েছে` / `বাতিল হয়েছে`.
- Confirms: `এই হিসাব বাতিল করবেন?` / `টাকা পকেটে ফিরে যাবে। রিপোর্টে বাতিল লেখা থাকবে।`; `এই ধার বাতিল করবেন?` / `এর {n}টি ফেরতও বাতিল হবে। টাকা পকেটে ফিরে যাবে।`; `এই ফেরত বাতিল করবেন?` / `বাকি আবার বাড়বে।`; `{name} কে মুছবেন?` / `{n}টি ধার আর {m}টি ফেরত বাতিল হবে। টাকা পকেটে ফিরে যাবে।`; actions `থাক` / `মুছুন`.
- Errors: `বদলাতে ইন্টারনেট লাগবে`; `আগে এই ফোনের হিসাব পাঠানো হোক, তারপর আবার চেষ্টা করুন`; `মোট ব্যালেন্স শূন্যের নিচে যাবে`; `ফেরত হয়েছে {taka}, এর কম করা যাবে না`; `এই ধারের টাকার হিসাব মেলেনি, বদলানো যাবে না`; `আগেই বাতিল হয়েছে`; `বদলানো যায়নি`.
- Marks: `বাতিল`, `এডিট হয়েছে`.

## Sequences (each is a test against a real database; invariants I1–I8 checked after every step)

1. Entry ৳500 টাকা ঢুকেছে বিকাশ → edit to ৳700 নগদ: বিকাশ −500, নগদ +700, report line ৳700 নগদ `edited`, today sale +200 net.
2. Edit a টাকা বের হয়েছে up so the shop total would go below 0 → `over_balance`, nothing changed.
3. Entry বাতিল → pockets back; line hidden by default, `status: void` with `voided=1`; today excludes it; staff totals exclude it; its তথ্য record shows বাতিল.
4. বাতিল twice → second `already_void`. Edit a বাতিল entry → `already_void`.
5. বাতিল a টাকা ঢুকেছে whose money was already spent (total would go < 0) → `over_balance`.
6. Staff tries every route → 403, nothing changed.
7. Loan lend ৳5,000 → edit to ৳6,000 বিকাশ→নগদ: pocket moves, today lend updated, lend_open +1,000, report LEND line ৳6,000.
8. Loan with ৳2,000 repaid → edit to ৳1,500 → `below_repaid`; edit to ৳2,000 → closed, remaining 0, lend_open drops; edit back to ৳3,000 → partial, closed_at cleared.
9. Loan with two repayments → বাতিল: loan gone from খাতা and lend_open; LEND and both REPAY lines বাতিল; pockets = before the loan.
10. Repayment বাতিল on a closed loan → partial/open again, remaining up, pocket back.
11. Borrow ৳3,000 then বাতিল when the money was spent → `over_balance`.
12. Person with 2 loans (one closed) and 3 repayments → delete: all বাতিল, person gone, I5, pockets = before them.
13. Rename a person → their LEND/REPAY report lines show the new name; a staff loan synced later for them also gets the new name.
14. Staff offline adds a loan for a person; owner deletes the person; staff syncs → loan, open event, LEND and leg stored বাতিল, **accepted**, phone outbox empty, no pocket change.
15. Owner device B offline records a repayment; on device A the owner makes that loan বাতিল; B syncs → repayment and REPAY stored বাতিল, accepted.
16. A repayment larger than the remaining amount arrives by sync → event and REPAY both `bad_repayment`, no pocket change (KI-02).
17. A LEND over the shop total arrives by sync with `loan_id` → loan, event, LEND all `over_balance`; a second, smaller loan in the same batch is still accepted.
18. The same batch from an **old client** without `loan_id` / `loan_event_id` → same results by the exact match.
19. Re-sending an accepted batch (and an accepted-as-বাতিল batch) → no duplicates, all accepted.
20. Owner device with pending rows tries to edit → refused before any request; after sync it works.
21. তথ্য edit → list and phone lookup show the new name/address; editing the record of a বাতিল entry → `already_void`.
22. Opening edit raises বিকাশ and lowers নগদ → pockets follow; lowering below what the total allows → `over_balance`; adding a pocket that had no leg works.
23. Edit an entry whose pocket changes from বিকাশ (phone) to ফার্মেসি (item × qty): phone cleared, party set; validation errors as BR-13.
24. Concurrent: two owner tabs edit the same entry → both apply in order, both audited, final state = last write; balances consistent.
25. Legacy unlinked loan → amount edit and বাতিল refused `unlinked`; due date edit works.

## Residual cases (documented, not prevented)

- Owner device B, offline, records a repayment; meanwhile on A the owner **lowers** that loan below the new total repaid. B's repayment is refused `bad_repayment` and stays on B (KI-01), with nothing wrong on the server. Rare (two owner devices, one offline, same loan); fixing KI-01's review screen is a separate item.
- A staff CASH_OUT that becomes over the total because the owner made a টাকা ঢুকেছে বাতিল is refused `over_balance` (BR-35, KI-01), as today.

## Release order

Server and web first (deploy), then HISAB360 build 2. Older builds keep working: they don't send links (the server matches them), they never see বাতিল lines (opt-in), and খাতা/balances come from the server.

## Left to the builder

Exact layouts, follow the existing sheets (EditStaffSheet, SendCard, HxGroup) and web modals (`.wizard`). Parts ship in this order, each with its own tests, docs and ADR: (A) foundations + sync bundles + entries in রিপোর্ট, (B) খাতা, (C) তথ্য and শুরুর হিসাব.
