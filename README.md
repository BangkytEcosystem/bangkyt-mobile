# bangkyt

Camera-based home exercise companion ("pendamping latihan") for post-stroke recovery. Flutter, Android-first. Landmarks are tracked on the device; no frames are stored or sent anywhere.

Project rules and build order live in [CLAUDE.md](CLAUDE.md). Current progress is in [docs/STATUS.md](docs/STATUS.md).

## Setup

Requires Flutter 3.47.9 (Dart 3.13.7) and an Android device or emulator (API 24+).

```
flutter pub get
flutter analyze
flutter test
flutter run --release        # on a connected Android device
dart format .
```

## Fonts

The theme uses Plus Jakarta Sans. Put the TTFs in `assets/fonts/` (`PlusJakartaSans-{Regular,Medium,SemiBold,Bold,ExtraBold}.ttf`) and register them in `pubspec.yaml`.
