---
name: hisab-release-android
description: Use when publishing a HISAB360 Android build to Google Play (internal testing or production), or forcing users to update, to version, build, sign, upload and then update the server's /api/app/version settings in the right order.
---

# Releasing HISAB360 (Android)

Package `com.apptriangle.hisab360` (permanent), published through the company Play developer account.

## Checklist
0. **First Play release only:** the testing-only reset (ADR-0024) must be gone. Remove `HISAB_ALLOW_RESET` from `docker-compose.yml` (`web.environment`; and from the VM `.env` if set there) and deploy. Then remove `POST /api/reset`, `src/server/reset.ts`, the web `ResetRow` and the app's `reset_tile.dart`, with an ADR that supersedes ADR-0024. The `data_epoch` sync can stay.
1. Everything is green: `cd mobile && flutter analyze && flutter test`, plus `npm test` at the repo root.
2. Bump `version:` in `mobile/pubspec.yaml` as `X.Y.Z+BUILD`. BUILD is an integer and must be higher than any build ever uploaded.
3. Add a `CHANGELOG.md` section `[mobile-vX.Y.Z+BUILD] - YYYY-MM-DD`.
4. `mobile/env/prod.json` holds `{"API_BASE":"https://hisab.apptriangle.com"}` (public URL only, committed; CI builds with it). Never put secrets in `mobile/env/`.
5. Build: `cd mobile && flutter build appbundle --release --dart-define-from-file=env/prod.json`.
6. Signing uses the upload key stored **outside the repo**. `mobile/android/key.properties` points at it and is git-ignored. Never commit `*.jks` or `key.properties`. Keep two offline backups of the key.
7. Upload `build/app/outputs/bundle/release/app-release.aab` to Play Console → **Internal testing** first. Test on a real phone: login, an offline entry, then sync.
8. Play review material (first release, and whenever asked):
   - Reviewer note: the app is a private bookkeeping tool for the shop's own staff. It shows the bKash, Nagad and Rocket marks only to label the shop's own account balances. It does not process payments or connect to those services.
   - Give a demo staff login (a dummy phone + PIN created for review).
   - Fill the **Financial features** declaration ("does not provide financial services; record keeping only"), Data safety (phone number, name; sent over HTTPS; no sharing), and the privacy policy URL.
   - If the logos are rejected, the fallback is coloured circles with Bangla names (ADR-0011).
9. Promote to production when the internal test passes.
10. **Only after** the new build is live on Play: on the server, set `ANDROID_LATEST_BUILD=BUILD` in `.env` (shows the update banner). Set `ANDROID_MIN_BUILD` only to force an update, for example after a breaking API change. Restart: `docker compose up -d --force-recreate web`. Check: `curl -s https://hisab.apptriangle.com/api/app/version`.
11. Tag `git tag mobile-vX.Y.Z+BUILD`, and push the tag only with the owner's OK.
