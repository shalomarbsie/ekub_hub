# Release checklist — Ekub Hub

First pass completed for **Milestone 2 (`m2`)**. Items left unchecked are planned for the final submission (`final`).

## Identity
- [ ] Replace default `applicationId` (`com.example.ekub_hub`) in `android/app/build.gradle.kts` with a unique team application ID and update Firebase Android app registration (`google-services.json`, `lib/firebase_options.dart`).
- [x] Version and build number set in `pubspec.yaml` (`1.0.0+1`).
- [ ] Replace default launcher icon and splash screen with Ekub Hub branding.

## Configuration
- [ ] Add `development` and `production` flavors (currently uses `--dart-define=USE_FIREBASE_EMULATOR` and `--dart-define=SHELF_BASE_URL` flags).
- [x] Emulator hosts are configurable (`FIREBASE_EMULATOR_HOST`, `SHELF_BASE_URL`) and default to `10.0.2.2` on Android emulators.
- [ ] Deploy the Shelf REST backend (`server/`) over HTTPS for production and configure the production `SHELF_BASE_URL`.
- [ ] Move `<uses-permission android:name="android.permission.INTERNET"/>` from `android/app/src/debug/AndroidManifest.xml` to `android/app/src/main/AndroidManifest.xml` so release builds have network access.
- [x] No cleartext HTTP permitted in release builds (`debug_network_security_config.xml` lives strictly under `src/debug/`).
- [ ] Deploy and verify `firestore.rules` against the live Firebase project (`ekub-hub-ab37a`) using the Firebase emulator rules suite before release.
- [x] No API keys or service-account JSON secrets stored in the repository (only standard public Firebase Android config in `firebase_options.dart` / `google-services.json`).
- [ ] Remove/disable development `X-User-Id` fallback outside emulator/test modes and add full RS256 JWT signature verification if Shelf moves beyond Firestore-rule-enforced forwarding.

## Quality
- [x] `flutter analyze --fatal-infos` passes with zero issues.
- [x] `flutter test --coverage` passes (see `MILESTONE.md` for latest output and coverage summary).
- [x] `cd server && dart analyze --fatal-infos && dart test` passes with zero issues.
- [x] Offline Equb Details fallback implemented with Drift SQLite cache, **Cached snapshot** banner, and disabled online-only actions.
- [x] Shelf REST service-unavailable error state displays a **Retry** action.
- [ ] Full TalkBack and 200% font-scale audit on a physical/emulator Android device (first pass in `ACCESSIBILITY.md`).
- [ ] Light and dark theme contrast verification.
- [ ] Real camera permission flow (granted, denied, permanently denied) once `mobile_scanner` is added for Final Submission.
- [ ] End-to-end user testing (`USER_TEST.md`) and ≥ 60% line coverage target for Final Submission.

## Build
- [ ] Create and configure a release keystore (currently `buildTypes.release` uses `signingConfigs.getByName("debug")` in `android/app/build.gradle.kts`).
- [ ] Back up the release keystore safely outside the repository.
- [ ] Build obfuscated release APK (`--obfuscate --split-debug-info=...`) and archive debug symbols.
- [ ] Record final release APK size.

## Privacy
- [x] First pass of `PRIVACY.md` and data-safety table drafted against the current Milestone 2 codebase.
- [ ] Re-verify `PRIVACY.md` after adding `mobile_scanner` (`CAMERA`) and the AI rules summary backend proxy (`Gemini API`) in Final Submission.

## Distribution
- [ ] Produce a signed release APK for direct tester installation and document install steps in `README.md`.
- [ ] Verify installation and first-run flow on a clean Android device.

## After Release
- [ ] Collect feedback from test users (`USER_TEST.md`).
- [x] Tag the Milestone 2 commit (`m2`) and verify it appears under GitHub Tags.
- [ ] Set up crash/error reporting plan or document manual triage for the educational release.
