# REVOX Music

REVOX Music is an offline-first music player for Android and Windows, built with Flutter and a Rust core.

## Implemented foundation

- Dark responsive Flutter app shell.
- Import local audio files using the native file picker.
- Local playback with play/pause, seek, next and previous.
- Search within the local library.
- Favorites and named playlists.
- Local persistence of library paths and preferences.
- On Android, imported files are copied into app-private storage so the imported library remains available offline.
- Rust API scaffold and unit tests.
- GitHub Actions quality workflow for Rust and Flutter.

## Not implemented yet

Background playback and lock-screen controls, embedded metadata/tag editing, lyrics, equalizer UI, audio fingerprinting, online discovery/streaming, account sync, and release APK/Windows packaging are still planned. The app does not claim to provide licensed streaming or music downloads from third-party catalogs.

## Technology

- Flutter / Dart — application interface and platform integrations.
- Rust — core logic boundary, intended for metadata, indexing and future audio analysis.
- just_audio — local playback.
- file_picker — user-selected audio files.
- shared_preferences — lightweight local settings and library index.

## Build and test

The GitHub Actions workflow creates Android and Windows platform scaffolds, generates and integrates the Flutter Rust Bridge, then runs Rust and Flutter checks.

For local development, install Flutter, Rust, Android SDK/NDK (for Android), and Visual Studio C++ build tools (for Windows). Then run:

```sh
flutter create --org com.revox --project-name revox_music --platforms=android,windows .
flutter pub get
cargo install flutter_rust_bridge_codegen --version 2.11.1 --locked
flutter_rust_bridge_codegen generate
flutter_rust_bridge_codegen integrate
flutter analyze
flutter test
cd rust && cargo test
```

## Roadmap

1. Stabilize Android and Windows builds and test playback on real devices.
2. Add background audio, media notification and lock-screen controls.
3. Improve metadata, album art, sorting, playlists and library scanning.
4. Add equalizer and lyrics.
5. Add legal online catalogs, recognition and recommendations where supported by lawful APIs and licenses.
