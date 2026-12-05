# Shirube App (`src/app`)

Unified native Flutter client for **Shirube**, sharing the pure Dart domain layer from `../core` (`shirube_core`).

## Targets

- **Android** (S Pen `PointerDeviceKind.stylus` palm rejection, local SQLite, offline audio & notifications)
- **Linux Desktop** (native GTK + SQLite FFI)
- **Windows / macOS / iOS / Web**

## Local Commands

```bash
flutter pub get
dart format --output=none --set-exit-if-changed lib test
flutter analyze --fatal-infos
flutter test

# Run natively on Linux Desktop
flutter run -d linux

# Run on a USB-connected Android device (after authorizing USB debugging)
flutter run -d android
```
