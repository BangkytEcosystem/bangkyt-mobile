# Status

Last updated: 2026-12-01. Honest record of what works, what is mocked, and known limits. Use it when writing claims for the competition PDF.

## Works
- App shell: brand theme (teal/amber/cream/charcoal, large type scale, 56 dp button minimum), go_router, Hive init, debug-only logger.
- Release APK builds locally on Flutter 3.47.9 with `minSdk 24`, app id `id.bangkyt.app`.
- CI (format, analyze, test, release APK) and tag-triggered release workflow are defined. Neither has run on GitHub yet.

## Mocked / placeholder
- Home screen is a placeholder ("Hari ini" text only).
- Font: `PlusJakartaSans` is referenced by the theme but the TTFs are not registered yet, so the platform font is used.

## Not started
- Global widgets and debug showcase page, pose pipeline, hand engine, Test Mode + CSV, voice feedback, Cermin calibration, summary and consent, sync.

## Known limitations
- Release builds are signed with the debug key (prototype only, not for store distribution).
- R8 minify/shrink is disabled in release because it strips classes ML Kit loads by reflection.
- No networking code by design until the ecosystem decision (D2 sync vs D3 mockup) is made.
- Nothing has been tested on a real device yet; no FPS figures exist.
