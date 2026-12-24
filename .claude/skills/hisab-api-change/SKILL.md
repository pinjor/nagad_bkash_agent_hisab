---
name: hisab-api-change
description: Use when adding or changing any route, request field or response field in src/server/api.ts (or the server functions it calls), so the deployed web, released HISAB360 builds and the API docs stay in step.
---

# Changing the Hisab API

Live clients are the deployed web and every HISAB360 build users have installed. Old builds keep calling the API for months.

## Checklist
1. **Additive first.** Add new routes or new optional fields. Never rename, remove, or change the type or meaning of an existing field or status code. If you must, it's a breaking change: stop, get the owner's OK, write an ADR in `docs/decisions/`, and plan a version path (new route + a `ANDROID_MIN_BUILD` bump once the new app is out).
2. Write the server test first (`src/server/*.test.ts`), watch it fail, then implement.
3. Scope every query by `shop_id`. Use postgres.js tagged templates only. Check the role for owner-only actions (`policy.ts`, `api.ts` admin checks).
4. Update `docs/api/openapi.yaml` (path, method, schemas, error codes) and `docs/api/reference.md` (the endpoint table "used by" columns, and a curl example with dummy phones `01711111111` / `01722222222`).
5. Run `npm run docs:check`. It must print `docs:check ok`.
6. If `/api/sync` or a business rule changes: update `docs/architecture/sync-protocol.md` and `docs/product/business-rules.md`, and run the `hisab-parity-check` skill.
7. Update the Dart client `mobile/lib/core/api/hisab_api.dart` and its test, if the mobile app uses the route.
8. Run `npm test`, and `cd mobile && flutter test` when the mobile app changed.
9. Add a `CHANGELOG.md` `[Unreleased]` line. Commit on a branch: a push to `main` deploys.
