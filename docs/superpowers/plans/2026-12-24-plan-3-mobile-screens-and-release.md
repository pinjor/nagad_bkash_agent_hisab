# Plan 3 — HISAB360 Screens, Parity and Internal Release — Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Every web screen works in HISAB360 for both roles, with the web's rules and Bangla copy. A parity checklist proves it, a test against the local Docker backend proves the whole loop, and a signed release build is ready for Google Play internal testing.

**Architecture:** Plan 2 built the parts below the screens:
- `lib/core`: money, drift `LocalStore`, `HisabApi`, `SyncEngine`, the ledger merge
- `HisabController`
- the shell, login and the update gate

Each screen is a port of one web file:
- `src/features/home/Home.tsx` + `foundations/OpeningWizard.tsx`
- `src/features/entry/Entry.tsx`
- `src/features/people/People.tsx`
- `src/features/reports/Reports.tsx`
- `src/features/settings/Settings.tsx`
- `src/features/employees/Employees.tsx`

Pure rules (validation, grouping, filters, report sums) go in a `*_logic.dart` file per feature, with unit tests. Widgets go in small files under `lib/features/<feature>/`. Screens read balances only from `HisabController` state (server copy + pending). They write only through `LocalStore`, then call `syncNow()`.

**Tech Stack:**
- Plan 2's stack: Flutter 3.47.9 / Dart 3.13, riverpod 3, go_router, dio, drift
- added here: `flutter_launcher_icons` (dev, Task 12)

**Spec:** `docs/superpowers/specs/2026-12-24-hisab360-design.md` §7.1, §7.4, §7.5, §8. The requirement IDs are in `docs/product/SRS.md` §1 (FR-HOME… FR-STAFF). The rules are in `docs/product/business-rules.md`, and the kept bugs in `docs/quality/known-issues.md`.

## Global Constraints

- Everything in Plan 2's Global Constraints still holds:
  - package `com.apptriangle.hisab360`, minSdk 24, version `0.1.0+1`
  - `env/dev.json` / `env/prod.json`
  - branch `hisab360`; never push to `main`
  - every task ends with `cd mobile && flutter analyze && flutter test` green
- **Copy:** every Bangla string is quoted from the web file the task names. The strings listed in a task are the ones its tests assert. They are not the whole set.
- **Behaviour mirrors the web**, including the kept known issues: KI-01 refused entries stay, KI-02, KI-03 ফ্লেক্সিলোড ৳ ০, KI-05, KI-07, KI-11 no edit or void.
- **Visual fixes:** only these three are allowed (spec §7.4):
  - KI-10, the khata person subtitle (already done in Plan 2)
  - KI-12, day-card text overlap
  - KI-13, Nagad size (already done)
- **Not ported (dead on the web, KI-14):**
  - Hide-balance: `hidden` is always false, so FR-HOME-06 is N/A.
  - Voice, and PinLock.
  - The local `pin_hash` the web writes after a PIN change. Only PinLock reads it.
- **Dates:**
  - Shown dates and times use the web's `bn-BD` formatting, so they always use Bangla digits whatever the digit setting.
  - Amounts and counts follow the setting (`taka`, `formatNumber`).
  - The reference output is Node 26 / ICU 78. Task 1's test values were produced with it.
- **One allowed safety fix:** every save button ignores taps while its save is running, so a double tap writes one row. The web has no such guard. This changes no business rule, and it serves the anti-goal "never send an entry twice".
- Each new Dart file stays under 250 lines. Split by part (sheet, card, list), not by layer.
- Online-only actions (opening PIN check, profile/shop/PIN edits, staff) show the web's messages when they fail. Nothing is saved locally.

## Review Focus

1. **Double tap on a save button** (entry, loan, person, repayment, opening, staff). Expected: one row, one request. Pinned by `double tap saves once` in Tasks 2, 3, 5, 6, 10.
2. **A 320 dp wide phone with a 10-digit amount** (`৳ ৯৯,৯৯,৯৯,৯৯৯`). Expected: no overflow and no overlapping text (the KI-12 fix). Pinned by `no overflow at 320 wide` in Tasks 2, 3, 8.
3. **An online-only action while offline**: the opening PIN, a profile edit, adding staff. Expected: the web's exact message, nothing saved, and no request where the web sends none. Pinned in Tasks 2, 9, 10.
4. **English digits chosen in সেটিংস.** Expected: every amount and count switches to English digits, and dates stay Bangla. Pinned in Tasks 8 and 9.
5. **Data changing while a screen is open** (a sync finishes, the cache refreshes, another tab saves). Expected: the screen updates without being reopened, as the web's `useLiveQuery` does. Pinned in Tasks 2 and 8.

---

### Task 1: Screen toolkit and the parity checklist

**Files:**
- Create:
  - `mobile/lib/core/dates.dart`
  - `mobile/test/support/screen_harness.dart`
  - `docs/mobile/parity-checklist.md`
- Modify:
  - `mobile/lib/features/shell/page_chrome.dart` (add `PageChrome`)
  - `mobile/test/widgets/login_screen_test.dart` (use the shared `settle`)
- Test:
  - `mobile/test/core/dates_test.dart`
  - `mobile/test/widgets/page_chrome_test.dart`

**Interfaces:**
- Consumes: Plan 2's `Harness`, `FakeHttp`, `HisabApp(router:, gate:)`, `buildRouter(initialLocation:)`, `pageTitleProvider`, `pageBackProvider`, `LedgerCache`, `SessionRow`, `SettingsCompanion`.
- Produces in `dates.dart`:
  - `String bnStamp(String iso)`: day, short month, time (web `stamp` in People.tsx/Employees.tsx)
  - `String bnTime(String iso)`: time only (Reports.tsx `stamp`)
  - `String bnDayTitle(String ymd)`: Reports.tsx `dayTitle`
  - `String nextDhakaDay({DateTime? now})`: People.tsx
  - `String daysBefore(String ymd, int days)`: Reports.tsx `shiftDate`
  - `int dueStamp(String ymd)`: milliseconds of `${ymd}T18:00:00+06:00`
  - All of them are computed in UTC+6.
- Produces in `page_chrome.dart`: `PageChrome({String title = '', VoidCallback? onBack, required Widget child})`. It writes `pageTitleProvider`/`pageBackProvider` after a frame whenever they change, and resets them to `''`/`null` on dispose. It is the Flutter version of `usePageTitle` + `usePageBack`.
- Produces in `screen_harness.dart`:
  - `Future<Harness> pumpApp(WidgetTester t, {String location = '/', String role = 'admin', bool online = true, LedgerCache? cache, bool configured = true, Digits digits = Digits.bn, Size size = const Size(390, 844)})`. It seeds the session (admin name `মালিক`, employee name `রহিম`), the token `tok`, the settings (`cacheJson`, `configured`, `digits`) and the default FakeHttp routes:
    - `POST /api/sync`: accepted nothing
    - `GET /api/balances`, `/api/today`, `/api/people`, `/api/loans`: from `cache`
    - `GET /api/reports/days`: `{days: []}`
    - `GET /api/me`: phone `01711111111`, pin `1234`
    - `GET /api/employees`: `[]`

    It then pumps `HisabApp(router: buildRouter(initialLocation: location), gate: false)` in a `ProviderScope`.
  - `Future<void> settle(WidgetTester t)`, moved from `login_screen_test.dart`.
  - `LedgerCache sampleCache({Map<String,int>? pockets, TodayTotals? today, List<CachedPerson> people = const [], List<CachedLoan> loans = const []})`.
  - `GoRouter routerOf(WidgetTester t)`: lets tests read the current location.

- [ ] **Step 1: Write the failing tests.**
  - `dates_test.dart`. These values are Node ICU 78 output:
    - `bnStamp('2026-12-24T04:30:00.000Z') == '২৪ ডিসে, ১০:৩০ AM'`
    - `bnStamp('2026-01-05T18:05:00.000Z') == '৬ জানু, ১২:০৫ AM'`
    - `bnStamp('2026-05-01T06:00:00.000Z') == '১ মে, ১২:০০ PM'`
    - `bnStamp('2026-12-31T23:59:00.000Z') == '১ জানু, ৫:৫৯ AM'`
    - `bnTime('2026-09-15T17:59:00.000Z') == '১১:৫৯ PM'`
    - `bnDayTitle('2026-12-24') == '২৪ ডিসেম্বর, ২০২৬'`
    - The months short and long, one case each. Short: জানু ফেব মার্চ এপ্রি মে জুন জুল আগ সেপ অক্টো নভে ডিসে. Long: জানুয়ারি ফেব্রুয়ারি মার্চ এপ্রিল মে জুন জুলাই আগস্ট সেপ্টেম্বর অক্টোবর নভেম্বর ডিসেম্বর.
    - `nextDhakaDay(now: DateTime.utc(2026, 12, 24, 18, 30)) == '2026-12-26'` (it is already the 25th in Dhaka)
    - `daysBefore('2026-03-01', 1) == '2026-02-28'`
    - `dueStamp('2026-12-25') == DateTime.utc(2026, 12, 25, 12).millisecondsSinceEpoch`
  - `page_chrome_test.dart`:
    - `PageChrome sets title and back, clears them on dispose`
    - `changing onBack replaces the handler`
- [ ] **Step 2: Run them and see them fail** (`dates.dart` and `PageChrome` don't exist yet).
- [ ] **Step 3: Implement.** Write the date formatting by hand: month tables and a Bangla digit map, a 12-hour clock with no leading zero, 2-digit minutes, and Latin `AM`/`PM`. Don't add `intl`, because its `bn` data may differ from ICU 78. Write `pumpApp` and move `settle`.
- [ ] **Step 4: Write `docs/mobile/parity-checklist.md`.**
  - Group it by the SRS IDs: FR-AUTH, HOME, OPEN, ENTRY, KHATA, REP, SET, STAFF, SYNC, SHELL.
  - Under each ID, list every behaviour of the cited web file as a checkbox. Each line has:
    - the behaviour, with its copy quoted
    - the web source `file:line`
    - a "Mobile proof" column: a test name, `manual`, or `N/A (KI-14)`
  - Fill the AUTH, SYNC and SHELL proofs from Plan 2's tests now. Tasks 2–10 fill their own sections.
  - Add a header with the date and "true for web commit `<sha>`".
- [ ] **Step 5: Run** `flutter analyze && flutter test` → green. Run `npm run docs:check` → passes.
- [ ] **Step 6: Commit.**

  ```bash
  git add mobile docs/mobile/parity-checklist.md
  git commit -m "feat(mobile): Bangla dates, page chrome, screen harness; parity checklist"
  ```

---

### Task 2: হোম, opening wizard and undo

**Files:**
- Create:
  - `mobile/lib/features/home/home_screen.dart`
  - `mobile/lib/features/home/home_pockets.dart`
  - `mobile/lib/features/home/opening_wizard.dart`
  - `mobile/lib/features/home/home_actions.dart`
  - `mobile/lib/core/widgets/pocket_circle.dart`
  - `mobile/lib/core/widgets/hisab_sheet.dart`
- Modify: `mobile/lib/app.dart` (route `/`)
- Test:
  - `mobile/test/widgets/home_screen_test.dart`
  - `mobile/test/widgets/opening_wizard_test.dart`

**Interfaces:**
- Consumes:
  - `HisabState` (`view.totals`, `view.today`, `view.lendOpen`, `view.borrowOpen`, `configured`, `pending`, `role`, `digits`, `shopName`)
  - `LocalStore.saveOpening`, `LocalStore.undoOpeningLocal`
  - `HisabApi.checkPin`, `HisabApi.voidTransaction`
  - `Keypad(quick: [500, 1000, 2000, 5000, 10000, 20000])`, `PocketMark`, `seedPockets`
- Produces:
  - `PocketCircle({required Widget mark, required String name, String? amount, Color? amountColor, Color? tone, bool selected = false, VoidCallback? onTap})`: the web's `.pocket-circle`. Reused by Tasks 3 and 5.
  - `Future<T?> showHisabSheet<T>(BuildContext, {required String title, required Widget Function(BuildContext) body, Widget? leading})`: the web's `.wizard` modal, with a header, a ✕ (`বন্ধ করুন`) and a scroll body. Reused everywhere.
  - `Future<void> undoOpening(LocalStore store, HisabApi api, String id)`: deletes locally when `undoOpeningLocal` returns true, otherwise calls `voidTransaction(id)` (web `sync.ts undoOpening`).
- Rules (Home.tsx, OpeningWizard.tsx):
  - Staff see only the `নতুন হিসাব` button.
  - Owner, the balance reveal: `ব্যালেন্স দেখুন` shows the total after 460 ms, and a second tap hides it again. With `MediaQuery.disableAnimations` it toggles at once.
  - Owner, the pockets: 4 pockets, then `আরো দেখুন`/`কম দেখুন` folds in FLEXI, PHARMA, MOBILE, `ধার দিয়েছি` and `ধার নিয়েছি`.
  - Taps on a pocket open `/reports`:
    - a pocket: `?pocket=<ID>&kind=&range=all`
    - ধার দিয়েছি / ধার নিয়েছি: `?pocket=&kind=LEND|BORROW&range=all`
    - the today band's ধার দিয়েছি / ধার নিয়েছি: `range=today`
  - The today band: `আজ ঢুকেছে`, `আজ বের হয়েছে`, `আজ ধার দিয়েছি`, `আজ ধার নিয়েছি`.
  - `আজকের খাতা` card:
    - the pending line `Nটি সার্ভারে যায়নি`
    - heading `শুরুর হিসাব সেভ হয়েছে` (configured) or `নতুন খাতা, নতুন শুরু`
    - text `অনলাইনে এলে ফোনের কপি মুছে যাবে` (pending), `আজকের হিসাব সার্ভারে` (configured) or `আপনার পকেটে এখন কত টাকা আছে?`
    - a `শুরুর হিসাব` button only for an owner whose shop is not configured
  - Opening wizard:
    - The money step selects pockets and keeps a per-pocket draft. Choosing a pocket shows its saved amount.
    - It shows a `মোট` total. `সেভ করুন` moves to the PIN step (`পিন দিন`, with `পিছনে` back).
    - At the PIN step, `সেভ করুন` checks:
      - not 4 digits → `৪ সংখ্যার পিন দিন।`
      - `/api/pin/check` returns `bad_pin` → `পিন মিলেনি। আগের পিন দিন।` and the PIN is cleared
      - any other error, offline included → `সেভ হয়নি। আবার চেষ্টা করুন।`
    - When the check passes it calls `saveOpening(amounts, shopName)`, closes and syncs.
  - The undo toast:
    - shows `সেভ হয়েছে` + `ফিরিয়ে নিন` for 10 s, owner only
    - undo: `undoOpening`, then reopen the wizard and sync
    - failure → `ফিরিয়ে নেওয়া যায়নি। আবার চেষ্টা করুন।`

- [ ] **Step 1: Write the failing tests.**
  - `home_screen_test.dart`:
    - `staff sees only নতুন হিসাব`
    - `balance shows total 460ms after tap and hides on second tap`
    - `আরো দেখুন reveals the other pockets and ধার; label becomes কম দেখুন`
    - `pocket, ধার and today-band taps open the focused report URLs`
    - `today band shows the merged today totals`
    - `recent card text for new, configured and pending shops`
    - `শুরুর হিসাব only for an owner of an unconfigured shop`
    - `home updates when a pending entry is written`: write `queueEntry` directly to the store, and the total changes with no rebuild call
    - `no cache shows ৳ ০ everywhere`
    - `no overflow at 320 wide` (a 10-digit total)
  - `opening_wizard_test.dart`:
    - `amounts per pocket and মোট`
    - `choosing a pocket restores its draft`
    - `PIN step and পিছনে`
    - `short PIN message`
    - `bad_pin clears PIN with its message`
    - `offline shows সেভ হয়নি। আবার চেষ্টা করুন। and saves nothing`
    - `success writes one OPENING with a leg per pocket, closes, shows undo for 10s`
    - `undo before sync deletes locally and reopens wizard`
    - `undo after sync posts void`
    - `undo failure message`
    - `double tap saves once`
- [ ] **Step 2: Run them and see them fail.**
- [ ] **Step 3: Implement.** Use the Bangla copy from `Home.tsx` and `OpeningWizard.tsx`. Take the colours from `HisabColors` (gave and took money colours, pocket tones). The reveal animation is a width/opacity tween. It may look simpler than the web's, but it must keep the 460 ms delay.
- [ ] **Step 4: Run** `flutter analyze && flutter test` → green. Fill the HOME and OPEN proofs in the parity checklist.
- [ ] **Step 5: Visual check.** Render the owner home to PNG at 390×844 with the real fonts, as in Plan 2 Task 7. Compare it with `docs/reference/web-screens/13.jpg` and `14.jpg`, then delete the render code.
- [ ] **Step 6: Commit.**

  ```bash
  git add mobile docs/mobile/parity-checklist.md
  git commit -m "feat(mobile): home, opening wizard and undo matching web"
  ```

---

### Task 3: নতুন হিসাব

**Files:**
- Create:
  - `mobile/lib/features/entry/entry_screen.dart`
  - `mobile/lib/features/entry/entry_logic.dart`
  - `mobile/lib/core/widgets/kind_toggle.dart`
  - `mobile/lib/core/widgets/send_summary.dart`
  - `mobile/lib/core/widgets/taka_field.dart`
- Modify: `mobile/lib/app.dart` (route `/entry`)
- Test:
  - `mobile/test/features/entry_logic_test.dart`
  - `mobile/test/widgets/entry_screen_test.dart`

**Interfaces:**
- Consumes: `LocalStore.queueEntry(txnType:, pocketId:, amountPaisa:, phone:, party:)`, `toPaisa`, `phoneDigits`, `phoneOk`, `formatNumber`, `taka`, `showSavedPopup`, `PageChrome`, `PocketCircle`.
- Produces:
  - `String entryProblem({required String kind, required String pocket, required String amount, required String phone, required String item, required String qty, required int balance})`. It returns `''` when the entry is valid.
  - `String entryParty(String pocket, String item, String qty)`.
  - Widgets reused by Task 5:
    - `KindToggle({required List<(String id, String label, bool isIn)> items, required String value, required ValueChanged<String> onChanged})`
    - `SummaryRow(label, value, {Widget? leading})`
    - `TakaField({required TextEditingController controller, String label})`: a `৳` prefix and a decimal keyboard
- Rules (Entry.tsx):
  - `entryProblem` checks in this order:
    1. `সঠিক টাকা লিখুন`
    2. `টাকার পরিমাণ দিন`
    3. CASH_OUT above the total of all pockets → `ব্যবহারযোগ্য ব্যালেন্সের বেশি যাবে না`
    4. PHARMA: `ওষুধের নাম দিন`, then `পরিমাণ দিন`
    5. MOBILE: `মোবাইলের নাম দিন`
    6. Otherwise, a bad phone → `ফোন নম্বর ১১ সংখ্যা, ০১ দিয়ে`
  - The party is `"${item.trim()} × ${qty.trim()}"` for PHARMA, `item.trim()` for MOBILE, and `''` otherwise.
  - PHARMA and MOBILE have no phone field. The phone input keeps only digits (`phoneDigits`), up to 11.
  - `পরবর্তী` opens the summary. The header back arrow, and the Android back button, return to the form.
  - The summary's big amount is `৳${formatNumber(paisa / 100)}`, with no space after ৳. It shows the rows ধরন, পকেট, the medicine/qty/model rows, ফোন and ব্যবহারযোগ্য ব্যালেন্স.
  - `সেভ করুন`:
    - calls `queueEntry` and resets the form
    - shows the popup `হিসাব সেভ হয়েছে` / `<kind label> · <pocket name> · <taka>`
    - calls `syncNow()`
    - on an error: `সেভ হয়নি। আবার চেষ্টা করুন।`

- [ ] **Step 1: Write the failing tests.**
  - `entry_logic_test.dart`:
    - `problems come in web order`: one case per message, with CASH_IN above the balance allowed
    - `party for pharmacy, mobile and others`: for example `নাপা × ২`
  - `entry_screen_test.dart`:
    - `defaults to টাকা ঢুকেছে and হাতে নগদ`
    - `pharmacy and mobile hide the phone field`
    - `Bangla digits typed in phone and amount`: `০১৭১১১১১১১১`, `১২.৫` → 1250 paisa saved
    - `পরবর্তী shows the summary; back returns`
    - `save writes one CASH_IN with its leg, resets, shows the popup and syncs`
    - `cash out above total balance is refused`
    - `ব্যবহারযোগ্য ব্যালেন্স shows the total of all pockets`
    - `double tap saves once`
    - `no overflow at 320 wide`
- [ ] **Step 2: Run them and see them fail.**
- [ ] **Step 3: Implement** with the copy and placeholders from `Entry.tsx`, for example `ফোন নম্বর, ০১ দিয়ে ১১ সংখ্যা`, `যেমন নাপা`, `কতটা`, `যেমন Symphony Z60`. Use the field limits there: 80 characters for names, 8 for quantity.
- [ ] **Step 4: Run** `flutter analyze && flutter test` → green. Fill the ENTRY proofs in the checklist. Do the visual check against screenshots 9–12.
- [ ] **Step 5: Commit.**

  ```bash
  git add mobile docs/mobile/parity-checklist.md
  git commit -m "feat(mobile): new entry screen matching web"
  ```

---

### Task 4: খাতা data and rules

**Files:**
- Create:
  - `mobile/lib/features/khata/khata_data.dart`
  - `mobile/lib/features/khata/khata_logic.dart`
- Test:
  - `mobile/test/features/khata_logic_test.dart`
  - `mobile/test/features/khata_data_test.dart`

**Interfaces:**
- Consumes: `HisabApi.people()`, `HisabApi.loans()`, `LocalStore.snapshot()`/`settings()`, `loansWithPending(cached, localLoans, events, names)`, `LoanView`, `matchesQuery`, `inDhakaWindow`, `inDateSpan`, `taka`, `bnStamp`.
- Produces:
  - `class KhataPerson { id, name, phone, writer; bool pending }`
  - `class KhataData { List<KhataPerson> people; List<LoanView> loans }`
  - `Future<KhataData> loadKhata({required LocalStore store, required HisabApi api, required bool online})`. It ports People.tsx `load`:
    - Local people are marked pending.
    - Online: `/api/people` + `/api/loans`. Offline, or on any error: the cached copy.
    - Server people come first, then local people whose ids the server doesn't have.
    - The names map covers both, so a loan to a pending person shows that person's name.
  - `class KhataGroup { id, name, phone, writer; List<LoanView> loans }`
  - `List<KhataGroup> khataGroups(KhataData)`
  - `class KhataFilter { way = '', state = '', when = 'all', from = '', to = '', query = ''; bool get on }`
  - `List<KhataGroup> listKhata(List<KhataGroup>, KhataFilter, Digits)`
  - `String khataBrief(KhataGroup, Digits)`, `String loanStatusText(LoanView)`, `String wrote(String?)`
  - `List<Pocket> loanPockets(String direction)`
- Rules (People.tsx):
  - `wrote` of a blank name → `কে লিখেছে জানা নেই`.
  - Status text:
    - pending → `ফোনে আছে, পরে যাবে`
    - closed → `শোধ হয়ে গেছে`
    - partial → `কিছু ফিরেছে`
    - otherwise → `এখনো খোলা`
  - The brief:
    - no loans → `এখনো ধার নেই`
    - otherwise `দিয়েছি বাকি ৳ …` · `নিয়েছি বাকি ৳ …`
    - if both are 0 → `শোধ হয়ে গেছে`
  - Loan pockets: never PHARMA or MOBILE, and not FLEXI for a borrow.
  - Filters:
    - The way and the state must match exactly.
    - `from`/`to` overrides the `when` window.
    - A query that matches the person (name or phone) keeps all their loans. Otherwise a loan must match the query on the web's full text list: names, writers, way, status, amounts, stamps, `ফেরতের দিন ঠিক নেই`, events.
    - With a filter on, groups with no loans left are dropped. With no filter, a group stays if its name or phone matches or it still has loans.

- [ ] **Step 1: Write the failing tests.**
  - `khata_logic_test.dart`:
    - `wrote falls back`
    - `status texts`
    - `brief: none, both sides, all repaid`
    - `loan pockets for lend and borrow`
    - `way and state filters`
    - `date span overrides window`
    - `query on person keeps all loans`
    - `query on loan amount keeps only that loan`
    - `filter on drops empty groups; off keeps matching people without loans`
  - `khata_data_test.dart`:
    - `offline uses cache plus pending people and loans`
    - `online prefers server`
    - `server error falls back to cache`
    - `pending person not duplicated once server has it`
    - `loan to a pending person shows the local name`
- [ ] **Step 2: Run them and see them fail.**
- [ ] **Step 3: Implement.**
- [ ] **Step 4: Run** `flutter analyze && flutter test` → green. Run the `hisab-parity-check` skill for the khata rules. Record its result in the commit body.
- [ ] **Step 5: Commit.**

  ```bash
  git add mobile
  git commit -m "feat(mobile): khata data loading, grouping and filters"
  ```

---

### Task 5: খাতা — নতুন লিখি (loan form and new person)

**Files:**
- Create:
  - `mobile/lib/features/khata/khata_screen.dart`: the tabs, the pane state, the `KhataData` reload
  - `mobile/lib/features/khata/khata_compose.dart`
  - `mobile/lib/features/khata/new_person_sheet.dart`
- Modify: `mobile/lib/app.dart` (route `/people`)
- Test: `mobile/test/widgets/khata_compose_test.dart`

**Interfaces:**
- Consumes:
  - Task 4's `loadKhata`, `loanPockets`
  - `LocalStore.queuePerson(name, phone)`, `LocalStore.queueLoan(personId:, direction:, principalPaisa:, pocketId:, dueAt:)`
  - `nextDhakaDay`, `dueStamp`
  - `KindToggle`, `SummaryRow`, `TakaField`, `PocketCircle`, `showHisabSheet`, `PageChrome`
- Produces: `KhataScreen`. It holds `pane` (`write` | `list`, default `write`), the selected person, and `reload()`, which runs after every save. Task 6 adds the list pane to this screen.
- Rules (People.tsx):
  - The tabs are `নতুন লিখি` / `খাতা দেখি`.
  - The way toggle is `ধার দিয়েছি` / `ধার নিয়েছি`. Choosing borrow while FLEXI is picked switches the pocket to CASH.
  - The person dropdown starts with `নাম বেছে নিন`, plus a `নতুন নাম` button.
  - The `নতুন মানুষ` sheet:
    - hint `যার সঙ্গে ধার রাখবেন, তার নাম দিন। ফোন না থাকলে খালি রাখুন।`
    - an empty name does nothing
    - a bad phone → `ফোন নম্বর ১১ সংখ্যা, ০১ দিয়ে`
    - on save: queue the person, select them, show the popup `খাতায় যোগ হয়েছে` / name, sync and reload
  - The due date (`কবে ফেরত আশা করেন`) defaults to `nextDhakaDay()`. It opens a date picker and can be cleared with ✕. The web's date input can be cleared too.
  - `পরবর্তী` checks in this order:
    1. `সঠিক টাকা লিখুন`
    2. `আগে নাম বেছে নিন`
    3. `টাকার পরিমাণ দিন`
    4. lend above the total → `ব্যবহারযোগ্য ব্যালেন্সের বেশি যাবে না`
  - The summary rows are ধরন, পকেট, কার কাছে (or `নাম নেই`), ফেরত (`YYYY-MM-DD` or `দিন ঠিক নেই`) and ব্যবহারযোগ্য ব্যালেন্স.
  - `সেভ করুন`:
    - runs the web's `addLoan` checks again
    - queues the loan with `dueAt: dueStamp(date)`, or null when cleared
    - resets the due date and switches to `খাতা দেখি`
    - shows the popup `ধার সেভ হয়েছে` / `আমি দিয়েছি|আমি নিয়েছি · <taka>`
    - syncs and reloads
    - on an error: `সেভ হয়নি`

- [ ] **Step 1: Write the failing tests.**
  - `tabs default to নতুন লিখি`
  - `borrow hides ফ্লেক্সিলোড and moves a FLEXI pick to cash`
  - `new person: empty name ignored, bad phone message, success selects and shows popup`
  - `loan review errors in web order`
  - `due date defaults to tomorrow in Dhaka and can be cleared`
  - `summary rows`
  - `save writes loan, open event, txn and leg; switches to খাতা দেখি; popup`
  - `double tap saves once`
- [ ] **Step 2: Run them and see them fail.**
- [ ] **Step 3: Implement.**
- [ ] **Step 4: Run** `flutter analyze && flutter test` → green. Fill the KHATA-01…04 proofs. Do the visual check against screenshots 5, 7 and 8.
- [ ] **Step 5: Commit.**

  ```bash
  git add mobile docs/mobile/parity-checklist.md
  git commit -m "feat(mobile): khata loan form and new person"
  ```

---

### Task 6: খাতা — খাতা দেখি (list, filter, person detail, repayment)

**Files:**
- Create:
  - `mobile/lib/features/khata/khata_list.dart`
  - `mobile/lib/features/khata/khata_filter_sheet.dart`
  - `mobile/lib/features/khata/khata_detail.dart`
- Modify: `mobile/lib/features/khata/khata_screen.dart`
- Test: `mobile/test/widgets/khata_list_test.dart`

**Interfaces:**
- Consumes: Task 4's `khataGroups`, `listKhata`, `khataBrief`, `loanStatusText`, `wrote`, `KhataFilter`; `LocalStore.queueRepayment(loanId:, amountPaisa:, pocketId:, direction:)`; `bnStamp`; `PageChrome(title: person.name, onBack: close)`.
- Rules (People.tsx):
  - The finder:
    - `খুঁজুন` toggles a search field (placeholder `নাম, ফোন, টাকা`) and clears the query
    - `ফিল্টার` opens a sheet with the rows সময় (`সব`, `আজ`, `৭ দিন`, `৩০ দিন`, plus শুরু/শেষ dates), ধরন and অবস্থা, then `দেখুন` and, when a filter is on, `সব মুছুন`
    - the filter button is highlighted while a filter is on
  - The list:
    - no people → `এখনো কেউ নেই। নতুন লিখি খুলে নতুন নাম যোগ করুন।`
    - nothing matches → `কিছু মেলেনি।`
    - each card shows the name and `phone or ফোন নেই · brief`
  - The detail:
    - the header title is the person's name, and the subtitle stays `কার কাছে কত ধার` (KI-10 fix)
    - lines `ফোন নেই` and `খাতায় যোগ করেছেন …`, or `এই নামে এখনো ধার নেই।` when there are no loans
    - for each loan: the way, the status, `এখন বাকি`, then the facts মোট ছিল, পকেট, কবে খোলা, কবে ফেরত আশা (`দিন ঠিক নেই`) and কে লিখেছে
    - `যা হয়েছে` lists the events: `শুরুতে দিয়েছি|নিয়েছি` or `ফেরত পেয়েছি|দিয়েছি`, with `bnStamp · writer`
  - Repayment:
    - The row shows only for an owner, on a loan that is not closed and not pending.
    - An amount of 0 does nothing.
    - On save: `queueRepayment` into the loan's own pocket, then the popup `ফেরত সেভ হয়েছে` / `ফেরত পেয়েছি|ফেরত দিয়েছি · <taka>`, sync and reload.
    - On an error: `ফেরত সেভ হয়নি`.
  - Offline: cached and pending rows (FR-KHATA-08).

- [ ] **Step 1: Write the failing tests.**
  - `empty and no-match texts`
  - `card shows phone or ফোন নেই and the brief`
  - `search toggle clears query`
  - `filter sheet: chips, dates, দেখুন, সব মুছুন only when on, button highlighted`
  - `opening a person sets the title, keeps the khata subtitle, back closes`
  - `detail facts and history labels`
  - `repay only for owner on open synced loans`
  - `repay writes REPAY_IN into the loan pocket and shows popup`
  - `double tap saves once`
  - `offline shows cached and pending rows`
- [ ] **Step 2: Run them and see them fail.**
- [ ] **Step 3: Implement.**
- [ ] **Step 4: Run** `flutter analyze && flutter test` → green. Fill the KHATA-05…08 proofs. Do the visual check against screenshots 2, 4 and 6.
- [ ] **Step 5: Commit.**

  ```bash
  git add mobile docs/mobile/parity-checklist.md
  git commit -m "feat(mobile): khata list, filters, person detail and repayment"
  ```

---

### Task 7: রিপোর্ট rules

**Files:**
- Create: `mobile/lib/features/reports/report_logic.dart`
- Test: `mobile/test/features/report_logic_test.dart`

**Interfaces:**
- Consumes: `LocalSnapshot`, `ReportLine`, `ReportDay`, `dharPaisa`, `matchesQuery`, `taka`, `bnDayTitle`, `bnTime`, `daysBefore`, `dhakaToday`, `seedPockets`.
- Produces:
  - `class PendingLine { String date; ReportLine line }` and `List<PendingLine> pendingReportLines(LocalSnapshot)`. It ports Reports.tsx `local`: active rows except OPENING; the pocket is the first negative leg, otherwise the first leg; `created_at` is ISO from milliseconds; `actor` is the writer; `pending: true`.
  - `class ReportFilter { range = '7', kind = '', pocket = '', from = '', to = '', query = '' }`, with `bool get on`. Like the web's `filtersOn`, it ignores the query.
  - `bool inReportRange(String date, ReportFilter f, {String? today})`
  - `bool matchesKind(String type, String kind)`
  - `List<ReportDay> mergeReportDays(List<ReportDay> server, List<PendingLine> pending, ReportFilter f, {String? today})`
  - `List<ReportDay> searchDays(List<ReportDay>, String query, Digits)`
  - `List<ReportLine> dayLines(ReportDay, String stat, String query, Digits)`
  - `class StatRow { key, tone, label, amount; MoneyTone money }` and `List<StatRow> reportStats(List<ReportLine>, Digits)`
  - `({List<StatRow> rest, List<StatRow> loans, StatRow mobile}) splitStats(List<ReportLine>, Digits)`
  - `String lineTitle(ReportLine)`, `String chipTone(String type)`
  - `String rangeLabel(ReportFilter)`, `String kindText(String kind)`, `String pocketText(String pocket)`
  - `const kindLabel`: the 7 labels, `REPAY_IN` `ফেরত পেয়েছি` included
- Rules (Reports.tsx):
  - The range:
    - `from`/`to` win, and either may be empty.
    - `all` and `custom` match every date when no dates are set.
    - `today`, `7` and `30` go back 0, 6 and 29 days up to Dhaka today.
  - The kind `REPAY` matches `REPAY_IN` and `REPAY_OUT`.
  - The merge:
    - Pending lines that pass range, kind and pocket go first in their day.
    - Server lines with the same id are dropped. Server days outside the range are dropped.
    - Days that only pending lines have are added. Days are sorted newest first.
  - The stats are 13 rows, in this order, with these labels:
    - CASH_IN `ঢুকেছে`, CASH_OUT `বের হয়েছে`
    - pocket:CASH `হাতে নগদ`, pocket:BKASH `বিকাশ`, pocket:NAGAD `নগদ`, pocket:ROCKET `রকেট`
    - FLEXI `ফ্লেক্সিলোড`, pocket:PHARMA `ফার্মেসি`
    - LEND `ধার দিয়েছি` = LEND−REPAY_IN, BORROW `ধার নিয়েছি` = BORROW−REPAY_OUT
    - REPAY_IN `ফেরত পেয়েছি`, REPAY_OUT `ফেরত দিয়েছি`
    - pocket:MOBILE `মোবাইল`

    A pocket stat sums the amounts of every line in that pocket. FLEXI sums FLEXI lines, which is always 0 (KI-03).
  - `splitStats`: `rest` is the 8 rows that are neither loan rows nor mobile.
  - `lineTitle`:
    - LEND, BORROW, the REPAYs, PHARMA and MOBILE → the party, or `নাম নেই`
    - anything else → the phone, or `ফোন নেই`
  - `chipTone`: LEND→lend, BORROW→borrow, REPAY_IN and CASH_IN→repay-in, FLEXI→flexi, anything else→repay-out.
  - The search:
    - A match on the day title keeps the whole day. Otherwise lines must match `[kind label, pocket name, phone, party, writer, ফোনে আছে, time, taka]`.
    - Empty days are dropped only when the query isn't blank.
  - `rangeLabel`: `"${from || '…'} – ${to || '…'}"` when dates are set, otherwise the chip label.
  - The kind and pocket defaults are `সব ধরন` and `সব পকেট`.

- [ ] **Step 1: Write the failing tests.**
  - `pending lines skip OPENING and voided, take the negative leg pocket`
  - `range precedence and windows`
  - `REPAY kind matches both repay types`
  - `merge puts pending first, drops duplicate ids, adds pending-only days, newest first`
  - `13 stats in order with dhar net of repayments`, using the web's `report-dhar.test.ts` values (100000/40000/50000/20000 → 60000, 40000, 30000, 20000)
  - `flexi stat stays ৳ ০ for flexi pocket cash-ins (KI-03)`
  - `split stats`
  - `line titles and chip tones`
  - `search by day title keeps whole day; by amount keeps matching lines`
  - `range label for chips and custom dates`
- [ ] **Step 2: Run them and see them fail.**
- [ ] **Step 3: Implement.**
- [ ] **Step 4: Run** `flutter analyze && flutter test` → green. Run the `hisab-parity-check` skill. If a case belongs in the shared fixture, add it to `docs/reference/fixtures/parity-cases.json` along with its web test, then run `npm test`.
- [ ] **Step 5: Commit.**

  ```bash
  git add mobile docs/reference/fixtures
  git commit -m "feat(mobile): report merge, filters and totals matching web"
  ```

---

### Task 8: রিপোর্ট screen

**Files:**
- Create:
  - `mobile/lib/features/reports/reports_screen.dart`
  - `mobile/lib/features/reports/report_filter_sheet.dart`
  - `mobile/lib/features/reports/report_cards.dart`: `HisabCards`, `DayCard`, `StatGrid`, `ReportTable`
- Modify: `mobile/lib/app.dart`. The route `/reports` reads the query parameters `pocket`, `kind` and `range` (`range` only if it is today, 7, 30 or all) into `ReportsScreen(initial:)`. The web route validator does the same.
- Test: `mobile/test/widgets/reports_screen_test.dart`

**Interfaces:**
- Consumes: everything Task 7 produces; `HisabApi.reportDays(range:, kind:, pocket:, from:, to:)`; `LocalStore.snapshot()`/`changes()` for pending lines; `PageChrome`.
- Rules (Reports.tsx):
  - Fetching: while online, the screen fetches on every filter change. An error shows `রিপোর্ট আসেনি`. Offline shows `অফলাইন। ফোনে যা আছে সেটাই দেখাচ্ছে।` and uses pending lines only.
  - Staff (history only):
    - the title is `আগের হিসাব` (shell)
    - no `এই সময়ে` table, and no stat grid on day cards or in the day detail
  - The owner's `এই সময়ে` table: the hint `range · kind · pocket · Nটি হিসাব`, then rows of 2 (rest), 2 + 2 (loans) and 1 (mobile).
  - `দিন ধরে`:
    - empty → `এই ফিল্টারে কোনো হিসাব নেই।`
    - nothing matches the search → `কিছু মেলেনি।`
    - each day card has a head (`bnDayTitle`, `Nটি হিসাব`) and a stat grid whose buttons open the day narrowed to that stat
  - The day detail:
    - the title is the day, with the count of filtered lines
    - the hint is `rangeLabel · (stat label or kindText) · pocketText`
    - then the stats (owner only) and the cards
    - header back closes it
  - The focused view: when `initial` has a pocket or kind, the title is the pocket name or kind label. It shows `Nটি হিসাব`, or `এই ফিল্টারে কোনো হিসাব নেই।`, and the cards. Header back goes to `/`.
  - Each card shows:
    - `lineTitle` and a chip (`kindLabel`)
    - the amount
    - `PocketMark` + `pocket · bnTime`, plus ` · ফোনে আছে` on pending lines
    - `লিখেছে <writer>`
  - The filter sheet:
    - hint `সময়, ধরন, আর পকেট বেছে নিন। তারপর দেখুন চাপুন।`
    - range chips that clear the dates
    - শুরু/শেষ date pickers that set range `custom`
    - kind and pocket chips
    - `দেখুন`, and `সব মুছুন` (back to `7`) when a filter is on
  - The search placeholder is `দিন, নাম, পকেট, টাকা`.
  - KI-12 fix: in stat cells the label and amount sit on separate lines, or wrap, so they never overlap.

- [ ] **Step 1: Write the failing tests.**
  - `default request is range=7, kind and pocket empty`
  - `owner sees এই সময়ে with hint; staff sees lines only`
  - `offline message and pending lines only, no request`
  - `server error shows রিপোর্ট আসেনি`
  - `filter sheet chips, custom dates, সব মুছুন resets to 7 days`
  - `day card opens detail; stat tap narrows; back closes`
  - `focused pocket view from /reports?pocket=BKASH&kind=&range=all; back goes home`
  - `card shows title, chip, pocket, time, pending mark, writer`
  - `a pending entry written while open appears without reopening`
  - `English digits: amounts and counts switch, day titles stay Bangla`
  - `no overflow at 320 wide`, including a day card with 10-digit amounts
- [ ] **Step 2: Run them and see them fail.**
- [ ] **Step 3: Implement.**
- [ ] **Step 4: Run** `flutter analyze && flutter test` → green. Fill the REP proofs. Do the visual check against screenshot 1, with the overlap fixed.
- [ ] **Step 5: Commit.**

  ```bash
  git add mobile docs/mobile/parity-checklist.md
  git commit -m "feat(mobile): reports screen with filters, day cards and focused view"
  ```

---

### Task 9: সেটিংস

**Files:**
- Create:
  - `mobile/lib/features/settings/settings_screen.dart`
  - `mobile/lib/features/settings/profile_card.dart`
  - `mobile/lib/features/settings/pin_change_sheet.dart`
- Modify: `mobile/lib/app.dart` (route `/settings`)
- Test: `mobile/test/widgets/settings_screen_test.dart`

**Interfaces:**
- Consumes:
  - `HisabApi.me()`, `setOwnName`, `setOwnPhone`, `changePin(current, next)`, `renameShop`, `employees()`
  - `LocalStore.saveSession`/`session()`/`updateSettings`
  - `performLogout`, `Keypad(pin: true)`
- Rules (Settings.tsx):
  - While online, the screen loads `/api/me` for the phone and PIN, and `/api/employees` for the count (owner only).
  - The profile card:
    - The name shows, or `নাম নেই`.
    - The owner can edit it. An empty name does nothing; `name_taken` → `এই নাম আছে`; any other error → `নাম সেভ হয়নি`. On success it updates the session name and the settings `owner_name`.
    - The phone shows, or `ফোন নেই`.
    - The owner can edit the phone. Not `^01\d{9}$` → `ফোন নম্বর ১১ সংখ্যা, ০১ দিয়ে`; `phone_taken` → `এই ফোন আছে`; any other error → `ফোন সেভ হয়নি`.
    - The PIN shows `••••`, and the eye toggles it to the PIN, or `••••` when it is unknown.
    - `রিসেট` opens the PIN change for every role.
  - The PIN sheet:
    - Its title goes `আগের পিন দিন` → `নতুন পিন দিন` → `আবার পিন দিন`, and `ঠিক আছে` is disabled below 4 digits.
    - A mismatch → `পিন মেলেনি`.
    - `bad_pin` → `আগের পিন মিলেনি`, and the steps restart.
    - Any other error → `পিন সেভ হয়নি। আবার চেষ্টা করুন।`
    - On success it closes, and the shown PIN becomes the new one.
  - `দোকান`: the owner can edit the shop name. On success it updates the settings and session `shopName`; on an error → `নাম সেভ হয়নি`.
  - `সংখ্যা`: `বাংলা` / `English` saves the `digits` setting locally.
  - `কর্মচারী` (owner only): `সব কর্মচারী` with `N জন`, and `দেখুন` → `/employees`.
  - `লগ আউট`.

- [ ] **Step 1: Write the failing tests.**
  - `profile shows phone and masked PIN from /api/me; eye reveals`
  - `owner edits name; name_taken message; session and settings updated`
  - `owner phone validation and phone_taken`
  - `staff sees no edit buttons but can reset PIN`
  - `PIN reset three steps, mismatch, bad_pin restarts, success`
  - `shop rename updates header`
  - `English digits switch home amounts and stay after restart`
  - `staff count and link for owner only`
  - `offline: edits fail with the web messages and change nothing`
  - `logout returns to login`
- [ ] **Step 2: Run them and see them fail.**
- [ ] **Step 3: Implement.**
- [ ] **Step 4: Run** `flutter analyze && flutter test` → green. Fill the SET proofs. Do the visual check against screenshot 3.
- [ ] **Step 5: Commit.**

  ```bash
  git add mobile docs/mobile/parity-checklist.md
  git commit -m "feat(mobile): settings with profile, PIN reset, shop name and digits"
  ```

---

### Task 10: কর্মচারী

**Files:**
- Create:
  - `mobile/lib/features/employees/employees_screen.dart`
  - `mobile/lib/features/employees/staff_detail.dart`
  - `mobile/lib/features/employees/add_staff_sheet.dart`
  - `mobile/lib/features/employees/staff_logic.dart`
- Modify: `mobile/lib/app.dart` (route `/employees`)
- Test:
  - `mobile/test/features/staff_logic_test.dart`
  - `mobile/test/widgets/employees_screen_test.dart`

**Interfaces:**
- Consumes: `HisabApi.employees()`, `addEmployee(name:, phone:, pin:)`, `setEmployeePhone`, `setEmployeePin`; `StaffMember`, `StaffActivity`; `bnStamp`; `PageChrome(title: name, onBack:)`.
- Produces: `String activityLine(StaffActivity, Digits)`.
- Rules (Employees.tsx):
  - A non-owner sees `শুধু মালিক দেখতে পারেন।`
  - The list:
    - it loads while online; an error shows `তালিকা আসেনি`
    - the `সবাই` section shows `N জন`, or `এখনো কোনো কর্মচারী নেই।` when there are none
    - each card shows the name, `phone · যোগ <stamp>`, and the stats হিসাব, ঢুকিয়েছে, বের করেছে and ধার (lend + borrow count)
  - The add sheet checks in this order:
    1. `নাম দিন`
    2. `ফোন নম্বর ১১ সংখ্যা, ০১ দিয়ে`
    3. `৪ সংখ্যার পিন দিন`
    4. offline → `কর্মচারী যোগ করতে ইন্টারনেট লাগবে`, with no request sent
    5. `name_taken` → `এই নাম আছে`, `phone_taken` → `এই ফোন আছে`, any other error → `যোগ হয়নি`

    On success it closes and reloads.
  - The detail:
    - the title is the name, and the subtitle is `এই কর্মচারীর কাজ`
    - the hint is `phone · যোগ <stamp>`, plus ` · শেষ কাজ <stamp>` when there is a last activity
    - 7 stats
  - Phone change:
    - a bad phone → `ফোন নম্বর ১১ সংখ্যা, ০১ দিয়ে`
    - offline → `ফোন বদলাতে ইন্টারনেট লাগবে`
    - `phone_taken` → `এই ফোন আছে`, any other error → `ফোন বদলায়নি`
    - success → `ফোন বদলেছে`
  - PIN change:
    - not 4 digits → `৪ সংখ্যার পিন দিন`
    - offline → `পিন বদলাতে ইন্টারনেট লাগবে`
    - an error → `পিন বদলায়নি`
    - success → `পিন বদলেছে`, and the PIN is shown
  - The eye shows the PIN, or `এখনো সেভ নেই`.
  - `কাজ` lists the timeline from `activityLine`, or `এখনো কোনো কাজ নেই`.

- [ ] **Step 1: Write the failing tests.**
  - `staff_logic_test.dart`, one test `activity lines`, with these exact strings:
    - `নতুন মানুষ করিম · <stamp>`
    - `ধার দিয়েছে ৳ ৫০০ · <stamp>`
    - `টাকা ঢুকিয়েছে ৳ ১০০ · 01711111111 · <stamp>`
    - `শুরুর হিসাব দিয়েছে …`
    - an unknown kind falls back to its raw detail
  - `employees_screen_test.dart`:
    - `non-owner text`
    - `list with stats and count`
    - `list error`
    - `add validations in order, offline sends nothing, conflicts, success reloads`
    - `detail title, subtitle and hint`
    - `phone change paths`
    - `PIN change paths`
    - `see PIN`
    - `empty timeline text`
    - `double tap adds once`
- [ ] **Step 2: Run them and see them fail.**
- [ ] **Step 3: Implement.**
- [ ] **Step 4: Run** `flutter analyze && flutter test` → green. Fill the STAFF proofs.
- [ ] **Step 5: Commit.**

  ```bash
  git add mobile docs/mobile/parity-checklist.md
  git commit -m "feat(mobile): staff list, add, detail and PIN/phone changes"
  ```

---

### Task 11: Test against the local Docker backend

**Files:**
- Create:
  - `mobile/test/live/backend_live_test.dart`
  - `mobile/dart_test.yaml`
- Test: the file itself

**Interfaces:**
- Consumes: the real `HisabApi` (Dio to `HISAB_LIVE_API`, default `http://127.0.0.1:7011`), `AppDatabase.memory()`, `LocalStore`, `SyncEngine`, `saveLogin`, `performLogout`, `MemoryTokenStore`.
- Rules:
  - Tag the test `@Tags(['live'])`. `dart_test.yaml` gives the tag `skip: "needs the local Docker backend"`, so a plain `flutter test` stays green without Docker.
  - Run it with `flutter test -t live --run-skipped test/live`.
  - It refuses to run unless the host is `127.0.0.1` or `localhost`, so it can never touch production.
  - It reads `OPENING_PHONE`/`OPENING_PIN` from `../.env` and never prints them.
  - Use `test()`, not `testWidgets()`: the widget binding blocks real HTTP.

- [ ] **Step 1: Write the test** `login, opening, entry, person, loan, repayment and report round trip`:
  1. Log in, then `saveLogin`.
  2. If the shop is not configured: `saveOpening`, then sync. This sync happens first, because the server doesn't count the opening in its running total (KI-05).
  3. Queue an entry CASH_IN of ৳100 and a person, then sync.
  4. Queue a loan (lend ৳50) to that person, then sync.
  5. Queue a repayment of ৳20, then sync.
  6. Assert that pending is 0 after each sync.
  7. Run `refresh()` and assert the new balances against the baseline, by delta.
  8. Assert that `reportDays(range: 'today')` contains the new ids.
  9. Run `performLogout` and assert that `balances()` returns 401.
- [ ] **Step 2: Run it with Docker stopped.**
  - `flutter test` → green, with the live test skipped.
  - `flutter test -t live --run-skipped test/live` → fails with a connection error.
- [ ] **Step 3: Start the backend** (`docker compose up -d --build` in the repo root) and run it again → it passes.
- [ ] **Step 4: Stop the backend** (`docker compose down`). Run `flutter analyze && flutter test` → green.
- [ ] **Step 5: Commit.**

  ```bash
  git add mobile
  git commit -m "test(mobile): live round trip against the local backend (tag live)"
  ```

---

### Task 12: Android release readiness

**Files:**
- Create:
  - `mobile/assets/icon/icon-512.png`, copied from `public/icon-512.png`
  - `mobile/android/app/src/debug/AndroidManifest.xml` and `src/profile/AndroidManifest.xml` (cleartext allowed)
  - `mobile/android/key.properties.example`
  - `mobile/env/device.json`
- Modify:
  - `mobile/pubspec.yaml` (`flutter_launcher_icons` dev dependency and config)
  - `mobile/android/app/build.gradle.kts` (release signing)
  - `.github/workflows/mobile.yml` (also build the AAB)
  - `mobile/.gitignore`, which must still ignore `key.properties` and `*.jks`
- Test: verification commands (below)

**Interfaces:**
- Produces:
  - A release signing config. It reads `android/key.properties` (`storeFile`, `storePassword`, `keyAlias`, `keyPassword`) when the file exists. When it doesn't, the release build falls back to debug signing with a Gradle warning, so CI and other machines still build.
  - `env/device.json` = `{"API_BASE":"http://127.0.0.1:7011"}`, for a USB phone with `adb reverse tcp:7011 tcp:7011`.
- Rules:
  - Release builds allow HTTPS only. Debug and profile allow cleartext, because `env/dev.json` uses `http://10.0.2.2:7011`, which Android 9+ blocks otherwise.
  - The launcher icon is the web's PWA icon, as a legacy icon only, for this build. A proper adaptive icon waits for owner artwork.
  - The executor **does not** create the upload key: it is security-sensitive, and the owner holds the passwords.

- [ ] **Step 1: Check the cleartext rule fails first.** Build a debug APK with `flutter build apk --debug`, then run `aapt2 dump xmltree --file AndroidManifest.xml <apk>`. Expected: no `usesCleartextTraffic`.
- [ ] **Step 2: Implement.** Write the debug and profile manifests, the icons (`dart run flutter_launcher_icons`), the signing config and the CI AAB step.
- [ ] **Step 3: Verify the builds.**
  - Debug APK: `usesCleartextTraffic=true`.
  - `flutter build appbundle --release --dart-define-from-file=env/prod.json`: the build succeeds. Its base manifest has no cleartext flag and a `targetSdkVersion` of 35 or more.
  - The launcher icon shows in `mipmap-*`.
- [ ] **Step 4: Run** `flutter analyze && flutter test` → green.
- [ ] **Step 5: Commit.**

  ```bash
  git add mobile .github/workflows/mobile.yml
  git commit -m "build(mobile): release signing from key.properties, icon, debug cleartext, AAB in CI"
  ```

---

### Task 13: Mobile docs and changelog

**Files:**
- Create:
  - `docs/mobile/HISAB360.md`
  - `docs/mobile/privacy-policy.md` (a draft)
- Modify:
  - `CHANGELOG.md`
  - `README.md`
  - `AGENTS.md` (the mobile section links to `docs/mobile/`)
  - `mobile/README.md`
  - `docs/mobile/parity-checklist.md`
- Test: `npm run docs:check` and the dead-link check from Plan 1

**Contents:**
- `HISAB360.md`:
  - the folder map and the screen-to-web-file table
  - running it: an emulator with `env/dev.json`; a USB phone with `adb reverse` and `env/device.json`; prod
  - tests: unit, widget, and the live tag
  - regenerating `database.g.dart` and the colours/SVGs (the scripts)
  - building a release
  - creating the upload key, with the exact `keytool -genkey -v -keystore <outside repo>\hisab360-upload.jks -keyalg RSA -keysize 2048 -validity 10000 -alias upload` command, the `key.properties` fields, and two offline backups
  - a pointer to the `hisab-release-android` skill
  - troubleshooting: the emulator offline on Intel GPUs, so use a real phone; cleartext in dev
- `privacy-policy.md`: a plain draft covering:
  - what is stored: the names and phones the shop enters, amounts, staff names and phones
  - where it lives: the shop's own server, over HTTPS
  - no sharing and no ads
  - deletion on request
  - a contact placeholder `<OWNER CONTACT>`, which the owner fills in and approves
- `CHANGELOG.md`, under `[Unreleased]`: replace "(in progress)" with the screens added. Add the allowed fixes (KI-10, KI-12, KI-13) and the double-tap guard.
- The parity checklist: every line has a proof. The rest are `manual`, and Task 14 runs them.

- [ ] **Step 1: Write the docs.**
- [ ] **Step 2: Run the checks.** `npm run docs:check` passes. The dead-link check is clean. `npm test` is green.
- [ ] **Step 3: Commit.**

  ```bash
  git add docs CHANGELOG.md README.md AGENTS.md mobile/README.md
  git commit -m "docs(mobile): HISAB360 guide, privacy policy draft, parity checklist complete"
  ```

---

### Task 14: Acceptance on a real phone and the internal release (owner-gated)

Every step here needs the owner: their phone, their key, their Play account, their server. The executor does only the steps marked **executor**, and **stops and asks** at each owner step.

- [ ] **Step 1 (owner):** connect an Android phone with USB debugging on.
- [ ] **Step 2 (executor):** prepare the phone and walk the checklist.
  - Start the local backend.
  - Run `adb reverse tcp:7011 tcp:7011`.
  - Run `flutter run --dart-define-from-file=env/device.json`.
  - Open `http://127.0.0.1:7011` in the phone's browser for the web, side by side.
  - Walk every `manual` line of the parity checklist with both roles. Tick each line, or record the difference.
  - Any difference is a bug. Fix it test-first in this task.
- [ ] **Step 3 (owner):** create the upload key and `mobile/android/key.properties` outside git (HISAB360.md), and approve the privacy policy text.
- [ ] **Step 4 (executor):** build the signed release.
  - `flutter build appbundle --release --dart-define-from-file=env/prod.json`
  - Verify the signature with `jarsigner -verify` or `bundletool validate`.
  - Record the SHA-256 of the upload certificate in the ledger. This is not a secret.
- [ ] **Step 5 (owner):** in the Play Console:
  - create the app `com.apptriangle.hisab360`
  - fill Data safety, Financial features ("record keeping only") and the privacy policy URL
  - upload the AAB to **Internal testing**, with the reviewer note from the `hisab-release-android` skill
  - install it from Play and do an offline entry, then a sync, against production
- [ ] **Step 6 (owner OK needed):** the steps that change shared or live systems:
  - pushing `hisab360`
  - merging
  - the server's `ANDROID_LATEST_BUILD`
  - the git tag

  They follow the release skill steps 9–11.

---

**Self-review notes (plan author):**
- Spec coverage:
  - §7.1: every screen row is covered by Tasks 2–10.
  - §7.4: visual fixes in Tasks 2 and 8; Android back via `PageChrome` (Plan 2's PopScope).
  - §7.5: the integration test is Task 11; the release path is Tasks 12 and 14.
  - §8: steps 4–6 are Tasks 2–10, 14 and 13.
  - §5: `docs/mobile/*` is Tasks 1 and 13.
- The privacy policy URL needs a host. The plan drafts the text only. Where it is published, such as a static page on the web server or the company site, is the owner's decision (Task 14 Step 3).
