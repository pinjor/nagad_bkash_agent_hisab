# শুরুর হিসাব, amount box and কর্মচারী list Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:executing-plans to implement this plan task-by-task.

**Goal:** Three lighter HISAB360 screens, as in the design: a one-screen শুরুর হিসাব, a shorter amount box, a compact কর্মচারী list.

**Architecture:** Layout-only changes in the Flutter app; state, saving and copy keys stay. One new message key.

**Tech Stack:** Flutter + Riverpod; `src/i18n/messages.json` + `npm run messages`.

**Spec:** [docs/superpowers/specs/2026-12-29-opening-amount-staff-ui-design.md](../specs/2026-12-29-opening-amount-staff-ui-design.md)

## Global Constraints
- HISAB360 only; no web change, no API or schema change.
- Every text comes from `messages.json`; a new key has `bn` and `en`. `npm run docs:check` passes.
- No overflow at 320 dp, in light and dark.
- Existing tests keep passing. The one exception is the switched-off staff test, which must open the fold first (the design folds বন্ধ আছে).
- Commit on `hisab360`; never push without the owner's OK.

## Review Focus
1. A pocket's amount typed, then পরবর্তী পকেট, then back to it: the draft comes back (the existing "restores its draft" test).
2. English pocket names are longer ("Flexiload", "Pharmacy") and must fit the chip at 320 dp.
3. A switched-off member can still be opened and switched back on, through the fold.

---

### Task 1: শুরুর হিসাব on one screen
**Files:** `mobile/lib/features/home/opening_wizard.dart`, `mobile/lib/core/widgets/keypad.dart` (`quickPerRow`, `keyHeight`), `src/i18n/messages.json` (`opening.nextPocket`). Test: `mobile/test/widgets/opening_layout_test.dart`.
- [ ] Failing tests:
  - the chosen pocket is shown big (`opening-figure`) and every chip shows its amount;
  - পরবর্তী পকেট moves to বিকাশ and is gone on মোবাইল;
  - the three quick amounts share one row;
  - at 393×851 the সেভ করুন button is on screen without scrolling;
  - no overflow at 320 in English.
- [ ] Run: `flutter test test/widgets/opening_layout_test.dart`. Expected: FAIL.
- [ ] Implement; `npm run messages`.
- [ ] Run: the new file and `opening_wizard_test.dart`. Expected: PASS.

### Task 2: A shorter amount box
**Files:** `mobile/lib/core/widgets/taka_field.dart`. Test: a new group in `mobile/test/widgets/taka_field_test.dart`.
- [ ] Failing test: the figure block is under 80 dp tall (it is 96 today).
- [ ] Implement: font 44, minimum height 72. Run `taka_field_test.dart`. Expected: PASS.

### Task 3: A compact কর্মচারী list
**Files:** `mobile/lib/features/employees/employees_screen.dart`, `staff_parts.dart`. Test: `mobile/test/widgets/staff_list_layout_test.dart`; one line in `employees_screen_test.dart` (open the fold).
- [ ] Failing tests:
  - "সবাই" and "২ জন" on one line;
  - each value sits before its label on the same line;
  - a member with no work shows "এখনো কোনো কাজ নেই";
  - বন্ধ আছে is folded until tapped;
  - the last card ends above the নতুন কর্মচারী button.
- [ ] Implement. Run both staff test files. Expected: PASS.

### Task 4: Close-out and team build 6
- [ ] `npm run docs:check`, `flutter analyze`, full `flutter test`: green.
- [ ] CHANGELOG `[Unreleased]`, parity checklist rows (OPEN, STAFF), `mobile/pubspec.yaml` → `0.1.5+6`.
- [ ] Commit, build `hisab360-0.1.5-build6.apk`, and report. Merging needs the owner's OK.
