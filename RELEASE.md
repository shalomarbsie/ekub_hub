# Release checklist — Ekub Hub

This checklist records the current release status for the `final` submission.

## Identity

- [x] Set distinct Android application IDs and labels for `development`
  (`com.ekubhub.app.dev`, Ekub Hub Dev) and `production`
  (`com.ekubhub.app`, Ekub Hub).
- [x] Version `1.0.0` and Android build number `1` are set in `pubspec.yaml`.
- [x] Added the Ekub Hub launcher icon and splash resources. Android resource compilation passes for both debug flavours.
- [x] Verified the launcher icon resource and version in the installed development APK and checked the cold-start splash on the Pixel 8 emulator.

## Configuration

- [x] Added both Android flavours with matching Firebase client config files
  under `android/app/src/development/` and `android/app/src/production/`.
- [x] Verified that development registration creates a local Auth user and a
  matching Firestore profile in the Emulator UI.
- [x] Verified that the production debug build installs and creates a live
  Auth user and matching Firestore profile in `ekub-hub-ab37a`.
- [x] Published Firestore rules to `ekub-hub-ab37a` and verified live profile
  creation. The automated rules suite remains a separate release check.
- [ ] Verify the final Firestore rules with the emulator rules suite before release.
- [x] Development defaults to local Shelf. Production payouts require an HTTPS
  `SHELF_BASE_URL` and display a configuration message if it is missing or invalid.
- [ ] Configure the hosted production Shelf URL and verify readiness, draw, and
  history against the deployed service.
- [x] Declared `INTERNET` permission in the main Android manifest.
- [x] Cleartext HTTP exceptions are scoped to debug builds.
- [x] Firebase client configuration is tracked per flavour. Keep service-account
  credentials, server secrets, and release signing files outside Git.
- [ ] Verify Firebase ID tokens on hosted Shelf routes and keep the
  `X-User-Id` shortcut confined to local/test mode.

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
- [x] GitHub Actions runs Flutter and Shelf checks. The first PR run passed
  both jobs and uploaded the Flutter coverage artifact.
- [ ] Verify the workflow is green on the exact `final` tag.

## Build
- [x] Gradle uses a dedicated signing configuration for production release. The build requires local signing credentials.
- [ ] Create or reuse the team's production keystore and configure `android/key.properties` locally.
- [ ] Back up the release keystore safely outside the repository.
- [ ] Build obfuscated release APK (`--obfuscate --split-debug-info=...`) and archive debug symbols.
- [ ] Record final release APK size.

### Local production signing

Store the team's keystore outside the repository. If the team already has a
production key, use that key for subsequent builds. Otherwise, create one with
the JDK's `keytool` and enter the passwords at its interactive prompts.

```sh
keytool -genkeypair -v -keystore "$HOME/ekub-hub-release.jks" -storetype JKS -keyalg RSA -keysize 2048 -validity 10000 -alias ekub-hub-release
```

Copy `android/key.properties.example` to `android/key.properties`, set the
absolute `storeFile` path, and fill in the alias and passwords. On Windows, use
forward slashes in the path. Keep the populated properties file and the
keystore private, and store a private backup of the key. The Git ignore rules
exclude `key.properties`, `.jks`, and `.keystore` files.

Once the hosted Shelf URL is ready, build the signed APK from the repo root.
Replace the example host with the deployed URL.

```sh
flutter build apk --release --flavor production --dart-define=SHELF_BASE_URL=https://shelf.example.test --obfuscate --split-debug-info=build/symbols/production
```

Verify the APK with Android SDK `apksigner verify --print-certs` and compare its
signing certificate with the team keystore. Preserve the debug symbols outside
the generated build directory before cleaning the project.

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
