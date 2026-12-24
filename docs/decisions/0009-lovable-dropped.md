# ADR-0009: Drop Lovable; develop locally only

- **Status:** Accepted · **Date:** 2026-12-24 · **Decided by:** the owner

**Context.** The app was generated and edited in Lovable, and `AGENTS.md` carried Lovable's rules. The new owner develops locally.

**Decision.** There is no Lovable dependency in the process. The repo's rules (`AGENTS.md`) no longer include the Lovable block. The Lovable-specific code is left in place for now because it is harmless:
- `@lovable.dev/vite-tanstack-config`
- `src/lib/lovable-error-reporting.ts`
- the preview-host checks in `pwa.ts`

**Consequences.**
- The repo can be restructured freely (for example `mobile/`).
- Removing the Lovable code is a later cleanup and must keep the build identical.
