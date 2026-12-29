# HISAB360 parity checklist

Written 2026-12-24. True for the web at commit `96efaa4` (branch `hisab360`).

Every behaviour of the web app that HISAB360 must match, grouped by the SRS requirement IDs (`docs/product/SRS.md` §1). This is the acceptance list for the app (spec §5, §8 step 5).

How to read it:
- **Web source** is the file and line in `src/features/` that defines the behaviour. Quoted copy must match word for word.
- **Mobile proof** is the test that pins the behaviour in `mobile/test/` (`file › test name`). `manual` means it is checked by hand on a real phone, side by side with the web (Plan 3 Task 14). `N/A` means the behaviour is not ported, with the reason.
- `[ ]` is open, and `[x]` is proven by the named test or the manual check.
- **Status (2026-12-25, Plan 3 Task 14):** every row is proven by a test, marked N/A, or checked by hand on a real phone (MAN-01..03).
- Allowed differences: KI-10, KI-12 and KI-13 (visual fixes, spec §7.4), FR-AUTH-06/07 (mobile-only), and the double-tap guard on save buttons (Plan 3 Global Constraints). Everything else must match.

## FR-AUTH — Login and session

| | ID | Behaviour | Web source | Mobile proof |
|---|---|---|---|---|
| [x] | AUTH-01a | Copy: `আমার হিসাব`, `ফোন নম্বর লিখুন, তারপর পিন`, `ফোন`, `পিন`, `যেমন ০১৭১১০০০০০০`, `৪ সংখ্যার পিন`, `ঢুকুন` | foundations/Login.tsx:113 | login_screen_test › shows the web copy |
| [x] | AUTH-01b | The keypad switches to the PIN after 11 phone digits | foundations/Login.tsx | login_screen_test › 11 phone digits moves to pin pad |
| [x] | AUTH-01c | The 4th PIN digit submits, once | foundations/Login.tsx | login_screen_test › 4th pin digit submits once |
| [x] | AUTH-01d | A PIN before a valid phone asks for the phone | foundations/Login.tsx | login_screen_test › a pin before a valid phone asks for the phone |
| [x] | AUTH-02 | Offline: `ঢুকতে ইন্টারনেট লাগবে`, no request | foundations/Login.tsx:41 | login_screen_test › offline shows ঢুকতে ইন্টারনেট লাগবে and does not call api |
| [x] | AUTH-03 | A 401 shows `পিন মিলেনি`, shakes, and clears the PIN after 650 ms. Other failures show `সেভ হয়নি। আবার চেষ্টা করুন।` | foundations/Login.tsx:12, :55 | login_screen_test › 401 shows পিন মিলেনি and clears pin after 650ms; › other failures show the generic error |
| [x] | AUTH-04 | Success saves the session with a new device id and the settings shop/owner names, then shows the shell | foundations/Login.tsx:44 | login_screen_test › success saves session, token and settings; › success shows the shell |
| [x] | AUTH-05 | Logout ignores failures, deletes the session, keeps the outbox | foundations/Shell.tsx:52 | session_flow_test › logout clears session but keeps outbox; › logout works offline |
| [x] | AUTH-06 | [mobile] A 401 shows login; the outbox survives and syncs after re-login | — | session_flow_test › 401 from balances returns to login… |
| [x] | AUTH-07 | [mobile] The token is in secure storage only | — | hisab_api_test › login posts {phone,pin} and stores token |

## FR-HOME — হোম (Plan 3 Task 2)

| | ID | Behaviour | Web source | Mobile proof |
|---|---|---|---|---|
| [x] | HOME-01 | Owner: `ব্যালেন্স দেখুন` shows the total of all pockets 460 ms after a tap. A second tap hides it. Reduced motion toggles at once | home/Home.tsx:20–25, :29 | home_screen_test › balance shows total 460ms after tap and hides on second tap |
| [x] | HOME-02a | Owner: 4 pocket circles (হাতে নগদ, বিকাশ, নগদ, রকেট) with amounts | home/Home.tsx:29 | home_screen_test › আরো দেখুন reveals the other pockets and ধার… (4 circles before folding) |
| [x] | HOME-02b | `আরো দেখুন` / `কম দেখুন` folds in ফ্লেক্সিলোড, ফার্মেসি, মোবাইল, `ধার দিয়েছি`, `ধার নিয়েছি` | home/Home.tsx:29 | home_screen_test › আরো দেখুন reveals the other pockets and ধার; label becomes কম দেখুন |
| [x] | HOME-02c | A pocket tap opens `/reports?pocket=<ID>&kind=&range=all`. ধার taps open `kind=LEND/BORROW&range=all` | home/Home.tsx:29 | home_screen_test › pocket, ধার and today-band taps open the focused report URLs |
| [x] | HOME-03 | Today band: `আজ ঢুকেছে`, `আজ বের হয়েছে`, `আজ ধার দিয়েছি`, `আজ ধার নিয়েছি`. The ধার items open `range=today` | home/Home.tsx:30 | home_screen_test › today band shows the merged today totals; › pocket, ধার and today-band taps… |
| [x] | HOME-03b | `আজকের খাতা`: `Nটি সার্ভারে যায়নি`; heading `শুরুর হিসাব সেভ হয়েছে` / `নতুন খাতা, নতুন শুরু`; text `অনলাইনে এলে ফোনের কপি মুছে যাবে` / `আজকের হিসাব সার্ভারে` / `আপনার পকেটে এখন কত টাকা আছে?` | home/Home.tsx:31 | home_screen_test › recent card text for a new shop; › …for a configured shop; › …with a pending entry |
| [x] | HOME-04 | `শুরুর হিসাব` only for an owner of an unconfigured shop | home/Home.tsx:17, :31 | home_screen_test › recent card text for a configured shop; no শুরুর হিসাব; › staff never gets শুরুর হিসাব |
| [x] | HOME-05 | Staff: only the `নতুন হিসাব` button | home/Home.tsx:28 | home_screen_test › staff sees only নতুন হিসাব |
| [x] | HOME-08 | Owner backup reminder: never / over 7 days; none when recent or for staff; ব্যাকআপ নিন → সেটিংস (BR-41) | home/BackupReminder.tsx | backup_test › home reminds the owner when never taken…; › home says when it is over 7 days old…; › no reminder after a recent backup…; › staff home has no reminder |
| [x] | HOME-06 | `৳ ••••` when hidden | home/Home.tsx:16 | N/A (KI-14: hide-balance has no toggle and is always off) |
| [x] | HOME-07 | The screen follows local writes and syncs without reopening | foundations/Provider.tsx (useLiveQuery) | home_screen_test › home updates when a pending entry is written |

## FR-OPEN — শুরুর হিসাব (Plan 3 Task 2)

| | ID | Behaviour | Web source | Mobile proof |
|---|---|---|---|---|
| [x] | OPEN-01a | Choosing a pocket shows its saved draft. `মোট` is shown. The web's keypad quick-adds 500, 1000, 2000, 5000, 10000, 20000; HISAB360 keeps 500, 1000, 5000 in one row (2026-12-29, so the sheet fits one screen) | foundations/OpeningWizard.tsx:21, :51 | opening_wizard_test › amounts per pocket and মোট; › choosing a pocket restores its draft |
| [x] | OPEN-04 | [mobile] One screen: the chosen pocket big, all seven in a grid with their amounts, `পরবর্তী পকেট` walks to the next pocket (2026-12-29) | — | opening_layout_test (all 5) |
| [x] | OPEN-01b | `সেভ করুন` → PIN step (`পিন দিন`, `পিছনে`) | foundations/OpeningWizard.tsx:30 | opening_wizard_test › PIN step and পিছনে |
| [x] | OPEN-01c | Errors: `৪ সংখ্যার পিন দিন।`; `bad_pin` → `পিন মিলেনি। আগের পিন দিন।` and the PIN is cleared; anything else → `সেভ হয়নি। আবার চেষ্টা করুন।` | foundations/OpeningWizard.tsx:31 | opening_wizard_test › short PIN message; › bad_pin clears PIN with its message; › offline shows সেভ হয়নি… |
| [x] | OPEN-02 | Writes one OPENING with a leg per pocket and marks the shop configured, then syncs | foundations/OpeningWizard.tsx:31; db.ts saveOpening | opening_wizard_test › success writes one OPENING with a leg per pocket, closes, shows undo for 10s |
| [x] | OPEN-03 | `সেভ হয়েছে` + `ফিরিয়ে নিন` for 10 s (owner). It deletes locally if not synced, otherwise voids. It then reopens the wizard. Failure → `ফিরিয়ে নেওয়া যায়নি। আবার চেষ্টা করুন।` | home/Home.tsx:19, :33; sync.ts:79 | opening_wizard_test › undo before sync deletes locally and reopens wizard; › undo after sync posts void; › undo failure message |

## FR-ENTRY — নতুন হিসাব (Plan 3 Task 3)

| | ID | Behaviour | Web source | Mobile proof |
|---|---|---|---|---|
| [x] | ENTRY-01 | `টাকা ঢুকেছে` / `টাকা বের হয়েছে`; 7 pockets; default হাতে নগদ | entry/Entry.tsx:10 | entry_screen_test › defaults to টাকা ঢুকেছে and হাতে নগদ |
| [x] | ENTRY-02 | Validation order and messages (BR-13) | entry/Entry.tsx:35 | entry_logic_test › problems come in web order, earlier problems win; entry_screen_test › cash out above total balance is refused |
| [x] | ENTRY-03 | PHARMA asks for a medicine name and quantity, MOBILE for a phone model, neither for a phone. The party is `item × qty` or the model | entry/Entry.tsx:29, :32 | entry_logic_test › party for pharmacy, mobile and others; entry_screen_test › pharmacy and mobile hide the phone field, pharmacy summary shows medicine and quantity, saves the party |
| [x] | ENTRY-04a | `পরবর্তী` → summary (`৳N` with no space, the rows). Back returns | entry/Entry.tsx:33, :105 | entry_screen_test › পরবর্তী shows the summary; back returns |
| [x] | ENTRY-04b | `সেভ করুন` writes the entry, resets the form, shows `হিসাব সেভ হয়েছে` / `kind · pocket · taka`, and syncs | entry/Entry.tsx:52 | entry_screen_test › save writes one CASH_IN with its leg, resets, shows the popup and syncs; double tap saves once; Bangla digits typed in phone and amount |
| [x] | ENTRY-05 | `ব্যবহারযোগ্য ব্যালেন্স: ৳ …` is the total of all pockets | entry/Entry.tsx:101 | entry_screen_test › ব্যবহারযোগ্য ব্যালেন্স shows the total of all pockets |
| [x] | ENTRY-06 | The entry date is today in Dhaka (the web uses the device date, KI-06) | db.ts queueEntry | local_store_test › queueEntry CASH_IN writes a positive leg; entry_screen_test › save writes one CASH_IN … (date = dhakaToday) |
| [x] | ENTRY-07 | No edit or delete of a saved entry (KI-11) | — | inspection: no edit or void anywhere in the app; report cards (report_cards.dart) and khata detail have no edit/delete action |
| [x] | ENTRY-08 | Field order: ধরন, পকেট, টাকার পরিমাণ (+ balance), ফোন / ওষুধ / মোবাইল, তথ্য (ADR-0016) | entry/Entry.tsx:82 | entry_screen_test › fields go পকেট, then টাকার পরিমাণ, then ফোন; entry-order.test |

## FR-KHATA — খাতা (Plan 3 Tasks 4–6)

| | ID | Behaviour | Web source | Mobile proof |
|---|---|---|---|---|
| [x] | KHATA-01 | Tabs `নতুন লিখি` (default) / `খাতা দেখি` | people/People.tsx:154 | khata_compose_test › tabs default to নতুন লিখি |
| [x] | KHATA-02 | `নতুন মানুষ`: an empty name is ignored; a bad phone → `ফোন নম্বর ১১ সংখ্যা, ০১ দিয়ে`; saving selects the person, shows `খাতায় যোগ হয়েছে`, syncs | people/People.tsx:73 | khata_compose_test › new person: empty name ignored, bad phone message, success selects and shows popup |
| [x] | KHATA-03a | Way `ধার দিয়েছি` / `ধার নিয়েছি`. Pockets have no ফার্মেসি or মোবাইল, and no ফ্লেক্সিলোড for a borrow (a FLEXI pick moves to cash) | people/People.tsx:166 | khata_compose_test › borrow hides ফ্লেক্সিলোড and moves a FLEXI pick to cash; khata_logic_test › loan pockets for lend and borrow |
| [x] | KHATA-03b | The person dropdown (`নাম বেছে নিন`) + `নতুন নাম`. The due date defaults to tomorrow in Dhaka | people/People.tsx:21 | khata_compose_test › due date defaults to tomorrow in Dhaka and can be cleared; new person … selects |
| [x] | KHATA-03c | Review order: `সঠিক টাকা লিখুন`, `আগে নাম বেছে নিন`, `টাকার পরিমাণ দিন`, lend above total. Summary rows | people/People.tsx:86 | khata_compose_test › loan review errors in web order, summary rows |
| [x] | KHATA-04 | Saving writes the loan, open event, txn and leg atomically, switches to খাতা দেখি, shows `ধার সেভ হয়েছে`, syncs | people/People.tsx:95 | local_store_test › queueLoan is atomic; khata_compose_test › save writes loan, open event, txn and leg; switches to খাতা দেখি; popup; double tap saves once |
| [x] | KHATA-05a | Person cards `name` / `phone or ফোন নেই · brief`. Empty → `এখনো কেউ নেই। নতুন লিখি খুলে নতুন নাম যোগ করুন।`; no match → `কিছু মেলেনি।` | people/People.tsx:146, :220 | khata_list_test › empty and no-match texts, no match says কিছু মেলেনি।, card shows phone or ফোন নেই and the brief |
| [x] | KHATA-05b | Search (`নাম, ফোন, টাকা`) and the filter sheet (সময়, ধরন, অবস্থা, dates; `দেখুন`, `সব মুছুন`) | people/People.tsx:130, :196 | khata_list_test › search toggle clears query, filter sheet: chips, dates, দেখুন, সব মুছুন only when on, button highlighted; khata_logic_test › way and state filters, date span overrides window, query … |
| [x] | KHATA-06 | Person detail: the title is the name, the subtitle `কার কাছে কত ধার` (KI-10 fix); loan facts and `যা হয়েছে` history | people/People.tsx:144, :198 | khata_list_test › opening a person sets the title, keeps the khata subtitle, back closes; detail facts and history labels |
| [x] | KHATA-07 | Owner: repay on a synced, not-closed loan, into the loan's pocket. `ফেরত সেভ হয়েছে` | people/People.tsx:109, :217 | khata_list_test › repay only for owner on open synced loans, staff see no repay row, repay writes REPAY_IN into the loan pocket and shows popup, a bad repay amount says ফেরত সেভ হয়নি, double tap saves once |
| [x] | KHATA-09 | Owner: মানুষ এডিট / মুছুন, ধার এডিট / মুছুন, ফেরত মুছুন, each বাতিল asked first with the web copy; refuses offline; no buttons for staff (BR-39) | people/PersonDetail.tsx, KhataEdit.tsx | khata_owner_test › মানুষ এডিট saves…; › মানুষ মুছুন names what goes…; › ধার এডিট: not below what was repaid…; › ধার মুছুন says its repayments go too; › ফেরত মুছুন asks, থাক keeps it; › offline: refused before sending; › staff see no এডিট or মুছুন; hisab_api_test › খাতা owner edit and বাতিল |
| [x] | KHATA-08 | Offline: cached and pending people and loans | people/People.tsx:51 | khata_data_test › offline uses cache plus pending people and loans, server error falls back to cache, pending person not duplicated once server has it, loan to a pending person shows the local name; fixture `loansWithPending` (web + Dart) |

## FR-REP — রিপোর্ট (Plan 3 Tasks 7–8)

| | ID | Behaviour | Web source | Mobile proof |
|---|---|---|---|---|
| [x] | REP-01 | Filters: range (আজ, ৭ দিন, ৩০ দিন, সব, custom dates), type, pocket. Default আজ (ADR-0015). `সব মুছুন` goes back to আজ | reports/Reports.tsx:30, :79 | reports_screen_test › default request is range=today, kind and pocket empty; › filter sheet chips, custom dates, সব মুছুন resets to আজ; reports-default.test; report_logic_test › range precedence and windows |
| [x] | REP-02 | Owner: `এই সময়ে` table with its hint; 13 stats in web order, ধার net of repayments | reports/Reports.tsx:137, :157, :193 | reports_screen_test › owner sees এই সময়ে with hint; staff sees lines only; report_logic_test › 13 stats in order with dhar net of repayments |
| [x] | REP-03 | `দিন ধরে` day cards; a stat tap narrows the day detail; back closes | reports/Reports.tsx:133, :186, :202 | reports_screen_test › day card opens detail; stat tap narrows; back closes |
| [x] | REP-04 | Search (`দিন, নাম, পকেট, টাকা`) across date, type, pocket, phone, party, writer, time, amount | reports/Reports.tsx:123 | reports_screen_test › search finds lines and says কিছু মেলেনি।; report_logic_test › search by day title keeps whole day; by amount keeps matching lines |
| [x] | REP-05 | Staff: `আগের হিসাব`, lines only, no totals | reports/Reports.tsx:78 | app_shell_test › employee home and reports titles (title); reports_screen_test › staff sees lines only |
| [x] | REP-06 | Pending lines merged first. Offline: `অফলাইন। ফোনে যা আছে সেটাই দেখাচ্ছে।` and pending only. Error `রিপোর্ট আসেনি` | reports/Reports.tsx:98, :112, :114, :185 | reports_screen_test › offline message and pending lines only, no request; › server error shows রিপোর্ট আসেনি; › a pending entry written while open appears without reopening; report_logic_test › merge puts pending first… |
| [x] | REP-07 | Focused view from a home tap: the pocket or kind title, `Nটি হিসাব`, cards; back goes home | reports/Reports.tsx:165, :167 | reports_screen_test › focused pocket view from /reports?pocket=BKASH&kind=&range=all; back goes home; › focused kind view with nothing… |
| [x] | REP-09 | `voided=1`: বাতিল lines faded with a `বাতিল` badge and left out of counts and totals; `এডিট হয়েছে` on edited lines (ADR-0017) | reports/report-lines.tsx, Reports.tsx | report_edit_test › asks for বাতিল lines…; › a বাতিল line has a badge…; report_logic_test › a বাতিল line never counts… |
| [x] | REP-10 | Owner line detail: এডিট (amount, pocket, ফোন or item), মুছুন with `এই হিসাব বাতিল করবেন?`, history; loan lines `খাতা থেকে বদলান`; staff lines don't open; refuses offline or while the outbox has rows (BR-38) | reports/LineDetail.tsx, EntryEdit.tsx, foundations/owner-edit.ts | report_edit_test › মুছুন asks first…; › এডিট sends…; › a refused edit…; › a bad phone…; › refuses while this phone still has entries waiting; › shows the change history; › a loan line points to খাতা…; › staff can't open a line; owner_edit_test |
| [x] | SYNC-LINK | Outbox LEND/BORROW rows carry `loan_id`, REPAY_* rows `loan_event_id`; drift schema v3 (ADR-0017) | foundations/db.ts queueLoan / queueRepayment, sync.ts buildOutbox | sync_engine_test › buildOutbox maps fields…; › a repayment's money names its event…; local_store_test › v2 database opens as v3… |
| [x] | REP-08 | Day-card label and amount never overlap (KI-12 fix) | reports/Reports.tsx:202 | reports_screen_test › no overflow at 320 wide (stat amount on its own line, shrinks to fit; visual check at 390 and 320 dp) |

## FR-SET — সেটিংস (Plan 3 Task 9)

| | ID | Behaviour | Web source | Mobile proof |
|---|---|---|---|---|
| [x] | SET-01a | The profile loads `/api/me` online: phone, PIN masked with an eye toggle | settings/Settings.tsx:17, :52 | settings_screen_test › profile shows phone and masked PIN from /api/me; eye reveals; › offline: edits fail with the web messages and change nothing (no /api/me offline) |
| [x] | SET-01b | Owner edits the name (`এই নাম আছে`, `নাম সেভ হয়নি`) and the phone (`ফোন নম্বর ১১ সংখ্যা, ০১ দিয়ে`, `এই ফোন আছে`, `ফোন সেভ হয়নি`) | settings/Settings.tsx:43, :47 | settings_screen_test › owner edits name; name_taken message; session and settings updated; › owner phone validation and phone_taken; › staff sees no edit buttons but can reset PIN |
| [x] | SET-02 | PIN reset: `আগের পিন দিন` → `নতুন পিন দিন` → `আবার পিন দিন`; `পিন মেলেনি`; `আগের পিন মিলেনি`; `পিন সেভ হয়নি। আবার চেষ্টা করুন।` | settings/Settings.tsx:22, :68 | settings_screen_test › PIN reset three steps, mismatch, bad_pin restarts, success |
| [x] | SET-03 | Owner edits the shop name (`নাম সেভ হয়নি`) | settings/Settings.tsx:61 | settings_screen_test › shop rename updates header |
| [x] | SET-04 | `ভাষা`: `বাংলা` / `English` digits, saved locally and applied everywhere (dates stay Bangla). **Superseded by SET-11 (ADR-0026):** English digits are now the `বাংলা (ইংরেজি সংখ্যা)` choice | settings/Settings.tsx | settings_screen_test › English digits switch home amounts and stay after restart (taps `বাংলা (ইংরেজি সংখ্যা)`); reports_screen_test › English digits: amounts and counts switch, day titles stay Bangla |
| [x] | SET-05 | Owner: `সব কর্মচারী` `N জন` → কর্মচারী. `লগ আউট` for everyone | settings/Settings.tsx:18, :64, :65 | settings_screen_test › staff count and link for owner only; › logout asks first; থাক keeps you in; লগ আউট returns to login |
| [x] | SET-08 | ডাটা ব্যাকআপ: subtitle, ডাউনলোড করুন syncs then saves (web) / shares (HISAB360) `hisab-backup-YYYY-MM-DD.xlsx`; pending, offline and failure copy; none for staff (BR-41) | settings/BackupRow.tsx, foundations/backup.ts | backup_test › backupDue and backupNote match the web; › ডাউনলোড করুন syncs…; › rows still on this phone…; › offline asks for internet…; › a server error says it failed; › staff see no backup row |
| [x] | SET-07 | Owner শুরুর হিসাব এডিট: each pocket prefilled, only changed pockets sent, refusals in Bangla, `শুরুর হিসাব এখনো দেওয়া হয়নি`; none for staff (BR-40) | settings/OpeningEdit.tsx, Settings.tsx | info_opening_edit_test › শুরুর হিসাব এডিট loads…; › a refused opening edit…; › with no opening yet…; › staff see no শুরুর হিসাব |
| [x] | SET-09 | Testing only (ADR-0024, BR-42): `রিসেট (শুধু পরীক্ষার জন্য)` → `সব ডাটা মুছুন` for the owner while `reset_allowed`; warning, `আগে ব্যাকআপ নিন`, `নিশ্চিত করতে লিখুন: রিসেট`, PIN, `সব মুছে ফেলুন`; `রিসেট লিখুন`, `পিন মিলেনি`, `রিসেট করতে ইন্টারনেট লাগবে`, `রিসেট হয়নি`; done `সব ডাটা মুছে ফেলা হয়েছে` | settings/ResetRow.tsx | reset_tile_test (all 8) |
| [x] | SET-10 | থিম (ADR-0025): `সিস্টেম`, `লাইট` (default), `ডার্ক` after ভাষা; recolours at once, open sheets and dialogs included; সিস্টেম follows the phone live; kept on this phone (Dexie / drift `settings.theme`) | settings/Settings.tsx, foundations/theme.ts, styles.css | dark_mode_test › থিম setting (all 6), and one dark check per screen; palette_test › contrast pairs in both palettes |
| [x] | SET-11 | ভাষা (ADR-0026, BR-43): `বাংলা` (default), `বাংলা (ইংরেজি সংখ্যা)`, `English`, each in its own language; switches every text at once, open sheets included; saved on the account (`POST /api/me/lang`), pending offline, latest wins, dropped at logout; an account that never chose follows the phone's digits | settings/Settings.tsx, foundations/lang.ts, i18n/current.tsx | lang_setting_test (all 5); lang_test (all 9); current_lang_test (both) |
| [x] | SET-06 | The local PIN hash after a PIN change | settings/Settings.tsx:22 | N/A (KI-14: only the unused PinLock reads it) |

## FR-STAFF — কর্মচারী (Plan 3 Task 10)

| | ID | Behaviour | Web source | Mobile proof |
|---|---|---|---|---|
| [x] | STAFF-01 | Owner only (`শুধু মালিক দেখতে পারেন।`). The list `সবাই`, `N জন`, cards with stats. `তালিকা আসেনি`. `এখনো কোনো কর্মচারী নেই।` | employees/Employees.tsx:52, :92, :119 | employees_screen_test › non-owner text; › list with stats and count; › empty list text; › list error |
| [x] | STAFF-06 | [mobile] Compact list (2026-12-29): `N জন` beside `সবাই`; each card's four numbers in one block, value before label, or `এখনো কোনো কাজ নেই`; `বন্ধ আছে` folded until tapped; the list ends clear of নতুন কর্মচারী | — | staff_list_layout_test (all 5) |
| [x] | STAFF-02 | Add: `নাম দিন`, phone, `৪ সংখ্যার পিন দিন`, offline `কর্মচারী যোগ করতে ইন্টারনেট লাগবে`, `এই নাম আছে`, `এই ফোন আছে`, `যোগ হয়নি` | employees/Employees.tsx:54 | employees_screen_test › add validations in order, offline sends nothing, conflicts, success reloads; › double tap adds once |
| [x] | STAFF-03a | Detail: the title is the name, the subtitle `এই কর্মচারীর কাজ`; hint; 7 stats | employees/Employees.tsx:93, :95 | employees_screen_test › detail title, subtitle and hint; › see PIN |
| [x] | STAFF-03b | এডিট form (`কর্মচারী এডিট`): নাম, ফোন, নতুন পিন (`পিন খালি রাখলে আগের পিনই থাকবে`); `নাম দিন`, phone, `৪ সংখ্যার পিন দিন`, offline `বদলাতে ইন্টারনেট লাগবে`, `এই নাম আছে`, `এই ফোন আছে`, `সেভ হয়নি`, `সেভ হয়েছে`. See PIN (`এখনো সেভ নেই`) | employees/StaffEdit.tsx, StaffDetail.tsx | employees_screen_test › edit sheet; › edit with only a PIN; employees-view.test › এডিট sends only what changed; › name_taken and a bad PIN |
| [x] | STAFF-03c | `কাজ` timeline lines (`activityLine`), `এখনো কোনো কাজ নেই` | employees/Employees.tsx:26, :110 | staff_logic_test › activity lines; employees_screen_test › detail title, subtitle and hint; › empty timeline text |
| [x] | STAFF-04 | বন্ধ করুন asks first (`<name> কে বন্ধ করবেন?`, `থাক`); `বন্ধ আছে` banner; `আবার চালু করুন`; offline `বন্ধ/চালু করতে ইন্টারনেট লাগবে`, `বন্ধ হয়নি`, `চালু হয়নি`. The list loads `?all=1` and shows switched-off staff under `বন্ধ আছে` | employees/StaffDetail.tsx, Employees.tsx | employees_screen_test › বন্ধ করুন asks first; › switched-off staff are listed; employees-view.test › বন্ধ করুন asks first; › switching on offline |
| [x] | STAFF-05 | নতুন কর্মচারী floats at the bottom right of the list; hidden on a staff page | employees/Employees.tsx (`.staff-fab`) | employees_screen_test › নতুন কর্মচারী floats at the bottom right; employees-view.test › lists all staff |

## FR-SYNC — Offline outbox and sync

| | ID | Behaviour | Web source | Mobile proof |
|---|---|---|---|---|
| [x] | SYNC-01 | Every write goes to the local outbox first, atomically | foundations/db.ts | local_store_test › queueLoan is atomic; › queueEntry CASH_OUT writes one leg with negative amount |
| [x] | SYNC-02 | Sync after a save, on reconnect, and every 15 s while online and logged in | foundations/Provider.tsx:34, :64 | hisab_controller_test › 15s timer triggers sync while online; › coming online triggers a sync; › timer does nothing while offline |
| [x] | SYNC-02b | Single-flight: two syncs at once share one request | foundations/sync.ts | sync_engine_test › single-flight: concurrent callers share one request |
| [x] | SYNC-03 | Purge accepted ids and `admin_only` / `data_reset` refusals only; other refusals stay (KI-01) | foundations/sync.ts | sync_engine_test › accepted rows are purged, over_balance rows stay; › admin_only txn is purged with its legs; › rows refused as data_reset are dropped |
| [x] | SYNC-03b | Payload order = id order (Dexie `toArray()`) | foundations/Provider.tsx:21 | local_store_test › snapshot rows come in id order, like Dexie toArray() |
| [x] | SYNC-03c | A network error or a 500 leaves the outbox untouched | foundations/Provider.tsx:34 | sync_engine_test › network error leaves outbox intact…; › a 500 leaves the outbox intact |
| [x] | SYNC-04 | Header `অফলাইন`, `ফোনে N`, `সার্ভার ধীর` | foundations/Shell.tsx:44 | app_shell_test › status suffix (Shell.tsx link) |
| [x] | SYNC-06 | Refresh keeps the last people/loans when they can't be fetched, and never clears `configured` | foundations/Provider.tsx:22 | sync_engine_test › refresh keeps previous people/loans when /api/people fails; › refresh never clears configured… |
| [x] | SYNC-08 | Test reset (ADR-0024): sync sends the cached `data_epoch`; 409 `data_reset` or a higher epoch on refresh wipes the outbox, photos and cache; with only photos waiting, an empty sync checks the epoch first | foundations/sync.ts, Provider.tsx | sync_engine_test › test reset (ADR-0024) group (sends the cached data_epoch; a 409 data_reset wipes…; with only photos waiting…; refresh wipes… / keeps…; epochChanged) |
| [x] | SYNC-07 | Screens show the server copy + pending (mergeLedger) | foundations/ledger-view.ts | ledger_view_test (shared fixture) |

## FR-TOTHY — তথ্য (BR-36, ADR-0013)

| | ID | Behaviour | Web source | Mobile proof |
|---|---|---|---|---|
| [x] | TOTHY-01 | The section starts closed (open on `/entry?info=1`); closed, the entry and payload are unchanged | entry/TothySection.tsx, routes/info.tsx | tothy_section_test › section starts closed…; › /entry?info=1 starts with the section open; › saving with the section closed writes neither; sync_engine_test › closed section adds no txn_info row |
| [x] | TOTHY-02 | Checks in the web's order and copy; PHARMA/MOBILE ask for the phone inside the section and the entry keeps none (BR-14) | entry/tothy.ts `tothyError` | tothy_section_test › errors…; › own phone field only for PHARMA and MOBILE; › PHARMA: the তথ্য phone is saved on the record, the entry keeps none; › tothyError matches the web |
| [x] | TOTHY-03 | The record is written with its entry in one local transaction; the confirm sheet shows নাম and ছবি N টি | foundations/db.ts `queueEntry` | local_store_test › queueEntry with info writes a txn_info row…; › a failed txn_info write rolls back the entry too; tothy_section_test › confirm sheet shows নাম and ছবি ২ টি… |
| [x] | TOTHY-04 | `txn_info` in the payload; purged with its transaction (accepted or `admin_only`), kept with an `over_balance` one | foundations/sync.ts | sync_engine_test › payload carries txn_info; › accepted.txn_info purges them; › info of a rejected txn is purged; › info of an over_balance txn stays for the next sync |
| [x] | TOTHY-05 | Photos upload after every sync, also with an empty outbox: 200 deletes, 400 drops, else keeps; after a network error the rest wait | foundations/sync.ts `uploadPhotos` | sync_engine_test › uploadPhotos: 200 deletes, 400 drops…; › photos upload after a sync even when the outbox is empty |
| [x] | TOTHY-06 | রিপোর্ট → তথ্য: mergeInfo, badges, search, owner photos with a delete confirm, staff count and no photo request | reports/tothy-list.ts, TothyList.tsx, TothyDetail.tsx | tothy_list_test › mergeInfo…; › the তথ্য pane lists records…; › owner detail…; › staff detail… makes no photo request; › search narrows… |
| [x] | TOTHY-07 | Owner তথ্য এডিট (নাম, ঠিকানা, মন্তব্য; `নাম দিন`); none for staff, বাতিল or pending records (BR-40) | reports/TothyDetail.tsx, InfoEdit.tsx | info_opening_edit_test › তথ্য এডিট saves…; › needs a name; › no তথ্য এডিট for staff…; › …for a বাতিল record; hisab_api_test › তথ্য and শুরুর হিসাব owner edit |
| [x] | TOTHY-LIVE | Entry with তথ্য and a photo round trip; staff get 403 on photo bytes and delete | — | backend_live_test › তথ্য: entry with info and a photo round trip; staff gets 403 |

## FR-LANG — English, screen by screen (ADR-0026)

| | ID | Behaviour | Web source | Mobile proof |
|---|---|---|---|---|
| [x] | LANG-01 | One message list: the app's `messages.g.dart` is generated from `src/i18n/messages.json`; both clients show the same Bangla and English for every key | i18n/messages.json, scripts/gen-messages.mjs | `npm run docs:check` (messages:check); current_lang_test › tr follows the current language, numbers included |
| [x] | LANG-02 | Dates, day titles, pocket names and stored system texts in the reader's language | i18n/formats.ts | formats_test › formatDate, dayTitle, pocketName, storedText (fixture, shared with the web) |
| [x] | LANG-03 | Shell, login, bell, confirm sheets and shared errors in English | foundations/Shell.tsx, Login | shell_en_test (all 5) |
| [x] | LANG-04 | হোম and নতুন হিসাব in English | home/*, entry/* | home_entry_en_test (all 6) |
| [x] | LANG-05 | খাতা in English | people/* | khata_en_test (all 5) |
| [x] | LANG-06 | রিপোর্ট and তথ্য in English, change history with the long stamp | reports/* | reports_en_test (all 4) |
| [x] | LANG-07 | সেটিংস, কর্মচারী, help centre and legal pages in English | settings/*, employees/* | settings_en_test (all 5) |
| [x] | LANG-08 | The backup file in the downloader's language | server/export.ts | N/A (server-built; export-en.it.test) |

## FR-SHELL — Shell and updates

| | ID | Behaviour | Web source | Mobile proof |
|---|---|---|---|---|
| [x] | SHELL-01a | Bottom bar হোম · নতুন হিসাব · খাতা · রিপোর্ট · সেটিংস | foundations/Shell.tsx:60 | app_shell_test › shows the 5 bottom items; › tapping a bottom item navigates |
| [x] | SHELL-01b | Title and subtitle per route and role | foundations/Shell.tsx:42–43 | app_shell_test › title and subtitle per route… |
| [x] | SHELL-01c | Back arrow and detail title on detail views; Android back = header back | foundations/Shell.tsx | app_shell_test › a set pageBackProvider shows the back arrow…; page_chrome_test |
| [x] | SHELL-02 | Name chip (first letter + name) opens `লগ আউট`. **Superseded by ADR-0012:** the top bar has a notification bell; the name sits in the সেটিংস header and `লগ আউট` (with a confirm) at the bottom of সেটিংস | foundations/Shell.tsx:52 | app_shell_test › top bar ends with a bell, not an avatar menu; settings_screen_test › logout asks first; থাক keeps you in; লগ আউট returns to login |
| [x] | SHELL-03 | Install prompt and service-worker update | foundations/Shell.tsx | N/A (web-only) |
| [x] | SHELL-04 | [mobile] Below `min_build` → block; below `latest_build` → banner; an error → no block | — | version_gate_test › below min blocks; › below latest shows banner; › error does not block |

## Whole loop against the local backend (Plan 3 Task 11)

| | ID | Behaviour | Mobile proof |
|---|---|---|---|
| [x] | LIVE-01 | Login, opening, entry, person, loan, repayment, sync, server balances by delta, today's report, logout → 401, against the real API | backend_live_test › login, opening, entry, person, loan, repayment and report round trip (`flutter test -t live --run-skipped test/live`) |

## Whole app, by hand (Plan 3 Task 14)

| | ID | Behaviour | Mobile proof |
|---|---|---|---|
| [x] | MAN-01 | Both roles, side by side with the web on the same data: every balance, report total and loan remaining agrees | manual, 2026-12-25 on a Pixel 4a 5G (Android 14) against the local backend: owner হোম pockets, ধার, আজ ঢুকেছে and the রিপোর্ট table matched the server rows the web reads; staff হোম (banner only) and রিপোর্ট day counts matched |
| [x] | MAN-02 | An offline entry on the phone syncs once after reconnecting, and the web shows it | manual, 2026-12-25: airplane mode + Wi-Fi off, ৳123 entry saved with a deliberate double tap → `ফোনে ১`, server 0; reconnect → exactly 1 server row in ~3 s |
| [x] | MAN-03 | Each screen looks like its screenshot in `docs/reference/web-screens/` | manual, 2026-12-25: screenshots 1–14 compared on the phone; three differences found and fixed test-first (bottom bar and name chip, amount figure tap, sheets above the bar). **Superseded 2026-12-25 by ADR-0012:** HISAB360 now has its own mobile look; behaviour and copy still follow the web, the screenshots no longer describe the phone layout |
