# ADR-0022: The owner makes staff admins; only the owner manages admins

- **Status:** Accepted · **Date:** 2026-12-28 · **Decided by:** the owner (asked by the CEO)
- **Design:** [team round 2](../superpowers/specs/2026-12-28-team-round-2-design.md)

**Context.** The CEO asked that the owner can make a staff member, for example Rahim, an admin, both when adding them and later. Until now a shop had exactly one admin, the owner, and the server assumed so in many places. Some examples: only `employee` rows could be edited, the staff list showed employees only, and the backup file called every admin "মালিক". An extra admin who could do everything could also switch the owner off or change the owner's role.

**Decision** (owner, 2026-12-28: "go ahead", accepting these rules).
- **The owner is marked** with `shops.owner_id`. It is backfilled once with each shop's earliest admin, and set by `/api/register` and the opening owner. `users.role` keeps its two values, so the deployed web and build 1/2 phones, which check `role === 'admin'`, keep working.
- **Admins can do everything the owner does**, except three things:
  - making or removing admins
  - editing or switching off another admin
  - resetting data (ADR-0024)
- **Nobody changes the owner's row** through the staff routes. The owner isn't listed.
- **Adding and changing the role:** `POST /api/employees` takes an optional `role`, and `POST /api/employees/{id}/role` changes it. Both are owner only.
  - The change takes effect at once on the server, which reads the role on every request. Sessions are kept.
  - The clients read `/api/me` at each refresh and update their saved role, so menus follow without logging out.
  - A demoted admin's owner-only rows still on their phone are refused `admin_only` and dropped, as before.
- **`GET /api/employees`** returns every user but the owner, with `role`, `can_manage` and `can_set_role`. The clients:
  - show an অ্যাডমিন tag
  - show the ভূমিকা choice (কর্মচারী / অ্যাডমিন) to the owner only
  - hide এডিট and বন্ধ করুন where `can_manage` is false
- **The backup file's** কর্মচারী sheet says মালিক, অ্যাডমিন or কর্মচারী.

**Consequences.**
- Additive API: `owner` on `/api/me`, `role` on add, a new role route, and three new fields on staff rows. Schema (idempotent): `shops.owner_id` plus a backfill.
- Old builds ignore the new fields. On a build 1/2 phone, an admin's staff screen still shows এডিট for another admin, and the server refuses it with `forbidden`.
- Business rules BR-26 and BR-37 record this.
