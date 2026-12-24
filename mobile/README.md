# HISAB360 (Flutter)

The Android app for আমার হিসাব. It runs on the same backend as the web app and has the same rules (ADR-0007, ADR-0010).

```sh
flutter pub get
dart run build_runner build -d                            # drift code generation
flutter test
flutter run --dart-define-from-file=env/dev.json          # emulator → local API (10.0.2.2:7011)
adb reverse tcp:7011 tcp:7011 && flutter run --dart-define-from-file=env/device.json   # USB phone → local API
flutter test -t live --run-skipped test/live              # round trip against the local Docker backend
flutter build appbundle --release --dart-define-from-file=env/prod.json
```

Layout:
- `lib/core`: money, the local DB and outbox, the API client, sync, the ledger merge. No UI.
- `lib/features`: the screens.

The full guide (running, tests, generated files, the upload key, troubleshooting) is [docs/mobile/HISAB360.md](../docs/mobile/HISAB360.md).

Parity tests read `../docs/reference/fixtures/parity-cases.json`. For releases, see `.claude/skills/hisab-release-android/SKILL.md`.
