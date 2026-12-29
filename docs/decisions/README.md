# Architecture Decision Records

Each decision lives in its own file: context, decision, consequences. Add a new one with the next number instead of editing an accepted decision; mark the old one "Superseded by ADR-NNNN".

| ADR | Decision | Status |
|---|---|---|
| [0001](0001-integer-paisa.md) | Store all money as integer paisa | Accepted |
| [0002](0002-offline-outbox-sync.md) | Offline outbox, server-authoritative sync | Accepted |
| [0003](0003-one-pocket-per-entry.md) | One pocket per entry | Accepted |
| [0004](0004-session-auth-cookie-and-bearer.md) | Opaque session tokens, cookie or Bearer | Accepted |
| [0005](0005-single-shop-opening-owner.md) | One shop, seeded from OPENING_* env | Accepted |
| [0006](0006-schema-applied-at-startup.md) | Apply the whole schema at startup | Accepted; to be superseded |
| [0007](0007-behaviour-frozen-for-parity.md) | Freeze web behaviour; HISAB360 mirrors it | Accepted |
| [0008](0008-security-fixes-deferred.md) | Defer security fixes until the scale-up | Accepted |
| [0009](0009-lovable-dropped.md) | Drop Lovable; develop locally | Accepted |
| [0010](0010-flutter-offline-client.md) | HISAB360 is a full offline Flutter client | Accepted |
| [0011](0011-monorepo-package-logos.md) | Monorepo, package id, real logos | Accepted |
| [0012](0012-hisab360-mobile-redesign.md) | HISAB360 gets its own mobile-first look | Accepted |
| [0013](0013-tothy-customer-records.md) | তথ্য customer records ride on the entry | Accepted |
| [0014](0014-staff-edit-and-switch-off.md) | The owner edits and switches off staff; nothing is deleted | Accepted |
| [0015](0015-reports-open-on-today.md) | রিপোর্ট opens on আজ | Accepted |
| [0016](0016-entry-pocket-first.md) | নতুন হিসাব asks for the pocket first | Accepted |
| [0017](0017-owner-edit-and-void-entries.md) | The owner edits and বাতিল entries; nothing is erased | Accepted |
| [0018](0018-owner-edit-and-void-khata.md) | The owner edits and বাতিল people, loans and repayments in খাতা | Accepted |
| [0019](0019-owner-edit-info-and-opening.md) | The owner edits তথ্য records and শুরুর হিসাব | Accepted |
| [0020](0020-owner-backup-file.md) | The owner downloads all shop data as one Excel file | Accepted |
| [0021](0021-platform-backup.md) | The platform backs up continuously to locked offsite storage | Accepted |
| [0022](0022-owner-chooses-admins.md) | The owner makes staff admins; only the owner manages admins | Accepted |
| [0023](0023-backup-for-a-period.md) | The backup file can cover a chosen period | Accepted |
| [0024](0024-test-reset.md) | A testing-only reset erases a shop's data, behind a server switch | Accepted |
| [0025](0025-dark-mode.md) | A থিম setting per phone, with a full dark palette | Accepted |
| [0026](0026-english-language-per-person.md) | English for everybody; the ভাষা is saved on each person's account | Accepted |
