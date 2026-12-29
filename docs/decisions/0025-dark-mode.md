# ADR-0025: A থিম setting per phone, with a full dark palette

- **Status:** Accepted · **Date:** 2026-12-29 · **Decided by:** the owner
- **Design:** [English and dark mode](../superpowers/specs/2026-12-29-english-and-dark-mode-design.md) (part 1) · plan [dark mode](../superpowers/plans/2026-12-29-dark-mode.md)

**Context.** Both clients only had a light look. Shops work late, and the platform is meant to grow into a product for many businesses, where a dark theme is expected. The owner asked for dark mode next to English (owner, 2026-12-29: "want to intruduce dark mode also"), and approved the design ("yes go ahead").

**Decision.**
- **The setting:** সেটিংস → **থিম**, right after ভাষা, with `সিস্টেম`, `লাইট`, `ডার্ক`. Same copy on the web and in HISAB360. **লাইট** is the default.
- **Saved per phone, not on the account.** Dark mode depends on the screen and the room, not the person. The web keeps it in Dexie `settings.theme`, mirrored to `localStorage['hisab-theme']` so the first paint is already dark. The app keeps it in drift `settings.theme` (schema v4) and reads it before the first frame. Nothing is sent to the server. (Language will be saved on the account instead; see the spec, part 2.)
- **সিস্টেম** follows the phone, live: a change while the app is open recolours it at once.
- **Every colour is a token.**
  - Web: no fixed colour outside the `:root` and `.dark` token blocks of `src/styles.css`, in oklch. `.dark` sets `color-scheme: dark`, so native controls open dark too.
  - App: no fixed colour outside `lib/core/theme/`. Screens read `context.hx` (`HisabPalette`, a `ThemeExtension` with `light` and `dark`); `MaterialApp` gets `theme`, `darkTheme` and `themeMode`.
- **Light stays exactly as it was.** Each new token or palette entry takes the light value of the fixed colour it replaces; tests check `HisabPalette.light` against the old values.
- **Contrast** in both palettes: at least 4.5:1 for body text on its background, 3:1 for large text, icons and borders that carry meaning. Wallet colours stay recognisable; in dark mode the wallet logos sit on a light chip. Fills that carry white text in light mode (`on-strong` / `onStrong`) switch to dark text in dark mode where the fill lightens.

**Consequences.**
- A new colour needs a value in both palettes, and the contrast tests (`src/test/theme-contrast.test.ts`, `mobile/test/core/palette_test.dart`) fail when it is missing or too faint. `scripts/export-mobile-colors.mjs` is removed: the app's palette is maintained by hand.
- No API or server schema change. Drift goes to schema v4 (`settings.theme`, default `light`); older databases upgrade in place.
- A brand-new web visit has no `localStorage` mirror yet, so it shows light until Dexie loads; after that, the first paint follows the choice.
