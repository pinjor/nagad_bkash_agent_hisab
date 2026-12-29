# ADR-0026: English for everybody, a ভাষা saved on each person's account

- **Status:** Accepted · **Date:** 2026-12-29 · **Decided by:** the owner
- **Design:** [English and dark mode](../superpowers/specs/2026-12-29-english-and-dark-mode-design.md) (part 2) · plan [English](../superpowers/plans/2026-12-29-english.md)

**Context.** Every word on both clients was Bangla, written straight into the screens. The CEO asked for English, and the owner set the aim: "english for everybody. the platform will extend like enterprise soluation in future". A shop's staff don't all read the same language, and later businesses won't either, so the language belongs to the person, not the phone or the shop. The owner approved the design ("yes go ahead"), including the three choices, with Bangla as the default.

**Decision.**
- **Three choices** in সেটিংস → **ভাষা**: `বাংলা` (`bn`), `বাংলা (ইংরেজি সংখ্যা)` (`bn-en`) and `English` (`en`). Each choice is written in its own language on both clients, so anyone can find the way back. They replace the old বাংলা / English digits switch.
- **Saved on the account:** `users.lang` (nullable, additive DDL), set with `POST /api/me/lang` and returned by `POST /api/login` and `GET /api/me`. Any role can set their own; nobody sets anyone else's.
- **Digits are derived:** `bn` → Bangla digits, `bn-en` and `en` → English digits. The existing `digits` setting is still written alongside, so number code and older builds keep working.
- **Null falls back to the phone:** an account that never chose follows the phone's `digits` (`bn` → `bn`, `en` → `bn-en`). Nobody's screen changes at upgrade.
- **Offline and pending:** a choice applies at once. Offline it is kept in `settings.lang` with `lang_pending` (Dexie; drift schema v5) and sent when online. The latest of several choices wins, a refresh doesn't overwrite a pending choice with the server's, and logging out drops it, so the next person on the phone doesn't inherit it.
- **One list:** every text a person reads lives in `src/i18n/messages.json`, one key with `bn` and `en`. The web imports it; `npm run messages` generates the app's `messages.g.dart` and the review sheet `docs/reference/copy/english-review.md`. English texts that depend on `{count}` have one/other forms; numbers inside a text follow the language's digits.
- **Checks** (`scripts/check-messages.mjs`, run by `npm run docs:check`): the app's copy matches the list; every key has English with the same placeholders; every key used in code exists; no Bangla is left in screen code; no date or pocket name is shown the old Bangla-only way. `scripts/bangla-allow.json` lists the few permanent exceptions, each with its reason: stored data and the Bangla date engine. The server is skipped, because its Bangla is stored data.
- **Stored data is never rewritten.** Pocket names show from the list by id; known system texts (`মানুষ মুছে ফেলা হয়েছে`, `ধার বাতিল হয়েছে`, `ফিরিয়ে নিন`, `আমার দোকান`, `মালিক`) show in the reader's language; anything typed shows as typed. The test reset's confirm word stays `রিসেট` in every language, because it is the value the server checks.
- **Dates** in English: `25 Dec 2026`, `25 Dec, 3:40 PM`, `3:40 PM`; রিপোর্ট day titles `Today`, `Yesterday`, `Thu, 24 Dec`. All Asia/Dhaka. Money keeps `৳` and the South Asian grouping.
- **The backup file** is built in the downloader's language: English for `en`, else Bangla. Dates stay `YYYY-MM-DD HH:MM` and the file name is unchanged.
- **The review gate:** English goes live only after the owner and the CEO approve the review sheet. The branch is not merged before that.

**Consequences.**
- Bangla is unchanged, byte for byte: each text moved into the list as it was, and the existing tests pass.
- A new text is a new key in `messages.json` with both languages, then `npm run messages`. Screens call `tx('key')` on the web and `tr('key')` in the app; text kept in module constants must be a getter, so it follows a language switch.
- Schema: `users.lang` on the server (take a production backup before deploying); drift goes to v5 (`settings.lang`, `settings.lang_pending`); Dexie stays at version 3 (the fields aren't indexed).
- API (additive): `POST /api/me/lang`, `lang` on `POST /api/login` and `GET /api/me`.
- Older app builds ignore `lang` and keep using their digits switch; their choice doesn't reach the account.
