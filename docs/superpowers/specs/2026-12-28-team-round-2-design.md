# Team round 2: admins, ভাষা, backup period, test reset — design

- **Date:** 2026-12-28 · **Asked by:** the CEO, through the owner · **Approved by:** the owner, 2026-12-28 ("go ahead. for 2, keep only ভাষা … remove the ২ মাস option"; "keep staff accounts and the shop name")
- **Decisions:** ADR-0022 (admins), ADR-0023 (backup period), ADR-0024 (test reset)

## Why

The team is testing HISAB360 and the web every day. The CEO asked for four changes:

1. **Admins.** The owner wants to make a staff member (for example Rahim) an admin, both when adding them and later. Today the only admin is the owner.
2. **ভাষা.** The সেটিংস switch between বাংলা and English is labelled "সংখ্যা". It should say "ভাষা".
3. **Backup for a period.** The Excel backup always holds all time. The owner wants to choose a period too, and keep all time as an option.
4. **Reset all data**, while the team is still testing. It is removed before the Play Store release.

## Goals, non-goals, anti-goals

- **Goals:** the four changes, identical on the web and in HISAB360. Additive API: the deployed web and build 1/2 phones keep working.
- **Non-goals:**
  - an English UI (the switch still changes digits only)
  - dates and times following the digit setting (the owner left that out)
  - more roles than admin and employee
  - restoring from the Excel file
- **Anti-goals:**
  - A new admin can lock the owner out or change the owner's account.
  - After a reset, old entries come back from a phone's outbox, or a phone keeps showing old balances.
  - Reset reachable in production after the Play release.
  - A partial (period) file counts as "the" backup.

## Approaches

**Admins:**
- **Picked: mark the owner (`shops.owner_id`) and keep `role` as is.** Additive. Old clients keep working, because they check `role === 'admin'`.
- Rejected: a third role value `owner`. Old builds compare against `admin` and would lock the owner out.
- Rejected: any admin manages any admin. A new admin could switch off the owner.

**Reset reaching phones:**
- **Picked: a shop data epoch plus a reset time.** New clients send the epoch they know with each sync. A stale epoch is refused as a whole, and the phone wipes its local copy. Clients that send no epoch (older builds, or a first sync after updating) have each row whose own time is before the reset refused with `data_reset`, and new clients drop those rows.
- Rejected: log everyone out. The outbox survives a logout (spec §7.3) and would sync the old rows back.
- Rejected: the time check alone. A phone whose clock runs slow would lose real entries written after the reset.

**Backup period:**
- **Picked: optional `from`/`to` on the same `GET /api/export`.**
- Rejected: a second route. That duplicates the sheet code.

**Reset switch:**
- **Picked: a server setting, `HISAB_ALLOW_RESET=1`.** Off means the button is hidden on both clients and the route is refused. Turning it off needs no new app build.
- Rejected: a build flag in the app. The web and old builds would disagree with it.

## Design

### 1. Admins (ADR-0022, BR-26, BR-37)

- **Schema:** `shops.owner_id uuid`. It is backfilled once with each shop's earliest admin (`created_at`, then `id`). `/api/register` sets it for a new shop.
- **Session:** `SessionUser.owner` is true when `shops.owner_id = users.id`. `/api/me` therefore returns `owner`.
- **Who may do what** (server, `forbidden` 403 otherwise):
  - An admin may do everything the owner does today.
  - **Only the owner may:**
    - make or remove an admin (add with `role: 'admin'`, `POST /api/employees/{id}/role`)
    - edit (name, phone, PIN) or switch off/on another admin
    - reset (§4)
  - **Nobody may change the owner's row** through the staff routes; it isn't listed (`bad_employee`).
  - An admin changes their own name, phone and PIN through profile settings, as the owner does today.
- **`POST /api/employees`:** optional `role` (`employee` default, `admin`). Anything else gives `bad_role`. `admin` from a non-owner gives `forbidden`.
- **`POST /api/employees/{id}/role` `{role}`:** owner only. The target is an active non-owner user of the shop. Returns `{ role }`.
- **The change takes effect on the server at once:** every request reads the role from `users`. Sessions are kept. A demoted admin's owner-only entries still on the phone are refused `admin_only` and dropped (existing rule).
- **`GET /api/employees`:**
  - Returns every user except the owner, admins included, with three new fields: `role`, `can_manage` (viewer is the owner, or the row is an employee) and `can_set_role` (viewer is the owner).
  - Totals and activity now count admins' work too.
- **Clients:**
  - Each refresh also reads `/api/me`. When `role` changed, the saved session role is updated, so the menus follow without logging out. A failed `/api/me` changes nothing.
  - নতুন কর্মচারী form: a ভূমিকা choice **কর্মচারী / অ্যাডমিন**, shown only to the owner.
  - এডিট form: the same choice, shown when `can_set_role`. It is sent last, after name, phone and PIN.
  - Staff card and page: an **অ্যাডমিন** tag on admin rows.
  - এডিট and বন্ধ করুন are hidden when `can_manage` is false.
  - The সেটিংস badge shows **মালিক** (owner), **অ্যাডমিন** (other admin) or **কর্মচারী**.
- **Backup file:** the কর্মচারী sheet's ভূমিকা is মালিক / অ্যাডমিন / কর্মচারী.

### 2. ভাষা

The সেটিংস row title changes from "সংখ্যা" to "ভাষা" on both clients. Nothing else changes.

### 3. Backup period (ADR-0023, BR-41)

- **API:** `GET /api/export?from=YYYY-MM-DD&to=YYYY-MM-DD`, Dhaka dates, both ends inclusive.
  - Both or neither: one alone, a bad date, or `from > to` gives `bad_range` (400).
  - Without them the file is exactly as today.
- **A period file:**
  - holds হিসাব and তথ্য rows whose entry `date` is in the period, ধার rows opened in it, ফেরত rows made in it, and বদলের ইতিহাস rows made in it (each by its Dhaka date)
  - always holds the full মানুষ and কর্মচারী sheets
  - সারাংশ gets a row `সময়কাল`: `সব সময়`, or `<from> থেকে <to>`. Pocket balances stay today's balances.
  - is named `hisab-backup-<from>-to-<to>.xlsx`
  - does **not** set `last_export_at`
- **Clients:** under ডাটা ব্যাকআপ, a choice of **সব সময়** (default), **৭ দিন**, **১ মাস** and **তারিখ বাছুন**.
  - ৭ দিন is today−6 to today, Dhaka time.
  - ১ মাস is today−29 to today, like রিপোর্ট's ৩০ দিন.
  - তারিখ বাছুন shows শুরু and শেষ date fields (default today−6 and today). If শুরু is after শেষ: `শুরুর তারিখ শেষের তারিখের পরে হতে পারে না`.
  - Only a সব সময় download updates "শেষ ব্যাকআপ" and the Home reminder.

### 4. Test reset (ADR-0024, BR-42)

- **Switch:** `HISAB_ALLOW_RESET=1` in the server's `.env`. `/api/me` returns `reset_allowed` (switch on and caller is the owner).
- **`POST /api/reset` `{ pin, confirm: "রিসেট" }`:**
  - Owner only (`forbidden`). With the switch off: `reset_off` (403).
  - A wrong PIN gives `bad_pin`. Another confirm word gives `bad_confirm`.
  - In one transaction under the shop lock, it deletes the shop's `customer_photos`, `txn_info`, `ledger_edits`, `txn_legs`, `transactions`, `loan_events`, `loans` and `people`.
  - It sets `shops.data_epoch = data_epoch + 1`, `data_reset_at = now()` and `last_export_at = null`.
  - It keeps the shop, its name, pockets, users (PINs too) and sessions.
  - Returns `{ ok: true, data_epoch }` and logs one line (shop id, user id, no data).
- **Schema:** `shops.data_epoch int not null default 0`, `shops.data_reset_at timestamptz`.
- **`GET /api/balances`** adds `data_epoch`. Clients keep it in the ledger cache (`data_epoch`).
- **`POST /api/sync`** takes an optional `data_epoch`:
  - If it is sent and differs from the shop's, the whole request is refused `data_reset` (409) and nothing is stored.
  - If it is not sent and `data_reset_at` is set, each row written before `data_reset_at` is refused `data_reset`. The row's time is the transaction's `created_at`, the person's `created_at`, the loan's `opened_at` or the event's `at`. A transaction's legs and তথ্য go with it, and a loan's money entry with its loan.
- **Clients wipe their local copy** when either happens:
  - a sync is refused `data_reset`
  - a refresh sees a `data_epoch` greater than the one in the cache (an unknown cached epoch is only stored, not wiped)

  Wiping clears the outbox (transactions, legs, people, loans, events, তথ্য, photos queue) and the cache, and sets `configured = false`. Then the app refreshes. Rows refused `data_reset` are dropped like `admin_only`.
- **UI:** সেটিংস shows a **রিসেট (শুধু পরীক্ষার জন্য)** group to the owner when `reset_allowed`. It has one row, **সব ডাটা মুছুন**, which opens a sheet:
  - text: `সব হিসাব, খাতা, তথ্য, ছবি আর শুরুর হিসাব মুছে যাবে। কর্মচারী আর দোকানের নাম থাকবে। এটা আর ফেরত আনা যাবে না।`
  - **আগে ব্যাকআপ নিন** (a সব সময় download)
  - a field `নিশ্চিত করতে লিখুন: রিসেট`
  - a PIN field
  - **সব মুছে ফেলুন** (destructive)

  Errors: `রিসেট লিখুন`, `পিন মিলেনি`, `রিসেট করতে ইন্টারনেট লাগবে`, `রিসেট হয়নি`. After success the device wipes itself, shows `সব ডাটা মুছে ফেলা হয়েছে`, and Home asks for শুরুর হিসাব again.
- **Limits (in the ADR):**
  - A তথ্য photo queued on a build 1/2 phone before the reset can still upload after it (photos carry no time). Updating every phone (`ANDROID_MIN_BUILD=3`) before the first reset avoids this.
  - The reset can't be undone; the platform backup (ADR-0021) isn't set up yet.

## Left to the builder

- Exact widget layout, matching existing sheets.
- Test names.
- How the cache stores the epoch: a nullable field in `LedgerCache` on both clients, with no Dexie or drift schema change.
