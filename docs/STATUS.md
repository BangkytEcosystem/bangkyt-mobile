# Status

Last updated: 2026-12-02. Honest record of what works, what is mocked, and known limits. Use it when writing claims for the competition PDF.

## Works
- App shell: brand theme (teal/amber/cream/charcoal, Plus Jakarta Sans registered at weights 200-800 with italics, large type scale, 56 dp button minimum), go_router, Hive init, debug-only logger.
- Release APK builds locally on Flutter 3.47.9 with app id `id.bangkyt.app`, including `camera` and `google_mlkit_pose_detection` (91.1 MB at the time, when `minSdk` was still 24). `minSdk` is now **28** (Android 9), see the hand engine section.
- CI (format, analyze, test, release APK) and tag-triggered release workflow are defined. Neither has run on GitHub yet.
- Global widgets (`core/widgets`): MainButton, MainTextField, MainAppBar, NavBar, HomeShell, ExerciseCard, FeedbackBanner, StatusChip, EmptyState, LoadingView, each with widget tests. Bottom nav has three tabs.
- Debug-only widget gallery at `/debug/widgets` (button on Hari ini). Checked that the route and its strings are absent from the release `libapp.so`.

## Pose pipeline (step 3, code complete, NOT tested on a device)
- Camera -> ML Kit -> landmarks -> joint angle -> rep counter -> on-screen angle and count, with a live session screen (`/session/:id`, opened from Hari ini). Verified by unit and widget tests against synthetic landmarks, a successful release build (94.2 MB), and one on-device reading by the owner (below). There are no accuracy figures.
- First on-device reading (owner, release build, from the Test Mode FPS tile): about 12 fps detection throughput, then about 25 fps after the NV21 frame was passed to ML Kit without the double copy in Dart (commit `perf(pose)`). One reading each, not a controlled comparison; device model was not recorded, so do not quote these as a benchmark. FPS here counts finished detections per second (frames arriving while one is being processed are dropped), not the camera frame rate.
- Rep counting uses two thresholds with a neutral band (hysteresis) and records each rep's peak (for Cermin later).
- Compensation checks: sideways trunk lean and shoulder elevation (vs. a resting baseline captured in the first ~15 usable frames). Thresholds (0.12 of torso length, 15 degrees) are conservative placeholders, not clinically reviewed.
- Ported from FisioMate: angle catalog/calculator, detection service, skeleton painter. FisioMate's up/down rule lists were replaced by the threshold counter. Not ported: hold-duration tracker, rule evaluator (rules and feedback come with the JSON step).

## Test Mode + CSV (step 5, code complete, NOT tested on a device)
- Hidden screen (`/test-mode`), opened by long-pressing the `bangkyt` wordmark on Hari ini. Available in release builds (checked in the release `libapp.so`). Shows raw angle, metric, phase, reps, FPS, lowest landmark confidence and compensation, with a manual ground-truth angle field. Measures through the same `PoseAnalyzer` as the session screen.
- Recording keeps one row per frame in memory only, stops by itself at 60,000 rows, and writes nothing until the tester taps "Ekspor CSV" (temp file, then the Android share sheet; the previous export is deleted on the next one).
- CSV columns are the 13 from CLAUDE.md section 8 in order, plus a trailing `ground_truth_angle` (**my addition**: the spec has no column for the study's manual label). `compensation_flag` is `none` or names joined with `|` (`shoulder_elevation`, `trunk_lean`), not a 0/1 flag. `rep_index` is completed reps + 1. `metric_name` carries a `_flexion` suffix for flipped metrics (e.g. `leftElbow_flexion`, value = 180 - included angle). `fps` is measured over a 1 s sliding window. Rows with nobody detected are kept with blank values so dropouts show.
- Rows hold measured numbers only: no landmark coordinates, no images.
- Share sheet and CSV export are untested on a device; only the cubit and page are covered by tests with fakes.

## Hand engine risk (early check, 2026-12-01)
- `mediapipe_vision 0.5.0` builds in release **only with `minSdk 28`** (Android 9). With `minSdk 24` its build hook fails with "needs Android 9 (API 28)".
- **Decision (owner, 2026-12-02): `minSdk` raised to 28** in `build.gradle.kts`, CLAUDE.md section 3 and README. Phones older than Android 9 can no longer install the app. `hand_landmarker` was not checked as an alternative.
- With `minSdk 28` the release APK built (146.7 MB, vs 91.1 MB for camera + ML Kit pose only). Not run on a device. Spike lives on local branch `spike/mediapipe-vision` (not merged).
- `google_mlkit_pose_detection` resolved to 1.0.3; FisioMate uses 0.15.0, so check API differences when porting.

## Mocked / placeholder
- Hari ini lists the in-code placeholder exercises (no real schedule yet); Riwayat and Profil tabs are empty placeholders.

## Not started
- Hand engine, voice feedback, Cermin calibration, summary and consent, sync.

## Known limitations
- **No consent screen yet** (CLAUDE.md section 2 requires one before the first session); the session screen is reachable directly. Planned in the summary/consent step.
- Exercises are an in-code placeholder (shoulder and elbow flexion, left/right picker); thresholds and target ranges are placeholders. JSON definitions come with the rules step.
- Angles are 2D from one camera view. Forward shoulder flexion is foreshortened from the front, so it should be filmed from the side; trunk lean only sees sideways lean. Needs checking on a device.
- No landmark smoothing yet; add it if the angle jitters on a phone.
- Cue banner is on screen only; voice feedback is not implemented.
- Release builds are signed with the debug key (prototype only, not for store distribution).
- R8 minify/shrink is disabled in release because it strips classes ML Kit loads by reflection.
- No networking code by design until the ecosystem decision (D2 sync vs D3 mockup) is made.
- Device testing so far is the FPS reading above. Skeleton alignment, rep counting, compensation checks and CSV export on a phone have not been reported yet, and there are no accuracy figures. Widgets are verified by widget tests.
