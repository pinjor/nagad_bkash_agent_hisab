# Product Requirements — আমার হিসাব (web) and HISAB360 (Android)

> Last verified against commit 16d1bfd on 2026-12-24. Owner: the shop owner (project handover 2026-12-24).

## 1. Problem

A Bangladeshi shop works as a mobile financial services (MFS) agent (bKash, Nagad, Rocket), sells flexiload, and also sells pharmacy items and mobile phones. Money sits in several "pockets" at once: cash in the drawer and the e-money balances of each MFS account. The owner and staff also lend money to, and borrow from, regular customers.

Before this app, the shop kept these on paper: totals were hard to check, debts got forgotten, and the owner couldn't see what staff did while away. The owner wants one Bangla ledger on a phone that:

- shows how much is in each pocket right now
- records every money movement in seconds, even without internet
- tracks who owes what (খাতা)
- shows daily and period reports
- shows the owner what each staff member wrote

## 2. Users

| User | Bangla | Needs | Role |
|---|---|---|---|
| Owner | মালিক | Full picture: balances, reports, debts, staff activity; sets up the shop | `admin` |
| Staff | কর্মচারী | Record entries and loans quickly; see past entries; no access to totals | `employee` |

Both use cheap Android phones, often with poor connectivity, and read Bangla. The language is plain Bangla with large touch targets and an in-app keypad.

## 3. Product today (feature inventory)

The screenshots are in [docs/reference/web-screens/](../reference/web-screens/). The rules behind each feature are in [business-rules.md](business-rules.md).

| Area | Features | Screens |
|---|---|---|
| Login | Phone + 4-digit PIN with an on-screen keypad; auto-submit; needs internet | — |
| হোম | Tap-to-reveal total balance; 7 pockets + ধার দিয়েছি / ধার নিয়েছি; today's in, out, lent and borrowed; opening-balance wizard with a 10-second undo; staff see only "নতুন হিসাব" | 13, 14 |
| নতুন হিসাব | টাকা ঢুকেছে / বের হয়েছে, 7 pockets, customer phone; medicine name and quantity for the pharmacy; model for mobile phones; balance check; summary → save; works offline | 9–12 |
| খাতা | Add a person; lend or borrow from a pocket with a due date; list with search and filters; person detail with loan history; owner records repayments | 2, 4–8 |
| রিপোর্ট | Range (today, 7, 30, all, custom), type and pocket filters; search; totals table; day cards; day detail; staff see the list only | 1 |
| সেটিংস | Own name and phone (owner); view and reset own PIN; shop name (owner); Bangla or English digits; staff link; logout | 3 |
| কর্মচারী | Owner: add staff, see their stats and activity, change their phone or PIN, view their PIN | — |
| Offline | Entries saved on the phone and synced every 15 s; pending count in the header; installable PWA (web) | all |

## 4. Goals and success measures

| Goal | Measure |
|---|---|
| Every money movement is recorded the same day | Entries per day ≈ the shop's real transactions (the owner checks against the paper log during the first month) |
| Balances match reality | At day close, each pocket in the app equals the real cash or MFS balance, within the entries not yet recorded |
| Offline never loses data | 0 lost entries. The pending count returns to 0 within 1 minute of coming back online (except refused rows, KI-01) |
| Fast entry | A cash-in takes ≤ 15 seconds from opening নতুন হিসাব to the saved popup |
| Staff accountability | The owner can see, per staff member, every entry they wrote |
| Mobile app adoption (HISAB360) | Staff use the Android app instead of the browser within 2 weeks of release; Play rating ≥ 4.0 |

## 5. HISAB360

An Android app (Flutter) with **the same features, rules and Bangla copy as the web**, on the same backend. Only small visual fixes are allowed (KI-10, KI-12, KI-13). It is distributed through Google Play as `com.apptriangle.hisab360` under the company developer account. iOS comes later from the same code. The design is in [specs/2026-12-24-hisab360-design.md](../superpowers/specs/2026-12-24-hisab360-design.md).

## 6. Non-goals (now)

- More than one shop, or self sign-up.
- Changing any business rule: one pocket per entry, checks against the total balance, the loan rules.
- Security hardening ([known-risks.md](../security/known-risks.md), deferred).
- Commission tracking, inventory or stock, receipts or SMS, push notifications, an app lock.

## 7. Roadmap (after the Android release; each item needs an owner decision and an ADR)

| Priority | Item | Why |
|---|---|---|
| P0 before real money or a second shop | Fix SR-01…SR-06 (PIN storage, login rate limit, logout, open endpoints, token hashing) | Account takeover is possible today |
| P0 | Database migrations (KI-09) + automated daily backups | Safe schema change and recovery |
| P1 | Show refused entries and let the user discard them (KI-01); fix the repayment ordering (KI-02) | Stuck pending counts; balance drift |
| P1 | Owner void with a reason; deactivate an employee (KI-11) | Mistakes and staff turnover |
| P1 | ফ্লেক্সিলোড report by pocket (KI-03); report pagination (KI-04) | Wrong or partial report numbers |
| P2 | Two-sided MFS entries (cash ↔ e-money in one entry) | Matches real agent work (the owner confirms first) |
| P2 | Per-pocket balance check (KI-05) | Prevents negative pockets |
| P2 | Commission per MFS transaction | Agent income tracking |
| P2 | App lock (PIN or fingerprint) on HISAB360 | A lost phone shows balances |
| P3 | Multi-shop with OTP sign-up | Selling the product to other agents |
| P3 | iOS build of HISAB360 | iPhone users |
| P3 | Due-date reminders (SMS or push) | Collect debts on time |
