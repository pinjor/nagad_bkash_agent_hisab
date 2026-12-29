# Data Model

> Last verified against commit ac99d72 on 2026-12-24.

## 1. PostgreSQL (`server/sql/001_init.sql`)

The schema is applied in full at every process start (KI-09). Every table carries `shop_id` for future multi-shop use, but only one shop exists today (ADR-0005). There are no foreign keys from legs to pockets; pocket ids are checked in code (`POCKETS`).

### shops
| Column | Type | Null | Meaning |
|---|---|---|---|
| id | uuid PK | no | Shop id |
| name | text | no | Shop name shown in the app (max 60, trimmed in code) |
| created_at | timestamptz | no, default now() | |
| last_export_at | timestamptz | yes | When the owner last downloaded the backup file (ADR-0020) |
| owner_id | uuid → users | yes | The shop's owner among its admins (ADR-0022). Backfilled with the earliest admin; set by register and the opening owner |
| data_epoch | int | no, default 0 | How many test resets the shop has had (ADR-0024). Sent by phones with `/api/sync` |
| data_reset_at | timestamptz | yes | When the last test reset ran (ADR-0024). Rows from older builds written before it are refused |

### users
| Column | Type | Null | Meaning |
|---|---|---|---|
| id | uuid PK | no | |
| shop_id | uuid → shops | no | |
| name | text | no | Display name, also the `writer` shown on entries |
| phone | text | no, default '' | Login phone `01XXXXXXXXX` |
| role | text | no, check `admin`/`employee` | |
| pin_hash | text | no | PBKDF2-SHA256, 100k iterations, 32 bytes, hex |
| pin_salt | text | no | 16 random bytes, hex |
| active | boolean | no, default true | Only active users can log in. Nothing sets it to false (KI-11) |
| created_at | timestamptz | no, default now() | |
| pin_note | text | no, default '' | **Plaintext PIN** written at login, PIN change and staff creation (SR-01) |
| lang | text | yes, check `bn`/`bn-en`/`en` | The person's ভাষা (ADR-0026, BR-43), set by `POST /api/me/lang`. Null = never chose: each phone follows its digits |

Constraints: `unique (shop_id, name)`; `users_shop_phone` unique `(shop_id, phone) where phone <> ''`.

### sessions
| Column | Type | Null | Meaning |
|---|---|---|---|
| token | text PK | no | 64 hex characters, stored as is (SR-06) |
| user_id | uuid → users | no | |
| shop_id | uuid → shops | no | |
| expires_at | timestamptz | no | Login time + 30 days. Rows are never deleted (SR-03) |

### pockets
| Column | Type | Null | Meaning |
|---|---|---|---|
| shop_id | uuid → shops | no | PK part |
| id | text | no | PK part: CASH, BKASH, NAGAD, ROCKET, FLEXI, PHARMA, MOBILE |
| name_bn | text | no | Bangla name |
| sort | int | no | Display order 0–6 |

These rows are seeded per shop and not read by the app, which uses the constant list (BR-05).

### people
| Column | Type | Null | Meaning |
|---|---|---|---|
| id | uuid PK | no | Client-generated |
| shop_id | uuid → shops | no | |
| name | text | no | Max 80 |
| phone | text | no, default '' | Optional, max 20 |
| created_at | timestamptz | no | The client's timestamp |
| created_by | uuid → users | yes | The writer |
| deleted_at, deleted_by | timestamptz, uuid → users | yes | Set when the owner deletes the person (ADR-0018); reads skip them |
| edited_at, edited_by | timestamptz, uuid → users | yes | Last owner edit |

### transactions
| Column | Type | Null | Meaning |
|---|---|---|---|
| id | uuid PK | no | Client-generated, or server-generated for `PATCH /api/loans/{id}` |
| shop_id | uuid → shops | no | |
| txn_type | text | no | OPENING, CASH_IN, CASH_OUT, FLEXI, LEND, BORROW, REPAY_IN, REPAY_OUT |
| amount_paisa | bigint | no | Always ≥ 0. The sign lives in the legs |
| date | date | no | Entry date (BR-10) |
| status | text | no, check `active`/`void` | |
| device_id | text | no | The client's device id, or `server` |
| created_by | uuid → users | yes | |
| created_at | timestamptz | no | The client's timestamp |
| void_reason | text | yes | |
| voided_at | timestamptz | yes | |
| phone | text | no, default '' | Customer phone (digits, max 15) |
| party | text | no, default '' | Person / `medicine × qty` / phone model (max 80) |
| loan_id | uuid → loans | yes | A LEND/BORROW entry: its loan (ADR-0017). Unique while set (`transactions_one_per_loan`) |
| loan_event_id | uuid → loan_events | yes | A REPAY_IN/REPAY_OUT entry: its repayment. Unique while set (`transactions_one_per_event`) |
| voided_by | uuid → users | yes | Who made it বাতিল |
| edited_at, edited_by | timestamptz, uuid → users | yes | Last owner edit; reports mark the line `edited` |

Index: `transactions_shop_date (shop_id, date)`. Old rows were linked once at startup where the match was exact and one to one; the rest stay unlinked (KI-07).

### txn_legs
| Column | Type | Null | Meaning |
|---|---|---|---|
| id | uuid PK | no | |
| shop_id | uuid → shops | no | |
| txn_id | uuid → transactions | no | |
| pocket_id | text | no | |
| amount_paisa | bigint | no | **Signed** effect on the pocket |

### loans
| Column | Type | Null | Meaning |
|---|---|---|---|
| id | uuid PK | no | |
| shop_id | uuid → shops | no | |
| person_id | uuid → people | no | |
| direction | text | no, check `lend`/`borrow` | lend = ধার দিয়েছি, borrow = ধার নিয়েছি |
| principal_paisa | bigint | no | |
| pocket_id | text | no | The pocket the loan came from or went to. Repayments use it |
| opened_at | timestamptz | no | |
| due_at | timestamptz | yes | Expected return (18:00 Dhaka) |
| closed_at | timestamptz | yes | Set when remaining reaches 0 |
| status | text | no, check `open`/`partial`/`closed` | |
| created_by | uuid → users | yes | |
| voided_at, voided_by, void_reason | timestamptz, uuid, text | yes | A বাতিল loan (ADR-0018): it and its repayments stop counting |
| edited_at, edited_by | timestamptz, uuid → users | yes | Last owner edit |

Index: `loans_shop_status (shop_id, status)`. **Remaining** = principal − the sum of the `repayment` events (computed, not stored).

### loan_events
| Column | Type | Null | Meaning |
|---|---|---|---|
| id | uuid PK | no | |
| shop_id | uuid → shops | no | |
| loan_id | uuid → loans | no | |
| type | text | no, check `open`/`repayment` | |
| amount_paisa | bigint | no | |
| at | timestamptz | no | |
| actor_id | uuid → users | yes | |
| note | text | no, default '' | Max 120 |
| voided_at, voided_by | timestamptz, uuid → users | yes | A বাতিল repayment; remaining goes back up |

### txn_info (তথ্য, BR-36)
| Column | Type | Null | Meaning |
|---|---|---|---|
| txn_id | uuid PK → transactions | no | The entry this record rides on |
| shop_id | uuid → shops | no | |
| phone | text | no | 11 ASCII digits (BR-30) |
| name | text | no | Max 80 |
| address | text | no, default '' | Max 200 |
| remarks | text | no, default '' | Max 300 |
| created_at | timestamptz | no | |
| created_by | uuid → users | yes | |
| edited_at, edited_by | timestamptz, uuid → users | yes | Last owner edit (ADR-0019) |

Indexes: `(shop_id, phone)`, `(shop_id, created_at)`.

### ledger_edits (owner edit and বাতিল audit, ADR-0017)
| Column | Type | Null | Meaning |
|---|---|---|---|
| id | bigserial PK | no | |
| shop_id | uuid → shops | no | |
| entity | text | no, check `transaction`/`loan`/`loan_event`/`person`/`txn_info`/`opening` | What was changed |
| entity_id | uuid | no | |
| action | text | no, check `edit`/`void` | |
| before, after | jsonb | no | The changed fields' old and new values |
| actor_id | uuid → users | yes | The owner |
| at | timestamptz | no, default now() | |

Index: `(shop_id, entity, entity_id, at)`. Written in the same database transaction as the change; read by `GET /api/edits`.

### customer_photos (তথ্য photos, BR-36)
| Column | Type | Null | Meaning |
|---|---|---|---|
| id | uuid PK | no | Generated on the device; the upload is idempotent by it |
| shop_id | uuid → shops | no | |
| phone | text | no | The customer's phone; photos belong to the phone, not to one entry |
| kind | text | no, check `nid`/`photo`/`birth`/`other` | |
| content_type | text | no | `image/jpeg`, `image/png` or `image/webp` |
| size_bytes | int | no | ≤ 2,000,000 |
| data | bytea | no | The image. Kept in Postgres so the daily `pg_dump` covers it (ADR-0013) |
| created_at | timestamptz | no | |
| created_by | uuid → users | yes | |
| deleted_at | timestamptz | yes | Soft delete by the owner |
| deleted_by | uuid → users | yes | |

Index: `(shop_id, phone)`.

## 2. Web IndexedDB (Dexie database `amar-hisab`, `src/features/foundations/db.ts`)

| Store | Version | Index spec | Used? |
|---|---|---|---|
| settings | 1 | `id` | yes: a single row `main` |
| pockets | 1 | `id, code, sort` | yes: seeded constant list |
| people | 1 | `id, name, phone` | yes: outbox |
| transactions | 1 | `id, [date+business], [person_id+date], date, status, synced` | yes: outbox |
| txn_legs | 1 | `id, txn_id, pocket_id` | yes: outbox |
| products, stock_batches, phone_units, reminders, day_closes, audit_log, conflicts | 1 | — | no. `audit_log` is written by the opening writers only and never read (KI-14) |
| loans | 2 | `id, person_id, synced` | yes: outbox |
| loan_events | 2 | `id, loan_id, synced` | yes: outbox |
| session | 2 | `id` | yes: a single row `main` |

`settings.main` holds:
- `shop_name`, `shop_id`, `owner_name`
- `digits` (`bn`\|`en`), `configured`
- `theme` (`system`\|`light`\|`dark`; absent = `light`): this phone's থিম (ADR-0025), also mirrored to `localStorage['hisab-theme']` for the first paint
- `lang` (`bn`\|`bn-en`\|`en`; absent = follow `digits`) and `lang_pending` (a choice not yet sent): the logged-in account's ভাষা (ADR-0026). Not indexed, so the Dexie version stays 3
- `cache` (LedgerCache)
- `updated_at`
- unused fields: `door_people`, `pin_hash`, `pin_salt`, `privacy_default`, `voice_on`, `failed_attempts`, `blocked_until`

`session.main` holds:
- `token`, `role`, `user_id`, `shop_id`, `name`, `phone?`, `shop_name`
- `pending` (always false), `pin?` (unused), `device_id`

## 3. Mapping: Postgres ↔ Dexie ↔ HISAB360 SQLite (drift)

HISAB360 table and column names equal the Dexie field names (snake_case). Timestamps on the device are epoch ms; Postgres stores timestamptz. "—" means the field doesn't exist on that side.

| Postgres | Dexie / sync field | HISAB360 column |
|---|---|---|
| transactions.id | transactions.id | transactions.id (text PK) |
| transactions.txn_type | txn_type | txn_type (text) |
| transactions.amount_paisa | amount_paisa | amount_paisa (int) |
| transactions.date | date | date (text `YYYY-MM-DD`) |
| transactions.status | status | status (text) |
| transactions.created_at | created_at (ms) | created_at (int ms) |
| — | updated_at | updated_at (int ms) |
| transactions.device_id | device_id (payload level) | device_id (text) |
| — | synced / version / deleted | synced (bool) / version (int) / deleted (bool) |
| transactions.void_reason | void_reason | void_reason (text, null) |
| transactions.phone | phone | phone (text) |
| transactions.party | party | party (text) |
| transactions.loan_id / loan_event_id | loan_id? / loan_event_id? (set by the loan and repayment writers) | loan_id / loan_event_id (text, null; drift schema v3) |
| users.name via created_by | writer | writer (text) |
| txn_legs.* | txn_legs.id, txn_id, pocket_id, amount_paisa | txn_legs (same, text PK) |
| people.id, name, phone, created_at | people.* + writer, synced | people (same) |
| loans.id, person_id, direction, principal_paisa, pocket_id, opened_at, due_at, status | loans.* + synced, writer | loans (same; opened_at/due_at int ms) |
| loan_events.id, loan_id, type, amount_paisa, at, note | loan_events.* + synced, writer | loan_events (same; at int ms) |
| sessions.token | session.token | **not stored in SQLite**; flutter_secure_storage key `hisab_token` |
| users.id, role, name, phone; shops.id, name | session.user_id, role, name, phone, shop_id, shop_name, device_id | session (single row `main`, same fields) |
| — | settings.shop_name, shop_id, owner_name, digits, configured, cache, updated_at | settings (single row `main`; `cache` stored as `cache_json` text) |
| — (never sent) | settings.theme | settings.theme (text, default `light`; drift schema v4, ADR-0025) |
| users.lang | settings.lang, lang_pending | settings.lang (text, null), lang_pending (bool, default false); drift schema v5, ADR-0026 |
