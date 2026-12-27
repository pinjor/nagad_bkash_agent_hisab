# ADR-0015: রিপোর্ট opens on আজ

- **Status:** Accepted · **Date:** 2026-12-27 · **Decided by:** the owner

**Context.** রিপোর্ট → হিসাব opened on the last 7 days (৭ দিন), on the web and in HISAB360. The team checks the day's figures far more often than the week's, so they had to tap আজ every time.

**Decision** (owner, 2026-12-27: "by default showing seven days data. it will be today"). রিপোর্ট → হিসাব opens on **আজ**, on the web and in HISAB360. In the filter, **সব মুছুন** goes back to আজ, and আজ no longer counts as a filter being on. A link that names a range (for example a home pocket circle with `range=all`) still opens on that range. The ranges themselves (BR-28) and the তথ্য tab (30 days) are unchanged.

**Consequences.**
- Client-only change: the API is unchanged; both clients already send the range on every request.
- Older HISAB360 builds keep opening on ৭ দিন until they update.
