# API Reference

> Last verified against commit 255be12 on 2026-12-24. The machine-readable spec is [openapi.yaml](openapi.yaml). `npm run docs:check` fails if a route in `src/server/api.ts` is missing from it.

One backend serves both clients. Every route lives in `src/server/api.ts` and is handled before TanStack SSR (`src/server.ts`).

## Conventions

- **Base URL:** `https://hisab.apptriangle.com` (production) · `http://localhost:<APP_HOST_PORT>` (local docker, default 7011).
- **Auth:** log in once and receive a `token`.
  - The mobile app sends `Authorization: Bearer <token>`.
  - The web app relies on the `hisab_session` cookie (HttpOnly, SameSite=Lax, 30 days) and also sends the Bearer header.
  - Sessions last 30 days from login.
- **Body:** JSON. A malformed body is treated as `{}`.
- **Money:** integer paisa. **Dates:** `YYYY-MM-DD`. **Times:** ISO strings in responses, epoch milliseconds in `/api/sync` bodies.
- **Errors:** always `{"error":"<code>"}`.

| Status | Codes |
|---|---|
| 400 | `bad_pin`, `bad_phone`, `bad_name`, `bad_id`, `bad_employee`, `bad_repayment`, `bad_login` (bad phone format) |
| 401 | `unauthorized` (no or expired session), `bad_login` (wrong phone or PIN) |
| 403 | `forbidden` (wrong role) |
| 404 | `not_found` |
| 405 | an admin using an unknown PATCH or DELETE |
| 409 | `shop_exists`, `name_taken`, `phone_taken` |
| 500 | `server` (details only in the server log) |

## Endpoints

"Web" and "Mobile" say which client calls the endpoint. **Role** is the role required (`any` = any logged-in user).

| Method & path | Role | Web | Mobile | Purpose |
|---|---|---|---|---|
| `GET /api/setup` | public | — | — | List shops (unused; SR-04) |
| `GET /api/app/version` | public | — | ✓ | Android min/latest build + store URL |
| `POST /api/register` | public | dead path | — | Create shop + admin (KI-08, SR-05) |
| `POST /api/login` | public | ✓ | ✓ | Phone + PIN → token; `lang` (ADR-0026) |
| `POST /api/logout` | public | ✓ | ✓ | Clear cookie (session row stays; SR-03) |
| `GET /api/me` | any | ✓ | ✓ | Own profile incl. stored PIN; `last_export_at` for the owner (ADR-0020); `reset_allowed` (ADR-0024); `lang` (ADR-0026) |
| `GET /api/export` | admin | ✓ | ✓ | The backup file, all shop data as .xlsx (ADR-0020); `from`/`to` for a period (ADR-0023); labels in the downloader's language (ADR-0026) |
| `POST /api/pin/check` | any | ✓ | ✓ | Verify own PIN (opening wizard) |
| `POST /api/reset` | owner | ✓ | ✓ | Testing only: erase the shop's data, keep staff and the shop name; needs `HISAB_ALLOW_RESET=1` (ADR-0024) |
| `POST /api/pin` | any | ✓ | ✓ | Change own PIN |
| `POST /api/me/phone` | admin | ✓ | ✓ | Change own phone |
| `POST /api/me/name` | admin | ✓ | ✓ | Change own name |
| `POST /api/me/lang` | any | ✓ | ✓ | Save own ভাষা: `bn`, `bn-en` or `en` (ADR-0026) |
| `PATCH /api/shop` | admin | ✓ | ✓ | Rename shop |
| `GET /api/balances` | any | ✓ | ✓ | Pocket balances, open loans, configured, `data_epoch` (ADR-0024) |
| `GET /api/today` | any | ✓ | ✓ | Today's totals (Asia/Dhaka) |
| `GET /api/entries` | any | — | — | Last 40 cash entries (unused) |
| `GET /api/people` | any | ✓ | ✓ | Khata people |
| `GET /api/loans` | any | ✓ | ✓ | Loans with events |
| `PATCH /api/loans/{id}` | admin | — | — | Server-side repayment (unused) |
| `POST /api/transactions/{id}/void` | admin | ✓ | ✓ | বাতিল: an entry (shop total can't go below zero, audited) or the opening undo (ADR-0017) |
| `POST /api/transactions/{id}/edit` | admin | ✓ | ✓ | Edit an entry's amount, pocket, phone / party (ADR-0017) |
| `GET /api/edits?entity=&id=` | admin | ✓ | ✓ | Change history of one record (ADR-0017) |
| `POST /api/people/{id}/edit` | admin | ✓ | ✓ | Edit a person's name and phone (ADR-0018) |
| `POST /api/people/{id}/delete` | admin | ✓ | ✓ | Delete a person: their loans and repayments become বাতিল (ADR-0018) |
| `POST /api/loans/{id}/edit` | admin | ✓ | ✓ | Edit a loan's amount, pocket, due date (ADR-0018) |
| `POST /api/loans/{id}/void` | admin | ✓ | ✓ | Make a loan বাতিল with its repayments (ADR-0018) |
| `POST /api/loan-events/{id}/void` | admin | ✓ | ✓ | Make a repayment বাতিল (ADR-0018) |
| `POST /api/info/{txn_id}/edit` | admin | ✓ | ✓ | Edit a তথ্য record's name, address, remarks (ADR-0019) |
| `GET /api/opening` | admin | ✓ | ✓ | The active শুরুর হিসাব, per pocket (ADR-0019) |
| `POST /api/opening/edit` | admin | ✓ | ✓ | Edit শুরুর হিসাব per pocket (ADR-0019) |
| `POST /api/sync` | any | ✓ | ✓ | Upload outbox; optional `data_epoch`, 409 `data_reset` (ADR-0024) |
| `GET /api/reports/day` | admin | — | — | Today report (unused) |
| `GET /api/reports/days` | any | ✓ | ✓ | Lines grouped by day |
| `GET /api/employees` | admin | ✓ | ✓ | Staff list with stats and activity |
| `POST /api/employees` | admin | ✓ | ✓ | Add employee |
| `POST /api/employees/{id}/pin` | admin | ✓ | ✓ | Set employee PIN |
| `POST /api/employees/{id}/phone` | admin | ✓ | ✓ | Set employee phone |
| `POST /api/employees/{id}/name` | admin | ✓ | ✓ | Rename an employee (ADR-0014) |
| `POST /api/employees/{id}/active` | admin | ✓ | ✓ | Switch an employee off or back on (ADR-0014) |
| `POST /api/employees/{id}/role` | owner | ✓ | ✓ | Make a staff member admin or employee (ADR-0022) |
| `GET /api/info` | any | ✓ | ✓ | তথ্য records (BR-36) |
| `GET /api/customers/{phone}` | any | ✓ | ✓ | তথ্য autofill for a phone; photo ids for admin only |
| `PUT /api/photos/{id}` | any | ✓ | ✓ | Upload a তথ্য photo |
| `GET /api/photos/{id}` | admin | ✓ | ✓ | A তথ্য photo's bytes |
| `DELETE /api/photos/{id}` | admin | ✓ | ✓ | Soft-delete a তথ্য photo |

## Examples

The examples use `H=https://hisab.apptriangle.com` and `T=<token>`.

### Public

```sh
curl -s $H/api/app/version
# {"android":{"min_build":1,"latest_build":1,"store_url":"https://play.google.com/store/apps/details?id=com.apptriangle.hisab360"}}

curl -s $H/api/setup
# {"ready":true,"shops":[{"id":"…","name":"Liton Enterprise"}]}
```

### Auth

```sh
curl -s -X POST $H/api/login -H 'content-type: application/json' -d '{"phone":"01711111111","pin":"1234"}'
# {"token":"<64 hex>","role":"admin","user_id":"…","shop_id":"…","name":"লিটন","shop_name":"Liton Enterprise","lang":null}
# wrong PIN → 401 {"error":"bad_login"}

curl -s -X POST $H/api/logout -H "authorization: Bearer $T"
# {"ok":true}

curl -s -X POST $H/api/register -H 'content-type: application/json' \
  -d '{"shop_id":"<uuid>","shop_name":"দোকান","user_id":"<uuid>","name":"মালিক","phone":"01711111111","pin":"1234"}'
# same shape as login, or 409 {"error":"shop_exists"}
```

### Profile

```sh
curl -s $H/api/me -H "authorization: Bearer $T"
# {"id":"…","shop_id":"…","name":"লিটন","phone":"01711111111","role":"admin","shop_name":"Liton Enterprise","pin":"1234","lang":null}

curl -s -X POST $H/api/pin/check -H "authorization: Bearer $T" -H 'content-type: application/json' -d '{"pin":"1234"}'
# {"ok":true} or 400 {"error":"bad_pin"}

curl -s -X POST $H/api/pin -H "authorization: Bearer $T" -H 'content-type: application/json' -d '{"current":"1234","next":"5678"}'
# {"ok":true}

curl -s -X POST $H/api/me/phone -H "authorization: Bearer $T" -H 'content-type: application/json' -d '{"phone":"01711111112"}'
# {"phone":"01711111112"} · 409 phone_taken · 403 for employees

curl -s -X POST $H/api/me/name -H "authorization: Bearer $T" -H 'content-type: application/json' -d '{"name":"লিটন"}'
# {"name":"লিটন"}

curl -s -X POST $H/api/me/lang -H "authorization: Bearer $T" -H 'content-type: application/json' -d '{"lang":"en"}'
# {"lang":"en"} · 400 bad_lang · any role, own account only (ADR-0026)

curl -s -X PATCH $H/api/shop -H "authorization: Bearer $T" -H 'content-type: application/json' -d '{"name":"Liton Enterprise"}'
# {"shop_name":"Liton Enterprise"}
```

### Ledger

```sh
curl -s $H/api/balances -H "authorization: Bearer $T"
# {"pockets":{"CASH":60145700,"BKASH":15550000,"NAGAD":10050100,"ROCKET":50000,"FLEXI":500000,"PHARMA":500000,"MOBILE":0},
#  "lend_open":0,"borrow_open":500000,"lend_count":0,"borrow_count":1,"configured":true}

curl -s $H/api/today -H "authorization: Bearer $T"
# {"sale_paisa":25000100,"cash_out_paisa":0,"lend_paisa":100100,"borrow_paisa":1000000,"txn_count":12}

curl -s $H/api/entries -H "authorization: Bearer $T"
# [{"id":"…","txn_type":"CASH_IN","amount_paisa":88800,"created_at":"…","actor":"লিটন","phone":"01722222222","pocket_id":"CASH"}]

curl -s $H/api/people -H "authorization: Bearer $T"
# [{"id":"…","name":"korim","phone":"01733333333","created_at":"…","writer":"লিটন"}]

curl -s $H/api/loans -H "authorization: Bearer $T"
# [{"id":"…","person_id":"…","person_name":"korim","direction":"borrow","principal_paisa":1000000,"remaining_paisa":500000,
#   "pocket_id":"BKASH","opened_at":"…","due_at":"…","closed_at":null,"status":"partial","writer":"লিটন",
#   "events":[{"id":"…","loan_id":"…","type":"open","amount_paisa":1000000,"at":"…","note":"","writer":"লিটন"}, …]}]

curl -s -X PATCH $H/api/loans/<loan-id> -H "authorization: Bearer $T" -H 'content-type: application/json' -d '{"amount_paisa":100000,"at":1766556000000}'
# the updated loan object (same shape as /api/loans items) · 400 bad_repayment

# owner: খাতা edit and বাতিল (ADR-0018) · 409 already_void, over_balance, below_repaid, unlinked
curl -s -X POST $H/api/people/<person-id>/edit -H "authorization: Bearer $T" -H 'content-type: application/json' -d '{"name":"korim mia","phone":"01733333333"}'
# {"id":"…","name":"korim mia","phone":"01733333333"}
curl -s -X POST $H/api/people/<person-id>/delete -H "authorization: Bearer $T"
# {"id":"…","loans":2,"repayments":3}
curl -s -X POST $H/api/loans/<loan-id>/edit -H "authorization: Bearer $T" -H 'content-type: application/json' -d '{"principal_paisa":600000,"pocket_id":"NAGAD","due_at":null}'
# {"id":"…","principal_paisa":600000,"pocket_id":"NAGAD","due_at":null,"status":"open","remaining_paisa":600000}
curl -s -X POST $H/api/loans/<loan-id>/void -H "authorization: Bearer $T"
# {"id":"…","repayments":2}
curl -s -X POST $H/api/loan-events/<event-id>/void -H "authorization: Bearer $T"
# {"id":"…","loan_id":"…","status":"partial","remaining_paisa":150000}
curl -s -X POST $H/api/info/<txn-id>/edit -H "authorization: Bearer $T" -H 'content-type: application/json' -d '{"name":"rohim uddin","address":"bazar road","remarks":""}'
# {"txn_id":"…","phone":"01722222222","name":"rohim uddin","address":"bazar road","remarks":""}
curl -s -o hisab-backup.xlsx $H/api/export -H "authorization: Bearer $T"
# saves the workbook; GET /api/me then shows "last_export_at":"2026-12-27T08:30:00.000Z"
curl -s -o hisab-week.xlsx "$H/api/export?from=2026-12-21&to=2026-12-27" -H "authorization: Bearer $T"
# only that week's rows (people and staff whole); named hisab-backup-2026-12-21-to-2026-12-27.xlsx; last_export_at unchanged · 400 bad_range

# owner, testing only (ADR-0024): needs HISAB_ALLOW_RESET=1 on the server
curl -s -X POST $H/api/reset -H "authorization: Bearer $T" -H 'content-type: application/json' -d '{"pin":"1234","confirm":"রিসেট"}'
# {"ok":true,"data_epoch":1} · 403 reset_off, forbidden · 400 bad_confirm, bad_pin
curl -s $H/api/opening -H "authorization: Bearer $T"
# {"id":"…","pockets":{"CASH":100000,"BKASH":50000}}
curl -s -X POST $H/api/opening/edit -H "authorization: Bearer $T" -H 'content-type: application/json' -d '{"pockets":{"BKASH":80000}}'
# {"id":"…","pockets":{"CASH":100000,"BKASH":80000},"amount_paisa":180000}

curl -s -X POST $H/api/transactions/<txn-id>/void -H "authorization: Bearer $T"
# {"id":"<txn-id>"}
```

### Sync

The full protocol is in [sync-protocol.md](../architecture/sync-protocol.md).

```sh
curl -s -X POST $H/api/sync -H "authorization: Bearer $T" -H 'content-type: application/json' -d '{
  "device_id":"<uuid>",
  "transactions":[{"id":"<t>","txn_type":"CASH_IN","amount_paisa":88800,"date":"2026-12-24","status":"active","created_at":1766556000000,"phone":"01722222222","party":""}],
  "legs":[{"id":"<l>","txn_id":"<t>","pocket_id":"CASH","amount_paisa":88800}],
  "people":[],"loans":[],"loan_events":[],
  "txn_info":[{"txn_id":"<t>","phone":"01722222222","name":"করিম","address":"ঢাকা","remarks":"","created_at":1766556000000}]}'
# {"accepted":{"transactions":["<t>"],"legs":["<l>"],"people":[],"loans":[],"loan_events":[],"txn_info":["<t>"]},"rejected":[]}
```

`txn_info` is optional (BR-36). Rejection reasons: `bad_txn`, `admin_only`, `bad_status`, `bad_leg`, `bad_person`, `bad_loan`, `bad_event`, `missing_loan`, `missing_person`, `missing_txn`, `over_balance`, `bad_repayment`, `bad_info`, `data_reset` (a row from before the shop's test reset, sent without `data_epoch`; ADR-0024).

Send `"data_epoch": <n>` (from `/api/balances`) to have the server refuse the whole sync with **409 `data_reset`** if the shop was reset since; nothing is stored, and the phone wipes its outbox and cache.

### তথ্য (customer records)

```sh
curl -s "$H/api/info?from=2026-12-01&to=2026-12-25&q=করিম" -H "authorization: Bearer $T"
# {"from":"2026-12-01","to":"2026-12-25","records":[{"txn_id":"…","date":"2026-12-25","created_at":1766556000000,"txn_type":"CASH_IN",
#   "amount_paisa":500000,"pocket_id":"BKASH","status":"active","phone":"01722222222","name":"করিম","address":"ঢাকা","remarks":"",
#   "writer":"লিটন","photo_count":2}]}
# no from/to: the last 30 days ending today (Asia/Dhaka) · q: name substring or phone digits · newest first, at most 300

curl -s $H/api/customers/01722222222 -H "authorization: Bearer $T"
# {"found":true,"phone":"01722222222","name":"করিম","address":"ঢাকা","photo_count":2,"photos":[{"id":"…","kind":"nid","created_at":…}]}
# staff get "photos":[] · unknown phone → {"found":false}

curl -s -X PUT "$H/api/photos/<uuid>?phone=01722222222&kind=nid" -H "authorization: Bearer $T" -H 'content-type: image/jpeg' --data-binary @nid.jpg
# {"ok":true,"id":"<uuid>"} · 400 bad_photo (id, phone, kind nid|photo|birth|other, type jpeg|png|webp, ≤ 2,000,000 bytes)

curl -s $H/api/photos/<uuid> -H "authorization: Bearer $T" -o nid.jpg     # admin only: 403 for staff, 404 when deleted
curl -s -X DELETE $H/api/photos/<uuid> -H "authorization: Bearer $T"      # admin only, soft delete → {"ok":true}
```

Behind a reverse proxy, allow request bodies of at least 3 MB (for nginx, `client_max_body_size 3m;`) so photo uploads aren't refused with 413.

### Reports

```sh
curl -s $H/api/reports/day -H "authorization: Bearer $T"
# {"sale_paisa":…,"cash_out_paisa":…,"lend_paisa":…,"borrow_paisa":…,"txn_count":…,"lend_open":…,"borrow_open":…,"repayments":[…]}

curl -s "$H/api/reports/days?range=7&kind=&pocket=" -H "authorization: Bearer $T"
# newer clients also ask for বাতিল lines (status "void"); every line has status and edited
curl -s "$H/api/reports/days?range=today&kind=&pocket=&voided=1" -H "authorization: Bearer $T"

# owner: edit an entry, make it বাতিল, read its history (ADR-0017)
curl -s -X POST "$H/api/transactions/$ID/edit" -H "authorization: Bearer $T" -H 'content-type: application/json' \
  -d '{"amount_paisa":70000,"pocket_id":"NAGAD","phone":"01722222222"}'
curl -s -X POST "$H/api/transactions/$ID/void" -H "authorization: Bearer $T"
curl -s "$H/api/edits?entity=transaction&id=$ID" -H "authorization: Bearer $T"
# {"days":[{"date":"2026-12-24","lines":[{"id":"…","txn_type":"CASH_IN","amount_paisa":88800,"created_at":"…","actor":"লিটন","pocket_id":"CASH","phone":"01722222222","party":""}]}]}
# kind: CASH_IN|CASH_OUT|FLEXI|LEND|BORROW|REPAY · pocket: a pocket id · from/to: YYYY-MM-DD (override range)
```

### Staff

```sh
curl -s $H/api/employees -H "authorization: Bearer $T"
# [{"id":"…","name":"রহিম","phone":"…","pin":"2222","created_at":"…","txn_count":3,"cash_in_paisa":…,"cash_out_paisa":…,"flexi_paisa":0,
#   "lend_count":0,"borrow_count":0,"person_count":1,"last_at":"…","activity":[{"at":"…","kind":"txn","detail":"CASH_IN","amount_paisa":…,"phone":"…"}]}]

curl -s -X POST $H/api/employees -H "authorization: Bearer $T" -H 'content-type: application/json' -d '{"name":"রহিম","phone":"01711111113","pin":"2222"}'
# {"id":"…","name":"রহিম","phone":"01711111113","role":"employee"} · 409 name_taken / phone_taken

curl -s -X POST $H/api/employees/<id>/pin -H "authorization: Bearer $T" -H 'content-type: application/json' -d '{"pin":"3333"}'
# {"ok":true,"pin":"3333"}

curl -s -X POST $H/api/employees/<id>/phone -H "authorization: Bearer $T" -H 'content-type: application/json' -d '{"phone":"01711111114"}'
# {"phone":"01711111114"}

curl -s -X POST $H/api/employees/<id>/name -H "authorization: Bearer $T" -H 'content-type: application/json' -d '{"name":"রহিম মিয়া"}'
# {"name":"রহিম মিয়া"} · 409 name_taken (switched-off staff keep their names) · 400 bad_name / bad_employee

curl -s -X POST $H/api/employees/<id>/active -H "authorization: Bearer $T" -H 'content-type: application/json' -d '{"active":false}'
# {"active":false} — they are logged out everywhere and can't log in; their entries stay. {"active":true} switches them back on.

curl -s "$H/api/employees?all=1" -H "authorization: Bearer $T"
# the same rows plus switched-off staff, each with "active": true|false
# every row also has "role", "can_manage" and "can_set_role"; the owner is never listed (ADR-0022)

curl -s -X POST $H/api/employees/<id>/role -H "authorization: Bearer $T" -H 'content-type: application/json' -d '{"role":"admin"}'
# {"role":"admin"} · owner only (403 forbidden for others) · 400 bad_role / bad_employee (the owner's own row too)
# Adding an admin straight away: POST /api/employees with "role":"admin" (owner only).
```

## Changing the API

Follow the `hisab-api-change` skill (`.claude/skills/hisab-api-change/SKILL.md`):

- additive changes only
- update `openapi.yaml` and this file
- run `npm run docs:check`
- update the Dart `HisabApi` in `mobile/lib/core/api/hisab_api.dart`
- write an ADR for anything that breaks a client
