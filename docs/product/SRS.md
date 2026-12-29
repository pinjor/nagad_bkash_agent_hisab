# Software Requirements Specification

> Last verified against commit 16d1bfd on 2026-12-24.

Scope: the আমার হিসাব web client, the HISAB360 Android client, and their shared backend. "The client" means both clients unless a requirement says otherwise.

Each requirement traces to a business rule (BR-NN in [business-rules.md](business-rules.md)), an API route ([reference.md](../api/reference.md)) and a test. Requirements marked **[web-only]** or **[mobile-only]** apply to one client.

## 1. Functional requirements

### Authentication (AUTH)
| ID | Requirement | Traces |
|---|---|---|
| FR-AUTH-01 | Log in with an 11-digit phone, then a 4-digit PIN, entered on an in-app keypad. The keypad switches to the PIN after 11 phone digits and submits automatically at the 4th PIN digit. | BR-30, BR-31, BR-32 · `POST /api/login` |
| FR-AUTH-02 | When offline, login shows `ঢুকতে ইন্টারনেট লাগবে` and sends nothing. | BR-32 |
| FR-AUTH-03 | A wrong PIN shows `পিন মিলেনি`, shakes, and clears the PIN after 650 ms. | BR-31 |
| FR-AUTH-04 | On success, save the session (token, role, user, shop, name, shop name) and a new device id, then open হোম. | BR-26 · sync-protocol §2 |
| FR-AUTH-05 | Logout calls `/api/logout` (ignoring failure) and deletes the local session. The outbox is kept. | `POST /api/logout` |
| FR-AUTH-06 | **[mobile-only]** A 401 on any authenticated call clears the session and shows login. The outbox is kept. | spec §7.3 |
| FR-AUTH-07 | **[mobile-only]** The token is stored in secure storage, never in the SQLite database. | SR-06 note |

### Home (HOME)
| ID | Requirement | Traces |
|---|---|---|
| FR-HOME-01 | Owner: a `ব্যালেন্স দেখুন` control reveals the total of all pockets. | BR-06, BR-07 |
| FR-HOME-02 | Owner: show the 4 main pockets (CASH, BKASH, NAGAD, ROCKET), with `আরো দেখুন` revealing FLEXI, PHARMA, MOBILE, ধার দিয়েছি (open lend) and ধার নিয়েছি (open borrow). Tapping one opens রিপোর্ট filtered to it. | BR-05, BR-06, BR-22 |
| FR-HOME-03 | Owner: the today band shows আজ ঢুকেছে, আজ বের হয়েছে, আজ ধার দিয়েছি and আজ ধার নিয়েছি (server today + pending today). | BR-27 · `GET /api/today` |
| FR-HOME-04 | Owner, not configured: offer শুরুর হিসাব. | BR-23, BR-25 |
| FR-HOME-05 | Staff: show only the নতুন হিসাব button. | BR-26 |
| FR-HOME-06 | Amounts show `৳ ••••` when hidden. | BR-04 |
| FR-HOME-07 | Owner: a backup reminder when the file was never taken or is over 7 days old; ব্যাকআপ নিন opens সেটিংস. | BR-41 · ADR-0020 |

### Opening balance (OPEN)
| ID | Requirement | Traces |
|---|---|---|
| FR-OPEN-01 | The wizard collects an amount per pocket using the keypad (quick-add 500…20000), shows the total, then asks for the PIN, which is checked online. | BR-02, BR-23 · `POST /api/pin/check` |
| FR-OPEN-02 | Saving writes one OPENING transaction with legs, marks the shop configured, and syncs. | BR-08, BR-23 · sync-protocol §3 |
| FR-OPEN-03 | `ফিরিয়ে নিন` is available for 10 s: delete locally if not yet synced, otherwise void on the server. Then reopen the wizard. | BR-24 · `POST /api/transactions/{id}/void` |

### New entry (ENTRY)
| ID | Requirement | Traces |
|---|---|---|
| FR-ENTRY-01 | Choose টাকা ঢুকেছে or টাকা বের হয়েছে and one of 7 pockets (default হাতে নগদ). The form goes পকেট, টাকার পরিমাণ, then ফোন (ADR-0016). | BR-08, BR-09, BR-12 |
| FR-ENTRY-02 | Validate in BR-13 order and show its exact messages. | BR-02, BR-13, BR-30 |
| FR-ENTRY-03 | PHARMA asks for a medicine name and quantity, and MOBILE for a phone model. Neither asks for a phone. Store party as in BR-14. | BR-14 |
| FR-ENTRY-04 | পরবর্তী shows a summary; সেভ করুন writes the entry, shows `হিসাব সেভ হয়েছে`, resets the form, and syncs. | BR-15 · sync-protocol §3 |
| FR-ENTRY-05 | Show `ব্যবহারযোগ্য ব্যালেন্স` (the total of all pockets). | BR-07 |
| FR-ENTRY-06 | The entry date is today (web: device date; mobile: Dhaka date). | BR-10 |
| FR-ENTRY-07 | There is no edit or delete of a saved entry. | BR-11 |

### তথ্য (TOTHY)
| ID | Requirement | Traces |
|---|---|---|
| FR-TOTHY-01 | নতুন হিসাব has an optional "তথ্য যোগ করুন" section (নাম*, ঠিকানা, মন্তব্য, ছবি). When it is open, saving the entry also saves one তথ্য record in the same local write. Closed, nothing changes. Web `/info` and HISAB360 `/entry?info=1` open it expanded. | BR-36 · ADR-0013 |
| FR-TOTHY-02 | Validation runs after the entry's own checks: for PHARMA and MOBILE the section's own phone must pass BR-30, then the name must not be empty (`নাম লিখুন`), then at most 6 photos (`ছবি ৬টির বেশি না`). A photo over 2,000,000 bytes after shrinking is refused with `ছবি অনেক বড়`. | BR-30, BR-36 |
| FR-TOTHY-03 | The record rides on `POST /api/sync` as `txn_info`. The server accepts it only with its accepted CASH_IN, CASH_OUT or FLEXI transaction in the same payload, otherwise `bad_info`. It leaves the outbox with its transaction. | BR-36 · sync-protocol §5, §6 |
| FR-TOTHY-04 | Photos upload one at a time after each sync with `PUT /api/photos/{id}`: 200 deletes, 400 drops, anything else keeps them for later. | sync-protocol §6a |
| FR-TOTHY-05 | When the phone becomes valid, the name and address fill in from `GET /api/customers/{phone}` (HISAB360 offline: from the last fetched list), and `আগের ছবি আছে: N টি` shows. | BR-36 |
| FR-TOTHY-07 | Owner: তথ্য এডিট on a synced, not-বাতিল record — নাম, ঠিকানা, মন্তব্য; the phone stays. Online only, after this device has synced. | BR-40 · ADR-0019 |
| FR-TOTHY-06 | রিপোর্ট has a হিসাব \| তথ্য switch: search by name or phone, range chips, newest first, pending rows first, badges বাতিল · ফোনে আছে · ছবি পাঠানো বাকি. Only the owner sees and deletes photos (with a confirm); staff see `ছবি N টি · শুধু মালিক দেখতে পারেন` and never request photos. Both can add photos. | BR-36 · `GET /api/info`, `/api/photos/{id}` |

### Khata (KHATA)
| ID | Requirement | Traces |
|---|---|---|
| FR-KHATA-01 | Two tabs, নতুন লিখি and খাতা দেখি. | — |
| FR-KHATA-02 | Add a person (name required, phone optional but valid), offline-first. | BR-16, BR-30, BR-33 |
| FR-KHATA-03 | A loan picks ধার দিয়েছি or ধার নিয়েছি, an allowed pocket, a person, an amount and a due date (default tomorrow). A lend must be ≤ the usable balance. | BR-17, BR-18, BR-19 |
| FR-KHATA-04 | Saving a loan writes the loan, its open event, the transaction and the leg atomically, then syncs. | BR-20 · sync-protocol §3 |
| FR-KHATA-05 | The list shows each person with a summary (`দিয়েছি বাকি …`, `নিয়েছি বাকি …`, `শোধ হয়ে গেছে`, `এখনো ধার নেই`). There is search across name, phone, amounts, dates and writers, and filters for time, direction and state. | BR-22, BR-28 |
| FR-KHATA-06 | The person detail shows each loan: state, remaining, principal, pocket, opened, due, writer, and the event history. | BR-22 |
| FR-KHATA-07 | Owner: record a repayment on a synced, not-closed loan into the loan's pocket. | BR-21 · sync-protocol §3 |
| FR-KHATA-08 | When offline, show cached people and loans plus pending ones. | sync-protocol §7 |
| FR-KHATA-09 | Owner, on a person's page: এডিট and মুছুন for the person, each loan and each repayment, asking first before any বাতিল. Online only, after this device has synced; nothing for staff or for rows still waiting to sync. | BR-39 · ADR-0018 |

### Reports (REP)
| ID | Requirement | Traces |
|---|---|---|
| FR-REP-01 | Filters for range (আজ, ৭ দিন, ৩০ দিন, সব, custom from/to), type and pocket. The default is আজ (ADR-0015); সব মুছুন goes back to it. | BR-28 · `GET /api/reports/days` |
| FR-REP-02 | Owner: the "এই সময়ে" table and the per-day stat grid use the BR-29 formulas. | BR-29 |
| FR-REP-03 | "দিন ধরে" day cards; opening a day shows its lines and can be narrowed to one stat. | BR-29 |
| FR-REP-04 | Search across date, type, pocket, phone, party, writer, time and amount. | BR-28 |
| FR-REP-05 | Staff: titled `আগের হিসাব`, lines only, no totals. | BR-26 |
| FR-REP-06 | Pending local lines are merged in, and are the only lines when offline. | sync-protocol §7 |
| FR-REP-07 | Opened from a home pocket, it shows a focused list for that pocket or type. | FR-HOME-02 |
| FR-REP-08 | বাতিল lines are shown faded with a `বাতিল` badge and never counted; edited lines say `এডিট হয়েছে`. The owner opens a line: এডিট and মুছুন (asks first) for টাকা ঢুকেছে / বের হয়েছে / ফ্লেক্সিলোড, `খাতা থেকে বদলান` for loan lines, and the change history. Online only, after this device has synced. | BR-38 · ADR-0017 |

### Settings (SET)
| ID | Requirement | Traces |
|---|---|---|
| FR-SET-01 | The profile shows name, phone and PIN (masked, with a reveal). The owner can edit name and phone online. | BR-26, BR-33 · `/api/me`, `/api/me/name`, `/api/me/phone` |
| FR-SET-02 | PIN reset in three steps: old PIN, new PIN, repeat it (`পিন মেলেনি` on a mismatch). | BR-31 · `POST /api/pin` |
| FR-SET-03 | Owner: edit the shop name online. | `PATCH /api/shop` |
| FR-SET-04 | Choose the ভাষা: বাংলা, বাংলা (ইংরেজি সংখ্যা) or English; saved on the account and applied everywhere at once, offline too (ADR-0026). | BR-03, BR-43 · `POST /api/me/lang` |
| FR-SET-05 | Owner: a staff count and a link to কর্মচারী. Logout for everyone. | `GET /api/employees` |
| FR-SET-07 | Owner: ডাটা ব্যাকআপ — when it was last taken, and ডাউনলোড করুন (syncs first, then the .xlsx; web saves it, HISAB360 opens the share sheet). | BR-41 · ADR-0020 |
| FR-SET-06 | Owner: শুরুর হিসাব এডিট — each pocket's opening amount, prefilled from the server; only changed pockets are sent. Online only, after this device has synced. | BR-40 · ADR-0019 |

### Staff (STAFF)
| ID | Requirement | Traces |
|---|---|---|
| FR-STAFF-01 | Owner only. The list shows name, phone, joined date and stats (entries, in, out, loans). | BR-26 · `GET /api/employees` |
| FR-STAFF-02 | Add staff (name, phone, 4-digit PIN) online; `এই নাম আছে` and `এই ফোন আছে` on conflicts. | BR-31, BR-33 · `POST /api/employees` |
| FR-STAFF-03 | Detail: stats, name, phone, view PIN, and an activity timeline (last 40). | `GET /api/employees` |
| FR-STAFF-04 | এডিট: one form for name, phone and an optional new PIN; only changed fields are sent. | BR-37 · `POST /api/employees/{id}/name`, `…/phone`, `…/pin` |
| FR-STAFF-05 | বন্ধ করুন (asks first) and আবার চালু করুন; switched-off staff are listed under বন্ধ আছে and can't log in. | BR-37 · `POST /api/employees/{id}/active`, `GET /api/employees?all=1` |

### Sync (SYNC)
| ID | Requirement | Traces |
|---|---|---|
| FR-SYNC-01 | Every write goes to the local outbox first. | BR-34 · sync-protocol §3 |
| FR-SYNC-02 | Sync after a save, on reconnect, and every 15 s while online and logged in. | sync-protocol §6 |
| FR-SYNC-03 | Purge exactly as in sync-protocol §6. Keep everything else. | sync-protocol §6, KI-01 |
| FR-SYNC-04 | The header shows `অফলাইন`, `ফোনে N` or `সার্ভার ধীর` from the online state, the pending count and the last result. | sync-protocol §6 |
| FR-SYNC-05 | The server validates roles, amounts and the balance check, as in sync-protocol §5. | BR-01, BR-21, BR-26, BR-35 · `POST /api/sync` |

### Shell and updates (SHELL)
| ID | Requirement | Traces |
|---|---|---|
| FR-SHELL-01 | Bottom navigation: হোম · নতুন হিসাব · খাতা · রিপোর্ট · সেটিংস. The title and subtitle come from the current page; detail views get a back arrow. | — |
| FR-SHELL-02 | The name chip opens লগ আউট. | FR-AUTH-05 |
| FR-SHELL-03 | **[web-only]** Install prompt and `নতুন আপডেট আছে` when a new service worker is ready. | — |
| FR-SHELL-04 | **[mobile-only]** `GET /api/app/version`: below `min_build` → a full-screen update; below `latest_build` → a banner; an error → no block. | `GET /api/app/version` |

## 2. Non-functional requirements

| ID | Requirement |
|---|---|
| NFR-01 | **Offline entry.** Entries, people, loans and repayments can be saved with no network and survive an app restart. |
| NFR-02 | **Integrity.** Money is integer paisa end to end; each writer is atomic; re-sending never duplicates (BR-01, sync-protocol §9). |
| NFR-03 | **Parity.** For the same inputs, the web and HISAB360 produce identical outputs for every case in `docs/reference/fixtures/parity-cases.json`. |
| NFR-04 | **Language.** All UI text is Bangla as written in the web code. Digits are Bangla by default and switch to English in settings. |
| NFR-05 | **Performance.** A cold start to an interactive home takes ≤ 3 s on a mid-range Android phone; saving an entry takes ≤ 300 ms locally; a sync batch takes ≤ 2 s on 3G for ≤ 100 rows. |
| NFR-06 | **Limits.** Reports show at most 400 lines and staff activity 40 items (KI-04). |
| NFR-07 | **Platforms.** Web: current Chrome on Android and desktop browsers, installable PWA. HISAB360: Android 7.0+ (minSdk 24, the Flutter 3.47 minimum), targeting the current Play requirement. |
| NFR-08 | **Time.** "Today" and ranges use Asia/Dhaka (BR-27, BR-28). |
| NFR-09 | **Security baseline.** Hashed PINs, parameterised SQL, shop-scoped queries. The known gaps are tracked in known-risks.md. |
| NFR-10 | **Backward compatibility.** Backend changes are additive; the deployed web must keep working (ADR-0007). |

## 3. Traceability: requirement → test

| Requirement(s) | Test |
|---|---|
| FR-ENTRY-02, FR-OPEN-01 (amounts), NFR-03 | fixture `toPaisa`, `taka` · `src/test/parity-fixture.test.ts` · `mobile/test/core/money_test.dart` |
| FR-AUTH-01, FR-KHATA-02 (phone) | fixture `phoneOk` |
| FR-KHATA-05, FR-REP-04 (search) | fixture `matchesQuery` |
| FR-REP-01, NFR-08 | fixture `inDhakaWindow` |
| FR-REP-02 | fixture `dharPaisa` · `src/features/reports/report-dhar.test.ts` |
| FR-SET-07, FR-HOME-07, BR-41 | `src/server/xlsx.test.ts` · `src/server/it/export.it.test.ts` · `src/features/settings/backup.test.tsx` · `mobile/test/widgets/backup_test.dart` |
| FR-TOTHY-07, FR-SET-06, BR-40 | `src/server/it/info-opening.it.test.ts` · `src/features/reports/info-opening-edit.test.tsx` · `mobile/test/widgets/info_opening_edit_test.dart` · `mobile/test/core/hisab_api_test.dart` |
| FR-KHATA-09, BR-39 | `src/server/it/khata.it.test.ts`, `sync.it.test.ts` (14–16) · `src/features/people/khata-owner.test.tsx` · `mobile/test/widgets/khata_owner_test.dart` · `mobile/test/core/hisab_api_test.dart` |
| FR-REP-08, BR-38 | `src/server/it/entries.it.test.ts`, `sync.it.test.ts` · `src/features/reports/report-edit.test.tsx` · `src/features/foundations/owner-edit.test.ts` · `mobile/test/widgets/report_edit_test.dart` · `mobile/test/core/owner_edit_test.dart` |
| FR-HOME-01…03, FR-SYNC-01, NFR-03 | fixture `mergeLedger` · `src/features/foundations/ledger-view.test.ts` · `mobile/test/core/ledger_view_test.dart` |
| FR-SYNC-05 | fixture `reviewSync` · `src/server/policy.test.ts` |
| FR-SYNC-03 | `src/features/foundations/sync.test.ts` · `mobile/test/core/sync_engine_test.dart` |
| FR-SHELL-04 | `src/server/app-version.test.ts` · `mobile/test/widgets/version_gate_test.dart` |
| FR-AUTH-* | `mobile/test/widgets/login_screen_test.dart`, `mobile/test/core/session_flow_test.dart` |
| NFR-02 (atomic writers) | `mobile/test/core/local_store_test.dart` |
| FR-TOTHY-01…02 | `src/features/entry/tothy-section.test.tsx` · `mobile/test/widgets/tothy_section_test.dart` |
| FR-TOTHY-03…04 | fixture `reviewSync` · `src/server/policy.test.ts` · `src/features/foundations/tothy.test.ts` · `mobile/test/core/sync_engine_test.dart` |
| FR-TOTHY-05…06 | `src/server/photos.test.ts` · `src/features/reports/tothy-list*.test.ts*` · `mobile/test/widgets/tothy_list_test.dart` |
| Opening owner seeding | `src/server/opening.test.ts` |
| Routing shell | `src/test/app-routing.test.tsx` |

## 4. Rule coverage

Every BR is referenced above:

BR-01 BR-02 BR-03 BR-04 BR-05 BR-06 BR-07 BR-08 BR-09 BR-10 BR-11 BR-12 BR-13 BR-14 BR-15 BR-16 BR-17 BR-18 BR-19 BR-20 BR-21 BR-22 BR-23 BR-24 BR-25 BR-26 BR-27 BR-28 BR-29 BR-30 BR-31 BR-32 BR-33 BR-34 BR-35 BR-36.
