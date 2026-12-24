# ADR-0005: One shop, seeded from OPENING_* env

- **Status:** Accepted; confirmed by the owner on 2026-12-24 · **Date:** 2026-11-19

**Context.** The product serves the owner's own shop. The schema carries `shop_id` everywhere, but there is no sign-up UI.

**Decision.** On first start with no admin, `seedOpeningOwner` creates the shop, the admin and the pockets from `OPENING_PHONE`, `OPENING_PIN`, `OPENING_NAME` and `OPENING_SHOP_NAME`. The system stays single-shop until after the Android app is approved.

**Consequences.**
- Simple setup.
- `/api/register` and `/api/setup` are leftovers (SR-04, SR-05).
- Phone uniqueness is per shop, but login searches globally (SR-07). This must be resolved in the multi-shop design.
