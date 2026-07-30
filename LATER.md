# Later — deferred, not in v1.0

Parking lot. Nothing here blocks shipping 1.0. Revisit only after 1.0 is out and there's
evidence people want it.

## Cross-device sync + accounts  (deferred 2026-07-30)

Chosen approach when revisited: **CloudKit + optional Sign in with Apple** — syncs the
user's own data across their Macs / a future iPhone-iPad app via iCloud, no server, no
login screens. Needs a paid Apple Developer account ($99/yr) to sign/ship.

NOT the plan: a custom backend with Google + WeChat + Apple OAuth. That's only worth it if
going cross-platform beyond Apple (Windows/Android/Web), costs ongoing server money, and
**WeChat login requires a registered Chinese business account** on the WeChat Open Platform
(company verification, ~¥300/yr, Universal Link, server-side code exchange). Revisit only if
a non-Apple client becomes real.

## Naming + identity  (0.2)

- Pick a name (shortlist: Yonder, Farsight, Gaze, Longview). Check `.app`/`.com`, Mac App
  Store, and USPTO tmsearch before committing.
- Buy the domain immediately once chosen.
- Finalize `PRODUCT_BUNDLE_IDENTIFIER` **once** and never change it (changing it orphans
  every existing user's preferences + license). Currently `com.qimengshi.twenty`.

## Reach

- Lower deployment target to macOS 13 if wider reach is needed: requires swapping
  `@Observable` → `ObservableObject`/`@Published` in `Prefs`, `SessionEngine`, and views
  (~3 h). Currently 14.6.

## Nice-to-haves (unvalidated — do not build on spec)

- Weekly streaks / goals; export data (CSV).
- Menu-bar glyph tinted per mode.
- Dashboard: month view, work↔relax ratio insight.
