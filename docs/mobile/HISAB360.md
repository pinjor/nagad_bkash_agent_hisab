# HISAB360 developer guide

HISAB360 is the Android app for আমার হিসাব. It talks to the same backend as the web app, and it mirrors the web's rules and Bangla copy (ADR-0007, ADR-0010). It works offline: every write goes to an on-device outbox first, then syncs.

- Package: `com.apptriangle.hisab360` (permanent)
- Stack: Flutter 3.47.9 / Dart 3.13, Riverpod 3, go_router, dio, drift (SQLite), flutter_secure_storage, image_picker (তথ্য photos), share_plus (the backup file)
- Design: [the HISAB360 design](../superpowers/specs/2026-12-24-hisab360-design.md). Proof of parity with the web: [parity-checklist.md](parity-checklist.md).

## Folder map

| Folder | What lives there |
|---|---|
| `mobile/lib/core/api` | `HisabApi` (every `/api` call), the JSON models, `ApiError` |
| `mobile/lib/core/auth` | the token store (`hisab_token` in secure storage) |
| `mobile/lib/core/db` | the drift database, `LocalStore` (outbox writers, snapshot) |
| `mobile/lib/core/sync` | `SyncEngine`: upload the outbox, review, purge, refresh |
| `mobile/lib/core/ledger` | the merge of the server copy with pending rows (`mergeLedger`, `loansWithPending`, `dharPaisa`) |
| `mobile/lib/core/theme` | `HisabPalette` (the light and dark colours, read as `context.hx`) and the theme |
| `mobile/lib/core/update` | the update banner and forced update (`/api/app/version`) |
| `mobile/lib/core/widgets` | shared widgets: keypad, sheets, pocket marks, finder bar, PIN dots |
| `mobile/lib/core/*.dart` | money, dates, pockets, providers, `HisabController` |
| `mobile/lib/features/<screen>` | one folder per screen. Each has a `*_logic.dart` file for pure rules, with unit tests |
| `mobile/test` | `core/`, `features/` (logic), `widgets/` (screens), `live/` (the local backend), `support/` (harness) |
| `mobile/env` | `dev.json`, `device.json`, `prod.json`: the API base URL only, never secrets |

## Screens and their web files

Each screen is a port of one web file. When the web changes, change the same screen here.

| Screen | Web file (`src/features/`) | Mobile folder (`mobile/lib/features/`) |
|---|---|---|
| Login | `foundations/Login.tsx` | `auth/` |
| Shell (header, bottom bar, back) | `foundations/Shell.tsx` | `shell/` |
| হোম, opening wizard | `home/Home.tsx`, `foundations/OpeningWizard.tsx` | `home/` |
| নতুন হিসাব | `entry/Entry.tsx` | `entry/` |
| তথ্য section, `/entry?info=1` | `entry/TothySection.tsx`, `entry/tothy.ts`, `routes/info.tsx` | `entry/tothy_section.dart`, `entry/tothy_logic.dart`, `entry/photo_source.dart` |
| রিপোর্ট → তথ্য list and detail | `reports/TothyList.tsx`, `reports/TothyDetail.tsx`, `reports/tothy-list.ts` | `reports/tothy_list.dart`, `reports/tothy_detail.dart`, `reports/tothy_cache.dart` |
| খাতা | `people/People.tsx` | `khata/` |
| রিপোর্ট | `reports/Reports.tsx` | `reports/` |
| সেটিংস | `settings/Settings.tsx` | `settings/` |
| কর্মচারী | `employees/Employees.tsx` | `employees/` |

Not ported, because they are dead on the web (KI-14): hide-balance, voice, PinLock and its local PIN hash.

### তথ্য photos (ADR-0013)
- The camera and gallery go through `image_picker`, behind `photoSourceProvider` (`entry/photo_source.dart`), so widget tests hand in fake images. The picker shrinks each image (`maxWidth: 1600`, `imageQuality: 80`); anything still over 2,000,000 bytes is refused with `ছবি অনেক বড়`.
- On Android the camera opens through the system camera app, so the app declares no camera permission. A camera-less device still has the gallery.
- Photos wait in the local `photos` table and upload after each sync (sync-protocol §6a). They are counted apart from `ফোনে N` (`HisabState.pendingPhotos`).
- The owner's photo bytes are kept in memory only for the session (`photoBytesCacheProvider`); nothing is written to the phone's gallery or files.
- The local database is at schema version 4. v2 added `txn_info`, `photos` and `settings.info_json` (the last fetched তথ্য list, for offline); v3 added `transactions.loan_id` and `loan_event_id` (ADR-0017); v4 added `settings.theme` (ADR-0025). Older databases upgrade in place (`onUpgrade`).

### Colours and the থিম (ADR-0025)
- Screens never name a fixed colour: they read `context.hx` (`lib/core/theme/hisab_palette.dart`). A test fails if any file in `lib/` outside `core/theme/` does.
- To add a colour: add a field to `HisabPalette` with a value in both `light` and `dark` (and in `copyWith`, `lerp` and `==`). Use the matching web token's light value, and add a pair to `test/core/palette_test.dart` if it carries text or meaning (4.5:1 body, 3:1 large text and icons).
- `main.dart` reads `settings.theme` before the first frame (`bootThemeProvider`), so a dark phone never flashes light.

### Texts and the ভাষা (ADR-0026)

Every text a person reads comes from `src/i18n/messages.json` (Bangla and English), never from a literal in a screen. To add or change one:

1. Add the key to `src/i18n/messages.json` with `bn` and `en` (same `{placeholders}`; an English text that depends on `{count}` can have `one` / `other` forms).
2. From the repo root run `npm run messages`. It writes `lib/core/l10n/messages.g.dart` and the review sheet `docs/reference/copy/english-review.md`.
3. In the screen, `tr('area.key', {'p': value})` (`lib/core/l10n/text.dart`). Pass numbers raw so they follow the language's digits. A list or map of texts kept at file level must be a getter (`List<…> get x => [...]`), not a `const`, so it follows a switch.
4. Dates go through `formatDate(currentLang, iso, DateStyle.stamp)`, pocket names through `pocketName` / `pocketLabel`, and system text read from the database through `storedText` (`lib/core/l10n/formats.dart`).
5. `npm run docs:check` fails when the generated file is stale, an English text is missing, or Bangla is left in screen code. `scripts/bangla-allow.json` lists the few permanent exceptions, each with its reason.

The web does the same with `tx('area.key')` from `src/i18n/current.tsx`.

## Running the app

Run every command from `mobile/`. First time, and after changing the database tables:

```sh
flutter pub get
dart run build_runner build -d      # regenerates lib/core/db/database.g.dart
```

| Target | Backend | Command |
|---|---|---|
| Emulator | local Docker (`docker compose up -d --build` in the repo root) | `flutter run --dart-define-from-file=env/dev.json` (the emulator reaches your PC at `10.0.2.2:7011`) |
| Phone over USB | local Docker | `adb reverse tcp:7011 tcp:7011`, then `flutter run --dart-define-from-file=env/device.json` |
| Phone, live server | hisab.apptriangle.com | `flutter run --release --dart-define-from-file=env/prod.json` |

Careful: `env/prod.json` writes to the live database that real users depend on.

For a USB phone, turn on Developer options and USB debugging on the phone, then check `adb devices` lists it.

## Tests

```sh
flutter analyze
flutter test                                   # unit + widget tests; the live test is skipped
flutter test -t live --run-skipped test/live   # needs the local Docker backend
```

- Unit tests cover the money, date, merge, sync and `*_logic.dart` rules. The merge and sync tests read the shared fixture `docs/reference/fixtures/parity-cases.json`, which the web runs too. Use the `hisab-parity-check` skill when you change one of those rules.
- Widget tests open each screen on a fake server (`test/support/screen_harness.dart`). The test font draws every glyph as a square, so the tests catch overflow on narrow (320 dp) screens.
- The live test logs in to the local backend with `OPENING_PHONE`/`OPENING_PIN` from the repo's `.env`, then does a full round trip: opening, entry, person, loan, repayment, report, logout. It refuses any host except `127.0.0.1`/`localhost`.

## Regenerating generated files

| File | Command (repo root) |
|---|---|
| `assets/pockets/*.svg` (the pocket marks) | `node scripts/export-pocket-svgs.mjs` |
| `assets/icons/*.svg` (the lucide icons) | `node scripts/export-ui-icons.mjs` |
| `lib/core/db/database.g.dart` | `cd mobile && dart run build_runner build -d` |
| `lib/core/l10n/messages.g.dart` and `docs/reference/copy/english-review.md` (the texts) | `npm run messages` |
| Android launcher icons (from `assets/icon/icon-512.png`) | `cd mobile && powershell -File tool/make_launcher_icons.ps1` |

## Building a release

Follow the `hisab-release-android` skill ([.claude/skills/hisab-release-android/SKILL.md](../../.claude/skills/hisab-release-android/SKILL.md)). It covers versioning, the build, the Play upload and the server's update settings, in that order. The build itself:

```sh
flutter build appbundle --release --dart-define-from-file=env/prod.json
# → build/app/outputs/bundle/release/app-release.aab
```

Without `android/key.properties`, the release build is signed with the debug key. Google Play refuses that bundle. CI builds this way on purpose.

### Team test APK (before Play)

For the team's phones, build an APK instead and name it after the version:

```sh
flutter build apk --release --dart-define-from-file=env/prod.json
# copy build/app/outputs/flutter-apk/app-release.apk to hisab360-<version>-build<N>.apk, e.g. hisab360-0.1.2-build3.apk
```

Build 3 (0.1.2+3) is the first with the testing-only **সব ডাটা মুছুন** (ADR-0024) and the `data_epoch` sync. It shows only while the server sets `HISAB_ALLOW_RESET=1`. Set `ANDROID_MIN_BUILD=3` before the first reset, so no older build uploads rows or photos from before it. **Before the Play release**, unset `HISAB_ALLOW_RESET` and remove the reset (the release skill's step 0).

### Creating the upload key (once, by the owner)

1. Create the key **outside the repo** and choose strong passwords:

   ```powershell
   keytool -genkey -v -keystore C:\keys\hisab360-upload.jks -keyalg RSA -keysize 2048 -validity 10000 -alias upload
   ```

2. Copy `android/key.properties.example` to `android/key.properties`, which git ignores, and fill it in:

   | Field | Value |
   |---|---|
   | `storeFile` | the full path to the `.jks` file, for example `C:/keys/hisab360-upload.jks` |
   | `storePassword` | the keystore password |
   | `keyAlias` | `upload` |
   | `keyPassword` | the key password |

3. Keep **two offline backups** of the `.jks` file and its passwords, for example a USB drive and a printed copy in a safe. Without the key, you can't update the app on Google Play.
4. Use Play App Signing (the Play Console default). Google keeps the app signing key, and this upload key can be reset through Play support if it is lost.

Never commit `*.jks`, `key.properties` or any password.

## Troubleshooting

- **The emulator shows offline or never loads** (common on Intel GPUs): use a real phone over USB with `env/device.json`, or start the emulator with `-gpu swiftshader_indirect`.
- **"Cleartext HTTP traffic not permitted"**: debug and profile builds allow plain HTTP for the local backend. Release builds allow HTTPS only, so a release build needs `env/prod.json`.
- **`flutter test` fails in `database.g.dart`**: run `dart run build_runner build -d` after changing the tables.
- **A widget test overflows only in tests**: the test font draws wide squares. Fix the layout with `Flexible`/`FittedBox` rather than widening the test screen. A real narrow phone can hit the same problem.
