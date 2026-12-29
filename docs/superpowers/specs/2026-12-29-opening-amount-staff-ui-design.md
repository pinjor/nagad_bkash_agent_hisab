# HISAB360: শুরুর হিসাব, the amount box, and the কর্মচারী list

**Date:** 2026-12-29 · **Asked by:** the owner, with screenshots from the Pixel · **Approved:** "go ahead with your recomandation"

## Why
The owner tried build 5 and wants three screens to feel lighter:
- The শুরুর হিসাব sheet doesn't fit on the phone. It scrolls, its title goes off screen, and you can't see which pocket you're typing into.
- The amount box in নতুন হিসাব is taller than it needs to be.
- The কর্মচারী list spends a 2×2 box grid on each person's all-time numbers (mostly ০ for new staff). The count takes its own line, and the নতুন কর্মচারী button covers the last card.

## Goals and non-goals
- HISAB360 only; the web keeps its layout (ADR-0012: the app has its own design system).
- No change to what is saved, sent, or counted. Copy comes from `src/i18n/messages.json`; any new text gets English.
- Bangla and English both fit at 320 dp wide.

## Approaches (শুরুর হিসাব)
- **A. One pocket at a time (chosen).** The chosen pocket is shown big at the top. All seven pockets sit in a compact grid with their amounts, then মোট, one row of quick amounts, the keypad, and **পরবর্তী পকেট** next to **সেভ করুন**. It fits on one screen and walks through the pockets in order.
- B. Keep the list, tighter: smaller rows and amounts lined up on the right. A smaller change, but it may still scroll on small phones.

## Design
- **শুরুর হিসাব** (`features/home/opening_wizard.dart`):
  - The top panel shows the chosen pocket's mark and name, then its amount big, with ৳ and the number drawn as separate texts.
  - A 4-column grid of pocket chips (`opening-<ID>` keys), each with its mark, name and `৳ amount`. The chosen chip is outlined in the brand colour.
  - Then মোট, one row of three quick amounts (+৫০০, +১,০০০, +৫,০০০), and a slightly shorter keypad.
  - **পরবর্তী পকেট** (new text; English "Next pocket") moves to the next pocket. It is hidden on the last one.
  - The PIN step is unchanged.
- **Amount box** (`core/widgets/taka_field.dart`): the figure goes from 56 to 44, and the box's minimum height from 96 to 72. The empty `0` stays an English digit, because the phone keyboard types English digits.
- **কর্মচারী list** (`features/employees/employees_screen.dart`, `staff_parts.dart`):
  - "সবাই" and its count share one line; so do "বন্ধ আছে" and its line.
  - Each card has the name with the অ্যাডমিন tag, `phone · যোগ date`, and one compact block of the four numbers, each written value first (`১২টি হিসাব`, `৳ ২,৫০০ ঢুকিয়েছে`, `৳ ৭০০ বের করেছে`, `৩টি ধার`).
  - A person with no work shows `এখনো কোনো কাজ নেই` (existing text) instead of zeros.
  - বন্ধ আছে is folded until tapped.
  - The list ends with room above the নতুন কর্মচারী button, so it never covers a card.
  - The staff member's own page is unchanged.

## Left to the builder
Exact spacing and sizes, within the app's tokens (`core/ui/tokens.dart`), checked at 320 dp and in dark mode.
