# Architecture Overview

> Last verified against commit ac99d72 on 2026-12-24.

## System

```mermaid
flowchart LR
  subgraph Phone
    W["Web PWA (React 19, TanStack Router)\nIndexedDB via Dexie: outbox + cache"]
    M["HISAB360 (Flutter)\nSQLite via drift: outbox + cache"]
  end
  subgraph Server["VM: /var/www/hisab (docker compose 'hisab')"]
    N["hisab-web\nNitro node-server, port 3000 inside → APP_HOST_PORT"]
    P[("hisab-postgres\nPostgres 16, volume hisab_postgres_data\n127.0.0.1:POSTGRES_HOST_PORT")]
  end
  W -- "HTTPS /api/* (cookie + Bearer)" --> N
  M -- "HTTPS /api/* (Bearer)" --> N
  W -- "SSR pages, assets, sw.js" --> N
  N -- "postgres.js (max 5 conns)" --> P
  GH["GitHub Actions: Deploy HISAB\non push to main"] -- "SSH: git reset --hard, docker compose build/up" --> Server
```

The public hostname `hisab.apptriangle.com` is served by an edge/reverse proxy in front of the VM. The proxy compresses responses, so the app must never compress them itself (`src/server.ts`, `vite.config.ts`). The proxy setup is not in this repo.

## One process, two jobs

`src/server.ts` is the server entry (wired in through `tanstackStart.server.entry` in `vite.config.ts`):

1. A path of `/api` or `/api/*` goes to `handleApi` (`src/server/api.ts`). This is a small hand-written router: no framework, JSON in and out, errors mapped by `fail()`.
2. Anything else goes to TanStack Start SSR. It renders the React shell. Its 500s are turned into a plain error page (`src/lib/error-page.ts`).

`src/start.ts` adds an error middleware and a CSRF middleware. The CSRF middleware applies only to TanStack server functions, which this app doesn't use. The `/api` routes have no CSRF protection beyond the SameSite=Lax cookie (SR-09).

## Backend modules (`src/server/`)

| File | Job |
|---|---|
| `api.ts` | Route table, auth gate, error → status mapping |
| `auth.ts` | PBKDF2-SHA256 PIN hashing (100k iterations), session tokens (32 random bytes, hex), the cookie, `userFromRequest` |
| `db.ts` | A lazy `postgres` client. The **first** query of each process runs all of `server/sql/001_init.sql`, then seeds the opening owner (KI-09) |
| `opening.ts` | Creates the first shop, admin and pockets from `OPENING_*` env when no admin exists |
| `ledger.ts` | All business operations: login, staff, balances, sync apply, repayments, reports |
| `policy.ts` | The pure validation of a `/api/sync` body (types, roles, amounts, pockets). Unit-tested |
| `app-version.ts` | `/api/app/version` from `ANDROID_*` env |

## Web client (`src/`)

Routes (`src/routes/`, file-based, `routeTree.gen.ts` generated):

| Path | Screen |
|---|---|
| `/` | হোম |
| `/entry` | নতুন হিসাব |
| `/people` | খাতা |
| `/reports?pocket=&kind=&range=` | রিপোর্ট |
| `/settings` | সেটিংস |
| `/employees` | কর্মচারী |

`__root.tsx` wraps every route in `HisabProvider` and then `Shell`.

- `HisabProvider` (`src/features/foundations/Provider.tsx`):
  - opens Dexie and seeds pockets and settings
  - shows `Login` while there is no session
  - runs the sync loop
  - merges the server copy with pending local rows into the numbers every screen shows
- `Shell` (`src/features/foundations/Shell.tsx`): the top bar (title, subtitle, sync state, name chip with logout), the bottom nav on phones and the sidebar on desktop, the PWA install and update notices.
- Feature screens live in `src/features/<area>/`. `src/components/ui/` is generated shadcn/radix UI.

## Where state lives

| State | Web | HISAB360 | Server |
|---|---|---|---|
| Ledger truth | — | — | Postgres (authoritative) |
| Unsynced entries (outbox) | Dexie `transactions`, `txn_legs`, `people`, `loans`, `loan_events` | drift tables with the same names | — |
| Last server copy | Dexie `settings.main.cache` (`LedgerCache`) | `settings.cache_json` | — |
| Session | Dexie `session.main` (token included) + the HttpOnly cookie | drift `session` + token in `flutter_secure_storage` | `sessions` table |
| Preferences (digits) | Dexie `settings.main` | drift `settings` | — |

The full field lists are in [data-model.md](data-model.md), and the rules for moving data between these stores are in [sync-protocol.md](sync-protocol.md).

## Offline web (PWA)

- `vite-plugin-pwa` generates `public/sw.js` at build time (`vite.config.ts`). It precaches js, css, fonts and images. Pages are NetworkFirst with a 4-second timeout; hashed assets are CacheFirst.
- `registerOffline()` (`src/features/foundations/pwa.ts`) registers it only in production, at the top level, outside Lovable preview hosts, and not with `?sw=off`.
- A new service worker raises the `hisab:update` event, and the shell then shows `নতুন আপডেট আছে`.
- The app asks for persistent storage (`navigator.storage.persist`) so the browser won't evict the outbox.

## Deploy topology

See [deployment.md](../operations/deployment.md). In short: a push to `main` triggers `.github/workflows/deploy.yml`. It SSHes to the VM, runs `git reset --hard origin/main` in `/var/www/hisab`, then `docker compose build` and `docker compose up -d`. The image is built from `Dockerfile` (bun build stage, node:22 runtime, only `.output` and `server/sql` copied).

## HISAB360

A Flutter app in `mobile/` (Plan 2). It is a second client of the same `/api/*`, with the same outbox and merge rules, ported to Dart and proven against `docs/reference/fixtures/parity-cases.json`. The only backend addition it needs is `GET /api/app/version`.
