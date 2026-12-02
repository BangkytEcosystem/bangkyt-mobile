# Status

Last updated: 2026-12-03. Honest record of what works, what is mocked, and known limits. Use it when writing claims for the competition PDF.

## Demo build (branch `demo/unbranded`, 2026-12-03)
This branch is the build for showing the app. It is not merged into `main`; `main` still has the `bangkyt` wordmark.
- **No app name in the app.** The Hari ini app bar reads "Hari ini", the task-switcher title and the launcher label (also shown in the camera permission dialog) are "Latihan", and exported CSV files are named `uji_<session>.csv`. The application id `id.bangkyt.app`, the repository and the source code still carry the name; they are not shown to the user. This departs from CLAUDE.md section 7 (lowercase `bangkyt` wordmark) on purpose, for this branch only.
- **Hidden Test Mode entry moved** from the wordmark to a long-press on the "Hari ini" title (CLAUDE.md section 9 says long-press on the logo, which no longer exists here).
- **Test Mode has a hand engine** (selector Tubuh / Tangan, see Test Mode below).
- The temporary diagnostics line on the patient hand screen is gone; the same numbers are in Test Mode under Tangan.
- Nothing in this demo build has been run on a phone yet, so every "NOT tested on a device" note below still applies, including the hand overlay alignment.

## Works
- App shell: brand theme (teal/amber/cream/charcoal, Plus Jakarta Sans registered at weights 200-800 with italics, large type scale, 56 dp button minimum), go_router, Hive init, debug-only logger.
- Release APK builds locally on Flutter 3.47.9 with app id `id.bangkyt.app`, including `camera` and `google_mlkit_pose_detection` (91.1 MB at the time, when `minSdk` was still 24). `minSdk` is now **28** (Android 9), see the hand engine section.
- CI (format, analyze, test, release APK) ran green on `main` up to 2026-12-02 (commit `docs: fix stale STATUS lines`). That run predates the "Fetch hand landmarker model" step, so the model fetch on CI is not proven yet; the run for `bfabdc7` was still in progress when last checked (2026-12-03). The tag-triggered release workflow (`v*` tags) has never run; the demo release was built locally instead.
- Global widgets (`core/widgets`): MainButton, MainTextField, MainAppBar, NavBar, HomeShell, ExerciseCard, FeedbackBanner, StatusChip, EmptyState, LoadingView, each with widget tests. Bottom nav has three tabs.
- Debug-only widget gallery at `/debug/widgets` (button on Hari ini). Checked that the route and its strings are absent from the release `libapp.so`.

## Pose pipeline (step 3, code complete, NOT tested on a device)
- Camera -> ML Kit -> landmarks -> joint angle -> rep counter -> on-screen angle and count, with a live session screen (`/session/:id`, opened from Hari ini). Verified by unit and widget tests against synthetic landmarks, a successful release build (94.2 MB), and one on-device reading by the owner (below). There are no accuracy figures.
- First on-device reading (owner, release build, from the Test Mode FPS tile): about 12 fps detection throughput, then about 25 fps after the NV21 frame was passed to ML Kit without the double copy in Dart (commit `perf(pose)`). One reading each, not a controlled comparison; device model was not recorded, so do not quote these as a benchmark. FPS here counts finished detections per second (frames arriving while one is being processed are dropped), not the camera frame rate.
- Rep counting uses two thresholds with a neutral band (hysteresis) and records each rep's peak (for Cermin later).
- Compensation checks: sideways trunk lean and shoulder elevation (vs. a resting baseline captured in the first ~15 usable frames). Thresholds (0.12 of torso length, 15 degrees) are conservative placeholders, not clinically reviewed.
- Ported from FisioMate: angle catalog/calculator, detection service, skeleton painter. FisioMate's up/down rule lists were replaced by the threshold counter. Not ported: hold-duration tracker, rule evaluator (rules and feedback come with the JSON step).

## Test Mode + CSV (step 5, code complete, NOT tested on a device)
- Hidden screen (`/test-mode`), opened by long-pressing the title on Hari ini (on `main`: the `bangkyt` wordmark). Available in release builds (checked in the release `libapp.so`). Shows raw angle, metric, phase, reps, FPS, lowest landmark confidence and compensation, with a manual ground-truth angle field. Measures through the same `PoseAnalyzer` as the session screen.
- **Tubuh / Tangan selector (demo branch).** Tangan measures hand exercises through the same `HandAnalyzer` as the hand session screen and shows: the metric in its unit, phase, reps, FPS, which side(s) the model saw and its score (the left/right mirroring check: with the left hand shown and Kiri chosen it should read `kiri`), the nearest finger for thumb opposition, skipped frames and RGB conversion ms. Switching closes the running engine and waits until its camera is released before the other opens (one engine at a time); a test with a held-open dispose proves the order, but only with fakes: **not tried on a real camera**. The selector is locked while recording.
- **Hand CSV rows** use the same 14 columns: `engine` = `hand`, `metric_name` = `openCloseScore` or `thumbCloseness`, `min_landmark_confidence` = the model's handedness score (weak stand-in, see Deviations below), `compensation_flag` = `n/a` (hands have no compensation checks, so `none` would read as "checked and clean"). **`ground_truth_angle` holds the tester's manual value in the metric's own unit**: degrees for `openCloseScore`, percent for `thumbCloseness`. Keep that in mind when analysing the two exercises together. The field is cleared when the exercise changes, since the unit changes.
- Recording keeps one row per frame in memory only, stops by itself at 60,000 rows, and writes nothing until the tester taps "Ekspor CSV" (temp file, then the Android share sheet; the previous export is deleted on the next one).
- CSV columns are the 13 from CLAUDE.md section 8 in order, plus a trailing `ground_truth_angle` (**my addition**: the spec has no column for the study's manual label). `compensation_flag` is `none` or names joined with `|` (`shoulder_elevation`, `trunk_lean`), not a 0/1 flag. `rep_index` is completed reps + 1. `metric_name` carries a `_flexion` suffix for flipped metrics (e.g. `leftElbow_flexion`, value = 180 - included angle). `fps` is measured over a 1 s sliding window. Rows with nobody detected are kept with blank values so dropouts show.
- Rows hold measured numbers only: no landmark coordinates, no images.
- Share sheet and CSV export are untested on a device; only the cubit and page are covered by tests with fakes.

## Hand engine (step 4, code complete, NOT tested on a device)
- Camera -> NV21 sampled to RGB (half resolution, Dart) -> MediaPipe Hand Landmarker (`mediapipe_vision 0.5.0`, live stream, up to 2 hands) -> 3D world landmarks -> metric -> rep counter, with a hand overlay. Opens from Hari ini (`/session/hand_open_close`, `/session/thumb_opposition`). Verified only by unit and widget tests on synthetic hands and a successful release build; **nothing about it has run on a phone**, so there are no FPS or accuracy figures, and it is not known that the plugin runs there at all (the spike only proved it compiles).
- `hand_open_close` ("Buka Tutup Tangan"): mean over four fingers of (knuckle bend + middle-joint bend) / 2, in degrees, 0 open to about 90 fist. `thumb_opposition` ("Sentuh Jari dengan Ibu Jari"): thumb tip to nearest fingertip in palm sizes (wrist to middle knuckle), shown as 0-100 closeness. A rep is one touch and release of **any** fingertip; it does not check that all four fingers are visited in order. All thresholds are placeholders, not clinically reviewed.
- Metrics use MediaPipe **world landmarks (3D)**, not the 2D image points, because fingers curl towards the camera and a 2D view under-reads that. The 2D points are used only to draw the overlay.
- **Handedness and mirroring (unverified):** MediaPipe assumes a mirrored selfie image; we send raw, unmirrored frames, so the model's left/right label is swapped (`sideFromModelLabel`, tested as a pure function). The hand matching the Kiri/Kanan choice is used. This follows the docs and has not been checked with a known hand on a device. The hand screen shows the detected side and raw score so it can be checked.
- Rotation: the first device run showed the hand overlay misaligned, as if turned 90 degrees. The plugin does not document which orientation landmarks use when `rotationDegrees` is passed, so we no longer pass it: the RGB conversion turns the picture upright by the sensor orientation itself and the model gets rotation 0, which makes the landmarks relative to the image we sent by definition. Tested on tiny frames for all four rotations; **not yet confirmed on a phone** that the overlay now lines up (the clockwise direction follows Android's sensor-orientation definition, and the model detecting hands at all suggests the picture is upright). The pose screen uses ML Kit, which handles rotation itself, and has not been reported misaligned.
- Pipeline diagnostics (detected sides and score, analysed fps, skipped frames, RGB conversion ms) are in Test Mode under Tangan. On `main` they are still a temporary line on the patient hand screen; the demo branch removed it from there.
- The handedness gate (`minHandednessScore` 0.5) probably filters nothing: the model makes a two-class left/right call, so the top label's score is at least 0.5. Kept as a placeholder until real scores are seen.
- Deviations: hand landmarks have no per-point visibility, so the model's handedness score is the only confidence available for `min_landmark_confidence` in the hand CSV; it says how sure the model is about left vs right, not how well the landmarks were found, so it is a weak stand-in. Hand exercises need the phone about 30-50 cm from the hand, not the 1.5-2 m of the body checklist. The model file (7.5 MB) is not committed; run `dart run mediapipe_core:bundle_models` after `flutter pub get` (CI does). Release APK is 157.9 MB (three ABIs).
- The `hand_landmarker` fallback plugin was not needed and not checked.

## Hand engine risk (early check, 2026-12-01)
- `mediapipe_vision 0.5.0` builds in release **only with `minSdk 28`** (Android 9). With `minSdk 24` its build hook fails with "needs Android 9 (API 28)".
- **Decision (owner, 2026-12-02): `minSdk` raised to 28** in `build.gradle.kts`, CLAUDE.md section 3 and README. Phones older than Android 9 can no longer install the app. `hand_landmarker` was not checked as an alternative.
- With `minSdk 28` the release APK built (146.7 MB, vs 91.1 MB for camera + ML Kit pose only). Not run on a device. Spike lives on local branch `spike/mediapipe-vision` (not merged).
- `google_mlkit_pose_detection` resolved to 1.0.3; FisioMate uses 0.15.0, so check API differences when porting.

## Mocked / placeholder
- Hari ini lists the in-code placeholder exercises (no real schedule yet); Riwayat and Profil tabs are empty placeholders.

## Not started
- Voice feedback, Cermin calibration, summary and consent, sync.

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
- Layout was only checked at 800 px until 2026-12-02, when measuring at 360-400 dp showed the Kiri/Kanan selector squeezed to a few pixels by the status chip next to it (session screen). Fixed, with a 360 dp regression test, but not looked at on a physical phone. The selector is now 56 dp tall (Flutter's `SegmentedButton` ignores a `minimumSize` style, so it had been 48 dp). The cue banner used to sit in the column under the camera view, so the preview shrank every time a cue appeared; it is now drawn over the bottom of the preview on both session screens (tests check the preview keeps its size).
