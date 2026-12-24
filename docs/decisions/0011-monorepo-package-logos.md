# ADR-0011: Monorepo `mobile/`, package `com.apptriangle.hisab360`, real pocket logos

- **Status:** Accepted · **Date:** 2026-12-24 · **Decided by:** the owner

**Decision.**
- The Flutter app lives in `mobile/` in this repo, so the backend, docs and app change together. `.dockerignore` excludes it from the server image.
- Android package id `com.apptriangle.hisab360` (permanent); launcher name `HISAB360`.
- Published through the company Google Play developer account: internal testing, then production.
- Keep the real bKash, Nagad and Rocket logos, exported from the web's own `react-bangla-pay-icons`.

**Consequences.**
- Play review may question third-party brand marks. The release guide prepares a reviewer note and the Financial features declaration. The fallback is coloured circles with Bangla names.
- The mobile CI must never deploy the server.
