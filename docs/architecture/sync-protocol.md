# Sync Protocol (normative)

> Last verified against commit ac99d72 on 2026-12-24.

Both clients, the web app and HISAB360, **MUST** follow this document exactly, so that the same actions give the same server state and the same numbers on screen. A change here needs an ADR and an update of `docs/reference/fixtures/parity-cases.json`, then must be made in both clients (the `hisab-parity-check` skill). Quirks kept on purpose are marked with their KI number.

Web sources: `src/features/foundations/db.ts` (writers), `sync.ts` (send and purge), `Provider.tsx` (loop and refresh), `ledger-view.ts` (merge). Server sources: `src/server/policy.ts` and `src/server/ledger.ts` `applySync`.

## 1. The model

- The client never edits server data in place. It **appends** rows to a local outbox, keyed by UUID v4 ids it generates itself.
- The outbox is sent whole to `POST /api/sync`. The server inserts each row with `on conflict (id) do nothing`, so re-sending is safe (idempotent).
- Accepted rows are deleted from the outbox. From then on the client shows them through the **server copy** (`LedgerCache`) that it refreshes after every sync.
- What the screens show = server copy + whatever is still in the outbox (§7).

## 2. Outbox rows

The local tables have the same names in Dexie and drift. All timestamps are epoch milliseconds.

| Table | Fields (sent → server) | Local-only fields |
|---|---|---|
| `transactions` | `id`, `txn_type`, `amount_paisa` (always positive), `date` (`YYYY-MM-DD`), `status` (`active`\|`void`), `created_at`, `void_reason?`, `phone` (`''` if none), `party` (`''` if none) | `updated_at`, `device_id`, `synced` (false), `version` (1), `deleted` (false), `writer` |
| `txn_legs` | `id`, `txn_id`, `pocket_id`, `amount_paisa` (signed) | — |
| `people` | `id`, `name`, `phone` (`''` if none), `created_at` | `writer`, `synced` |
| `loans` | `id`, `person_id`, `direction` (`lend`\|`borrow`), `principal_paisa`, `pocket_id`, `opened_at`, `due_at` (number or `null`) | `status` (`open`), `synced`, `writer` |
| `loan_events` | `id`, `loan_id`, `type` (`open`\|`repayment`), `amount_paisa`, `at`, `note?` | `synced`, `writer` |
| `txn_info` (BR-36) | `txn_id`, `phone`, `name`, `address`, `remarks`, `created_at` | `writer` |
| `photos` (BR-36) | not sent by `/api/sync`; uploaded with `PUT /api/photos/{id}` (§6a) | `id`, `phone`, `kind`, `content_type`, the image bytes, `created_at` |

`device_id`: the web creates a new UUID at each login and stores it in `session.device_id`. It is sent once per payload, not per row.

`writer` = the logged-in user's `name`, trimmed, kept only for display while the row is pending.

## 3. Writers: what each action appends

Each writer runs in **one local transaction**: all of its rows are saved, or none are. "today" below is the entry date (BR-10). The web uses the device-local date; HISAB360 uses Asia/Dhaka (KI-06).

| Action | Rows appended |
|---|---|
| `saveOpening(amounts, shop)` | 1 transaction `OPENING`, amount = the sum; 1 leg `+amount` per pocket in `amounts`. Also sets `settings.configured = true` and the shop name |
| `queueEntry(type, pocket, amount, {pocket_to?, phone, party})` | 1 transaction `type`. Legs: with `pocket_to` (no screen uses it): `pocket −amount` and `pocket_to +amount`. Otherwise one leg on `pocket`, signed `−amount` for `CASH_OUT` and `+amount` for anything else. With `info` (a তথ্য record, BR-36): also 1 txn_info row with `txn_id` = the transaction's id, in the same local transaction |
| `queuePhotos(phone, photos)` | 1 photos row per photo (at most 6), already shrunk to ≤ 1600 px JPEG |
| `queuePerson(name, phone)` | 1 people row (name and phone trimmed) |
| `queueLoan({person_id, direction, principal, pocket, due_at?})` | 1 loans row (`status: open`); 1 loan_event `open` with amount = principal; 1 transaction `LEND`/`BORROW` with `party` = the person's name; 1 leg on `pocket`, signed `−principal` for lend and `+principal` for borrow. All four share the same `now` timestamp |
| `queueRepayment({loan_id, amount, pocket, direction})` | 1 loan_event `repayment`; 1 transaction `REPAY_IN` (lend) or `REPAY_OUT` (borrow) with `party` = the person's name; 1 leg on `pocket`, signed `+amount` for REPAY_IN and `−amount` for REPAY_OUT. Clients pass the loan's own pocket |
| `undoOpening(id)` | If the opening transaction is still in the outbox: delete it and its legs, and set `configured = false`. Otherwise call `POST /api/transactions/{id}/void` directly (online) |

**Party name lookup** (`partyName`): the local `people` row's name, otherwise the name in the cached `LedgerCache.people`, otherwise the fallback (for repayments, the cached loan's `person_name`). It is cut to 80 characters.

## 4. Request and response

`POST /api/sync`, authenticated, with the body:

```json
{ "device_id": "…", "transactions": [...], "legs": [...], "people": [...], "loans": [...], "loan_events": [...], "txn_info": [...] }
```

Response:

```json
{ "accepted": { "transactions": [ids], "legs": [ids], "people": [ids], "loans": [ids], "loan_events": [ids], "txn_info": [txn ids] },
  "rejected": [ { "id": "…", "reason": "…" } ] }
```

`accepted.transactions` also includes the ids of accepted voids. `txn_info` is optional in the request (older clients send none, read as `[]`).

## 5. Server processing (in this order)

**Step 1. Review** (`reviewSync`, pure, `policy.ts`). For each transaction, in this order:

1. Refused as `bad_txn` if the id is missing, the type is unknown, the amount is not an integer in 0…100,000,000,000, or the date is not `YYYY-MM-DD`.
2. If `status = void`: an admin's void becomes a void; an employee's is refused as `admin_only`.
3. Refused as `admin_only` if the type is `OPENING`, `REPAY_IN` or `REPAY_OUT` and the user is an employee.
4. Refused as `bad_status` if the status is anything other than `active`.
5. Otherwise accepted, with `phone` reduced to digits (max 15) and `party` trimmed (max 80).

The other row types:

- **Legs:** refused as `bad_leg` unless their `txn_id` is an accepted transaction in **this payload**, the pocket is one of the 7, and the amount is an integer. A leg whose transaction was refused is therefore refused too.
- **People:** refused as `bad_person` without an id or a name.
- **Loans:** refused as `bad_loan` with a bad direction, amount or pocket. The policy does **not** enforce the loan pocket limits (BR-17).
- **তথ্য (`txn_info`):** refused as `bad_info` (with `id` = its `txn_id`) unless its `txn_id` is an accepted transaction in **this payload** of type `CASH_IN`, `CASH_OUT` or `FLEXI`, the phone is valid by BR-30 after Bangla digits are converted, and the trimmed name is not empty. Accepted rows are trimmed; name cut to 80, address to 200, remarks to 300; the phone is stored as 11 ASCII digits.
- **Loan events:** refused as `bad_event` if malformed. A `repayment` by an employee is refused as `admin_only`. An `open` event whose loan is not in this payload is refused as `missing_loan`.

**Step 2. Apply** (`applySync`), in **one database transaction**:

1. **People:** inserted.
2. **Transactions:** inserted in payload order. A `CASH_OUT` or `LEND` whose amount is greater than the shop's running **total of all pockets** is refused as `over_balance` (KI-05). The total starts at the sum of all active legs and is adjusted as each CASH_IN, CASH_OUT, LEND or BORROW is accepted. REPAY and OPENING don't adjust it (a quirk).
3. **Legs:** inserted only if their transaction exists for this shop, otherwise refused as `missing_txn`. A leg already present counts as accepted.
4. **Loans:** a `lend` loan whose principal equals that of a LEND refused as `over_balance` is refused as `over_balance` too (matched by amount; KI-07). The rest are inserted if the person exists for this shop, otherwise refused as `missing_person`.
5. **Loan events:**
   - A `repayment` goes through `repay()`. It is idempotent by event id and needs 0 < amount ≤ remaining. It updates the loan status to `partial` or `closed`, and does **not** create a transaction, because the client already sent one. Otherwise it is refused as `bad_repayment`. The client's REPAY transaction was already inserted in step 2 (KI-02).
   - An `open` event is inserted if its loan exists, otherwise refused as `missing_loan`.
6. **তথ্য:** inserted (`on conflict (txn_id) do nothing`) only if its transaction exists for this shop (it may have been refused as `over_balance` in step 2), otherwise refused as `bad_info`. A row already present counts as accepted.
7. **Voids:** `status = 'void'` with `void_reason` (default `void`) and `voided_at = now()`.

## 6. Client: when to sync and what to delete

**Triggers** (`Provider.tsx`):

- after every save (each screen calls `syncNow()`)
- when the session token changes
- when the device comes back online
- every **15 seconds** while online with a session

HISAB360 also makes overlapping calls share one request (single-flight).

**`syncNow`:**

1. If offline: recount the pending rows, set `serverOk = false`, stop.
2. Otherwise run `syncPending()`; then, if there is a token, `refresh()`; then set `serverOk = true`.
3. On any error: recount the pending rows and set `serverOk = false`. **The outbox is untouched.**

**`syncPending`:**

1. With an empty outbox, send nothing.
2. Otherwise send everything.
3. **Purge** with `blocked` = the ids of the rejections whose reason is `admin_only`. Delete from the outbox:

| Table | Delete ids |
|---|---|
| transactions | `accepted.transactions` + `blocked` |
| txn_legs | `accepted.legs` + legs whose `txn_id` is in `blocked` |
| people | `accepted.people` |
| loans | `accepted.loans` |
| loan_events | `accepted.loan_events` + `blocked` |
| txn_info | rows whose `txn_id` is in `accepted.transactions` or `blocked`: a তথ্য row leaves the outbox with its transaction, and is never sent alone |

Every other rejection **stays in the outbox** and is sent again on the next sync (KI-01).

**Pending count** = rows in transactions + people + loans + loan_events (legs and txn_info are not counted; photos are counted separately, §6a).

### 6a. Photos (BR-36)

After a successful `syncPending`, while online, each row of the local `photos` outbox is sent, one at a time, with `PUT /api/photos/{id}?phone=…&kind=…` and the image bytes as the body. On 200 the row is deleted. On 400 (`bad_photo`) it is dropped. Any other failure keeps it. A network error (offline) stops the round, and the rest wait for the next sync. Any other answer from the server (5xx, or a proxy's 413 when its body limit is below 3 MB) keeps the photo, but that photo is not tried again until its wait ends: 1 minute after the first refusal, then 2, 4, 8 … minutes, at most 60 (`photoRetryDelay`, fixture `photoRetryDelay`). Other photos are still sent. The waits are kept in memory only: a reload or app restart tries again at once. The upload is idempotent by id.

**`refresh()`:**

1. `GET /api/balances` and `GET /api/today` (both required).
2. Then `GET /api/people` and `GET /api/loans`. If either fails, keep the previous cached lists.
3. Save the `LedgerCache` below as the server copy.
4. If `balances.configured` is true, set `settings.configured = true`.

```text
LedgerCache = { pockets, today:{sale_paisa,cash_out_paisa,lend_paisa,borrow_paisa,txn_count},
                lend_open, borrow_open, lend_count, borrow_count, configured, people:[…], loans:[…] }
```

## 7. What the screens show (merge)

`mergeLedger(cache, outbox)` (*fixture: mergeLedger*):

- `totals` = `cache.pockets`, plus a 0 for every known pocket, plus the active-leg balances of the outbox (BR-06).
- `today` = `cache.today` + `localToday(outbox transactions)`:
  - only active transactions dated today count
  - CASH_IN adds to `sale_paisa`, CASH_OUT to `cash_out_paisa`, LEND to `lend_paisa`, BORROW to `borrow_paisa`
  - every one of them adds 1 to `txn_count`
- `lendOpen` / `borrowOpen` / counts start from the cache:
  - plus, for each outbox loan: principal − its outbox repayments, and +1 to the count
  - minus each outbox repayment whose loan is **not** in the outbox but **is** in `cache.loans`, according to that loan's direction
- `configured` = `cache.configured` (screens also OR it with `settings.configured`).

`loansWithPending(cache.loans, outbox loans, outbox events, names)`:

- **Cached loans:** subtract outbox repayments not already listed in the loan's events. The status becomes `closed` when the remaining amount is ≤ 0. The new events are appended.
- **Outbox loans not in the cache:** added with `pending: true`, `person_name` taken from `names`, and remaining = principal − their repayments.

**Reports** (`Reports.tsx`):

- When online, the server days come from `/api/reports/days`.
- Pending outbox transactions (active, not OPENING) matching the same range, type and pocket filter are put at the front of their day, and server lines with the same id are removed.
- Days that exist only locally are added. Days are sorted newest first.
- When offline, only the pending lines are shown, with `অফলাইন। ফোনে যা আছে সেটাই দেখাচ্ছে।`

**People and loans** (`People.tsx`): when online they come from `/api/people` and `/api/loans`, otherwise from the cache. Pending people and loans are added on top.

## 8. Online-only operations

These are never queued; they call the API directly and show an error when offline:

- login
- the opening PIN check (`/api/pin/check`)
- the opening undo after sync (void)
- own PIN / phone / name and the shop name
- everything on the employees page
- reports refresh

## 9. Invariants the tests guard

- A writer's rows appear together or not at all.
- Sending the same outbox twice never creates duplicates on the server (ids plus `on conflict do nothing`).
- Nothing is deleted from the outbox unless the server named its id as accepted, or refused it as `admin_only`.
- Web and HISAB360 give identical `mergeLedger` output for identical input (`parity-cases.json`).
