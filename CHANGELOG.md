# Changelog

All notable changes to this project are listed here. The format follows [Keep a Changelog](https://keepachangelog.com/en/1.1.0/), and versions follow [Semantic Versioning](https://semver.org/). Web and backend releases are what lands on `main` (deployed automatically). HISAB360 releases are tagged `mobile-vX.Y.Z+build`.

## [Unreleased]

### Added
- `GET /api/app/version`: public Android build info for the HISAB360 update banner and forced update (env `ANDROID_MIN_BUILD`, `ANDROID_LATEST_BUILD`, `ANDROID_STORE_URL`).
- Shared parity fixture `docs/reference/fixtures/parity-cases.json`, with a web test (`src/test/parity-fixture.test.ts`) that proves it matches today's behaviour.
- `npm run docs:check`: fails when an API route is missing from `docs/api/openapi.yaml`.
- Full project documentation in `docs/`:
  - product: PRD, SRS, business rules
  - architecture, sync protocol, data model
  - the API reference and OpenAPI spec
  - known issues, the security risk register, operations guides
  - ADRs 0001–0011, the HISAB360 design and plans
- Project Claude skills in `.claude/skills/`.
- HISAB360 Flutter app in `mobile/` (in progress).

### Changed
- `README.md` and `AGENTS.md` rewritten for local development. The Lovable rules were removed (ADR-0009).
- `.dockerignore` excludes `mobile/`.

## [0.1.0] - 2026-11-19

First version live at hisab.apptriangle.com, built in Lovable by the previous developer.

### Added
- 2026-11-13: TanStack Start + React 19 template (Lovable).
- 2026-11-16 – 11-18:
  - the Bangla ledger UI: হোম, নতুন হিসাব, খাতা, রিপোর্ট, সেটিংস, কর্মচারী
  - the offline Dexie outbox with `/api/sync`
  - the Postgres schema
  - phone + PIN login
  - the opening-balance wizard with a 10-second undo
  - the PWA
- 2026-11-18: Docker and hosting setup ("init host").
- 2026-11-19:
  - the GitHub Actions deploy to the VM on push to `main` (`deploy.yml`)
  - Docker Compose with Postgres 16
  - the first owner seeded from `OPENING_*` env
- 2026-11-19: the save button and the summary step on entry screens.

### Changed
- 2026-11-18 – 11-19: login rules and the login page layout for small phones (several commits: "login fix", "login rule changed", "login page buttons", "phone layout too smalll", "phone login fix").
- 2026-11-19: the Docker deployment configuration ("fix: configure Hisab Docker deployment", "cred", "fixes").

### Security
- 2026-11-19: `.env` and deployment backup files are git-ignored.
