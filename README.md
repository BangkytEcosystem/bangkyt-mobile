# bangkyt

[![CI](https://github.com/BangkytEcosystem/bangkyt-mobile/actions/workflows/ci.yml/badge.svg?branch=main)](https://github.com/BangkytEcosystem/bangkyt-mobile/actions/workflows/ci.yml)
![Flutter](https://img.shields.io/badge/Flutter-3.47.9%2B-02569B?logo=flutter&logoColor=white)
![Dart](https://img.shields.io/badge/Dart-%5E3.13.7-0175C2?logo=dart&logoColor=white)
![Platform](https://img.shields.io/badge/Android-9%2B%20(API%2028)-3DDC84?logo=android&logoColor=white)
![State](https://img.shields.io/badge/State-flutter__bloc%20(Cubit)-0F5C63)
![Pose](https://img.shields.io/badge/Pose-ML%20Kit-4285F4?logo=google&logoColor=white)
![Hands](https://img.shields.io/badge/Hands-MediaPipe-0097A7)
![Status](https://img.shields.io/badge/Status-prototype-F2A33A)

**A camera-based home exercise companion ("pendamping latihan") for post-stroke recovery.** A patient or caregiver follows exercises on an Android phone. The app tracks body or hand landmarks **on the device**, counts repetitions and shows large-text cues in Indonesian. No frames are stored or sent anywhere.

> bangkyt is an exercise companion. It does not diagnose, assess severity or give treatment advice, and every threshold and target in it is a placeholder until a clinician reviews it.

**Status: competition prototype** (Innovation in AIction). What works, what is mocked and what has been checked on a real phone is kept, honestly, in [docs/STATUS.md](docs/STATUS.md). The hand engine is the least verified part.

## Features

| | What it does today |
|---|---|
| **Body exercises** | Shoulder flexion ("Angkat Lengan ke Depan") and elbow flexion ("Tekuk Siku"). Joint angle from 33 ML Kit landmarks, rep counting, and compensation checks for shoulder elevation and sideways trunk lean. |
| **Hand exercises** | Open and close ("Buka Tutup Tangan") and thumb opposition ("Sentuh Jari dengan Ibu Jari"), from 21 MediaPipe landmarks. |
| **Patient screens** | Large text, 56 dp touch targets, high contrast, on-screen cues in Indonesian, always-visible stop button. |
| **Test Mode (hidden)** | Live readings, a manual ground-truth label and a per-frame CSV export for the accuracy study. It records numbers only, never images. |
| **Planned** | Indonesian voice feedback, "Cermin" calibration against the healthy side, session summary, consent screen, optional dashboard sync. |

## How it works

### On-device pipeline

Only one engine runs at a time. Frames are analysed in memory and dropped; the only thing that can leave memory is a CSV of measured numbers that a tester exports on purpose.

```mermaid
flowchart TB
    cam["Front camera<br/>camera plugin, NV21 frames"]

    subgraph pose["Pose engine"]
        mlkit["ML Kit Pose Detection<br/>33 landmarks"]
        pa["PoseAnalyzer<br/>joint angle, reps, target<br/>compensation checks"]
        mlkit --> pa
    end

    subgraph hand["Hand engine"]
        rgb["NV21 to RGB<br/>half size, turned upright"]
        mp["MediaPipe Hand Landmarker<br/>21 landmarks, 3D world"]
        ha["HandAnalyzer<br/>finger flexion or thumb opposition<br/>reps, target"]
        rgb --> mp --> ha
    end

    session["Session cubit and screen<br/>overlay, rep count, cue banner"]
    test["Test Mode, body engine<br/>per-frame rows kept in memory"]
    csv[("CSV via share sheet<br/>only when exported")]

    cam -->|"one engine at a time"| pose
    cam -->|"one engine at a time"| hand
    pa --> session
    ha --> session
    pa -.-> test
    test --> csv
```

### Screens and routes

```mermaid
flowchart TD
    start(["App opens"]) --> home

    subgraph shell["Bottom navigation"]
        home["Hari ini<br/>/"]
        history["Riwayat<br/>/history, placeholder"]
        profile["Profil<br/>/profile, placeholder"]
    end

    home -->|"tap an exercise card"| route{"/session/:id"}
    route -->|"body exercise"| posepage["Pose session<br/>camera, skeleton, reps"]
    route -->|"hand exercise"| handpage["Hand session<br/>camera, hand overlay, reps"]
    route -->|"unknown id"| notfound["Latihan tidak ditemukan"]
    home -.->|"long-press the wordmark, hidden"| testmode["Mode Uji<br/>/test-mode"]
    home -.->|"debug builds only"| gallery["Widget gallery<br/>/debug/widgets"]
```

### Counting reps

A rep is one trip from rest up to active and back. The gap between the two thresholds is a neutral band, so jitter near either line cannot flip the phase and double count. The counter stays `unknown` until it has seen rest, so a patient who starts with the arm already raised is not credited a rep. The peak of each rep is kept for the "Cermin" targets later.

```mermaid
stateDiagram-v2
    [*] --> unknown
    unknown --> rest: metric at or below restBelow
    rest --> active: metric at or above activeAbove
    active --> rest: metric at or below restBelow, rep counted
    note right of active
        Between the two thresholds the phase
        does not change.
    end note
```

## Dependencies

Versions are the constraints in [pubspec.yaml](pubspec.yaml); the resolved versions in `pubspec.lock` are the same today.

| Package | Version | Used for |
|---|---|---|
| [camera](https://pub.dev/packages/camera) | ^0.12.2 | Camera preview and the NV21 image stream (front camera). |
| [google_mlkit_pose_detection](https://pub.dev/packages/google_mlkit_pose_detection) | ^1.0.3 | Body pose, 33 landmarks. |
| [mediapipe_vision](https://pub.dev/packages/mediapipe_vision) | ^0.5.0 | Hand Landmarker, 21 landmarks. Needs Android 9 (API 28). |
| [flutter_bloc](https://pub.dev/packages/flutter_bloc) | ^9.1.2 | State management with Cubits and plain `sealed` state classes. |
| [go_router](https://pub.dev/packages/go_router) | ^18.1.5 | Routing, including the bottom-navigation shell. |
| [hive](https://pub.dev/packages/hive) | ^2.2.3 | Local storage. Opened at start-up; nothing is stored in it yet. |
| [hive_flutter](https://pub.dev/packages/hive_flutter) | ^1.1.0 | Hive initialisation for Flutter. |
| [logger](https://pub.dev/packages/logger) | ^2.8.0 | Logging, debug builds only. |
| [path_provider](https://pub.dev/packages/path_provider) | ^2.1.6 | Temp directory for the Test Mode CSV. |
| [share_plus](https://pub.dev/packages/share_plus) | ^13.3.1 | Android share sheet for the CSV. |

Development only:

| Package | Version | Used for |
|---|---|---|
| flutter_test | Flutter SDK | Unit and widget tests, with fixture landmark sequences and fake cameras. |
| [flutter_lints](https://pub.dev/packages/flutter_lints) | ^6.0.0 | Lint rules (`flutter analyze` must pass). |

Not in the list yet: `flutter_tts` for Indonesian voice feedback (step 6 of the build order) and `dio`, which is only added if the dashboard sync goes ahead. Plus Jakarta Sans ships as a font asset in `assets/fonts/`.

**Hand model.** The 7.5 MB Hand Landmarker model is bundled into the app at build time and is never downloaded on the phone. It is not committed to git; see Getting started.

## Getting started

Needs Flutter 3.47.9 or newer (Dart 3.13.7+; CI pins 3.47.9) and an Android device or emulator on Android 9 (API 28) or newer.

```bash
flutter pub get
dart run mediapipe_core:bundle_models   # once: fetches and checks the hand model into assets/mediapipe/
flutter analyze
flutter test
flutter run --release                   # on a connected Android device
```

Run `dart format lib test` before committing. Test on a real device in release mode: frame rates in particular differ a lot from an emulator and from debug mode.

To build an installable APK:

```bash
flutter build apk --release
```

Release builds are signed with the debug key and are for prototype use only. R8 shrinking is switched off because it strips classes that ML Kit loads by reflection.

## Project structure

```text
lib/
├── main.dart, app.dart     # entry point, MaterialApp.router
├── core/                   # brand theme, shared widgets, angle and NV21 utilities, Failure
├── services/               # camera + ML Kit, MediaPipe, router, Hive, CSV export, logger
└── features/
    ├── home/               # "Hari ini"
    ├── exercise/           # body engine: analyzer, rep counter, compensation checks, session screen
    ├── hand/               # hand engine: metrics, analyzer, session screen
    ├── test_mode/          # hidden study screen and CSV rows
    └── debug/              # widget gallery (debug builds only)
```

Features are laid out by feature first. The camera sources sit behind small interfaces (`PoseSource`, `HandSource`), so the cubits and screens are tested against fake cameras.

## Documentation

- [CLAUDE.md](CLAUDE.md): project rules, hard constraints and build order.
- [docs/STATUS.md](docs/STATUS.md): what works, what is mocked, known limits.

## Privacy and safety rules

- No frames leave the device and none are saved. Only aggregated session metrics may be stored.
- No real patient data. Patients appear only as pseudonymous codes.
- No medical claims in the app: it is a "pendamping latihan", not a therapy or diagnosis tool.
- All user-facing text is Indonesian; code, comments and docs are English.
