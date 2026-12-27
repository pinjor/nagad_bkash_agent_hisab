# Owner edit and বাতিল: implementation plan

> **For agentic workers:** REQUIRED SUB-SKILL: superpowers:executing-plans. Steps use checkbox (`- [ ]`) syntax.

**Goal:** the owner edits and makes বাতিল entries, loans, repayments, people, তথ্য records and the opening, on the web and in HISAB360, with every total staying consistent.

**Architecture:** in-place edits with a `ledger_edits` audit row, বাতিল flags (`transactions.status`, `loans.voided_at`, `loan_events.voided_at`, `people.deleted_at`), explicit `loan_id` / `loan_event_id` links on money entries, and bundle-aware `applySync`. One owner action = one DB transaction.

**Tech stack:** TanStack Start + postgres.js (server), React + Dexie (web), Flutter + drift + riverpod (HISAB360).

**Spec:** [2026-12-27-owner-edit-and-void-design.md](../specs/2026-12-27-owner-edit-and-void-design.md)

## Global Constraints

- Owner only (`forbidden` 403); online only; this device's outbox empty first.
- API additive only; `docs/api/openapi.yaml` + `reference.md`; `npm run docs:check`.
- DDL idempotent and additive; every query `shop_id`-scoped; postgres.js tagged templates only.
- Money integer paisa. UI copy Bangla, identical on both clients (spec "Copy").
- Web feature components < 200 lines. `npx tsc` error count stays 101.
- Each part: CHANGELOG, ADR, business rules, sync-protocol, parity checklist in the same commit. Commit on `hisab360` only.

## Review Focus

1. A money entry that is active while its loan/repayment is বাতিল (or the reverse) after any sequence: integration invariant check after every step.
2. Old clients' batches without links: the exact-match fallback.
3. Staff phones holding rows for deleted people / বাতিল loans: accepted as বাতিল, purged.
4. Report totals on new clients ignoring বাতিল lines; older clients never receiving them.
5. Loan status / closed_at after principal edits and repayment বাতিল.

---

## Part A: foundations, sync bundles, entries in রিপোর্ট (ADR-0017)

### Task A1: schema and the real-database test harness
- Modify `server/sql/001_init.sql`: columns, `ledger_edits`, link backfill (spec "Data model").
- Create `src/server/it/harness.ts`: builds a throwaway `<POSTGRES_DB>_it` database from `.env` (values never printed), sets `DATABASE_URL`, seeds a shop with an owner and a staff member; `invariants(shop_id)` runs I1–I8 as SQL and returns the broken ones.
- Create `src/server/it/schema.it.test.ts`: the DDL runs twice cleanly; the backfill links an exact pair and skips ambiguous ones. Skipped when the database is unreachable.

### Task A2: entry edit and বাতিল
- Create `src/server/edits.ts`: `shopTotal`, `guardTotal` (I8), `audit`, `editEntry`, `voidEntry` (+ the existing OPENING undo path unchanged).
- Routes in `api.ts`; `fail()` maps `already_void`, `over_balance`, `below_repaid`, `unlinked`, `not_editable` to 409.
- Tests `src/server/it/entries.it.test.ts`: sequences 1–6, 23, 24.

### Task A3: sync bundles
- `policy.ts`: `SyncTxn.loan_id?`, `loan_event_id?`; `applySync` bundles (spec "Sync"); party from the person's current name.
- Tests `src/server/it/sync.it.test.ts`: sequences 14–19 (14/15 with people/loans made deleted/বাতিল directly by SQL until Part B).

### Task A4: reads and history
- `dayHistory`: `voided=1`, `status`, `edited`; every loan/event/people query filters বাতিল/deleted; `GET /api/edits`.
- Tests: hidden by default, present with `voided=1`; old shape unchanged.
- Docs: openapi, reference.

### Task A5: web
- Outbox rows carry `loan_id` / `loan_event_id`; `buildOutbox` sends them.
- `src/features/foundations/owner-edit.ts`: `ownerReady()` (online + sync + empty outbox), `ownerError(code)`.
- রিপোর্ট: `voided=1`, বাতিল lines greyed and out of totals, line detail with এডিট / মুছুন / history (`EntryEdit.tsx`).
- Tests (vitest + RTL).

### Task A6: HISAB360
- drift schema v3: `loan_id`, `loan_event_id` on outbox transactions; sync sends them.
- `HisabApi`: edit/void/edits/reportDays(voided).
- রিপোর্ট detail sheet with এডিট / মুছুন / history; বাতিল lines; totals.
- Tests (widget + api).

### Task A7: docs and commit
- ADR-0017; BR-38; sync-protocol §5/§7/§8; known issues KI-02/KI-07 fixed, KI-11 partly; CHANGELOG; parity rows; full checks; commit.

## Part B: খাতা (ADR-0018)

- B1 server: `editPerson`, `deletePerson`, `editLoan`, `voidLoan`, `voidRepayment` + routes; tests sequences 7–13, 25.
- B2 web: person page এডিট / মুছুন; loan card এডিট / মুছুন; repayment line মুছুন; tests.
- B3 HISAB360: the same; tests.
- B4 docs (ADR-0018, BR, parity, CHANGELOG), live round trip, commit.

## Part C: তথ্য and শুরুর হিসাব (ADR-0019)

- C1 server: `editInfo`, `editOpening` + routes; tests sequences 21–22.
- C2 web + C3 HISAB360: তথ্য detail এডিট; সেটিংস → শুরুর হিসাব এডিট; tests.
- C4 docs, full checks, commit.
