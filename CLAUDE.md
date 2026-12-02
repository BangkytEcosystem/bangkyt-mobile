# CLAUDE.md: Bangkyt Mobile (Flutter, Android-first)

Read this file fully before writing code. If something here conflicts with a request, stop and ask.

## 1. What this app is

Bangkyt ("bangkit" = to rise) is a camera-based home exercise companion for post-stroke recovery. A patient or caregiver follows exercises on a phone; the app tracks body or hand landmarks **on the device**, gives voice feedback in Indonesian, and logs session metrics for a physiotherapist.
Core idea "Cermin" (mirror): the patient is compared to a personal reference, either their healthy side (two-sided exercises) or their own previous session.

This is a competition prototype (Innovation in AIction, demo Dec 8 2026). Priorities, in order:

1. Pose Engine and Hand Engine work reliably on a real Android phone.
2. A hidden **Test Mode** that produces clean data for the accuracy study.
3. A clean, large-text, low-friction patient UI with Indonesian voice feedback.
4. Sync with the therapist web dashboard (only if the "Ecosystem" decision in section 12 is D2).

## 2. Hard rules (never violate)

- **No medical claims.** Never write copy that diagnoses, assesses severity, or promises treatment. Use "pendamping latihan" (exercise companion). No "terapi", "sembuh", "diagnosis" in UI strings.
- **No frames leave the device. No frames are saved.** Process camera frames in memory only. Never write images, video, or raw landmark streams to disk or network. Only aggregated session metrics may be stored or synced.
- **No real patient data.** The competition uses healthy volunteers and synthetic data. Patients appear only as pseudonymous codes, never names.
- **Explicit consent screen** before the first session (short, Indonesian, plain language).
- **One engine at a time.** Pose and Hand engines never run simultaneously.
- **User-facing text is Indonesian.** Code, comments, identifiers, commit messages, and docs are English.
- Do not add dependencies silently. State the package, why, and its current version (verify on pub.dev) in the commit message.

## 3. Tech stack

- Flutter (check `flutter --version`; `mediapipe_vision` requires a recent Flutter, verify the minimum on pub.dev) and Dart, null-safe.
- **Android only** for now. `minSdkVersion 28` (Android 9; `mediapipe_vision` needs it, owner decision 2026-12-02. The earlier value 24 was the MediaPipe Tasks minimum, not the plugin's).
- Pose: Google ML Kit Pose Detection (`google_mlkit_pose_detection`), 33 landmarks.
- Hands: `mediapipe_vision` (Hand Landmarker, 21 landmarks). Fallback: `hand_landmarker` (Android-only community plugin). Do the **Hand spike first** (section 9).
- Camera: `camera`. Voice: `flutter_tts` with Indonesian (`id-ID`). State: `flutter_bloc` (Cubit by default). Local storage: `hive`. Network (only if D2): `dio`.
- Lints: `flutter_lints` plus `very_good_analysis` style where cheap. `flutter analyze` must pass.

## 4. Architecture

Feature-first clean architecture. Dependencies point inward: `presentation → domain ← data`.

## 5. Engine behavior (get this right)

**Pose Detection Engine:** Use FisioMate's engine, with compensation checks (Pose) configurable thresholds, default conservative.
Shoulder elevation: vertical shoulder displacement relative to baseline, normalized by torso length.
Trunk lean: angle of the shoulder-hip line from vertical.

**Hand metrics (21 landmarks):**

- Finger flexion: angle at the PIP/MCP joints from the three-landmark chain per finger; open-close score = mean flexion across fingers.
- Thumb opposition: distance between thumb tip and each fingertip, normalized by palm size (wrist to middle-finger MCP).
- Use model handedness only after accounting for front-camera mirroring. Test this explicitly.

**Cermin reference:**

1. Calibration: patient performs the movement with the healthy side for N reps. Reference = robust range (for example the 90th percentile of per-rep peak values, not the single max).
2. Target for the weaker side = `target_pct` x reference, where `target_pct` comes from the schedule or the therapist (default placeholder 80%, clearly marked as not clinical advice).
3. If no healthy-side reference exists, fall back to absolute target values from the exercise definition, or the patient's own previous-session median.
4. Store references locally per patient code, per exercise, with a timestamp.

**Exercise definition (JSON, data-driven, no hard-coded exercises in UI code):**

```json
{
	"id": "shoulder_flexion",
	"name_id": "Angkat Lengan ke Depan",
	"engine": "pose",
	"side_mode": "both_sides_reference",
	"metric": { "type": "angle", "landmarks": ["hip", "shoulder", "wrist"] },
	"target": {
		"mode": "pct_of_reference",
		"pct": 0.8,
		"fallback_abs": [60, 120]
	},
	"reps": 10,
	"compensation": ["shoulder_elevation", "trunk_lean"],
	"feedback": {
		"below_min": "Angkat sedikit lebih tinggi, pelan-pelan.",
		"above_max": "Cukup, turunkan sedikit.",
		"compensation_shoulder": "Turunkan bahu, rileks.",
		"compensation_trunk": "Tegakkan badan.",
		"good": "Bagus! Pertahankan."
	}
}
```

Initial exercises: Pose: `shoulder_flexion`, `elbow_flexion`, `forward_reach` (seated). Hand: `hand_open_close`, `thumb_opposition`.

## 6. Feedback and voice

- Short Indonesian sentences, warm and encouraging, never blaming ("salah", "gagal" are banned). Speak at most one correction at a time, with a cooldown so it does not nag.
- Always pair voice with big visual cues (color + icon + large text) for users who cannot hear well.
- Count reps aloud. Celebrate completing a set, briefly.

## 7. UI/UX requirements

- Seated, caregiver-friendly: large touch targets (min 56dp), large text, high contrast, minimal screens.
- "Hari ini" shows today's exercises as big cards. One primary button per screen.
- Session screen: camera preview, simple skeleton overlay, rep counter, target indicator, a stop button always visible.
- Pre-session checklist: place phone ~1.5-2 m away at chest height, full upper body in frame, good light. Show a live "frame OK" indicator based on landmark visibility.
- Brand: deep teal `#0F5C63`, amber `#F2A33A`, cream `#FFF6E5` (accent only; page background and surfaces are pure white, owner decision 2026-12-01), charcoal `#1E2A2E`. Lowercase wordmark `bangkyt`. Logo file path to be added by the owner.

## 8. Metrics and logging

Definitions (use these exact names, never call them "accuracy" in UI):

- **Kepatuhan** = completed sessions / scheduled sessions.
- **Skor Kualitas Gerakan** = % of reps in target range and without compensation.
- **Capaian Rentang** (optional) = peak angle reached / target.

Per-frame CSV (Test Mode only) columns:
`timestamp_ms,session_id,exercise_id,engine,side,metric_name,metric_value,phase,rep_index,in_target,compensation_flag,min_landmark_confidence,fps`

Session summary (also what syncs under D2): `session_id, patient_code, exercise_id, started_at, duration_s, reps_total, reps_in_target, quality_score, compensation_events, completed`.
No landmark coordinates in summaries.

## 9. Build order and gates

Work top to bottom. Do not start a later step if an earlier gate is red.

Order set by the owner on 2026-12-01 (replaces the earlier hand-spike-first order):

1. **Foundations (thin, ~half a day with step 2):** folder architecture, brand theme, `main.dart`/`app.dart` split, logger, go_router, Hive, CI/CD. End with a release build that includes `camera` + ML Kit, and a throwaway-branch release build with `mediapipe_vision` as an early hand-risk check.
2. **Global widgets + debug-only widget showcase page.**
3. **Pose pipeline (P0):** port FisioMate's engine (camera -> ML Kit -> landmarks -> angle -> rep counter -> on-screen angle and count), add compensation checks. Unit tests for geometry and the rep state machine first.
4. **Hand engine (P1):** `mediapipe_vision` (fallback `hand_landmarker`), `hand_open_close`, then `thumb_opposition`. If both plugins fail within about an hour, stop and report; the Hand Engine becomes a labeled mockup.
5. **Test Mode + CSV (P0):** hidden screen (long-press on logo) showing live angle, FPS, a field to enter the ground-truth angle label, and CSV export. Needed for the accuracy study.
6. **Rules + feedback + voice (P1):** data-driven exercise definitions, Indonesian TTS.
7. **Cermin calibration (P1):** healthy-side capture and target derivation.
8. **Summary + local "Hari ini" + consent (P1).**
9. **Sync with dashboard (P2, only if D2).**
10. **Polish for demo (P3).**
    **Checkpoint, Fri Dec 4 12:00:** if steps 3 and 5 are not done, stop adding features and tell the owner; the ecosystem layer falls back to a mockup.

## 10. Testing and quality

- `flutter analyze` clean, `flutter test` green before every commit.
- Engine tests use fixture landmark sequences (hand-written or exported from Test Mode): angle math, edge cases (low confidence frames, mirrored side, missing landmarks), rep counting under noise, compensation thresholds.
- Test on a **real device**, release mode, before claiming something works. State the device model and FPS in the commit message when relevant.
- Never claim accuracy figures in code comments or UI. Measured results belong in the study notes, not the app.

## 11. Commands

```
flutter pub get
flutter analyze
flutter test
flutter run --release          # on a connected Android device
dart format .
```

## 12. Open decisions (stop and ask if work depends on one)

- Ecosystem: D2 (real thin sync with web dashboard) or D3 (dashboard mockup only). Until decided, keep the local-only repositories and do not add networking code.
- Flutter version and the target test device.

Resolved (2026-12-01):

- FisioMate reuse: the pose engine (`../fisiomate`: pose detection service, angle calculator/catalog, rule evaluator, rep/duration trackers, exercise JSON models, pose painter) may be copied and adapted. Compensation checks, Hand Engine, Cermin, and Test Mode are written fresh.
- Android `applicationId`/namespace: `id.bangkyt.app`.
- Cubit states use plain Dart 3 `sealed` classes; no Freezed or code generation.
- Exact default target percentage and compensation thresholds: placeholders until a clinician reviews them.

## 13. Working agreements

- Small, focused commits with clear messages; one concern per commit.
- If a requirement is ambiguous, state your assumption in one line and proceed unless it is listed in section 12.
- Prefer simple, readable code over cleverness. Comment the "why" for any non-obvious threshold.
- Keep a running `docs/STATUS.md` with what works, what is mocked, and known limitations. The owner will use it to write honest claims in the competition PDF.
