# Status

Last updated: 2026-12-01. Honest record of what works, what is mocked, and known limits. Use it when writing claims for the competition PDF.

## Works
- App shell: brand theme (teal/amber/cream/charcoal, large type scale, 56 dp button minimum), go_router, Hive init, debug-only logger.
- Release APK builds locally on Flutter 3.47.9 with `minSdk 24`, app id `id.bangkyt.app`, including `camera` and `google_mlkit_pose_detection` (91.1 MB).
- CI (format, analyze, test, release APK) and tag-triggered release workflow are defined. Neither has run on GitHub yet.
- Global widgets (`core/widgets`): MainButton, MainTextField, MainAppBar, NavBar, HomeShell, ExerciseCard, FeedbackBanner, StatusChip, EmptyState, LoadingView, each with widget tests. Bottom nav has three tabs.
- Debug-only widget gallery at `/debug/widgets` (button on Hari ini). Checked that the route and its strings are absent from the release `libapp.so`.

## Hand engine risk (early check, 2026-12-01)
- `mediapipe_vision 0.5.0` builds in release **only with `minSdk 28`** (Android 9). With `minSdk 24` its build hook fails with "needs Android 9 (API 28)". CLAUDE.md says 24, which is wrong for this plugin. Decision pending: raise to 28, or use the fallback `hand_landmarker` (not yet checked) to keep 24.
- With `minSdk 28` the release APK built (146.7 MB, vs 91.1 MB for camera + ML Kit pose only). Not run on a device. Spike lives on local branch `spike/mediapipe-vision` (not merged).
- `google_mlkit_pose_detection` resolved to 1.0.3; FisioMate uses 0.15.0, so check API differences when porting.

## Mocked / placeholder
- Home screen is a placeholder ("Hari ini" text only); Riwayat and Profil tabs are empty placeholders.
- Font: `PlusJakartaSans` is referenced by the theme but the TTFs are not registered yet, so the platform font is used.

## Not started
- Pose pipeline, hand engine, Test Mode + CSV, voice feedback, Cermin calibration, summary and consent, sync.

## Known limitations
- Release builds are signed with the debug key (prototype only, not for store distribution).
- R8 minify/shrink is disabled in release because it strips classes ML Kit loads by reflection.
- No networking code by design until the ecosystem decision (D2 sync vs D3 mockup) is made.
- Nothing has been tested on a real device yet; no FPS figures exist. Widgets are only verified by widget tests, not eyeballed on a phone.
