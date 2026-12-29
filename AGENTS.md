# Project rules (humans and AI agents)

This repo holds the আমার হিসাব web app, its API, and the HISAB360 Flutter app (`mobile/`). Read [README.md](README.md) first. Every rule below is backed by a doc or ADR.

## Never
- **Never push to `main` without the owner's OK.** A push to `main` deploys to production (`.github/workflows/deploy.yml`).
- Never rewrite published history (force-push, or amend/rebase pushed commits).
- Never commit `.env`, keystores (`*.jks`, `key.properties`), secrets in `mobile/env/*.json` (those files hold only public API URLs), real customer phones, or PINs. Docs use dummy phones (`01711111111`, `01722222222`, `01733333333`).
- Never commit `package-lock.json`. `bun.lock` is the lockfile.
- Never change a business rule (`docs/product/business-rules.md`) or a known issue's behaviour without an owner decision and a new ADR (ADR-0007).
- Never change security behaviour without an owner decision (ADR-0008).

## Money, dates, text
- Money is **integer paisa** everywhere. New fields that hold money are named `*_paisa` (ADR-0001).
- "Today" and report ranges are **Asia/Dhaka**.
- UI copy lives in `src/i18n/messages.json`: Bangla and English, identical on both clients (ADR-0026). After editing it, run `npm run messages`; `npm run docs:check` fails when the app's copy is stale, an English text is missing, or Bangla is left in screen code. Digits follow the person's ভাষা (Bangla by default).

## Backend (`src/server/`)
- Routes live in `src/server/api.ts`. Every route change updates `docs/api/openapi.yaml` and `docs/api/reference.md`; `npm run docs:check` must pass. Use the `hisab-api-change` skill.
- Changes must be **additive**. The deployed web and released HISAB360 builds keep working (no renames or removed fields).
- Every query is scoped by `shop_id`. SQL uses postgres.js tagged templates only (no string building).
- The schema is `server/sql/001_init.sql`, applied at startup. Only idempotent, additive DDL goes there. Use the `hisab-db-migration` skill (ADR-0006).

## Web app (`src/features/`, `src/routes/`)
- Keep feature components under `src/features`, each under 200 lines. Route files stay thin.
- Every write goes to the Dexie outbox first, then `syncNow()`. Screens read the server cache merged with pending rows (`mergeLedger`, `loansWithPending`). Never read balances straight from the network.
- Register the service worker only through the guarded PWA wrapper (`src/features/foundations/pwa.ts`), never in dev or preview.
- Foundation state lives in the shared provider around `<Outlet>` (`Provider.tsx`).

## Mobile (`mobile/`)
- How to run, test, build and release it: [docs/mobile/HISAB360.md](docs/mobile/HISAB360.md). What it must match: [docs/mobile/parity-checklist.md](docs/mobile/parity-checklist.md).
- It mirrors the web's behaviour and copy (ADR-0007, ADR-0010). The sync and merge code must pass `docs/reference/fixtures/parity-cases.json`. After any change to sync, merge, money, or search, run the `hisab-parity-check` skill.
- The token lives only in `flutter_secure_storage` (`hisab_token`).
- The package id `com.apptriangle.hisab360` is permanent. Releases follow the `hisab-release-android` skill.

## Docs
- When code behaviour changes, update the matching doc in the same commit: business rules, sync protocol, data model, API.
- Add an entry to `CHANGELOG.md` under `[Unreleased]` for every user-visible change.
- Make each new decision an ADR in `docs/decisions/` (the next number) and list it in the decisions README.

## Checks before every commit
```sh
npm test
npm run docs:check
cd mobile && flutter analyze && flutter test   # when mobile/ changed
```
