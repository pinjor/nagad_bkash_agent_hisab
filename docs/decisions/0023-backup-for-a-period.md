# ADR-0023: The backup file can cover a chosen period

- **Status:** Accepted · **Date:** 2026-12-28 · **Decided by:** the owner (asked by the CEO)
- **Design:** [team round 2](../superpowers/specs/2026-12-28-team-round-2-design.md) · extends [ADR-0020](0020-owner-backup-file.md)

**Context.** The backup file (ADR-0020) always holds all time. The CEO wants to download a specific period too, such as the last 7 days or a month, while keeping all time as an option.

**Decision** (owner, 2026-12-28: "go ahead … remove the ২ মাস option").
- **API:** `GET /api/export` takes an optional `from` and `to`, Dhaka days, both ends included.
  - Both or neither must be given. One end alone, a date that doesn't exist, or `from` after `to` gives `bad_range` (400).
  - Without them the file is exactly as before.
- **A period file:**
  - holds the হিসাব and তথ্য rows whose entry date is in the period, the ধার opened in it, and the ফেরত and বদলের ইতিহাস rows made in it
  - always has the full মানুষ and কর্মচারী sheets, because the other sheets are hard to read without them
  - says `সময়কাল: <from> থেকে <to>` on সারাংশ (`সব সময়` otherwise). The pocket balances there stay today's balances.
  - is named `hisab-backup-<from>-to-<to>.xlsx`
- **Choices** under ডাটা ব্যাকআপ, on both clients:
  - **সব সময়** (selected by default)
  - **৭ দিন**: today−6 to today
  - **১ মাস**: today−29 to today, like রিপোর্ট's ৩০ দিন
  - **তারিখ বাছুন**: শুরু and শেষ, default today−6 to today. শুরু after শেষ is refused on the device.
- **Only a সব সময় download counts as the backup.** It alone sets `last_export_at`, "শেষ ব্যাকআপ" and the Home reminder, because a 7-day file can't replace a full one.

**Consequences.**
- Additive API: two optional query parameters. Old clients keep getting the all-time file.
- A loan opened before the period with a repayment inside it shows the repayment in ফেরত but not the loan in ধার. Each ফেরত row carries the person's name and the loan id.
