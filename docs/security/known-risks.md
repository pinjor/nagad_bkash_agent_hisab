# Security Risk Register

> Last verified against commit 62565df on 2026-12-24.

These risks were found in the 2026-12-24 handover review. **The owner deferred all fixes until the scale-up** (ADR-0008), because the system serves one shop and, according to the owner, holds no real data yet. Re-read this list before real money or a second shop goes on the system; the high ones should be fixed first.

Severity is for the current single-shop setup: **High** = account takeover or exposure of every credential; **Medium** = it needs an extra condition; **Low** = defence in depth.

| ID | Severity | Risk |
|---|---|---|
| SR-01 | High | Every PIN is stored and returned as plain text |
| SR-02 | High | Login has no rate limit, and a PIN has only 10,000 values |
| SR-03 | Medium | Logout doesn't end the server session |
| SR-04 | Medium | `/api/setup` lists every shop to anyone |
| SR-05 | Medium | `/api/register` is open to anyone |
| SR-06 | Medium | Session tokens are stored unhashed |
| SR-07 | Low | Phone uniqueness is per shop, but login looks the phone up globally |
| SR-08 | Low | Deploy runs `git reset --hard` on the server |
| SR-09 | Low | The `/api` routes rely on SameSite=Lax alone against CSRF |
| SR-10 | Low | Secrets and the opening PIN sit in `.env` on the server |

## SR-01 — PINs stored and returned in plain text (High)
- **Where:**
  - `users.pin_note` is written at login (src/server/ledger.ts:72), at a PIN change (:162), at a staff PIN change (:172) and when staff are added (:116).
  - It is returned by `GET /api/me` (src/server/ledger.ts:186) and `GET /api/employees` (field `pin`).
  - The setter `POST /api/employees/{id}/pin` echoes the new PIN back.
- **Attack:** Anyone with database access, a backup, or the owner's session (SR-02, SR-06) reads every PIN in clear text. Because staff often reuse PINs, this spreads further.
- **Why it exists:** Owners wanted to *see* a forgotten PIN (সেটিংস 👁, কর্মচারী পিন দেখুন).
- **Planned fix:**
  - Stop writing `pin_note`, clear the column, and drop the field from the responses.
  - Replace the "show PIN" control with "reset PIN".
  - Both clients must change together (ADR needed).

## SR-02 — No login rate limit; 10,000 possible PINs (High)
- **Where:** `POST /api/login` (src/server/api.ts, src/server/ledger.ts `login`). There is no per-phone or per-IP counter. The client-side 30-second wait in `PinLock` is unused (KI-14).
- **Attack:** With a staff or owner phone number (printed on receipts, known to customers), a script tries 0000–9999. At about 20 requests per second that takes under 9 minutes. PBKDF2 slows each request a little but doesn't stop this.
- **Planned fix:**
  - A per-phone and per-IP failure counter in Postgres, with exponential lockout (for example 5 failures → 30 s, 10 → 15 min).
  - Consider 6-digit PINs at the scale-up.
  - Add an alert when there are many failures.

## SR-03 — Logout doesn't end the server session (Medium)
- **Where:** `POST /api/logout` only clears the cookie (src/server/api.ts). The `sessions` row stays valid for 30 days.
- **Attack:** A token copied from a phone, a browser profile, a log or a proxy keeps working after logout.
- **Planned fix:** Delete the session row on logout; add "log out all devices"; delete expired rows.

## SR-04 — `/api/setup` lists all shops publicly (Medium)
- **Where:** `GET /api/setup` (src/server/api.ts) needs no auth and returns every shop's `id` and `name`. No client uses it.
- **Planned fix:** Remove it, or put it behind admin auth.

## SR-05 — `/api/register` is open (Medium)
- **Where:** `POST /api/register` (src/server/ledger.ts:38). Anyone can create a shop plus an admin and get a session. The UI path is dead (KI-08).
- **Attack:** Garbage shops fill the database. With a known `shop_id` that has no admin yet, someone could become its admin.
- **Planned fix:** Disable it until multi-shop sign-up is designed. Sign-up should then use OTP-verified phones.

## SR-06 — Session tokens stored unhashed (Medium)
- **Where:** `sessions.token` holds the raw bearer token (src/server/auth.ts `createSession`).
- **Attack:** A database read or leaked backup gives live sessions straight away.
- **Planned fix:** Store `sha256(token)`, look it up by hash, and shorten the lifetime with refresh.

## SR-07 — Phone uniqueness per shop, login lookup global (Low)
- **Where:** The index `users_shop_phone (shop_id, phone)` (server/sql/001_init.sql:94), while `findLoginUser` searches every shop and needs exactly one match.
- **Impact:** Once there is a second shop, the same phone in two shops can't log in at all, and the error gives no reason.
- **Planned fix:** Decide on global phone identity at the multi-shop design (ADR).

## SR-08 — Deploy runs `git reset --hard` on the server (Low)
- **Where:** `.github/workflows/deploy.yml`.
- **Impact:** Any local hotfix on the VM is silently wiped. Anyone with push rights to `main` deploys to production without review.
- **Planned fix:** Protect `main` (PR + review), build images in CI and pull them by tag, keep a rollback tag.

## SR-09 — `/api` relies on SameSite=Lax alone against CSRF (Low)
- **Where:** `src/start.ts` applies CSRF protection only to server functions, not to `/api/*`. The cookie is `SameSite=Lax`.
- **Impact:** Modern browsers don't send Lax cookies on cross-site POSTs, so the risk is low. Older browsers and same-site subdomains are the exceptions.
- **Planned fix:** Require `content-type: application/json`, and check `Origin` against `APP_URL` for cookie-authenticated requests.

## SR-10 — Secrets and the opening PIN in `.env` on the server (Low)
- **Where:** `.env` (git-ignored, never committed) holds the database password, `OPENING_PHONE` and `OPENING_PIN`, and an unused `JWT_SECRET`.
- **Impact:** Anyone with shell access on the VM reads them. `OPENING_PIN` stays valid until the owner changes the PIN in the app.
- **Planned fix:** Clear `OPENING_*` after the first start, restrict file permissions (`chmod 600 .env`), and remove `JWT_SECRET`.

## Already fine

- PINs are hashed with PBKDF2-SHA256, 100k iterations, a per-user salt, and a timing-safe compare (src/server/auth.ts).
- SQL is parameterised everywhere through `postgres` tagged templates. There is no string-built SQL apart from the static schema file.
- Every data query is scoped by `shop_id` from the session, never from the request.
- The session cookie is `HttpOnly`, `SameSite=Lax`, and `Secure` behind HTTPS.
- Server errors return only `{"error":"server"}`; the details go to the log.
- Postgres is published only on `127.0.0.1`.
- `.env` is git-ignored.

HISAB360 stores its token in Android Keystore-backed `flutter_secure_storage`, not in plain SQLite.
