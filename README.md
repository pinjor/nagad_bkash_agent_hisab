# আমার হিসাব · HISAB360

Bangla offline-first ledger for a bKash / Nagad / Rocket agent shop: pocket balances, daily entries, a debt book (খাতা), reports, and staff accountability.

| Part | Where | Stack |
|---|---|---|
| Web app + API | this folder (`src/`) — live at https://hisab.apptriangle.com | TanStack Start (React 19), Nitro node server, PostgreSQL 16, Dexie (IndexedDB) |
| HISAB360 Android app | `mobile/` | Flutter 3, Riverpod, drift (SQLite), dio |

## Quick start (web + API)

You need Node 22+ and Docker. The repo's lockfile is `bun.lock` (the Docker build uses bun). Locally, `npm install` works too, but don't commit `package-lock.json`.

```sh
# create .env from the table in docs/operations/environment.md (never commit it)
npm install
docker compose up -d postgres   # Postgres on 127.0.0.1:${POSTGRES_HOST_PORT:-3318}
npm run dev                     # Vite dev server
npm test                        # vitest
npm run docs:check              # every API route is documented in docs/api/openapi.yaml
```

The full stack in Docker (the same as production):

```sh
npm run docker:up      # app on http://localhost:${APP_HOST_PORT:-7011}
npm run docker:logs
npm run docker:down
```

The schema is applied automatically on the first query (ADR-0006). The first owner is seeded from `OPENING_*` env (ADR-0005).

## Deploy

**Every push to `main` deploys to production** (`.github/workflows/deploy.yml`). Work on a branch and merge only when it's ready. See [docs/operations/deployment.md](docs/operations/deployment.md).

## Documentation

| Topic | Doc |
|---|---|
| What the product is and why | [docs/product/PRD.md](docs/product/PRD.md) |
| Requirements (FR/NFR) | [docs/product/SRS.md](docs/product/SRS.md) |
| Business rules (the source of truth) | [docs/product/business-rules.md](docs/product/business-rules.md) |
| Architecture | [docs/architecture/overview.md](docs/architecture/overview.md) |
| Offline sync protocol | [docs/architecture/sync-protocol.md](docs/architecture/sync-protocol.md) |
| Data model | [docs/architecture/data-model.md](docs/architecture/data-model.md) |
| API | [docs/api/reference.md](docs/api/reference.md) · [openapi.yaml](docs/api/openapi.yaml) |
| Decisions | [docs/decisions/](docs/decisions/README.md) |
| Known issues (kept on purpose) | [docs/quality/known-issues.md](docs/quality/known-issues.md) |
| Security risks (deferred) | [docs/security/known-risks.md](docs/security/known-risks.md) |
| Environment, deploy, runbook | [docs/operations/](docs/operations/) |
| Web screenshots | [docs/reference/web-screens/](docs/reference/web-screens/README.md) |
| HISAB360 developer guide | [docs/mobile/HISAB360.md](docs/mobile/HISAB360.md) · [parity checklist](docs/mobile/parity-checklist.md) |
| HISAB360 design and plans | [docs/superpowers/](docs/superpowers/) |
| Changes | [CHANGELOG.md](CHANGELOG.md) |
| Rules for contributors and AI agents | [AGENTS.md](AGENTS.md) |

`roadmap.md` is the original builder's phase-1 checklist, kept for history. The current roadmap is in PRD §7.

## License

Proprietary. All rights reserved by the owner.
