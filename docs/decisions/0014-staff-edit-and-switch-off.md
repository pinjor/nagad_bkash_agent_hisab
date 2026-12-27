# ADR-0014: The owner edits and switches off staff; nothing is deleted

- **Status:** Accepted · **Date:** 2026-12-27 · **Decided by:** the owner

**Context.** After the team tried the HISAB360 APK, the owner asked for three things on the কর্মচারী screen. The owner wants to **edit** a staff member and to **switch them off** (disable). Staff must never be able to do either. And the নতুন কর্মচারী button should float at the bottom right instead of sitting at the top right. Before this change the owner could only change a staff member's phone or PIN, through two inline rows. There was no way to stop someone who had left the shop from logging in.

**Decision** (owner, 2026-12-27: "yes, it means edit and disable, go ahead"). The web and HISAB360 behave the same.
- **এডিট** opens one form with নাম, ফোন and নতুন পিন. The PIN is optional: left empty, the old one stays. Only changed fields are sent, in the order name, phone, PIN, through the existing `…/phone` and `…/pin` routes and the new `POST /api/employees/{id}/name`. The two inline change rows are removed.
- **বন্ধ করুন** asks first (`<name> কে বন্ধ করবেন?`). Then `POST /api/employees/{id}/active {active:false}` sets `users.active = false` and deletes the member's sessions, so every device is logged out at once. Login already refuses inactive users (`bad_login`).
- **Nothing is deleted.** The member's past entries, people and loans stay, with their name. A switched-off member is listed under **বন্ধ আছে** (`GET /api/employees?all=1`) and can be switched back on with **আবার চালু করুন**. While off, they can't be edited.
- **Names and phones stay reserved** while a member is off: both are unique for every user in the shop, active or not (the schema's `unique (shop_id, name)` and `users_shop_phone`). So switching someone back on can never clash, and a new member can't take a switched-off member's name or phone. The add check now reports `phone_taken` for an off member's phone instead of failing with a server error.
- **Owner only**, enforced twice: the screen is owner-only, and the server answers `forbidden` (403) to staff. Only `employee` rows of the owner's own shop can be changed; the owner's own account cannot be switched off.
- **নতুন কর্মচারী** becomes a floating button at the bottom right of the list (like তথ্য +). It is hidden on a staff member's page.

**Consequences.**
- Additive API: one optional query parameter (`all=1`), two new routes and a new `active` field on each staff row. The deployed web and older HISAB360 builds keep working; older builds simply don't show switched-off staff.
- A switched-off member's unsynced entries on their phone are refused at the next sync (their session is gone), as for any logout. The owner should switch someone off after their phone has synced.
- Business rule BR-37 records this; SRS FR-STAFF-04/05.
