# Flight App

An independent, offline-first electronic flight bag for the browser, Windows, Linux, macOS and Android, with an iOS/iPadOS runner. The first preview includes an FAA Seattle Sectional crop and a plain-English flight calculator. It is an uncertified situational-awareness aid. Do not use the preview for navigation.

## Run the preview

Install Flutter 3.50.4, then run from the repository root:

```sh
flutter pub get --enforce-lockfile
cd apps/flight_app
flutter run -d chrome
```

Use `flutter devices` to find a native target and pass its name or ID to `flutter run`. The browser version opens directly on GitHub Pages once deployed. Open it once while online and wait for “Preview ready offline” before disconnecting. Browser storage policy can evict or block the cache.

## Builds

The [CI workflow](.github/workflows/ci.yml) builds the browser bundle, Windows setup EXE, Ubuntu 24.04-family x86-64 Debian installer, macOS disk images, Android preview APK and iOS simulator archive. Android preview builds use development keys, which can vary by build host. The Windows and macOS packages are unsigned. Pages deployment is a manual workflow option from `main` after GitHub Pages is configured to use GitHub Actions.

The repo follows [FormulaFlash](https://github.com/DontKwo/formulaflash) and [OpenRecipeBook](https://github.com/DontKwo/OpenRecipeBook) for the workspace, pull request workflow and Pages builds. When the remote is created, use `main`, enable issues and Pages, disable the wiki and enable automatic head-branch deletion. Keep repo visibility and publication under owner control.

## Development

- [Architecture](ARCHITECTURE.md)
- [Roadmap](ROADMAP.md)
- [Decisions](DECISIONS.md)
- [ForeFlight capability inventory](PARITY.md)
- [Aviation data sources](DATA_SOURCES.md)

To run the pure Dart tests, use `dart test` in `packages/flight_core`. Run `flutter test` in `apps/flight_app` for the UI. Format the Dart files and run `flutter analyze` at the workspace root before opening a PR.
