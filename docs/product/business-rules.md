# Business Rules — আমার হিসাব / HISAB360

> Last verified against commit 255be12 on 2026-12-24.

These rules describe what the system **does today**. Both clients (web and HISAB360) must follow them, and the server enforces the ones marked *(server)*. A rule changes only by owner decision, recorded as an ADR in `docs/decisions/`. Behaviour that looks wrong but is kept on purpose is listed in [known-issues.md](../quality/known-issues.md) as `KI-NN`. Where a rule has a case in [parity-cases.json](../reference/fixtures/parity-cases.json), the section name is given as *fixture: …*.

Paths are relative to `nagad_bkash_agent_hisab/`.

## 1. Money

- **BR-01 Integer paisa.** All amounts are stored and sent as integer paisa (৳1 = 100 paisa). There are no floats in storage or on the wire. *(server)* `validPaisa` rejects non-integers and anything above 100,000,000,000 paisa (src/server/policy.ts:46). *Fixture: reviewSync "fractional paisa…".*
- **BR-02 Typed amounts.** A typed amount accepts Western or Bangla digits, at most 10 whole digits, and at most 2 decimals: `^\d{1,10}(\.\d{0,2})?$` after Bangla digits are converted (src/features/foundations/money.ts:31). Anything else shows `সঠিক টাকা লিখুন`. No commas, no minus sign, and empty is invalid. *Fixture: toPaisa.*
- **BR-03 Display.** Money is shown as `৳ ` followed by the number, with Indian grouping (`৮,৬৭,৯৫৮`), up to 2 decimals with trailing zeros dropped, and Bangla or Western digits according to the language's digits (BR-43: `bn` Bangla, `bn-en` and `en` Western; src/features/foundations/money.ts:30). A negative amount shows as `৳ -৫,০০০`. *Fixture: taka.*
- **BR-04 Hidden amounts.** When amounts are hidden, they show as `৳ ••••` (src/features/home/Home.tsx:16). The hide setting exists but no screen turns it on (KI-14).

## 2. Pockets

- **BR-05 Seven fixed pockets,** in this order (src/features/foundations/db.ts:35, src/server/ledger.ts:6):

| id | Bangla name | Mark |
|---|---|---|
| CASH | হাতে নগদ | banknote |
| BKASH | বিকাশ | bKash logo |
| NAGAD | নগদ | Nagad logo |
| ROCKET | রকেট | Rocket logo |
| FLEXI | ফ্লেক্সিলোড | phone |
| PHARMA | ফার্মেসি | pill |
| MOBILE | মোবাইল | phone |

- **BR-06 Balances.** A pocket's balance is the sum of the `amount_paisa` of every leg in that pocket whose transaction is `active` (src/features/foundations/money.ts:39; *(server)* src/server/ledger.ts:382). Voided transactions don't count. *Fixture: mergeLedger "void pending entry…".*
- **BR-07 Usable balance** (`ব্যবহারযোগ্য ব্যালেন্স`) is the **sum of all seven pockets**, not the chosen pocket's balance (src/features/entry/Entry.tsx:26).

## 3. Transactions and legs

- **BR-08 Types and leg signs:**

| txn_type | Created by | Leg(s) | Shown as |
|---|---|---|---|
| OPENING | opening wizard | one `+amount` leg per pocket with a value | (hidden from reports) |
| CASH_IN | নতুন হিসাব → টাকা ঢুকেছে | `+amount` on the chosen pocket | টাকা ঢুকেছে |
| CASH_OUT | নতুন হিসাব → টাকা বের হয়েছে | `−amount` on the chosen pocket | টাকা বের হয়েছে |
| LEND | খাতা → ধার দিয়েছি | `−principal` on the chosen pocket | ধার দিয়েছি |
| BORROW | খাতা → ধার নিয়েছি | `+principal` on the chosen pocket | ধার নিয়েছি |
| REPAY_IN | repayment of a lend loan | `+amount` on the loan's pocket | ফেরত পেয়েছি |
| REPAY_OUT | repayment of a borrow loan | `−amount` on the loan's pocket | ফেরত দিয়েছি |
| FLEXI | (no screen creates it, KI-03) | — | ফ্লেক্সিলোড |

Sources: src/features/foundations/db.ts:82, :98, :115; src/server/ledger.ts:360.

- **BR-09 One pocket per entry** (ADR-0003). A নতুন হিসাব entry changes exactly one pocket. A bKash cash-in raises the bKash balance only; it does not also lower cash. The two-leg form (`pocket_to`) exists in `queueEntry` but no screen uses it (src/features/foundations/db.ts:78).
- **BR-10 Entry date** = the device's local date (`toLocaleDateString('en-CA')`) at save time (src/features/foundations/db.ts:84). HISAB360 uses the Asia/Dhaka date, which is identical on phones set to Bangladesh time (KI-06). *Fixture: mergeLedger "pending entry dated yesterday…".*
- **BR-11 Mistakes can't be corrected.** The UI has no edit or void for an entry. Only the opening balance can be undone (BR-20). The server has `POST /api/transactions/{id}/void` (admin only), but only the opening undo uses it (KI-11).

## 4. নতুন হিসাব (new entry)

- **BR-12 Kinds:** only টাকা ঢুকেছে (CASH_IN) and টাকা বের হয়েছে (CASH_OUT) (src/features/entry/Entry.tsx:10). All seven pockets can be chosen; the default is হাতে নগদ.
- **BR-13 Required fields** (src/features/entry/Entry.tsx:35), checked in this order:
  - a valid amount (BR-02) → `সঠিক টাকা লিখুন`
  - an amount above zero → `টাকার পরিমাণ দিন`
  - CASH_OUT with amount > usable balance (BR-07) → `ব্যবহারযোগ্য ব্যালেন্সের বেশি যাবে না`
  - PHARMA without a medicine name → `ওষুধের নাম দিন`; PHARMA without a quantity → `পরিমাণ দিন`
  - MOBILE without a phone model → `মোবাইলের নাম দিন`
  - any other pocket without a valid phone (BR-30) → `ফোন নম্বর ১১ সংখ্যা, ০১ দিয়ে`
- **BR-14 Party text.** For PHARMA it is `"<medicine> × <qty>"`, for MOBILE the phone model, otherwise empty. PHARMA and MOBILE entries store no phone (src/features/entry/Entry.tsx:29, :32).
- **BR-15 Two steps.** লিখুন, then পরবর্তী shows the summary, then সেভ করুন saves. The saved popup reads `হিসাব সেভ হয়েছে`, with the detail `<kind> · <pocket> · <amount>`, and closes by itself after 2.4 s.

## 5. খাতা (people and loans)

- **BR-16 People.** A person needs a name; the phone is optional but must be valid if given. They are added offline-first (`queuePerson`) and shown as "pending" until synced.
- **BR-17 Loan pockets.** ধার দিয়েছি (lend) may use CASH, BKASH, NAGAD, ROCKET or FLEXI. ধার নিয়েছি (borrow) may use CASH, BKASH, NAGAD or ROCKET. PHARMA and MOBILE are never allowed; FLEXI is not allowed for borrowing (src/features/people/People.tsx:102, :166). The server doesn't check this (*fixture: reviewSync "policy lets a loan use the pharmacy pocket…"*).
- **BR-18 Lend limit.** The lend principal must be ≤ the usable balance (BR-07) (src/features/people/People.tsx:92). Borrowing has no limit.
- **BR-19 Due date.** It defaults to tomorrow (Dhaka time) and is stored as 18:00 Dhaka time that day (src/features/people/People.tsx:21, :71).
- **BR-20 What a loan writes.** Saving a loan writes one `loans` row, one `open` loan_event, one LEND or BORROW transaction (party = the person's name) and one leg, all in one local transaction (src/features/foundations/db.ts:94).
- **BR-21 Repayments: owner only** (src/features/people/People.tsx:110; *(server)* src/server/policy.ts:68). The repayment goes to the loan's own pocket. The amount must be > 0 and ≤ remaining *(server)* (src/server/ledger.ts:351). When remaining reaches 0 the loan becomes `closed`, otherwise `partial` (src/server/ledger.ts:357). Repayments are not shown for loans that are still pending on the phone.
- **BR-22 Loan states:** `open` = এখনো খোলা, `partial` = কিছু ফিরেছে, `closed` = শোধ হয়ে গেছে, pending = ফোনে আছে, পরে যাবে.

## 6. Opening balance (শুরুর হিসাব)

- **BR-23 Opening rules.** Only the owner can enter it, and only while the shop is not `configured` (src/features/home/Home.tsx:17). It needs the owner's PIN checked online via `/api/pin/check` (src/features/foundations/OpeningWizard.tsx:36). It writes one OPENING transaction with a leg per pocket.
- **BR-24 Undo.** `ফিরিয়ে নিন` is available for 10 seconds after saving (src/features/foundations/security.ts:4). If the opening has not synced yet, it is deleted locally; otherwise the client calls `POST /api/transactions/{id}/void`. After an undo the wizard reopens.
- **BR-25 Configured** = an active OPENING transaction exists on the server (src/server/ledger.ts:391), or the local flag is set.

## 7. Roles

- **BR-26 Two roles:** `admin` and `employee` (কর্মচারী). One admin per shop is the **owner** (মালিক, `shops.owner_id`, the shop's first admin). The owner can make other staff admins (অ্যাডমিন, ADR-0022). Every admin has the admin column below, except that only the owner makes or removes admins, edits or switches off another admin, and resets data (BR-42). Nobody changes the owner's row through the staff routes (*server* `forbidden` / `bad_employee`, src/server/staff.ts `staffTarget`).

| Capability | admin | employee |
|---|---|---|
| Log in, log out, change own PIN | ✓ | ✓ |
| হোম balances, today band, pockets | ✓ | ✗ (only the নতুন হিসাব button) |
| নতুন হিসাব (CASH_IN / CASH_OUT) | ✓ | ✓ |
| Add a person, lend, borrow | ✓ | ✓ |
| Record a repayment | ✓ | ✗ (*server* `admin_only`) |
| Opening balance, void | ✓ | ✗ (*server* `admin_only`) |
| রিপোর্ট totals and stat grids | ✓ | ✗ (list only, titled আগের হিসাব) |
| Edit own name or phone, shop name | ✓ | ✗ (*server* `forbidden`) |
| কর্মচারী page: add staff, edit their name, phone or PIN, see their PIN, switch them off and on (BR-37) | ✓ | ✗ (*server* `forbidden`) |
| রিপোর্ট: open a line, edit it or make it বাতিল, see its history (BR-38) | ✓ | ✗ (lines don't open; *server* `forbidden`) |
| খাতা: edit or delete a person, edit or বাতিল a loan, বাতিল a repayment (BR-39) | ✓ | ✗ (no buttons; *server* `forbidden`) |
| Edit a তথ্য record or শুরুর হিসাব (BR-40) | ✓ | ✗ (no buttons; *server* `forbidden`) |
| Download the backup file; see its home reminder (BR-41) | ✓ | ✗ (no row; *server* `forbidden`) |
| সব ডাটা মুছুন, testing only (BR-42) | owner only, while switched on | ✗ (no row; *server* `forbidden`) |
| See own PIN in সেটিংস | ✓ | ✓ |

Sources: src/server/policy.ts:44, :64, :68; src/server/ledger.ts (`actor.role !== "admin"` checks); src/features/reports/Reports.tsx:78; src/features/home/Home.tsx:18. *Fixture: reviewSync "employee cash in…", "employee void…".*

## 8. Dates, today and ranges

- **BR-27 Today.** The server's "today" is `now() at time zone 'Asia/Dhaka'` (src/server/ledger.ts:423). The home "আজকের" band = the server's today totals + pending local entries dated today.
- **BR-28 Ranges.** `today` = Dhaka today; `7` = today and the 6 days before; `30` = today and the 29 days before; `all` = everything. A custom from/to range (inclusive) overrides the preset (src/features/foundations/money.ts:5, src/server/ledger.ts:462). *Fixture: inDhakaWindow.*

## 9. Reports (রিপোর্ট)

- **BR-29 Report formulas** (src/features/reports/Reports.tsx):
  - ঢুকেছে = the sum of CASH_IN; বের হয়েছে = the sum of CASH_OUT.
  - Each pocket figure = the sum of `amount_paisa` of the lines whose display pocket is that pocket. It is not signed: a CASH_OUT adds to its pocket's figure.
  - ফ্লেক্সিলোড = the sum of txn_type FLEXI, which is always 0 (KI-03).
  - ধার দিয়েছি = LEND − REPAY_IN; ধার নিয়েছি = BORROW − REPAY_OUT. These can go negative when repayments in the range exceed the loans opened in the range (screenshot 1 shows `৳ -৫,০০০`). *Fixture: dharPaisa.*
  - ফেরত পেয়েছি = REPAY_IN; ফেরত দিয়েছি = REPAY_OUT.
  - The OPENING type is excluded. The server returns at most 400 lines (KI-04).
  - A line's display pocket is the pocket of its first negative leg, otherwise its first leg.

## 10. Identity formats

- **BR-30 Phone.** 11 digits starting with `01`, after Bangla digits are converted and non-digits removed: `^01\d{9}$` (src/features/foundations/money.ts:4). *Fixture: phoneOk.*
- **BR-31 PIN.** Exactly 4 digits (Bangla digits accepted) (src/server/ledger.ts `pinOf`).
- **BR-32 Login** = phone + PIN, and needs the internet. The phone must match exactly one active user across all shops (src/server/ledger.ts `findLoginUser`).
- **BR-33 Names** are trimmed and cut to 60 characters (person names to 80). Staff names are unique per shop (`name_taken`). Phones are unique per shop among active users (`phone_taken`).

## 11. Sync

- **BR-34 Server is authoritative.** Entries are written to the phone first and sent by `/api/sync`. The server is the source of truth and may refuse entries. The full protocol is in [sync-protocol.md](../architecture/sync-protocol.md).
- **BR-35 Server balance check** *(server)*: a CASH_OUT or LEND whose amount is greater than the shop's **total** across all pockets is refused as `over_balance`. The total is updated as the batch is processed (src/server/ledger.ts:286, :295).

## 12. তথ্য (customer records)

- **BR-36 তথ্য record** (ADR-0013). A তথ্য record is customer details saved **with** a নতুন হিসাব entry; saving it is the entry, and only the entry moves money.
  - It belongs to exactly one entry of type `CASH_IN`, `CASH_OUT` or `FLEXI`, is written in the same local transaction (`queueEntry(..., { info })`), and is synced with it (`txn_info`, sync-protocol §5).
  - Phone required, valid by BR-30. Pockets whose entry stores a phone use the entry's phone; PHARMA and MOBILE (BR-14, unchanged) ask for it in the তথ্য section. Name required, trimmed, ≤ 80 characters. Address ≤ 200, remarks ≤ 300, optional.
  - Photos are optional, at most 6 per save, each tagged `nid` এনআইডি, `photo` ছবি, `birth` জন্ম সনদ or `other` অন্যান্য; shrunk on the device to ≤ 1600 px JPEG, ≤ 2,000,000 bytes; JPEG, PNG or WebP. They belong to the customer **phone** in the shop, not to one entry.
  - Owner and staff add records and photos and see the records list. Only the owner sees or deletes photos (soft delete); staff see a count.
  - A record follows its entry: a voided entry's record stays and shows বাতিল. Records are never edited or deleted.

## 13. কর্মচারী (staff)

- **BR-37 Edit and switch off staff** (ADR-0014, ADR-0022). Admins, for `employee` rows of their own shop; the owner also for other admins' rows. Never the owner's row (*server* `forbidden` / `bad_employee`, src/server/staff.ts).
  - ভূমিকা (ADR-0022): the owner picks কর্মচারী or অ্যাডমিন when adding someone (`POST /api/employees` `role`) and in এডিট (`POST /api/employees/{id}/role`). It takes effect at once; the member's sessions stay and their phone's menus follow at the next refresh. The list shows every user but the owner, with an অ্যাডমিন tag, and hides এডিট and বন্ধ করুন where `can_manage` is false.
  - এডিট changes name (trimmed, ≤ 60 characters, `name_taken`), phone (BR-30, `phone_taken`) and, optionally, the PIN. An empty PIN keeps the old one. Only changed fields are sent: name, then phone, then PIN.
  - বন্ধ করুন asks first, sets `active = false` and ends all the member's sessions. Login refuses them (`bad_login`). আবার চালু করুন sets it back. A switched-off member can't be edited.
  - Nothing is deleted: their entries, people and loans stay, with their name. They are listed under বন্ধ আছে (`GET /api/employees?all=1`); the plain list stays active staff only.
  - Names and phones stay reserved for switched-off members: they are unique across every user of the shop, active or not.
- **BR-38 Owner edit and বাতিল of an entry** (ADR-0017). Only the owner, only online, and only when this device has nothing waiting to sync (*server* `forbidden`; clients `ownerReady`, src/features/foundations/owner-edit.ts, mobile/lib/core/owner_edit.dart).
  - What can change: a single-leg টাকা ঢুকেছে, টাকা বের হয়েছে or ফ্লেক্সিলোড entry, from রিপোর্ট. Its amount (> 0), its pocket, and its ফোন (BR-30) — or for ফার্মেসি / মোবাইল its item text (`bad_party`). The kind can't change. The leg keeps its own sign. Anything else is `not_editable`; loan money is changed in খাতা only (ADR-0018), and those lines say `খাতা থেকে বদলান`.
  - মুছুন never erases: the entry becomes **বাতিল** (`status = 'void'`, `void_reason = মালিক বাতিল করেছেন`). It stops counting everywhere — pockets, home today, রিপোর্ট, staff totals — and stays visible in রিপোর্ট, faded, with a `বাতিল` badge. Its তথ্য record stays and shows বাতিল. A second বাতিল, or an edit of a বাতিল entry, is `already_void`.
  - A change may not take the shop's total below zero: refused as `over_balance` when the new total is < 0 **and** lower than before (src/server/edits.ts `guardTotal`).
  - Edits are in place. Each edit and বাতিল writes one `ledger_edits` row (before, after, who, when) in the same database transaction; the line detail shows that history. The রিপোর্ট line is marked `এডিট হয়েছে`.
  - Sync pairs loan money by link (`loan_id`, `loan_event_id`), and a loan or repayment arrives with its money entry or not at all (sync-protocol §5).
- **BR-39 Owner edit and বাতিল in খাতা** (ADR-0018). The BR-38 rules (owner, online, synced, never erased, audited, total not below zero) apply on one person's page (src/server/khata-edits.ts; src/features/people/PersonDetail.tsx, KhataEdit.tsx; mobile/lib/features/khata/khata_owner.dart, khata_owner_actions.dart).
  - **Person:** name 1–80 (`bad_name`) and phone empty or BR-30 (`bad_phone`). The `party` of their loans' and repayments' money entries becomes the new name; rows synced later get the current name too.
  - **Delete a person** (asks `{নাম} কে মুছবেন?` · `{n}টি ধার আর {m}টি ফেরত বাতিল হবে। টাকা পকেটে ফিরে যাবে।`): every loan and repayment becomes বাতিল with its money entries, checked against the total once; the person is hidden from every list (`deleted_at`). A loan or repayment that syncs later for them is stored বাতিল and reported accepted.
  - **Loan edit:** amount > 0 and ≥ what was repaid (`below_repaid`: `ফেরত হয়েছে {টাকা}, এর কম করা যাবে না`), a pocket allowed for its direction (BR-18; `bad_pocket`), and a due date or none. The money entry, its leg, the loan and its open event change together; the status is recomputed (BR-22: repaid = amount → closed, else partial or open).
  - **Loan বাতিল** (asks `এই ধার বাতিল করবেন?` · `এর {n}টি ফেরতও বাতিল হবে। টাকা পকেটে ফিরে যাবে।`, or `টাকা পকেটে ফিরে যাবে।` with none): the loan, its repayments and their money entries become বাতিল. A repayment that syncs later for it is stored বাতিল and accepted.
  - **Repayment বাতিল** (asks `এই ফেরত বাতিল করবেন?` · `বাকি আবার বাড়বে।`): the repayment and its money entry become বাতিল; the remaining amount grows back and the status is recomputed.
  - A loan or repayment without a linked money entry: amount, pocket and বাতিল are refused (`unlinked`); the due date can still change. A second বাতিল is `already_void`.
  - No buttons for staff, or for a person or loan still waiting to sync from this device.
- **BR-40 Owner edit of a তথ্য record and of শুরুর হিসাব** (ADR-0019). The BR-38 rules apply (src/server/info-opening-edits.ts; src/features/reports/InfoEdit.tsx, src/features/settings/OpeningEdit.tsx; mobile/lib/features/reports/info_edit_sheet.dart, mobile/lib/features/settings/opening_edit_sheet.dart).
  - **তথ্য:** নাম 1–80 (`bad_name`), ঠিকানা ≤ 200 (`bad_address`), মন্তব্য ≤ 300 (`bad_remarks`), all trimmed. The phone never changes. An entry that is বাতিল makes its record `already_void`; a record of another shop or with no record is `bad_info`. No এডিট for a pending record. The record has no মুছুন of its own: it follows its entry.
  - **শুরুর হিসাব:** the active OPENING entry (`GET /api/opening`; none → `bad_opening`, `শুরুর হিসাব এখনো দেওয়া হয়নি`). Each named pocket's amount is set (integer paisa ≥ 0, `bad_amount`; a known pocket, `bad_pocket`); a pocket already at that amount is left alone, one with no leg gets a leg, and the entry's amount becomes the sum of its legs. Lowering it below what the shop has already spent is `over_balance`. Clients send only the changed pockets. The 10-second undo (FR-OPEN-03) is unchanged.
- **BR-41 The owner's backup file** (ADR-0020, ADR-0023). Admins only (ADR-0022), online (*server* `forbidden`; src/server/export.ts, src/server/xlsx.ts; src/features/foundations/backup.ts, src/features/settings/BackupRow.tsx, src/features/home/BackupReminder.tsx; mobile/lib/core/backup.dart, mobile/lib/features/settings/backup_tile.dart, mobile/lib/features/home/backup_reminder.dart).
  - One `.xlsx`, `hisab-backup-YYYY-MM-DD.xlsx` (Dhaka date), with the sheets সারাংশ, হিসাব, মানুষ, ধার, ফেরত, তথ্য, কর্মচারী, বদলের ইতিহাস. Every row of the shop, বাতিল and deleted ones included and labelled. Money in taka with two decimals; হিসাব has one row per pocket leg, signed, so a pocket's চালু rows add up to its balance (also on সারাংশ). Never PINs, PIN hashes, tokens or photos.
  - সেটিংস → ডাটা ব্যাকআপ: `শেষ ব্যাকআপ: {সময়}` or `এখনো ব্যাকআপ নেওয়া হয়নি`; ডাউনলোড করুন (`তৈরি হচ্ছে…`) syncs first. Then `ব্যাকআপ ফাইল তৈরি হয়েছে`, or `এই ফোনের কিছু হিসাব এখনো পাঠানো হয়নি, সেগুলো এই ফাইলে নেই` when rows still wait; offline `ব্যাকআপ নিতে ইন্টারনেট লাগবে`; failure `ব্যাকআপ নেওয়া যায়নি`.
  - A period (ADR-0023): under ডাউনলোড করুন the choice **সব সময়** (default), **৭ দিন** (today−6 to today, Dhaka), **১ মাস** (today−29 to today) or **তারিখ বাছুন** (শুরু and শেষ, default today−6 and today; শুরু after শেষ says `শুরুর তারিখ শেষের তারিখের পরে হতে পারে না`). The file then holds that period's হিসাব and তথ্য (by entry date), ধার (opened), ফেরত and বদলের ইতিহাস (by Dhaka day), all মানুষ and কর্মচারী, and `সময়কাল` on সারাংশ; it is named `hisab-backup-FROM-to-TO.xlsx` (*server* `bad_range`).
  - Each সব সময় download sets `shops.last_export_at`; a period doesn't. Home shows the owner `এখনো ডাটা ব্যাকআপ নেওয়া হয়নি` (never) or `৭ দিনের বেশি ডাটা ব্যাকআপ নেওয়া হয়নি` (more than 7 days) with ব্যাকআপ নিন → সেটিংস.
- **BR-42 Test reset: সব ডাটা মুছুন** (ADR-0024). **Testing only; removed before the Play Store release.** Owner only, online only, and only while the server env `HISAB_ALLOW_RESET=1` (*server* `reset_off` 403 / `forbidden`; src/server/reset.ts, src/server/sync-apply.ts, src/server/policy.ts `dropStale`).
  - The owner types `রিসেট` and their PIN (*server* `bad_confirm`, `bad_pin`).
  - Erased, for this shop only: every entry (the শুরুর হিসাব too), person, loan, repayment, তথ্য record, customer photo and change-history row. `last_export_at` is cleared.
  - Kept: the shop and its name, the pockets, every user with their PIN, phone, role and on/off state, and every session (nobody is logged out).
  - The shop's `data_epoch` goes up by one. A phone that sends an older epoch with `/api/sync` is refused whole (`data_reset`, 409). From a build that sends none, rows written before the reset are rejected `data_reset` (sync-protocol §5 Step 0).
- **BR-43 Language: ভাষা** (ADR-0026). Each person picks `বাংলা`, `বাংলা (ইংরেজি সংখ্যা)` or `English` in সেটিংস → ভাষা; the choices are shown in their own language on both clients.
  - Codes: `bn` (Bangla words and digits), `bn-en` (Bangla words, English digits), `en` (English words and digits). Saved on the account (`users.lang`, `POST /api/me/lang`, *server* `bad_lang`), so it follows the person to any phone; the phone's `digits` is written alongside (src/i18n/text.ts `digitsOf`).
  - An account that never chose (`lang` null) follows the phone's `digits`: `bn` → `bn`, `en` → `bn-en` (src/i18n/text.ts `langOf`). Nothing changes at upgrade.
  - Offline, a choice applies at once and is kept with a pending flag; it is sent when online, and the latest of several offline choices wins. A refresh while it is pending keeps it; logging out drops it, so the next person on the phone never inherits it.
  - Stored data is never rewritten: pocket names show from the list by id, and known system texts (default shop and owner names, system reasons) show in the reader's language; anything typed shows as typed (src/i18n/formats.ts `pocketName`, `storedText`).
  - The backup file is built in the downloader's language: English for `en`, else Bangla; dates, numbers and the file name are the same in every language (src/server/export.ts).
