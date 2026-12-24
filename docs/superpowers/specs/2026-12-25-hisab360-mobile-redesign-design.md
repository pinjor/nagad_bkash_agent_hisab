# HISAB360 mobile redesign — design

- **Date:** 2026-12-25 · **Approved by:** the owner ("go with the confirm sheet, go ahead")
- **Supersedes:** the visual part of the Plan 3 design (§7.4 "follow the web screenshots") and checklist row MAN-03. Behaviour, business rules, permissions, sync and the Bangla wording still follow the web (ADR-0007). Recorded as ADR-0012.

## Why
The owner presents HISAB360 to the team soon and found the web-copy look wrong for a phone. The agent at the counter must record an entry in seconds; the owner must read the day at a glance.

## Goals
- A mobile-native look and flow on every screen, built on one small design system.
- Every feature, rule, permission, validation message, API call and the offline sync unchanged.
- All behaviour tests stay green; only tests that assert the old look are rewritten.

## Non-goals / anti-goals
- No new business features, no backend change, no wording changes.
- No new dependencies. No decoration for its own sake: no gradients, no card-in-card, no rainbow colours.

## Approaches considered
- **Re-skin only** (colours and fonts): cheap, but keeps the web's flows (5-step entry, hidden pockets, 13-row report). Rejected.
- **Full redesign on the existing logic** (chosen): new shell, screens and components over the same controllers, stores and API.
- **Rewrite with new state management**: risky, slow, no user value. Rejected.

## Decisions
- **Confirm step (owner's choice B):** saving an entry, loan or repayment opens a confirm sheet over the form (summary + সেভ করুন). After saving, a short toast replaces the "ঠিক আছে" popup. Entries still cannot be edited (KI-11), so the check stays.
- **Navigation:** bottom bar with হোম, খাতা, [+ নতুন হিসাব], রিপোর্ট, সেটিংস; the middle item is a raised green action. A slim top bar: title (or back + detail title), a sync chip (green "সব সেভ" / amber "অফলাইন" / "ফোনে ১", tap = sync now), and the avatar menu (name, লগ আউট).
- **হোম (owner):** one balance card (total, tap to show/hide; pockets hide with it; the choice lasts the session); all 7 pockets as a list (logo, name, amount → focused report); ধার দিয়েছি / নিয়েছি side by side; আজকের in one group (4 numbers, ধার cells open the report); the start-of-shop card only while the shop is not set up; a pending note only while entries are waiting. **Staff:** a short welcome with a large নতুন হিসাব button.
- **নতুন হিসাব:** kind switch on top, a large amount field, pockets as a 4-column grid of logo tiles, the phone / medicine fields, and a sticky পরবর্তী bar that rides above the keyboard. পরবর্তী → confirm sheet.
- **খাতা:** the people list opens first (search, filter chips); the loan form opens from a "নতুন ধার" button in its own view with the same confirm sheet; person page keeps loans and repay.
- **রিপোর্ট:** range chips + filter/search; an "এই সময়ে" summary that shows only non-zero numbers; one row per day (date, count) that opens the day detail. Focused pocket/kind views keep their entry list.
- **সেটিংস:** a grouped list (profile, phone, PIN, shop name, digits, staff, log out). **কর্মচারী:** rows with inline stats; detail page restyled.
- **Design system (`lib/core/ui/`):** tokens for colour (brand green `#005638`, ink, muted, hairline, canvas `#F4F6F5`; money semantics: in green, out red, lent amber, borrowed blue — the same everywhere), type scale (34/22/18/16/14/12), spacing (4-pt), radii (10/16/pill); components: top bar, sync chip, section, grouped list + row, segmented control, pocket avatar, confirm sheet, toast, empty state.

## Left to the builder
Exact pixel values, animation timings, how each screen file is split, and test rewrites for look-only assertions.
