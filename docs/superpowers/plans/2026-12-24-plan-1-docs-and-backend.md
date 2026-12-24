# Plan 1 — Project Documentation + Backend Additions — Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Document the existing web app and backend completely, pin the web's real behaviour in a shared parity fixture that both clients will test against, and add the one additive backend endpoint the mobile app needs.

**Architecture:** The docs live in `docs/` and are derived from the code, not from memory. Each rule cites a `file:line`. A JSON fixture (`docs/reference/fixtures/parity-cases.json`) holds input → output cases for money formatting, ledger merge and sync policy. A vitest test runs the web's own functions against it, so the fixture is proven to describe the live web, and Plan 2's Dart tests reuse the same file. A small Node script checks that every API route in `src/server/api.ts` is documented in `docs/api/openapi.yaml`.

**Tech Stack:** Markdown, OpenAPI 3.1, TypeScript, vitest 4, Node 22+ (`npm`; bun is not installed locally).

**Spec:** `docs/superpowers/specs/2026-12-24-hisab360-design.md`

## Global Constraints

- The web's behaviour is frozen. In `src/`, only these are allowed: the new file `src/server/app-version.ts`, one new route line in `src/server/api.ts`, and new `*.test.ts` files. No other file under `src/` changes.
- Work on the branch `hisab360` (`git switch -c hisab360` before Task 1). **Never push to `main`: a push to `main` deploys to the live server.** Commit only on `hisab360`. Pushing is the owner's call.
- No secret values in any doc. Env docs list names, purpose and defaults only.
- Money is integer paisa everywhere. Dates are `YYYY-MM-DD`. "Today" means Asia/Dhaka (UTC+6, no DST).
- Bangla UI strings are quoted exactly as they appear in the code.
- Every doc starts with `> Last verified against commit <short-sha> on <date>.`
- Run `npm install` once before Task 1 (there is no `node_modules` yet). Baseline: `npm test` must pass before any change. If it doesn't, stop and report.

## Review Focus

1. **The docs drift from the code** (an endpoint is added later and never documented). Expected: `npm run docs:check` fails. Pinned in Task 4.
2. **The env doc leaks a real secret from `.env`.** Expected: no `.env` value appears anywhere under `docs/`. Pinned in Task 6 as a verification step.
3. **A fixture case describes the behaviour we wish for instead of the web's real behaviour** (for example "fixing" the negative ধার দিয়েছি total). Expected: the vitest parity test runs the real web functions and fails. Pinned in Task 2.
4. **`/api/app/version` with unset or garbage env values.** Expected: safe defaults and HTTP 200, never 500. Pinned in Task 1.
5. **Entries near midnight in Dhaka** (the web picks the date with device-local time, while the server uses Dhaka time). Expected: the fixture records how the web actually behaves at 23:30 UTC (05:30 Dhaka the next day). Pinned in Task 2.

---

### Task 1: `GET /api/app/version` endpoint

**Files:**
- Create: `src/server/app-version.ts`
- Modify: `src/server/api.ts` (one route line, before the auth check)
- Modify: `.dockerignore` (add `mobile`)
- Test: `src/server/app-version.test.ts`

**Interfaces:**
- Produces: `appVersion(env?: NodeJS.ProcessEnv): { android: { min_build: number; latest_build: number; store_url: string } }`. HTTP `GET /api/app/version` returns this JSON with no auth. Plan 2 relies on these exact field names.

- [ ] **Step 1: Write the failing test** `src/server/app-version.test.ts`:

```ts
import { describe, expect, it } from "vitest";
import { appVersion } from "./app-version";

const STORE = "https://play.google.com/store/apps/details?id=com.apptriangle.hisab360";

describe("app version", () => {
  it("defaults when unset", () => {
    expect(appVersion({})).toEqual({ android: { min_build: 1, latest_build: 1, store_url: STORE } });
  });
  it("reads positive integers", () => {
    expect(appVersion({ ANDROID_MIN_BUILD: "3", ANDROID_LATEST_BUILD: "5", ANDROID_STORE_URL: "https://x.test/a" }).android)
      .toEqual({ min_build: 3, latest_build: 5, store_url: "https://x.test/a" });
  });
  it("ignores garbage and never lets latest fall below min", () => {
    expect(appVersion({ ANDROID_MIN_BUILD: "abc", ANDROID_LATEST_BUILD: "-2" }).android).toMatchObject({ min_build: 1, latest_build: 1 });
    expect(appVersion({ ANDROID_MIN_BUILD: "7", ANDROID_LATEST_BUILD: "4" }).android).toMatchObject({ min_build: 7, latest_build: 7 });
  });
  it("rejects a non-https store url", () => {
    expect(appVersion({ ANDROID_STORE_URL: "javascript:alert(1)" }).android.store_url).toBe(STORE);
  });
});
```

- [ ] **Step 2: Run and see it fail.** `npx vitest run src/server/app-version.test.ts` → FAIL, cannot resolve `./app-version`.
- [ ] **Step 3: Implement `appVersion` in `src/server/app-version.ts`.** Parse with `/^\d+$/` and `> 0`, otherwise use the default. `latest_build = Math.max(latest, min)`. Accept `store_url` only when it starts with `https://`.
- [ ] **Step 4: Wire the route** in `src/server/api.ts`, directly after the `/api/setup` line: `if (request.method === "GET" && path === "/api/app/version") return json(appVersion());`. Add `mobile` as a new line in `.dockerignore`.
- [ ] **Step 5: Run the tests.** `npm test` → all pass, including the existing `policy`, `opening`, `sync`, `ledger-view`, `SavedPopup`, `report-dhar` and `app-routing` tests.
- [ ] **Step 6: Commit** `git add src/server/app-version.ts src/server/app-version.test.ts src/server/api.ts .dockerignore && git commit -m "feat(api): add public GET /api/app/version for mobile update checks"`

### Task 2: Shared parity fixture, proven against the web

**Files:**
- Create: `docs/reference/fixtures/parity-cases.json`
- Test: `src/test/parity-fixture.test.ts`

**Interfaces:**
- Produces: the fixture schema below. Plan 2 (Dart) reads the same file at `../docs/reference/fixtures/parity-cases.json` relative to `mobile/`.

```jsonc
{
  "now": "2026-12-24T06:00:00Z",              // frozen clock for all date cases
  "toPaisa":   [{ "in": "500", "out": 50000 }, { "in": "abc", "error": true }],
  "taka":      [{ "paisa": 86795800, "digits": "bn", "out": "৳ ৮,৬৭,৯৫৮" }],
  "phoneOk":   [{ "in": "01711111111", "out": true }],
  "matchesQuery": [{ "query": "১০০", "parts": ["100 টাকা"], "out": true }],
  "inDhakaWindow": [{ "at": "2026-12-23T23:30:00Z", "range": "today", "out": true }],
  "dharPaisa": [{ "items": [{ "txn_type": "LEND", "amount_paisa": 100100 }], "out": { "given": 0, "taken": 0, "backIn": 0, "backOut": 0 } }],
  "mergeLedger": [{ "name": "...", "base": { /* LedgerCache */ }, "local": { /* pockets, transactions, legs, loans, events */ }, "out": { /* LedgerView */ } }],
  "reviewSync":  [{ "name": "...", "role": "employee", "body": { /* SyncBody */ }, "acceptedTxnIds": [], "rejected": [{ "id": "t3", "reason": "admin_only" }] }]
}
```

- [ ] **Step 1: Write the test** `src/test/parity-fixture.test.ts`. It loads the JSON with `readFileSync`, calls `vi.setSystemTime(new Date(fixture.now))`, and for every case in every section asserts the web function's output with `toEqual`. Functions: `toPaisa`, `taka`, `phoneOk`, `matchesQuery`, `inDhakaWindow` from `money.ts`; `dharPaisa` from `Reports.tsx`; `mergeLedger` from `ledger-view.ts`; `reviewSync` from `server/policy.ts`. Error cases assert `toThrow()`.
- [ ] **Step 2: Write the fixture cases.** At minimum (case → expected):
  - toPaisa: `"500"`→50000 · `"১২.৫"`→1250 · `"0.05"`→5 · `"12.345"`→error · `"abc"`→error · `"12345678901"`→error.
  - taka: 86795800 bn→`"৳ ৮,৬৭,৯৫৮"` · 86795800 en→`"৳ 8,67,958"` · 125050 bn→`"৳ ১,২৫০.৫"` · -500000 bn→`"৳ -৫,০০০"`.
  - phoneOk: `"01711111111"`→true · `"০১৭১১১১১১১১"`→true · `"0171111111"`→false · `"02711111111"`→false.
  - inDhakaWindow at `now`: 23:30Z the previous UTC day with `today`→true (it's already 05:30 on the 24th in Dhaka) · 6 days back with `7`→true · 7 days back with `7`→false · any date with `all`→true.
  - dharPaisa: LEND 100100 + REPAY_IN 600100 → `given: -500000` (this is the negative "ধার দিয়েছি" on screenshot 1).
  - mergeLedger:
    - (a) base CASH 100000, local CASH_OUT 30000 (leg CASH −30000, today) → CASH 70000, `today.cash_out_paisa` 30000
    - (b) a void local txn is ignored
    - (c) local lend loan 5000 + local repayment 2000 → lendOpen +3000, lendCount +1
    - (d) local repayment 1000 on a cached open lend loan → lendOpen −1000
  - reviewSync:
    - employee OPENING → `admin_only`
    - employee repayment event → `admin_only`
    - employee void → `admin_only`
    - leg with pocket `"XYZ"` → `bad_leg`
    - admin replaying the same txn twice → accepted both times
- [ ] **Step 3: Run.** `npx vitest run src/test/parity-fixture.test.ts` → PASS. If a case fails, **the fixture is wrong, not the web.** Fix the expected value to match the web, and add a note in Task 3's known-issues if the real value is surprising.
- [ ] **Step 4: Commit** `git add docs/reference/fixtures/parity-cases.json src/test/parity-fixture.test.ts && git commit -m "test: add shared web/mobile parity fixture pinned to current web behaviour"`

### Task 3: Business rules + known issues

**Files:**
- Create: `docs/product/business-rules.md`, `docs/quality/known-issues.md`

- [ ] **Step 1: Write `business-rules.md`** with one numbered rule per behaviour (`BR-01`…), each with its `file:line` source. Sections:
  - pockets: the 7 IDs, Bangla names, order
  - transaction types and leg signs: CASH_IN, CASH_OUT, FLEXI, LEND, BORROW, REPAY_IN, REPAY_OUT, OPENING
  - one pocket per entry
  - required fields per pocket: phone required except for PHARMA and MOBILE; PHARMA needs `party = "<name> × <qty>"`; MOBILE needs `party = model`
  - which pockets a loan may use: no PHARMA or MOBILE; no FLEXI when borrowing
  - opening balance: admin only, once, PIN check online, 10-second undo
  - loans: open, partial and closed states; only admin repays; repayment ≤ remaining
  - the balance check against the total of all pockets, on the client and the server
  - roles matrix (what admin and employee can see and do, per screen and per API)
  - "today" and date ranges
  - the report formulas, including `dharPaisa`
  - PIN and phone formats, including Bangla digits being accepted
  - Link each rule to its fixture case name where one exists.
- [ ] **Step 2: Write `known-issues.md`.** One entry per issue (`KI-01`…), each with what happens, where (`file:line`), the impact, and "Kept by owner decision 2026-12-24". The issues:
  - refused entries stuck on the phone (`sync.ts`)
  - a refused synced repayment still moving money (`ledger.ts` applySync order)
  - FLEXI txn type never created, so ফ্লেক্সিলোড is always ৳0 in reports
  - reports cap at 400 rows and the loans list has no pagination
  - the subtitle "এই কর্মচারীর কাজ" on a khata person (`Shell.tsx`)
  - device-local entry date
  - the register path in `syncPending` that can never run
  - the party-name guess in `dayHistory` by timestamp and amount
  - the lend rejection matched to its loan by amount
  - no employee removal, and no entry correction apart from the opening undo
  - unused code: PinLock, voice, hide-balance, FuturePage, `/api/entries`, `/api/reports/day`, `JWT_SECRET`
  - the whole schema re-run on every start, with no migrations
- [ ] **Step 3: Verify.** Every `file:line` cited exists: `grep -oE '\(src/[^)]+:[0-9]+\)' docs/product/business-rules.md docs/quality/known-issues.md` and spot-check 10 with `sed -n`. Every fixture case name in the rules exists in the JSON.
- [ ] **Step 4: Commit** `git add docs/product/business-rules.md docs/quality/known-issues.md && git commit -m "docs: business rules and known issues"`

### Task 4: API reference + OpenAPI + drift check

**Files:**
- Create: `docs/api/reference.md`, `docs/api/openapi.yaml`, `scripts/check-api-docs.mjs`
- Modify: `package.json` (add the script `"docs:check": "node scripts/check-api-docs.mjs"`)

**Interfaces:**
- Produces: `npm run docs:check` exits 0 when every `(method, path)` in `src/server/api.ts` is in `openapi.yaml`, and 1 otherwise, printing the missing ones.

- [ ] **Step 1: Write `scripts/check-api-docs.mjs`.**
  - Extract the routes from `api.ts` with the regex `request\.method === "(GET|POST|PATCH|DELETE)" && path === "([^"]+)"`, plus the three regex routes, which map to `/api/employees/{id}/pin`, `/api/employees/{id}/phone`, `/api/loans/{id}` (PATCH) and `/api/transactions/{id}/void`.
  - Parse `openapi.yaml` path keys with a line regex `^  (/api/[^:]+):`.
  - Diff the two lists.
- [ ] **Step 2: Run it on an empty `openapi.yaml`** (`openapi: 3.1.0\npaths: {}`) → exit 1, listing all 25 `(method, path)` pairs (24 existing + `/api/app/version`).
- [ ] **Step 3: Write the full `openapi.yaml`** for every route:
  - auth: none, or bearer/cookie `hisab_session`
  - the role required
  - request and response schemas taken from the `ledger.ts` return shapes
  - the error codes: 400 `bad_*`, 401 `unauthorized`/`bad_login`, 403 `forbidden`, 404 `not_found`, 405, 409 `shop_exists`/`name_taken`/`phone_taken`, 500 `server`
  - all `/api/sync` rejection reasons: `bad_txn`, `admin_only`, `bad_status`, `bad_leg`, `bad_person`, `bad_loan`, `bad_event`, `missing_loan`, `missing_person`, `missing_txn`, `over_balance`, `bad_repayment`
- [ ] **Step 4: Write `reference.md`**: a human-readable version with one curl example per endpoint, and a "used by web / used by mobile / unused" column.
- [ ] **Step 5: Verify.** `npm run docs:check` → exit 0. `npx -y @redocly/cli lint docs/api/openapi.yaml` → no errors.
- [ ] **Step 6: Commit** `git add docs/api scripts/check-api-docs.mjs package.json && git commit -m "docs: API reference, OpenAPI spec and route drift check"`

### Task 5: Architecture — overview, sync protocol, data model

**Files:**
- Create: `docs/architecture/overview.md`, `docs/architecture/sync-protocol.md`, `docs/architecture/data-model.md`

- [ ] **Step 1: `overview.md`** covers:
  - a Mermaid diagram: phone (web PWA / HISAB360) → `/api/*` (Nitro node-server, `src/server.ts`) → Postgres
  - the SSR route tree
  - where state lives
  - the PWA service-worker rules (`vite.config.ts`, `pwa.ts`)
  - the deploy topology (GitHub Actions → SSH → `docker compose`)
- [ ] **Step 2: `sync-protocol.md`** is normative ("both clients MUST"). It covers:
  - the outbox row shapes, field by field, from `buildOutbox`
  - what each `queue*` writer writes, including leg signs and the party lookup
  - the request and response of `/api/sync`
  - the server processing order (people → transactions with the pool check → legs → loans → loan_events → voids)
  - the client purge rule: accepted ids, plus `admin_only` ids applied to transactions, to legs by `txn_id`, and to loan_events
  - the triggers: after a save, on coming back online, every 15 seconds
  - the refresh calls and the cache shape (`LedgerCache`)
  - the screen merge (`mergeLedger`, `loansWithPending`, the report merge in `Reports.tsx`)
  - Cite KI numbers for the quirks.
- [ ] **Step 3: `data-model.md`** covers:
  - every Postgres table and column from `server/sql/001_init.sql`, with type, null rule, meaning and the indexes
  - the Dexie stores (v1 and v2), marking the unused ones (products, stock_batches, phone_units, reminders, day_closes, conflicts)
  - a column-by-column mapping table Postgres ↔ Dexie ↔ the HISAB360 SQLite tables that Plan 2 Task 3 will define (the same column names as Dexie)
- [ ] **Step 4: Verify.** Every Postgres column in `001_init.sql` appears in `data-model.md`: `grep -oE '^\s+[a-z_]+ (uuid|text|int|bigint|date|boolean|timestamptz)' server/sql/001_init.sql`, then check each name with grep.
- [ ] **Step 5: Commit** `git add docs/architecture && git commit -m "docs: architecture, sync protocol and data model"`

### Task 6: Security risks + operations

**Files:**
- Create: `docs/security/known-risks.md`, `docs/operations/environment.md`, `docs/operations/deployment.md`, `docs/operations/runbook.md`

- [ ] **Step 1: `known-risks.md`**, entries `SR-01`… Each has severity, what an attacker can do, where (`file:line`), the planned fix, and "Deferred by owner 2026-12-24 until scale-up". The risks:
  - plaintext `pin_note`, exposed via `/api/me` and `/api/employees`
  - no login rate limit on a 4-digit PIN
  - logout doesn't delete the session row
  - `/api/setup` is public
  - `/api/register` is open
  - session tokens are stored unhashed
  - the `users_shop_phone` index makes phone unique per shop only, while login needs it unique globally
  - the deploy runs `git reset --hard` on the server
  - Postgres is published on `127.0.0.1:3318`
- [ ] **Step 2: `environment.md`** is a table of every variable in `docker-compose.yml`, the `.env` keys, and `src/server/*`: name, read by, required?, default, purpose. Mark the unused ones (`JWT_SECRET`, `NUXT_PUBLIC_SITE_URL`, `INIT_DB`). Include the new `ANDROID_*` from Task 1.
- [ ] **Step 3: `deployment.md`** covers:
  - the workflow step by step
  - the server path `/var/www/hisab`
  - the required GitHub secrets (`STAGE_HOST`, `STAGE_USER`, `STAGE_KEY`)
  - "pushing to main = live deploy"
  - rollback: `git reset --hard <sha>`, then `docker compose up -d --build`
  - backup: `docker exec hisab-postgres pg_dump -U "$POSTGRES_USER" "$POSTGRES_DB" | gzip > hisab-$(date +%F).sql.gz`
  - restore, with the exact commands
- [ ] **Step 4: `runbook.md`** covers each of these with symptom → check → fix and exact commands:
  - server down
  - "সার্ভার ধীর" in the header
  - pending count stuck (KI)
  - the owner forgot their PIN (SQL to set a new `pin_hash`/`pin_salt` via a one-off node script using `hashPin`)
  - reseeding the first owner
  - reading the logs: `docker compose logs -f web`
- [ ] **Step 5: Verify that no secrets leaked.** Run `node -e "const fs=require('fs');const vals=fs.readFileSync('.env','utf8').split(/\r?\n/).map(l=>l.split('=').slice(1).join('=').trim()).filter(v=>v.length>=6);const hit=require('child_process').execSync('git ls-files -co --exclude-standard docs').toString().split('\n').filter(Boolean).filter(f=>vals.some(v=>fs.readFileSync(f,'utf8').includes(v)));console.log(hit.length?hit:'clean');process.exit(hit.length?1:0)"` → `clean`.
- [ ] **Step 6: Commit** `git add docs/security docs/operations && git commit -m "docs: security risk register and operations guides"`

### Task 7: Product docs — PRD + SRS

**Files:**
- Create: `docs/product/PRD.md`, `docs/product/SRS.md`

- [ ] **Step 1: `PRD.md`** covers:
  - the problem
  - the users (the owner লিটন-type shop owner, staff), with a role summary
  - current features per screen, linked to screenshots `docs/reference/web-screens/N.jpg`
  - success measures (every entry is recorded the same day, balances match the real pockets, offline entries reach the server)
  - non-goals (from spec §2)
  - the roadmap: scale-up items: multi-shop, security fixes SR-*, two-sided MFS entries, commission, entry correction, employee removal, app lock, iOS
- [ ] **Step 2: `SRS.md`** covers:
  - functional requirements `FR-<area>-NN`, one per behaviour per screen, each tracing to a BR-/API route
  - non-functional requirements `NFR-NN`: offline entry, Bangla UI and digits, the 15-second sync, the report 400-row limit, browser and Android support, PWA caching
  - a traceability table FR → BR → test (fixture case or vitest file)
- [ ] **Step 3: Verify.** Every BR-NN in `business-rules.md` is referenced by at least one FR: `grep -oE 'BR-[0-9]+' docs/product/business-rules.md | sort -u` compared with the same grep on `SRS.md`.
- [ ] **Step 4: Commit** `git add docs/product/PRD.md docs/product/SRS.md && git commit -m "docs: PRD and SRS"`

### Task 8: Decisions, changelog, README, agent rules, screenshot index

**Files:**
- Create: `docs/decisions/0001-integer-paisa.md` … `docs/decisions/0011-monorepo-mobile.md`, `docs/decisions/README.md`, `CHANGELOG.md`, `CLAUDE.md`, `docs/reference/web-screens/README.md`
- Modify: `README.md` (full rewrite), `AGENTS.md` (full rewrite; drop the Lovable block)

- [ ] **Step 1: Write the ADRs** in the format Context / Decision / Consequences / Status / Date:
  - 0001 integer paisa
  - 0002 offline outbox + server-authoritative sync
  - 0003 one pocket per entry
  - 0004 cookie + bearer session auth
  - 0005 single-shop seeding via OPENING_* env
  - 0006 schema applied at startup (superseded later by migrations)
  - 0007 behaviour frozen for HISAB360 parity
  - 0008 security fixes deferred
  - 0009 Lovable dropped
  - 0010 Flutter approach A (offline client)
  - 0011 monorepo with `mobile/`; package `com.apptriangle.hisab360`; real pocket logos kept
  - `README.md` is the index.
- [ ] **Step 2: `CHANGELOG.md`** in Keep-a-Changelog format. An `[Unreleased]` section with this plan's additions, and a `[0.1.0] – 2026-11-19` section that summarises the 22 commits from `git log --reverse --format='%h %ad %s' --date=short`.
- [ ] **Step 3: `README.md` rewrite** covers:
  - what it is
  - quick start: `npm install`, `npm run dev` (needs `DATABASE_URL` and a local Postgres via `docker compose up -d postgres`), `npm test`, `npm run docs:check`
  - Docker
  - the mobile pointer (`mobile/`, Plan 2)
  - a docs map
- [ ] **Step 4: `AGENTS.md` rewrite + `CLAUDE.md`**. `CLAUDE.md` contains `@AGENTS.md` plus Claude-specific notes. The rules:
  - behaviour frozen unless the owner approves (ADR-0007)
  - integer paisa
  - Bangla strings copied exactly
  - every API change goes through the `hisab-api-change` skill and `npm run docs:check`
  - every sync change updates `sync-protocol.md` and the parity fixture
  - never push to `main` without the owner's OK
  - never commit `.env`
  - keep feature components under `src/features` (the existing rule)
  - Keep the useful existing rules (Dexie access after hydration, the PWA guard).
- [ ] **Step 5: `web-screens/README.md`**: a table with each file and what it shows (1 reports · 2 khata loan detail · 3 settings · 4 khata list · 5–6 khata new borrow · 7 person detail · 8 khata new lend · 9–11 new entry · 12 entry summary · 13–14 home).
- [ ] **Step 6: Verify.** All the relative links in `README.md`, `AGENTS.md` and `docs/**/*.md` resolve: `node -e` script or `npx -y markdown-link-check -q <file>` for each file → no dead links.
- [ ] **Step 7: Commit** `git add README.md AGENTS.md CLAUDE.md CHANGELOG.md docs/decisions docs/reference/web-screens && git commit -m "docs: ADRs, changelog, README and agent rules"`

### Task 9: Project Claude skills

**Files:**
- Create: `.claude/skills/hisab-api-change/SKILL.md`, `.claude/skills/hisab-db-migration/SKILL.md`, `.claude/skills/hisab-parity-check/SKILL.md`, `.claude/skills/hisab-release-android/SKILL.md`

- [ ] **Step 1: Write each skill** with YAML frontmatter `name` + `description` (the description says when to use it) and a checklist body:
  - `hisab-api-change`: additive-first. Update `openapi.yaml` and `reference.md`, run `npm run docs:check`, update the Dart `HisabApi` (Plan 2) and the fixture if behaviour changes, write an ADR if it's a breaking change.
  - `hisab-db-migration`: back up first (the deployment.md command); idempotent SQL only (`if not exists`); no destructive change without the owner's OK; update `data-model.md`.
  - `hisab-parity-check`: for a web change, list the affected BR/FR, update the fixture, run vitest and `flutter test`, tick `docs/mobile/parity-checklist.md`.
  - `hisab-release-android`: bump `version:` in `mobile/pubspec.yaml`, run `flutter build appbundle --release --dart-define-from-file=env/prod.json`, sign with the upload key from outside the repo, upload to the Play internal track, then set `ANDROID_LATEST_BUILD` on the server. Prepare the Play review note on the bKash/Nagad/Rocket logos (spec §9 Q1) and the Financial features declaration.
- [ ] **Step 2: Verify.** Each file starts with `---\nname: ` and has a `description:` line under 300 characters.
- [ ] **Step 3: Commit** `git add .claude/skills && git commit -m "chore: project skills for API, migration, parity and Android release"`
