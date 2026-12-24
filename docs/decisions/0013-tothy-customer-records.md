# ADR-0013: তথ্য customer records ride on the entry

- **Status:** Accepted · **Date:** 2026-12-25 · **Decided by:** the owner

**Context.** The Bangladesh government asks agent shops to keep a record of the people they transact with, so the shop can hand it over on request. The shop wants name, phone, address, remarks, the amount, in or out, the pocket, and ID photos (NID, photo, birth certificate). Design: [2026-12-25-tothy-customer-records-design.md](../superpowers/specs/2026-12-25-tothy-customer-records-design.md).

**Decision.**
- **The record is the entry** (owner, 2026-12-25). A তথ্য record is an optional section of নতুন হিসাব. It is saved in the same local transaction as the entry and synced with it as a new `txn_info` outbox row (BR-36, sync-protocol §5). The shop types once, and only the entry moves money.
- Photos belong to the customer's **phone** in the shop, not to one entry, so a repeat customer's NID is taken once. They go through their own outbox and `PUT /api/photos/{id}` (they are binary), and are stored in Postgres `bytea` so the existing daily `pg_dump` backs them up.
- Owner and staff add records and photos. Only the owner sees and deletes photos. Records are never edited or deleted; a voided entry's record shows বাতিল.
- The web gets a desktop sidebar item **তথ্য +** after নতুন হিসাব; both clients list records under রিপোর্ট → তথ্য.

**Consequences.**
- Additive only: older clients send no `txn_info`; existing entries, loans, reports and sync are unchanged. New parity fixture cases cover the review rule.
- The database grows with photos (estimated ~1.8 GB a year at 10 new customers a day). Moving them to files later is possible.
- **Security:** customer ID photos raise the cost of SR-01 (plain-text PINs) and SR-02 (no login rate limit): one guessed PIN would show every customer's NID. Fixing both before real NIDs are collected is strongly recommended; it stays the owner's decision (ADR-0008).
- The privacy policy and the Play Data safety form must declare the customer details and photos.
- Release order: server and web first, then the HISAB360 build that sends `txn_info`.
