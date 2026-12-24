# Plan 2 — HISAB360 Mobile Foundation — Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** A Flutter Android app in `mobile/` that logs in to the live backend, stores the session securely, writes entries to a local outbox exactly as the web does, syncs them through `/api/sync`, computes the same balances as the web (proven against the shared parity fixture), and shows the web's shell (top bar + bottom nav) with placeholder pages ready for Plan 3's screens.

**Architecture:** There are three layers:
- `lib/core` has no UI: money, the drift DB with the `LocalStore` writers, the dio `HisabApi`, the `SyncEngine` and the ledger merge.
- Riverpod providers connect `core` to the UI. `HisabController` is the Flutter version of the web's `HisabProvider`.
- `lib/features` holds the screens. Plan 2 builds only the shell, login and the version gate.

Every rule is ported from the web file named in the step. `docs/architecture/sync-protocol.md` (Plan 1) is the normative reference.

**Tech Stack:**
- Flutter 3.47.9 / Dart 3.13 (installed locally); Android SDK 36; minSdk 24
- flutter_riverpod, go_router, dio, drift + drift_dev + build_runner, sqlite3_flutter_libs, flutter_secure_storage, connectivity_plus, uuid, flutter_svg, package_info_plus, url_launcher
- dev: http_mock_adapter, mocktail

**Spec:** `docs/superpowers/specs/2026-12-24-hisab360-design.md` (§7). Plan 1 must be done first: this plan reads `docs/reference/fixtures/parity-cases.json` and uses `/api/app/version`.

## Global Constraints

- Package id: `com.apptriangle.hisab360`. Launcher label: `HISAB360`. minSdk `24` (Flutter 3.47 minimum). Version `0.1.0+1`.
- API base comes from `--dart-define-from-file`. `mobile/env/dev.json` = `{"API_BASE":"http://10.0.2.2:<APP_HOST_PORT>"}` (the Android emulator's address for the host; the port is `APP_HOST_PORT` from `.env`, compose default `7011`); `mobile/env/prod.json` = `{"API_BASE":"https://hisab.apptriangle.com"}`. The default when unset is prod.
- Behaviour mirrors the web exactly, including the known issues in `docs/quality/known-issues.md`. The one allowed difference: a 401 on an authenticated call clears the session and shows login (spec §7.3). The outbox is kept.
- Money is integer paisa (`int`). Entry `date` is today in Dhaka (`dhakaToday()`, UTC+6). Timestamps are milliseconds since epoch, as on the web.
- Bangla copy is quoted exactly from the cited web file. No new wording without a cited source, except where a step gives it.
- Real pocket logos: SVGs exported from the web's own `react-bangla-pay-icons` and `lucide-react` (Task 7).
- Work on the `hisab360` branch. Never push to `main` (a push deploys the server). The mobile CI workflow must never deploy.
- Every task ends with `cd mobile && flutter analyze && flutter test` green.

## Review Focus

1. **Two syncs at once** (the 15-second timer fires while a post-save sync is in flight). Expected: one request, and both callers get the same result. Pinned in Task 6 (`single-flight` test).
2. **The network drops mid-sync, or the server returns 500.** Expected: the outbox is untouched, `serverOk` is false, the pending count is unchanged. Pinned in Task 6.
3. **The token expires while entries are pending.** Expected: the login screen appears, and after logging in again the same entries sync. Pinned in Task 9.
4. **The app is killed mid-write** (a loan writes 4 rows). Expected: all 4 rows or none. Pinned in Task 3 (`queueLoan is atomic`).
5. **Bangla digits and decimals typed in amount and phone fields** (`১২.৫`, `০১৭…`). Expected: the same paisa and phone as the web. Pinned in Task 2 via the fixture.

---

### Task 1: Scaffold the app, config and CI

**Files:**
- Create: `mobile/` via `flutter create --org com.apptriangle --project-name hisab360 --platforms android,ios mobile`
- Modify: `mobile/pubspec.yaml`, `mobile/android/app/build.gradle(.kts)` (`applicationId "com.apptriangle.hisab360"`, `minSdk = flutter.minSdkVersion (24)`), `mobile/android/app/src/main/AndroidManifest.xml` (`android:label="HISAB360"`, `INTERNET` permission)
- Create: `mobile/env/dev.json`, `mobile/env/prod.json`, `mobile/lib/core/config.dart`, `mobile/analysis_options.yaml` (flutter_lints + `prefer_const_constructors`), `.github/workflows/mobile.yml`
- Test: `mobile/test/config_test.dart`

**Interfaces:**
- Produces: `class AppConfig { static const String apiBase; }` = `String.fromEnvironment('API_BASE', defaultValue: 'https://hisab.apptriangle.com')`.

- [ ] **Step 1: Run `flutter create`** as above, then add the dependencies from the Tech Stack with `flutter pub add`. Delete the counter demo and its test.
- [ ] **Step 2: Write the failing test** `config_test.dart`: `expect(AppConfig.apiBase, 'https://hisab.apptriangle.com')` with no define.
- [ ] **Step 3: Implement `config.dart`.** Set `applicationId`, `minSdk`, label and permission.
- [ ] **Step 4: Write `.github/workflows/mobile.yml`.** It runs on `pull_request` and `push` to non-`main` branches, for paths `mobile/**` and `docs/reference/fixtures/**`. Steps:
  - `subosito/flutter-action@v2` (flutter-version `3.47.9`)
  - `working-directory: mobile`
  - `flutter pub get` → `dart run build_runner build -d` → `flutter analyze` → `flutter test` → `flutter build apk --release --dart-define-from-file=env/prod.json`
  - upload the APK as an artifact

  No deploy steps.
- [ ] **Step 5: Verify.**
  - `cd mobile && flutter analyze && flutter test` → green.
  - `flutter build apk --debug --dart-define-from-file=env/dev.json` → succeeds.
  - `aapt dump badging build/app/outputs/flutter-apk/app-debug.apk | grep -E "package: name='com.apptriangle.hisab360'|application-label:'HISAB360'"` → 2 lines.
- [ ] **Step 6: Commit** `git add mobile .github/workflows/mobile.yml && git commit -m "feat(mobile): scaffold HISAB360 Flutter app with env config and CI"`

### Task 2: Money, digits and Dhaka dates

**Files:**
- Create: `mobile/lib/core/money.dart`, `mobile/test/support/fixture.dart`
- Test: `mobile/test/core/money_test.dart`

**Interfaces:**
- Produces (ported from `src/features/foundations/money.ts`):
  - `enum Digits { bn, en }`
  - `String normalizeDigits(String v)`
  - `String phoneDigits(String v)` (max 11 chars)
  - `bool phoneOk(String v)`
  - `int toPaisa(String v)`, which throws `FormatException('সঠিক টাকা লিখুন')`
  - `String formatNumber(num v, Digits d)`
  - `String taka(int paisa, Digits d)` → `'৳ ' + formatNumber(paisa / 100, d)`
  - `String dhakaToday({DateTime? now})` → `yyyy-MM-dd`
  - `String dhakaDay(DateTime at)`
  - `bool inDhakaWindow(DateTime at, String range, {DateTime? now})`
  - `bool inDateSpan(DateTime at, String from, String to)`
  - `bool matchesQuery(String query, List<Object?> parts)`
- Produces: `Map<String, dynamic> loadFixture()` in `test/support/fixture.dart`, reading `../docs/reference/fixtures/parity-cases.json`.

- [ ] **Step 1: Write the failing test.** `money_test.dart` loops over the fixture sections `toPaisa`, `taka`, `phoneOk`, `matchesQuery` and `inDhakaWindow` (passing `now: DateTime.parse(fixture['now'])`) and asserts each `out` (or `throwsFormatException` for `error: true`). Add the explicit case `dhakaToday(now: DateTime.utc(2026,12,23,18,30))` == `'2026-12-24'`.
- [ ] **Step 2: Run it and see it fail.** `flutter test test/core/money_test.dart` → compile error, `money.dart` is missing.
- [ ] **Step 3: Implement `money.dart`.**
  - `formatNumber` is hand-written, not `intl`: up to 2 fraction digits with trailing zeros dropped, Indian grouping (last 3 digits, then groups of 2), a leading `-` for negatives, and `০-৯` mapping when `Digits.bn`. This makes the output match the web's `Intl.NumberFormat('bn-BD'|'en-IN')` byte for byte.
  - Dhaka = `toUtc().add(const Duration(hours: 6))`.
- [ ] **Step 4: Run** `flutter test test/core/money_test.dart` → PASS for every fixture case.
- [ ] **Step 5: Commit** `git add mobile/lib/core/money.dart mobile/test && git commit -m "feat(mobile): money/digits/date helpers matching web via parity fixture"`

### Task 3: Local database and outbox writers

**Files:**
- Create: `mobile/lib/core/ids.dart`, `mobile/lib/core/db/database.dart` (+ generated `database.g.dart`), `mobile/lib/core/db/local_store.dart`, `mobile/lib/core/pockets.dart`
- Test: `mobile/test/core/local_store_test.dart`

**Interfaces:**
- Produces: `String newId()` (uuid v4).
- Produces: `class Pocket { final String id, nameBn, color; }` and `const List<Pocket> seedPockets`, in web order and colour keys exactly as in `db.ts` `seedPockets`:
  - CASH হাতে নগদ cash
  - BKASH বিকাশ bkash
  - NAGAD নগদ nagad
  - ROCKET রকেট rocket
  - FLEXI ফ্লেক্সিলোড flexi
  - PHARMA ফার্মেসি pharma
  - MOBILE মোবাইল mobile
- Produces: drift `AppDatabase`. Table names and columns are the Dexie field names in snake_case. Data classes:
  - `TxnRow` (table `transactions`): id, txn_type, amount_paisa, date, status, created_at, updated_at, device_id, synced, version, deleted, void_reason?, phone, party, writer
  - `LegRow` (`txn_legs`): id, txn_id, pocket_id, amount_paisa
  - `PersonRow` (`people`): id, name, phone, writer, created_at, synced
  - `LoanRow` (`loans`): id, person_id, direction, principal_paisa, pocket_id, opened_at, due_at?, status, synced, writer
  - `LoanEventRow` (`loan_events`): id, loan_id, type, amount_paisa, at, note?, synced, writer
  - `SessionRow` (`session`, single row id `main`): role, user_id, shop_id, name, phone, shop_name, device_id
  - `SettingsRow` (`settings`, id `main`): shop_name, shop_id?, owner_name, digits, configured, cache_json?, updated_at

  `AppDatabase.memory()` is used for tests.
- Produces: `class LocalStore { LocalStore(AppDatabase db); }` with methods ported from `db.ts`/`sync.ts`. Each multi-row write runs in one `db.transaction`. The writer is `session.name.trim()`; the party is looked up as `people` row → cached people in `cache_json` → fallback, as in `partyName`.
  - `Future<String> queueEntry({required String txnType, required String pocketId, required int amountPaisa, String? pocketTo, String phone = '', String party = ''})`
  - `Future<String> queuePerson(String name, String phone)`
  - `Future<String> queueLoan({required String personId, required String direction, required int principalPaisa, required String pocketId, int? dueAt})`
  - `Future<void> queueRepayment({required String loanId, required int amountPaisa, required String pocketId, required String direction})`
  - `Future<String> saveOpening(Map<String, int> amounts, String shopName)`
  - `Future<bool> undoOpeningLocal(String id)`: true = the txn was still local and is now deleted, with `configured=false`; false = the caller must POST `/api/transactions/{id}/void`
  - `Future<int> countPending()`
  - `Future<SessionRow?> session()`, `Future<void> saveSession(SessionRow s)`, `Future<void> clearSession()`
  - `Future<SettingsRow> settings()`, `Future<void> updateSettings(<drift companion of the settings table> c)`
  - `Future<LocalSnapshot> snapshot()`
  - `Stream<void> changes()` (fires on any outbox/session/settings change)
- Produces: `class LocalSnapshot { List<String> pocketIds; List<TxnRow> transactions; List<LegRow> legs; List<LoanRow> loans; List<LoanEventRow> events; List<PersonRow> people; }`

- [ ] **Step 1: Write the failing tests** in `local_store_test.dart`:
  - `queueEntry CASH_OUT writes one leg with negative amount`: legs == `[(CASH, -50000)]`, txn date == `dhakaToday()`, `synced == false`, `status == 'active'`.
  - `queueEntry with pocketTo writes -amount and +amount legs`.
  - `queueLoan lend writes loan, open event, LEND txn and leg -principal`: 1/1/1/1 rows, party == the person's name.
  - `queueLoan is atomic`: make the person lookup succeed and the leg insert fail (a duplicate id via a seeded leg row with the same id generator stubbed). Afterwards `countPending()` is unchanged.
  - `queueRepayment borrow writes REPAY_OUT and leg -amount`.
  - `saveOpening sets configured and writes one leg per pocket`; `undoOpeningLocal` → true, and the rows are gone.
  - `countPending counts txns + people + loans + loan_events` (not legs), as in `sync.ts`.
- [ ] **Step 2: Run them and see them fail.** `flutter test test/core/local_store_test.dart` → compile errors.
- [ ] **Step 3: Implement the tables, `dart run build_runner build -d`, then `LocalStore`.** For in-memory tests on Windows, `NativeDatabase.memory()` needs a SQLite library. Use `sqlite3` ≥3 (bundled through build hooks). If loading still fails, follow drift's "testing on desktop" guide and record the fix in `docs/mobile/HISAB360.md`.
- [ ] **Step 4: Run** → PASS.
- [ ] **Step 5: Commit** `git add mobile && git commit -m "feat(mobile): drift outbox store with web-identical writers"`

### Task 4: API client and models

**Files:**
- Create: `mobile/lib/core/api/api_error.dart`, `mobile/lib/core/api/models.dart`, `mobile/lib/core/api/hisab_api.dart`, `mobile/lib/core/auth/token_store.dart`
- Test: `mobile/test/core/hisab_api_test.dart`

**Interfaces:**
- Produces: `class ApiError implements Exception { final int status; final String code; }`. `code` = the response body `error`, or `'failed'`. Network or timeout gives `status 0, code 'network'`.
- Produces: `abstract class TokenStore { Future<String?> read(); Future<void> write(String t); Future<void> clear(); }`, with `SecureTokenStore` (flutter_secure_storage key `hisab_token`) and `MemoryTokenStore` (tests).
- Produces: models with `fromJson`/`toJson`, using the API's snake_case keys. Shapes are from `docs/api/openapi.yaml`:
  - `LoginResult{token, role, userId, shopId, name, shopName}`
  - `Balances{pockets Map<String,int>, lendOpen, borrowOpen, lendCount, borrowCount, configured}`
  - `TodayTotals{salePaisa, cashOutPaisa, lendPaisa, borrowPaisa, txnCount}`
  - `CachedPerson{id, name, phone, writer}`
  - `CachedLoanEvent{id, type, amountPaisa, at, writer}`
  - `CachedLoan{id, personId, personName, direction, principalPaisa, remainingPaisa, pocketId, openedAt, dueAt?, closedAt?, status, writer, events}`
  - `LedgerCache{pockets, today, lendOpen, borrowOpen, lendCount, borrowCount, configured, people, loans}`. Its JSON is identical to the web's `LedgerCache`.
  - `SyncPayload{deviceId, transactions, legs, people, loans, loanEvents}`
  - `Accepted{transactions, legs, people, loans, loanEvents}` (List<String> each)
  - `Rejection{id, reason}`
  - `SyncResponse{accepted, rejected}`
  - `Me{id, shopId, name, phone, role, shopName, pin}`
  - `StaffActivity`, `StaffMember` (fields as in `Employees.tsx`)
  - `ReportLine{id, txnType, amountPaisa, createdAt, actor, pocketId, phone, party}`
  - `ReportDay{date, lines}`
  - `AppVersion{minBuild, latestBuild, storeUrl}`
- Produces: `class HisabApi { HisabApi(Dio dio, TokenStore tokens, {void Function()? onUnauthorized}); }`. It adds `Authorization: Bearer <token>` when a token exists. `onUnauthorized` fires on a 401 from any call except `login`. Methods:
  - `login(String phone, String pin)`, which writes the token
  - `logout()`, which clears the token even when the request fails
  - `me()`
  - `checkPin(String pin)`
  - `balances()`
  - `today()`
  - `people()`
  - `loans()`
  - `employees()`
  - `reportDays({String range = '7', String kind = '', String pocket = '', String? from, String? to})`
  - `sync(SyncPayload p)`
  - `changePin(String current, String next)`
  - `setOwnPhone(String)`
  - `setOwnName(String)`
  - `renameShop(String)`
  - `addEmployee({name, phone, pin})`
  - `setEmployeePin(String id, String pin)` → `String`
  - `setEmployeePhone(String id, String phone)`
  - `voidTransaction(String id)`
  - `appVersion()`

- [ ] **Step 1: Write the failing tests** with `http_mock_adapter`:
  - `login posts {phone,pin} and stores token`
  - `requests carry Bearer token`
  - `401 on balances calls onUnauthorized`
  - `401 on login does not call onUnauthorized and throws ApiError(401,'bad_login')`
  - `409 maps to ApiError(409,'phone_taken')`
  - `connection error maps to ApiError(0,'network')`
  - `LedgerCache round-trips the web JSON`, using the `base` object of the fixture's first `mergeLedger` case
- [ ] **Step 2: Run them and see them fail.**
- [ ] **Step 3: Implement.** Dio `connectTimeout` 10s, `receiveTimeout` 20s, base URL `AppConfig.apiBase`.
- [ ] **Step 4: Run** → PASS.
- [ ] **Step 5: Commit** `git add mobile && git commit -m "feat(mobile): typed API client with bearer auth and error mapping"`

### Task 5: Ledger merge (balances shown on screen)

**Files:**
- Create: `mobile/lib/core/ledger/ledger_view.dart`
- Test: `mobile/test/core/ledger_view_test.dart`

**Interfaces:**
- Consumes: `LedgerCache`, `CachedLoan` (Task 4); `LocalSnapshot`, `LoanRow`, `LoanEventRow` (Task 3).
- Produces (ported from `ledger-view.ts`, `money.ts` `balances`, and `Reports.tsx` `dharPaisa`):
  - `class LedgerView { Map<String,int> totals; TodayTotals today; int lendOpen, borrowOpen, lendCount, borrowCount; bool configured; }`
  - `TodayTotals localToday(List<TxnRow> txns, {String? today})`
  - `LedgerView mergeLedger(LedgerCache? base, LocalSnapshot local)`
  - `List<LoanView> loansWithPending(List<CachedLoan>? cached, List<LoanRow> localLoans, List<LoanEventRow> events, Map<String,String> names)`, where `LoanView` = `CachedLoan` fields + `bool pending`
  - `DharTotals dharPaisa(List<({String txnType, int amountPaisa})> items)`, where `DharTotals{given, taken, backIn, backOut}`

- [ ] **Step 1: Write the failing test.** It runs every fixture `mergeLedger` and `dharPaisa` case. A helper in `test/support/fixture.dart` converts the fixture JSON into `LocalSnapshot`/`LedgerCache`. It also ports the two cases in `src/features/foundations/ledger-view.test.ts` as named tests.
- [ ] **Step 2: Run it and see it fail.**
- [ ] **Step 3: Implement**, line for line from `ledger-view.ts`. `localToday` compares `txn.date` against `dhakaToday()`.
- [ ] **Step 4: Run** → PASS.
- [ ] **Step 5: Commit** `git add mobile && git commit -m "feat(mobile): ledger merge identical to web (fixture-proven)"`

### Task 6: Sync engine

**Files:**
- Create: `mobile/lib/core/sync/sync_engine.dart`
- Test: `mobile/test/core/sync_engine_test.dart`

**Interfaces:**
- Consumes: `LocalStore` (Task 3); `HisabApi`, `SyncPayload`, `SyncResponse`, `LedgerCache` (Task 4).
- Produces: `class SyncEngine { SyncEngine({required LocalStore store, required HisabApi api}); }` with:
  - `Future<SyncPayload> buildOutbox()`, with field mapping exactly as `buildOutbox` in `sync.ts`
  - `Future<SyncOutcome> syncPending()`, where `SyncOutcome{int pending; List<Rejection> rejected}`. It is single-flight: concurrent callers await the same in-flight Future.
  - `Future<LedgerCache> refresh()`, which saves `cache_json` and sets `configured=true` when `balances.configured`

  The purge rule is exactly as in `sync.ts`. `blocked` = the ids rejected with `admin_only`. Then delete:
  - transactions: accepted ids + blocked
  - legs: accepted legs + legs whose `txn_id` is in blocked
  - people: accepted people
  - loans: accepted loans
  - loan_events: accepted events + blocked

  Every other rejection stays. An empty outbox sends no request.

- [ ] **Step 1: Write the failing tests** (with `mocktail` mocks of `HisabApi`):
  - `empty outbox sends nothing`
  - `accepted rows are purged, over_balance rows stay` (pending after == 1)
  - `admin_only txn is purged with its legs`
  - `admin_only repayment event id is purged from loan_events`
  - `single-flight`: two concurrent `syncPending()` calls → `api.sync` called once, and both get identical outcomes
  - `network error leaves outbox intact and rethrows ApiError(0,'network')`
  - `refresh keeps previous people/loans when /api/people fails`
  - `refresh sets configured when server says configured`
- [ ] **Step 2: Run them and see them fail.**
- [ ] **Step 3: Implement.**
- [ ] **Step 4: Run** → PASS.
- [ ] **Step 5: Commit** `git add mobile && git commit -m "feat(mobile): sync engine with web purge rules and single-flight"`

### Task 7: Theme, fonts, pocket marks, keypad and saved popup

**Files:**
- Create: `scripts/export-pocket-svgs.mjs` (in the web root; uses the web's `node_modules`)
- Create: `mobile/assets/pockets/{cash,bkash,nagad,rocket,flexi,pharma,mobile}.svg`, `mobile/assets/fonts/` (Hind Siliguri 400/500/600/700 TTF, Noto Sans Bengali variable TTF, `OFL.txt` for each), `mobile/lib/core/theme/hisab_colors.dart`, `mobile/lib/core/theme/hisab_theme.dart`, `mobile/lib/core/widgets/pocket_mark.dart`, `mobile/lib/core/widgets/keypad.dart`, `mobile/lib/core/widgets/saved_popup.dart`
- Test: `mobile/test/widgets/keypad_test.dart`, `mobile/test/widgets/saved_popup_test.dart`

**Interfaces:**
- Produces: `HisabColors`, with one `static const Color` per custom property in `src/styles.css` `:root` (the names in camelCase, e.g. `--primary` → `primary`, `--bkash` → `bkash`). `ThemeData hisabTheme()`: font family `NotoSansBengali` with fallback `HindSiliguri`, radii from `--radius`.
- Produces: `PocketMark({required String pocketId, double size = 28})`. It renders the SVG for that pocket id; unknown ids get `cash`, as in `PocketMark.tsx`. Lucide marks are tinted with the current icon colour.
- Produces: `Keypad({required String value, required ValueChanged<String> onChanged, bool pin = false, Digits digits = Digits.bn, int? max, List<int>? quick})`. Behaviour from `Keypad.tsx`:
  - The quick-add row is `[100, 500, 1000, 5000]` unless `pin`, or `quick` is given.
  - The limit is `max ?? (pin ? 4 : 10)`.
  - The keys are 1–9, then `C` (clear), `0`, and ⌫ (delete one).
  - Quick-add sets `min(9999999999, int(value||0)+n)`.
- Produces: `Future<void> showSavedPopup(BuildContext c, {required String title, required String detail})`. It auto-closes after 2400 ms and has an `ঠিক আছে` button, as in `SavedPopup.tsx`.

- [ ] **Step 1: Write the export script.** It uses `react-dom/server` `renderToStaticMarkup(React.createElement(X))` for `Bkash`, `Nagad`, `Rocket` (`react-bangla-pay-icons`) and `Banknote`, `Smartphone` (flexi and mobile), `Pill` (`lucide-react`), and writes the files into `mobile/assets/pockets/`. Run `node scripts/export-pocket-svgs.mjs` → 7 files, each starting with `<svg`.
- [ ] **Step 2: Get the fonts** from `github.com/google/fonts` (`ofl/hindsiliguri/`, `ofl/notosansbengali/`) into `mobile/assets/fonts/` with their `OFL.txt`. Register them in `pubspec.yaml`.
- [ ] **Step 3: Write the failing widget tests.**
  - Keypad: `typing 1,2,3 gives "123"`; `pin mode stops at 4 digits and shows no quick-add`; `+৫০০ on "100" gives "600"`; `C clears`; `⌫ deletes one`; `digits bn shows ১`.
  - Saved popup: `closes itself after 2400ms` (pump `2400ms`) and `ঠিক আছে closes`.
- [ ] **Step 4: Run them and see them fail.**
- [ ] **Step 5: Implement** the colours (copied from `styles.css` `:root`), the theme, `PocketMark`, `Keypad` and `showSavedPopup`.
- [ ] **Step 6: Run** → PASS. Then do a visual check: a temporary `main()` that shows all 7 `PocketMark`s and the Keypad on an emulator, compared against `docs/reference/web-screens/11.jpg`. Remove the temporary code afterwards.
- [ ] **Step 7: Commit** `git add scripts/export-pocket-svgs.mjs mobile && git commit -m "feat(mobile): theme, Bangla fonts, real pocket marks, keypad, saved popup"`

### Task 8: App state, shell, router and update gate

**Files:**
- Create: `mobile/lib/core/providers.dart`, `mobile/lib/core/hisab_controller.dart`, `mobile/lib/features/shell/app_shell.dart`, `mobile/lib/features/shell/page_chrome.dart`, `mobile/lib/features/shell/placeholder_page.dart`, `mobile/lib/core/update/version_gate.dart`, `mobile/lib/app.dart`, `mobile/lib/main.dart`
- Test: `mobile/test/core/hisab_controller_test.dart`, `mobile/test/widgets/app_shell_test.dart`, `mobile/test/widgets/version_gate_test.dart`

**Interfaces:**
- Consumes: Tasks 2–7.
- Produces providers: `databaseProvider`, `localStoreProvider`, `tokenStoreProvider`, `hisabApiProvider`, `syncEngineProvider`, `onlineProvider` (`StreamProvider<bool>` from connectivity_plus), `hisabControllerProvider` (`NotifierProvider<HisabController, HisabState>`).
- Produces: `class HisabState { bool ready, online, serverOk, authed; int pending; LedgerView view; String? role; String userName, shopName; Digits digits; bool configured; SettingsRow? settings; }`
  - `configured = view.configured || settings.configured`
  - `shopName = session.shop_name || settings.shop_name || 'আমার দোকান'`
- Produces: `HisabController.syncNow()`, ported from `Provider.tsx` `syncNow`:
  - when offline → recount, `serverOk=false`
  - otherwise `syncPending()`, then `refresh()` if a token exists, then `serverOk=true`
  - on error → recount, `serverOk=false`

  Timers: on start; when `online` becomes true; every 15 s while online and authed. The view is `mergeLedger(cache, snapshot)`, recomputed on `store.changes()`.
- Produces: `pageTitleProvider` (`StateProvider<String>`) and `pageBackProvider` (`StateProvider<VoidCallback?>`). These are the Flutter version of `usePageTitle` and `usePageBack` in `Shell.tsx`. Android system back calls `pageBackProvider` when it is set, otherwise the normal router pop.
- Produces: routes `/`, `/entry`, `/people`, `/reports` (query `pocket`, `kind`, `range`), `/settings`, `/employees`. Each uses `PlaceholderPage(title)` until Plan 3.
- Produces: `VersionGate({required Widget child})`. It calls `appVersion()` once when online. If the build is below `minBuild`, it shows a full screen with `নতুন আপডেট আছে` and a button `আপডেট করুন` that opens `storeUrl`. If the build is below `latestBuild`, it shows a shell banner with the same text and button. If the call fails, the app is not blocked.

- [ ] **Step 1: Write the failing tests.**
  - Controller:
    - `offline syncNow sets serverOk=false and keeps pending`
    - `online syncNow syncs then refreshes`
    - `15s timer triggers sync while online` (fake async)
    - `view adds local CASH_IN to cached CASH`
  - Shell:
    - the 5 bottom items `হোম`, `নতুন হিসাব`, `খাতা`, `রিপোর্ট`, `সেটিংস`
    - the title and subtitle per route, from `Shell.tsx` `pageTitle`/`pageNote`, including the employee variants on `/` and `/reports`
    - the status suffix `অফলাইন · ফোনে ২` when offline with 2 pending, and `সার্ভার ধীর` when `serverOk=false` with 0 pending (from Shell.tsx's `link` logic)
    - the name chip shows the first letter and the name; tapping it shows `লগ আউট`
    - a set `pageBackProvider` shows the back arrow
  - Version gate: `below min blocks`, `below latest shows banner`, `error does not block`.
- [ ] **Step 2: Run them and see them fail.**
- [ ] **Step 3: Implement.** Use `package_info_plus` `buildNumber` for the version comparison.
- [ ] **Step 4: Run** → PASS.
- [ ] **Step 5: Commit** `git add mobile && git commit -m "feat(mobile): app state controller, web-identical shell, router, update gate"`

### Task 9: Login, session and logout

**Files:**
- Create: `mobile/lib/features/auth/login_screen.dart`, `mobile/lib/features/auth/session_gate.dart`
- Modify: `mobile/lib/app.dart` (wrap the router in `VersionGate(SessionGate(...))`), `mobile/lib/core/providers.dart` (wire `onUnauthorized` → `store.clearSession()` + `tokens.clear()`)
- Test: `mobile/test/widgets/login_screen_test.dart`, `mobile/test/core/session_flow_test.dart`

**Interfaces:**
- Consumes: `HisabApi.login`, `LocalStore.saveSession`/`clearSession`/`updateSettings`, `Keypad`, `HisabController`.
- Produces: `SessionGate({required Widget child})`, which shows `LoginScreen` when there is no session row. `LoginScreen` is ported from `Login.tsx`:
  - The copy: title `আমার হিসাব`, lead `ফোন নম্বর লিখুন, তারপর পিন`, labels `ফোন` and `পিন`, phone placeholder `যেমন ০১৭১১০০০০০০`, PIN hint `৪ সংখ্যার পিন`, button `ঢুকুন`.
  - The keypad starts on phone and switches to PIN at 11 digits.
  - It submits automatically when the PIN reaches 4 digits.
  - The error texts are `আগে ফোন নম্বর লিখুন`, `ফোন নম্বর ১১ সংখ্যা, ০১ দিয়ে`, `ঢুকতে ইন্টারনেট লাগবে` and `পিন মিলেনি` (401), with `সেভ হয়নি। আবার চেষ্টা করুন।` for anything else.
  - After a wrong PIN, it shakes and clears the PIN after 650 ms.
  - On success it saves the session with a new `device_id` (`newId()`), and updates settings `shop_name`/`shop_id`, plus `owner_name` when admin.
- Produces: `Future<void> logout(WidgetRef ref)`. It calls `api.logout()` and ignores errors, then `store.clearSession()`. The outbox is kept. It is wired to the name chip's `লগ আউট`.

- [ ] **Step 1: Write the failing tests.**
  - Login:
    - `11 phone digits moves to pin pad`
    - `4th pin digit submits once`
    - `401 shows পিন মিলেনি and clears pin after 650ms`
    - `offline shows ঢুকতে ইন্টারনেট লাগবে and does not call api`
    - `success saves session and shows shell`
  - Session flow:
    - `logout clears session but keeps outbox`
    - `401 from balances returns to login and outbox survives; after re-login syncPending sends the same txn ids`
- [ ] **Step 2: Run them and see them fail.**
- [ ] **Step 3: Implement.**
- [ ] **Step 4: Run** `flutter analyze && flutter test` → all green.
- [ ] **Step 5: Test manually on a device** against the local backend:
  - `docker compose up -d` in the web root (with `.env` `OPENING_PHONE`/`OPENING_PIN` set)
  - `flutter run --dart-define-from-file=env/dev.json`
  - log in with the opening owner; the shell shows the shop name; logout returns to login
  - the backend log shows `/api/balances` and `/api/today` with Bearer auth

  Record the result in the commit message body.
- [ ] **Step 6: Commit** `git add mobile && git commit -m "feat(mobile): login, session gate and logout matching web"`

---

**Next:** Plan 3 (screens: হোম, নতুন হিসাব, খাতা, রিপোর্ট, সেটিংস, কর্মচারী; parity checklist; signing; Play internal release) is written after this plan lands, against the real interfaces built here.
