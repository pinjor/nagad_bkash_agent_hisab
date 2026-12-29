# English language and dark mode — design

- **Date:** 2026-12-29 · **Asked by:** the owner (for the CEO) · **Status:** draft for the owner's approval
- **Clients:** the web (আমার হিসাব) and HISAB360, identical behaviour and wording (ADR-0007, ADR-0010)

## Why

Today every word on screen is Bangla. The ভাষা switch only changes digits (১২৩ / 123). The owner wants **English for everybody**, because the platform will grow into an enterprise product used by people who don't read Bangla. They also want a **dark mode**; today there is only the light look.

## Goals

1. **English, everywhere a person reads text:** every screen, button, message, error, popup, empty state, pocket name, system-written reason, and the backup Excel file.
2. **The language belongs to the person.** It is saved on their account, so it follows them to any phone or the web.
3. **A dark mode** with the choices সিস্টেম / লাইট / ডার্ক (System / Light / Dark), per phone.
4. **One shared list of every message**, used by both clients, so the wording stays identical and a third language later means translating one file.

## Non-goals

- Translating what people type: customer, shop, staff and person names, notes, addresses, remarks.
- More languages now (the shared list makes them possible later).
- Right-to-left layouts.
- The Play Store listing text (a separate owner task).
- Any change to money, sync, permissions or business rules.

## Anti-goals (a failure even if it "works")

- A Bangla word changes by accident. Today's Bangla copy stays exactly as it is.
- Web and app say different things in English.
- An old app build or the deployed web breaks. The API changes are additive.
- Dark mode text that is hard to read: body text must meet WCAG AA contrast (4.5:1).
- A screen that shows the language half-switched.

## Decisions taken with the owner

- English is for everybody (owner, 2026-12-29: "english for everybody. the platform will extend like enterprise solution in future").
- The language is per person; dark mode is per phone; Bangla and Light stay the defaults (owner: "yes go ahead").
- **ভাষা** has three choices:
  - **বাংলা**: Bangla words, Bangla digits (today's default)
  - **বাংলা (ইংরেজি সংখ্যা)**: Bangla words, English digits (today's "English" digits choice)
  - **English**: English words, English digits
- Dark mode ships first because it is smaller, then English. Each gets its own plan.

## Approaches considered

**English**
- **A. One shared message list plus a small lookup on each client (chosen).** All text lives in one JSON file of keys, each with `bn` and `en`. The web imports it directly. A script generates the Dart file for the app, and a check fails if that file is out of date or a key is missing a language. There is no new dependency: production builds with `bun install --frozen-lockfile`, and bun isn't available locally to update the lockfile.
- B. A standard library per client (i18next or react-intl on the web, Flutter's ARB files in the app). These are mature, but they mean two lists to keep identical (the parity problem again) and a new npm dependency.
- C. The server serves the text. There'd be one source, but the app must work offline from the first launch, so the text has to ship inside both clients anyway.

**Dark mode**
- **Web: the existing `.dark` class with colour tokens (chosen; the only sensible way).** The base shadcn tokens already have dark values. The redesign's own tokens and about 130 fixed colours move onto tokens with a dark value each.
- **App: a palette in the Flutter theme (`ThemeExtension`) that widgets read from the context (chosen).** The alternative, a global "current palette" with a full app rebuild on change, needs fewer edits, but it fights Flutter's `const` widgets and tests.

## Design: dark mode (part 1)

- **Setting:** সেটিংস → **থিম**: সিস্টেম / লাইট / ডার্ক (System / Light / Dark). It is saved on the phone: web IndexedDB settings, app drift settings. The default is লাইট. সিস্টেম follows the phone's own setting live.
- **Web:**
  - `<html class="dark">` is set from the choice before the first paint, so there's no flash of light.
  - `color-scheme` and `<meta name="theme-color">` follow the theme.
  - Every colour in `src/styles.css` becomes a token with a light and a dark value; no fixed colours remain.
- **App:**
  - `MaterialApp` gets `theme`, `darkTheme` and `themeMode`.
  - `HisabColors` and the `Hx` colours become a `HisabPalette` theme extension with `light` and `dark`.
  - Widgets read `context.hx.<name>`. The system bars follow the theme.
- **Colours:**
  - The brand green and the wallet colours (bKash pink, Nagad orange, Rocket purple) stay recognisable.
  - Wallet logos sit on a light chip in dark mode so they stay as published.
  - Money in and out keep their green and red, adjusted for contrast.
- **Proof:**
  - A unit test checks the contrast of the main text/background pairs in both palettes (≥ 4.5:1 for body text, ≥ 3:1 for large text and icons).
  - Each main screen has one widget or render test in dark mode.
  - The owner checks screenshots of every screen on the Pixel.

## Design: English (part 2)

### The message list
- **The file:** `src/i18n/messages.json`.
  - Keys are dotted names (`settings.language.title`). Each key has `bn` and `en`.
  - Placeholders look like `{name}`.
  - An English text that depends on a count has `one` and `other` forms (`1 entry`, `3 entries`). Bangla has a single form.
- **Web:** a `useText()` hook gives `t(key, params)` in the current language; plain functions take the language as an argument.
- **App:** `scripts/gen-messages.mjs` writes `mobile/lib/core/l10n/messages.g.dart`. Widgets call `context.t(key)`, and logic code takes the language.
- **Checks** (added to `npm run docs:check`):
  - Every key has both languages and the same placeholders in each.
  - The Dart file matches the JSON.
  - No Bangla text is left in screen code outside the list. An allow-list covers fixtures and tests.
- **Moving today's text:** every Bangla string moves into the list unchanged, so the existing Bangla tests keep passing as they are.

### Language per person
- **Server (additive):**
  - New column `users.lang`, nullable, one of `bn`, `bn-en`, `en`.
  - `GET /api/me` and the login response include `lang`. `POST /api/me/lang {lang}` works for any role. A bad value gives `bad_lang`.
- **Which language a client uses:**
  - Logged in: the account's `lang`.
  - If the account has never chosen one (null): the phone's current digits setting (`bn`, or `bn-en` for English digits), so nothing changes for anyone at upgrade.
  - The login screen uses the phone's last language.
- **Changing it:** it applies on the phone at once and is sent to the server.
  - Offline, it is kept as pending and sent on the next sync. The latest choice wins.
  - On login or refresh, the server's value replaces the phone's, unless a change is still pending.
- **The digits setting** becomes the ভাষা choice. Today's `digits` stays and is derived from the language (`bn` → Bangla digits, `bn-en` and `en` → English digits), so the number formatting code keeps its input.

### What changes with English
- **Dates and times:**
  - English uses `25 Dec 2026` and `3:40 PM`. Dhaka time stays the rule.
  - Day names in রিপোর্ট follow the language (`Today`, `Yesterday`, `Thu, 24 Dec`).
- **Money:** `৳ 1,23,400` keeps the taka sign and the South Asian grouping it uses today with English digits.
- **Pocket names:** shown from the list by pocket id: Cash, bKash, Nagad, Rocket, Flexiload, Pharmacy, Mobile. The server's stored `name_bn` is unchanged.
- **System-written text stored in the database:** shown through the list when it matches a known system text (`মানুষ মুছে ফেলা হয়েছে`, `ধার বাতিল হয়েছে`, `ফিরিয়ে নিন`, the default shop name `আমার দোকান` and owner name `মালিক`); anything else is shown as stored. Stored data is not rewritten.
- **Errors:** both clients already map server codes to text; they map through the list.
- **The backup Excel file:**
  - The server builds it in the downloader's language (`users.lang`, default `bn`): sheet names, headings, labels and the file name stay as they are.
  - The server's labels move into the same list; the server imports `src/i18n/messages.json` directly (same repo, same build).
  - The other Bangla in server code is stored data (system reasons, defaults) and stays; the no-Bangla check skips `src/server/`.
- **Help pages** (সাহায্য কেন্দ্র, আইন ও গোপনীয়তা) and the privacy page get English versions. The privacy page placeholders are still the owner's to fill.

### English wording
- I write the English: short, plain, consistent terms (Cash in, Cash out, Lend, Borrow, Repayment, Void, Backup, Staff, Admin, Owner).
- A review sheet (`docs/reference/copy/english-review.md`, generated: key · Bangla · English) goes to the owner and CEO. English goes live only after they approve it.

### Proof
- The existing Bangla tests keep passing unchanged.
- Every screen gets English tests for its main texts, its errors and one switch-and-back.
- The parity fixture gains English cases for numbers, dates, day names and pocket names, run by both clients.
- The server tests cover `POST /api/me/lang`, `lang` on me and login, and an English backup file.
- `docs:check` gains the message-list checks above.

## Rules and docs that change

- **AGENTS.md:** "UI copy is Bangla, copied from the web exactly" becomes "UI copy lives in `src/i18n/messages.json`; Bangla and English, identical on both clients".
- **New ADRs:** ADR-0025 (dark mode), ADR-0026 (English, language per person, the shared message list).
- **Also updated:** business rules (a language rule; the digits rule BR-xx), data-model (`users.lang`), API docs, the parity checklist, CHANGELOG, and the HISAB360 guide (how to add a message).

## Order and size

1. **Dark mode** (one plan): web tokens, app palette, the setting, contrast test, screenshots. Medium.
2. **English** (one plan), in this order:
   1. the message list and checks, and moving all Bangla text in unchanged
   2. language per person (server, settings)
   3. English wording and its review
   4. dates, numbers, pocket names, system text
   5. the backup file
   6. help pages
   7. tests per screen

   Large: it touches every screen, but mostly by moving text.

Each part is merged on the owner's OK and shipped as its own team build.

## Left to the builder

- Key names and how the list is grouped.
- The exact dark palette values, within the contrast rule. The owner judges the look from screenshots.
- Which English test cases each screen gets, beyond the rule above.
