# ADR-0019: The owner edits তথ্য records and শুরুর হিসাব

- **Status:** Accepted · **Date:** 2026-12-27 · **Decided by:** the owner
- **Design:** [owner edit and বাতিল](../superpowers/specs/2026-12-27-owner-edit-and-void-design.md) · builds on [ADR-0017](0017-owner-edit-and-void-entries.md) and [ADR-0018](0018-owner-edit-and-void-khata.md)

**Context.** The last two of the six places the owner approved: a তথ্য record (BR-36), whose name or address may be mistyped, and শুরুর হিসাব, which could only be undone within 10 seconds of saving (FR-OPEN-03, KI-11).

**Decision** (owner, 2026-12-27: "yes, use বাতিল, allow deleting people, all six, go ahead"). The ADR-0017 rules apply: owner only, online only, after this device has synced, edits in place, each audited in `ledger_edits`, under the shop lock, and the shop total never pushed below zero.
- **তথ্য এডিট**, from the record's detail: নাম (1–80), ঠিকানা (≤ 200), মন্তব্য (≤ 300). The phone can't change, because the photos belong to it. A record whose entry is বাতিল is not editable (`already_void`); a record still waiting to sync shows no এডিট. A তথ্য record has no মুছুন of its own: it follows its entry (ADR-0017).
- **শুরুর হিসাব এডিট**, from সেটিংস → দোকান: each pocket's opening amount (≥ 0), prefilled from the server. Only changed pockets are sent. A pocket that had no opening leg gets one; the OPENING entry's amount stays equal to the sum of its legs. A change that would take the total below zero (because the money was already spent) is refused (`over_balance`). With no active opening it says `শুরুর হিসাব এখনো দেওয়া হয়নি`. The 10-second `ফিরিয়ে নিন` stays as it is.

**Consequences.**
- API (additive): `POST /api/info/{txn_id}/edit`, `GET /api/opening`, `POST /api/opening/edit`. The spec named only the two edits; `GET /api/opening` was added so a form can show today's amounts (no client kept the opening's legs).
- No schema change: `txn_info.edited_at`/`edited_by`, `transactions.edited_at`/`edited_by` and `ledger_edits` came with ADR-0017.
- The phone lookup (`GET /api/customers/{phone}`) returns the newest record's name and address, so an edit shows there at once.
- KI-11 is fixed.
