@AGENTS.md

## Notes for Claude
- The owner works alone and develops locally (ADR-0009). Work on a branch; ask before any push or merge, because `main` deploys to production.
- Project skills are in `.claude/skills/`: `hisab-api-change`, `hisab-db-migration`, `hisab-parity-check`, `hisab-release-android`. Use them when their task comes up.
- Run tests from this folder with `npm test`. Flutter is at `C:\src\flutter`; run `flutter test` inside `mobile/`.
- Bun isn't installed locally. Use npm for scripts, but leave `bun.lock` as the lockfile.
- When unsure whether something is a bug or intended, check `docs/quality/known-issues.md`: many oddities are kept on purpose.
