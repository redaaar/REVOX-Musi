# REVOX Music

Offline-first music player built with Flutter (UI) and Rust (core).

## Foundation stage
- Flutter application shell for Android and Windows.
- Rust core crate with a small public API and unit tests.
- Flutter Rust Bridge code generation configuration.
- GitHub Actions quality checks.

Online catalogs, streaming providers, downloads, recommendations, lyrics, and music recognition are not implemented yet. The app must not present unavailable services as working.

## Layout
- lib/ — Flutter interface
- rust/ — Rust core
- test/ — Flutter tests
- .github/workflows/ — CI

## Local checks
Install Flutter, Rust, and Flutter Rust Bridge Codegen, then run:
- flutter pub get
- flutter_rust_bridge_codegen generate
- flutter analyze
- flutter test
- cd rust && cargo test

Platform packaging also requires Android SDK/NDK or Visual Studio C++ build tools.
