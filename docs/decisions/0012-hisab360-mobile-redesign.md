# ADR-0012: HISAB360 gets its own mobile-first look

- **Status:** Accepted · **Date:** 2026-12-25 · **Decided by:** the owner

**Context.** HISAB360 first copied the web's mobile layout screen by screen (ADR-0007). On a phone that layout had problems: bordered cards nested in cards, too many colours for money, a separate summary page before every save, and the most used action (নতুন হিসাব) sitting among the other tabs. Design: [2026-12-25-hisab360-mobile-redesign-design.md](../superpowers/specs/2026-12-25-hisab360-mobile-redesign-design.md).

**Decision.** HISAB360 keeps the web's behaviour, rules, Bangla copy and API, but has its own look:
- One design system in `mobile/lib/core/ui/` (`tokens.dart`, `components.dart`, `pocket_picker.dart`): a light canvas, white surfaces with no borders, one brand green, fixed money colours (in green, out red, lent amber, borrowed blue), a 4-pt spacing scale, radii 10/16, and no gradients.
- **Confirm sheet** (owner's choice B): পরবর্তী on নতুন হিসাব and on a new loan opens a bottom sheet with the amount and the lines; সেভ করুন saves, পেছনে goes back to the form. The separate summary page is gone.
- The "saved" popup with ঠিক আছে becomes a toast that closes by itself.
- Bottom bar: হোম, খাতা, a raised centre নতুন হিসাব, রিপোর্ট, সেটিংস. The top bar shows the title, the page note, a sync chip (tap = sync now) and a notification bell. The bell has a red dot while entries wait on the phone, while offline, or while the server is slow; a tap opens a sheet that says which, with এখনই পাঠান when online. There are no push messages yet.
- হোম: money is hidden until the balance card is tapped (the choice lasts until the app closes); all seven pockets are listed rows; ধার দিয়েছি/নিয়েছি side by side; আজকের in one surface; the start card shows only for a shop not set up, the pending note only while entries wait. Staff get one clear নতুন হিসাব panel.
- খাতা opens on খাতা দেখি (the list).
- সেটিংস is one grouped list in the usual phone style: a profile header (initial, name, phone, role), then ব্যক্তিগত (প্রোফাইল সেটিংস opens the old profile card; নোটিফিকেশন is marked শীঘ্রই আসছে; সংখ্যা), দোকান (shop name; সব কর্মচারী for the owner), সহায়তা (সাহায্য কেন্দ্র, আইন ও গোপনীয়তা, অ্যাপ সংস্করণ) and লগ আউট. লগ আউট asks first, because it moved out of the top bar and sits at the bottom of a list. The help and privacy pages are new Bangla copy written for the app (the web has no such pages); the privacy points follow `public/privacy.html`.
- রিপোর্ট: range chips; এই সময়ে lists only the totals that are not zero; one row per day; a day's totals are chips inside the day view, and a tap narrows the list.

**Consequences.**
- No business rule, sync, merge, money or permission behaviour changed; the parity fixtures are untouched.
- The phone app no longer looks like the web. The screenshots in `docs/` that show the old phone look are history.
- Widget tests assert the new structure; behaviour tests are unchanged.
