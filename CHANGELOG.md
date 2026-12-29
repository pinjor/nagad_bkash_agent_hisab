# Changelog

All notable changes to this project are listed here. The format follows [Keep a Changelog](https://keepachangelog.com/en/1.1.0/), and versions follow [Semantic Versioning](https://semver.org/). Web and backend releases are what lands on `main` (deployed automatically). HISAB360 releases are tagged `mobile-vX.Y.Z+build`.

## [Unreleased]

### Added
- HISAB360: a lighter **শুরুর হিসাব**, **নতুন হিসাব** and **কর্মচারী** (the web is unchanged).
  - শুরুর হিসাব fits on one screen: the chosen pocket is shown big, all seven pockets sit in a grid with their amounts, quick amounts are one row (+৫০০, +১,০০০, +৫,০০০), and **পরবর্তী পকেট** moves to the next pocket.
  - The amount box in নতুন হিসাব is about a quarter shorter.
  - কর্মচারী: the count sits beside সবাই; each card shows its numbers in one compact block (or এখনো কোনো কাজ নেই); বন্ধ আছে is folded until tapped; the নতুন কর্মচারী button no longer covers the last card.
- **English** (ADR-0026, BR-43), on the web and in HISAB360. সেটিংস → **ভাষা** now has three choices, each written in its own language: **বাংলা** (default), **বাংলা (ইংরেজি সংখ্যা)** and **English**.
  - English changes every screen, button, message, error, popup, pocket name, date and the help and legal pages; the web's privacy page links to its Bangla summary from the top. Bangla is unchanged.
  - The choice is saved on the person's account, so it follows them to any phone and to the web; it works offline and is sent when the phone is back online. An account that never chose keeps what the phone showed before (Bangla, or Bangla with English digits).
  - The backup file comes in the downloader's language. Dates and the file name are the same in every language.
  - Every text now lives in one list (`src/i18n/messages.json`); `npm run docs:check` keeps both clients on it. English goes live only after the owner and CEO approve `docs/reference/copy/english-review.md`.
  - API (additive): `POST /api/me/lang`, and `lang` on `POST /api/login` and `GET /api/me`. Schema: `users.lang`. HISAB360's local database goes to v5 (`settings.lang`, `settings.lang_pending`).
- সেটিংস → **থিম** (ADR-0025), on the web and in HISAB360: **সিস্টেম**, **লাইট** (default) or **ডার্ক**. Every screen, sheet, dialog and date picker has a dark look; সিস্টেম follows the phone. The choice is kept on this phone only. লাইট looks exactly as before. HISAB360's local database goes to v4 (`settings.theme`).
- **Testing only:** সেটিংস → **রিসেট (শুধু পরীক্ষার জন্য)** → **সব ডাটা মুছুন** (ADR-0024, BR-42). The owner types রিসেট and their PIN; every entry, person, loan, repayment, তথ্য record, photo, change-history row and the শুরুর হিসাব are erased. Staff accounts, PINs and the shop name stay, and nobody is logged out. Off unless the server sets `HISAB_ALLOW_RESET=1`; it will be removed before the Play Store release. API (additive): `POST /api/reset`, `reset_allowed` on `GET /api/me`, `data_epoch` on `GET /api/balances` and `POST /api/sync` (409 `data_reset`). Schema: `shops.data_epoch`, `shops.data_reset_at`.
- ডাটা ব্যাকআপ for a chosen period (ADR-0023), on the web and in HISAB360. Under ডাউনলোড করুন: **সব সময়** (default), **৭ দিন**, **১ মাস** or **তারিখ বাছুন**. A period file holds that period's entries, loans, repayments, তথ্য and changes, plus every person and staff member, and names the period on সারাংশ and in the file name. Only a সব সময় download updates শেষ ব্যাকআপ and the Home reminder. API (additive): `from` / `to` on `GET /api/export`.
- অ্যাডমিন (ADR-0022, BR-26, BR-37), on the web and in HISAB360. The owner picks **কর্মচারী** or **অ্যাডমিন** when adding someone on the কর্মচারী page, and can change it later in এডিট.
  - An admin can do everything the owner can, except make or remove admins, edit or switch off another admin, and reset data. Nobody can switch the owner off or change the owner's account from the staff page.
  - The list shows every member with an অ্যাডমিন tag where it applies. A role change takes effect at once, without logging out. The backup file says মালিক, অ্যাডমিন or কর্মচারী.
  - API (additive): `owner` on `GET /api/me`, `role` on `POST /api/employees`, `POST /api/employees/{id}/role`, and `role` / `can_manage` / `can_set_role` on each staff row. Schema: `shops.owner_id`.
- ডাটা ব্যাকআপ for the shop owner (ADR-0020, BR-41), on the web and in HISAB360:
  - সেটিংস → **ডাটা ব্যাকআপ** → **ডাউনলোড করুন** gives one Excel file of every entry, person, loan, repayment, তথ্য record, staff member and change, বাতিল ones included. No PINs or photos. The web saves it; the app opens the share sheet to keep it in Files, Drive or WhatsApp.
  - Home reminds the owner when they've never taken it or it's over 7 days old.
  - API (additive): `GET /api/export`, and `last_export_at` on `GET /api/me`. HISAB360 adds the `share_plus` dependency.
- The platform's own backup (ADR-0021, [backup.md](docs/operations/backup.md)). It is off until the owner sets it up, so deploying it changes nothing for the shop:
  - Postgres runs from our image (`ops/postgres/`: postgres:16-alpine plus pgBackRest). Once set up, every change goes offsite, encrypted, within about a minute, to a bucket with a 30-day Object Lock. Any moment of the last 30 days can be restored, plus a monthly backup kept a year.
  - `ops/backup/nightly.sh` runs the nightly full backup, the monthly one and the local dump. `ops/backup/restore-test.sh` restores the latest backup every week and compares every table with the live database. Both ping healthchecks.io, which alerts the owner on a failure.
  - The first deploy restarts Postgres once. New `.env` names are listed in `docs/operations/environment.md`. `bash ops/backup/test/run.sh` proves it all locally.
- Owner edit and বাতিল in রিপোর্ট (ADR-0017, BR-38), on the web and in HISAB360. Owner only, online only; the server refuses staff:
  - Tap a line to see it with its change history. A টাকা ঢুকেছে, টাকা বের হয়েছে or ফ্লেক্সিলোড line has **এডিট** (amount, pocket, ফোন — or the ওষুধ / মোবাইল name) and **মুছুন**, which asks first and makes the entry **বাতিল**: its money goes back to the pocket, it stops counting everywhere, and it stays in রিপোর্ট, faded, with a বাতিল badge. Edited lines say এডিট হয়েছে. Loan lines say খাতা থেকে বদলান.
  - A change that would take the shop's total below zero is refused (মোট ব্যালেন্স শূন্যের নিচে যাবে). If this phone still has entries waiting to sync it asks to send them first.
  - API (additive): `POST /api/transactions/{id}/edit`, `GET /api/edits`, `voided=1` on `GET /api/reports/days` (lines gain `status` and `edited`). `POST /api/transactions/{id}/void` now also checks the total and keeps an audit row.
  - Sync: loan and repayment money entries carry `loan_id` / `loan_event_id`; a loan or repayment is accepted with its money entry or not at all. HISAB360's local database moves to schema v3.
- Owner edit of তথ্য and শুরুর হিসাব (ADR-0019, BR-40), on the web and in HISAB360:
  - A তথ্য record's detail gets **এডিট** for নাম, ঠিকানা and মন্তব্য (the phone stays). Not for a বাতিল or unsent record.
  - সেটিংস → দোকান gets **শুরুর হিসাব**: each pocket's opening amount, which can be raised or lowered, but not below what has already been spent.
  - API (additive): `POST /api/info/{txn_id}/edit`, `GET /api/opening`, `POST /api/opening/edit`.
- Owner edit and বাতিল in খাতা (ADR-0018, BR-39), on the web and in HISAB360. On a person's page the owner gets **এডিট** and **মুছুন**:
  - for the person: name and phone (their loans in রিপোর্ট take the new name); মুছুন makes all their loans and repayments বাতিল, puts the money back in the pockets and removes them from the list.
  - for each loan: amount (not below what was already repaid), pocket and due date; মুছুন makes the loan and its repayments বাতিল.
  - for each repayment: মুছুন makes it বাতিল, and the remaining amount grows back.
  - Each মুছুন asks first and says what goes with it. Staff see no buttons. Rows that sync later for a deleted person or a বাতিল loan are kept as বাতিল.
  - API (additive): `POST /api/people/{id}/edit`, `/api/people/{id}/delete`, `/api/loans/{id}/edit`, `/api/loans/{id}/void`, `/api/loan-events/{id}/void`.
- কর্মচারী (ADR-0014, BR-37), on the web and in HISAB360. Owner only; the server refuses staff:
  - **এডিট**: one form for নাম, ফোন and an optional নতুন পিন (empty keeps the old PIN). It replaces the two inline phone and PIN change rows.
  - **বন্ধ করুন** (asks first): the staff member is logged out everywhere and can't log in. Their past entries stay, with their name. They are listed under **বন্ধ আছে** and can be switched back on with **আবার চালু করুন**. Nothing is deleted.
  - **নতুন কর্মচারী** is now a floating button at the bottom right of the list instead of a button at the top right.
  - API (additive): `POST /api/employees/{id}/name`, `POST /api/employees/{id}/active`, `GET /api/employees?all=1`, and `active` on each staff row.
  - Adding staff with a switched-off member's phone now says এই ফোন আছে instead of failing with a server error.
- তথ্য (customer records, BR-36, ADR-0013), on the web and in HISAB360:
  - নতুন হিসাব gets an optional "তথ্য যোগ করুন" section: নাম, ঠিকানা, মন্তব্য and up to 6 photos (এনআইডি, ছবি, জন্ম সনদ, অন্যান্য) from the camera or gallery. Saving the entry saves the record, online or offline. PHARMA and MOBILE entries ask for the customer phone inside the section.
  - A known phone fills in the name and address and shows how many photos are already saved.
  - Web: a **তথ্য +** sidebar item after নতুন হিসাব (`/info`), the entry form with the section open.
  - রিপোর্ট gets a হিসাব | তথ্য switch: a searchable list of records by range, with বাতিল, ফোনে আছে and ছবি পাঠানো বাকি badges, and a detail view. Only the owner sees and deletes photos; staff see a photo count.
  - HISAB360: a floating **তথ্য +** button on the তথ্য list; the last fetched list stays on the phone for offline use.
  - Photos are sent after each sync. A photo the server refuses (for example, too large for the proxy) waits 1, 2, 4 … up to 60 minutes between tries, instead of being sent again every 15 seconds; other photos keep going.
  - API (additive): `txn_info` in `POST /api/sync`, `GET /api/info`, `GET /api/customers/{phone}`, `PUT/GET/DELETE /api/photos/{id}`. New tables `txn_info` and `customer_photos` (photos are stored in Postgres). The proxy must allow 3 MB bodies (`client_max_body_size 3m`).
  - HISAB360 adds the `image_picker` dependency; its local database moves to schema version 2.
  - `public/privacy.html` (draft) now says the shop records customer details and ID photos, stored on the shop's server, and that only the owner can view them.
- `GET /api/app/version`: public Android build info for the HISAB360 update banner and forced update (env `ANDROID_MIN_BUILD`, `ANDROID_LATEST_BUILD`, `ANDROID_STORE_URL`).
- Shared parity fixture `docs/reference/fixtures/parity-cases.json`, with a web test (`src/test/parity-fixture.test.ts`) that proves it matches today's behaviour.
- `npm run docs:check`: fails when an API route is missing from `docs/api/openapi.yaml`.
- Full project documentation in `docs/`:
  - product: PRD, SRS, business rules
  - architecture, sync protocol, data model
  - the API reference and OpenAPI spec
  - known issues, the security risk register, operations guides
  - ADRs 0001–0011, the HISAB360 design and plans
- Project Claude skills in `.claude/skills/`.
- HISAB360, the Android app, in `mobile/` (Flutter). It works offline on the same backend, with the web's rules and Bangla copy:
  - login, with the update banner and forced update
  - হোম with the opening wizard, নতুন হিসাব, খাতা (loans, repayments, people, filters), রিপোর্ট (filters, day cards, focused view), সেটিংস (profile, PIN reset, shop name, digits), কর্মচারী (list, add, phone and PIN changes)
  - the parity checklist `docs/mobile/parity-checklist.md` and the developer guide `docs/mobile/HISAB360.md`
  - a live round-trip test against the local backend (`flutter test -t live --run-skipped test/live`)
  - release signing from `android/key.properties`; CI also builds the app bundle
- HISAB360 differs from the web only in these allowed fixes:
  - KI-10: a khata person's header subtitle stays the khata note
  - KI-12: report day-card labels and amounts never overlap; amounts shrink to fit on narrow phones
  - KI-13: the Nagad mark is the same size as the others
  - every save button ignores taps while its save is running, so a double tap writes one row
  - pull down on হোম, খাতা, রিপোর্ট (হিসাব and তথ্য), সেটিংস and কর্মচারী to refresh: it sends anything waiting, fetches the server copy and reloads the page (the web uses the browser's reload)
- `public/privacy.html`: the privacy policy page for Google Play (draft; the owner fills in the contact and date before merging).

### Fixed
- A repayment the server refuses no longer moves money anyway: the repayment and its money entry are accepted or refused together (KI-02, ADR-0017).
- Loan money is matched to its loan by an exact link instead of a guess (KI-07). Older rows were linked where the match was exact and one to one.

### Changed
- The testing-only reset's switch (`HISAB_ALLOW_RESET=1`, ADR-0024) is now set in `docker-compose.yml`, so a deploy no longer turns it off. সব ডাটা মুছুন shows for the owner again. Remove it before the Play Store release.
- HISAB360 is version **0.1.5+6** (team APK build 6): the lighter শুরুর হিসাব, amount box and কর্মচারী list.
- HISAB360 is version **0.1.4+5** (team APK build 5): English.
- HISAB360 is version **0.1.3+4** (team APK build 4): থিম.
- HISAB360 is version **0.1.2+3** (team APK build 3): অ্যাডমিন, ভাষা, the backup period and the testing-only reset.
- সেটিংস: the বাংলা / English switch is now titled **ভাষা** instead of সংখ্যা, on the web and in HISAB360. It still changes the digits only.
- নতুন হিসাব asks for the পকেট first, then টাকার পরিমাণ, then ফোন, on the web and in HISAB360 (ADR-0016).
- রিপোর্ট → হিসাব now opens on **আজ** instead of ৭ দিন, on the web and in HISAB360 (ADR-0015). সব মুছুন in the filter goes back to আজ.
- HISAB360 redesign (ADR-0012), same features and rules:
  - one design system (`mobile/lib/core/ui/`): light canvas, flat white surfaces, fixed money colours, no gradients
  - নতুন হিসাব and a new loan are confirmed in a bottom sheet; the separate summary page is gone
  - the saved popup is a toast that closes by itself
  - bottom bar with a raised centre নতুন হিসাব; slim top bar with a sync chip (tap to sync) and a notification bell (a dot while entries wait, offline or the server is slow; a tap lists why, with এখনই পাঠান)
  - সেটিংস is a grouped list: a profile header, ব্যক্তিগত (প্রোফাইল সেটিংস, নোটিফিকেশন "শীঘ্রই আসছে", সংখ্যা), দোকান (shop name, সব কর্মচারী for the owner), সহায়তা (সাহায্য কেন্দ্র, আইন ও গোপনীয়তা, অ্যাপ সংস্করণ) and লগ আউট, which now asks first
  - হোম hides money until the balance card is tapped; all seven pockets are listed; staff get one নতুন হিসাব panel
  - খাতা opens on the list; রিপোর্ট has range chips, shows only non-zero totals, one row per day, and stat chips inside a day
- HISAB360: an undo error on হোম now floats above the list, so it shows however far the page is scrolled.
- `README.md` and `AGENTS.md` rewritten for local development. The Lovable rules were removed (ADR-0009).
- `.dockerignore` excludes `mobile/`.

## [0.1.0] - 2026-11-19

First version live at hisab.apptriangle.com, built in Lovable by the previous developer.

### Added
- 2026-11-13: TanStack Start + React 19 template (Lovable).
- 2026-11-16 – 11-18:
  - the Bangla ledger UI: হোম, নতুন হিসাব, খাতা, রিপোর্ট, সেটিংস, কর্মচারী
  - the offline Dexie outbox with `/api/sync`
  - the Postgres schema
  - phone + PIN login
  - the opening-balance wizard with a 10-second undo
  - the PWA
- 2026-11-18: Docker and hosting setup ("init host").
- 2026-11-19:
  - the GitHub Actions deploy to the VM on push to `main` (`deploy.yml`)
  - Docker Compose with Postgres 16
  - the first owner seeded from `OPENING_*` env
- 2026-11-19: the save button and the summary step on entry screens.

### Changed
- 2026-11-18 – 11-19: login rules and the login page layout for small phones (several commits: "login fix", "login rule changed", "login page buttons", "phone layout too smalll", "phone login fix").
- 2026-11-19: the Docker deployment configuration ("fix: configure Hisab Docker deployment", "cred", "fixes").

### Security
- 2026-11-19: `.env` and deployment backup files are git-ignored.
