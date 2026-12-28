# ADR-0024: A testing-only reset erases a shop's data, behind a server switch

- **Status:** Accepted · **Date:** 2026-12-28 · **Decided by:** the owner (asked by the CEO)
- **Design:** [team round 2](../superpowers/specs/2026-12-28-team-round-2-design.md) · rule [BR-42](../product/business-rules.md)

**Context.** The team is still testing the platform heavily on the live shop. They want to start again from an empty ledger without new accounts or a database restore. The CEO asked for "reset all data" in সেটিংস for now, to be removed before the Play Store release because it is sensitive.

**Decision** (owner, 2026-12-28: "go ahead", and on what stays: "keep staff accounts and the shop name … and yes keep this").
- **Who and when:** the owner only, online only, and only while the server env `HISAB_ALLOW_RESET=1`. Otherwise `POST /api/reset` answers `reset_off` (403). `GET /api/me` says `reset_allowed`, so the clients show the row only then.
- **Confirmation:** the owner types `রিসেট` and their PIN (`bad_confirm`, `bad_pin`). The sheet suggests taking a backup first.
- **Erased** for this shop, in one transaction under the shop lock: entries (the শুরুর হিসাব too), people, loans, repayments, তথ্য, customer photos and the change history. `last_export_at` is cleared.
- **Kept:** the shop and its name, the pockets, every user (PIN, phone, role, on/off) and every session. Nobody is logged out.
- **Phones holding old rows.** Each reset adds one to `shops.data_epoch` and sets `data_reset_at`.
  - New clients send `data_epoch` with `/api/sync`. An older one refuses the whole sync with `data_reset` (409), and the client wipes its outbox and cache.
  - On refresh, a client whose cached epoch is lower than the server's wipes too. A phone that was offline during the reset therefore cannot bring the old data back.
  - Builds that send no epoch lose only the rows written before `data_reset_at`, by the phone's clock (reason `data_reset`).
- One log line per reset (shop id, user id). Nothing else records it, since the change history is erased too.

**Consequences.**
- Additive API: a new route and optional fields. Schema: two new `shops` columns with defaults.
- It cannot be undone; the platform backup (ADR-0021), if set up, is the only way back.
- Old builds (0.1.1+2 and before) can still upload photos queued before the reset, and a clock running behind can drop a new row from them. Setting `ANDROID_MIN_BUILD=3` before the first reset avoids both.
- **Before the Play Store release:** unset `HISAB_ALLOW_RESET`, then remove the route, the rows and this ADR's code (the `hisab-release-android` skill says so). The `data_epoch` columns can stay; they do nothing without resets.
