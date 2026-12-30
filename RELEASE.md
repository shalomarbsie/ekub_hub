# Release checklist — Ekub Hub

This checklist records the release verification status for the **Final Submission (`final`)**.

## Identity

- [x] Set distinct Android application IDs and labels for `development`
  (`com.ekubhub.app.dev`, **Ekub Hub Dev**) and `production`
  (`com.ekubhub.app`, **Ekub Hub**).
- [x] Version `1.0.0` and Android build number `1` are set in `pubspec.yaml`.
- [x] Added the Ekub Hub launcher icon and splash resources. Android resource compilation passes for both flavours.
- [x] Verified the launcher icon resource and version in the installed development APK and checked the cold-start splash on the Pixel 8 emulator.

## Configuration

- [x] Added both Android flavours with matching Firebase client config files
  under `android/app/src/development/` and `android/app/src/production/`.
- [x] Verified that development registration creates a local Auth user and a
  matching Firestore profile in the Emulator UI.
- [x] Verified that the production build installs and creates a live
  Auth user and matching Firestore profile in `ekub-hub-ab37a`.
- [x] Published Firestore rules to `ekub-hub-ab37a` and verified live profile
  creation.
- [x] Verified Firestore rules with the automated Firebase Emulator rules suite (`test/firestore_rules/firestore_rules_test.mjs`: **6/6 passing**).
- [x] Development defaults to local Shelf. Production payouts and AI summaries require an HTTPS `SHELF_BASE_URL` and display a configuration message if missing or invalid.
- [x] Deployed Shelf over HTTPS on Render (`https://ekub-hub-shelf.onrender.com`) and verified `GET /health` returns `200 OK` (`{"status":"ok","mode":"production","aiConfigured":true}`).
- [x] Declared `INTERNET` and optional `CAMERA` (`android:required="false"`) permissions in `android/app/src/main/AndroidManifest.xml`.
- [x] Cleartext HTTP exceptions are scoped to debug builds.
- [x] Firebase client configuration is tracked per flavour; server secrets (`server/.env`, `GEMINI_API_KEY`, `FIREBASE_WEB_API_KEY`) and release signing files (`android/key.properties`, `*.jks`) are kept outside Git.
- [x] Verified Firebase ID tokens on production Shelf routes via Google Firebase Auth `accounts:lookup` (`FirebaseRestTokenVerifier`) and confined `X-User-Id` shortcuts strictly to local/test mode.

## Quality

- [x] `flutter analyze --fatal-infos` passes with zero issues.
- [x] `flutter test --coverage` passes (**112/112** tests, **67.7%** line coverage — exceeds the 60% target; see `MILESTONE.md`).
- [x] `cd server && dart analyze --fatal-infos && dart test` passes (**14/14** tests, zero issues).
- [x] Offline Equb Details fallback implemented with Drift SQLite cache, **Cached snapshot** banner, and disabled online-only actions.
- [x] Shelf REST service-unavailable error state displays a **Retry** action; AI Rules Assistant handles slow/refused/unusable/offline states with local fallback (`AI_FEATURE.md`).
- [x] Light and dark theme contrast, tap-target, labelled-tap-target, and zero-overflow `360 px` / `900 px` layout checks at `2.0x` text scale verified in `test/accessibility_and_layout_test.dart` (`ACCESSIBILITY.md`).
- [ ] Full live TalkBack swipe pass on a physical Android device (automated accessibility guidelines pass; live TalkBack check noted in `ACCESSIBILITY.md`).
- [x] Real camera QR scanner and permission flow (`granted`, `denied`, `permanentlyDenied` with **Open Settings**, `unavailable`) implemented with manual invite-code fallback (`PR #19`).
- [x] Pilot user-testing issues documented and fixed in `USER_TEST.md`; final non-team walkthrough template ready in `USER_TEST.md`.
- [x] GitHub Actions runs Flutter (`3.47.7`) and Shelf checks on PRs, pushes to `main`, and the `final` tag, uploading `flutter-coverage`.
- [ ] Verify the workflow is green on the exact `final` tag (completed right after the final PR merges and `final` is tagged).

## Build

- [x] Gradle uses a dedicated `productionRelease` signing configuration with a pre-build validation guard (`validateProductionSigning`) requiring local signing credentials.
- [x] Generated the release keystore outside the repository (`~/ekub-hub-release.jks`) and configured gitignored `android/key.properties` locally.
- [x] Keystore and signing properties remain strictly outside Git (`git status` clean; `.gitignore` excludes `android/key.properties`, `*.jks`, and `*.keystore`).
- [x] Built the obfuscated production release APK against `https://ekub-hub-shelf.onrender.com` and archived debug symbols outside `build/` (`~/ekub-hub-release-symbols/`):
  - `app.android-arm.symbols` (2.9 MB)
  - `app.android-arm64.symbols` (3.4 MB)
  - `app.android-x64.symbols` (3.4 MB)
- [x] Verified APK signature with `apksigner verify --print-certs`:
  - Certificate DN: `CN=Ekub Hub Team, OU=Mobile App Development, O=Ekub Hub, L=Addis Ababa, C=ET`
  - SHA-256 digest: `8e746d32f9efd5a749f60e337e7c7e675e4e6fdb83e2c8afde72b11391b3f360`
- [x] Recorded final production release APK size: **76.8 MB** (`build/app/outputs/flutter-apk/app-production-release.apk`, universal fat APK covering `arm`, `arm64`, and `x86_64`).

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

Build the signed obfuscated APK from the repo root:

```sh
flutter build apk --release --flavor production \
  --dart-define=SHELF_BASE_URL=https://ekub-hub-shelf.onrender.com \
  --obfuscate --split-debug-info="$HOME/ekub-hub-release-symbols"
```

Verify the APK with Android SDK `apksigner verify --print-certs` and preserve
the debug symbols outside `build/` before cleaning the project.

## Privacy

- [x] `PRIVACY.md` and its data-safety table re-verified for `final` after adding `mobile_scanner` (`CAMERA`), live `/invitations/{inviteCode}`, and the hosted Shelf-to-Gemini AI proxy (`AI_FEATURE.md`).

## Distribution

- [x] Produced the signed obfuscated release APK (`app-production-release.apk`, 76.8 MB) and documented direct installation (`adb install`) in `README.md`.
- [ ] Attach `app-production-release.apk` to the GitHub Release for tag `final` immediately after this PR merges and CI turns green on `final`.

## After Release

- [x] Preserved published tags `m1` and `m2` untouched.
- [x] Documented manual triage for this educational release: server errors are inspected via Render logs (without logging PII or API keys), and client crash/stack traces are deobfuscated locally with `flutter symbolize -d <symbols-file>` using the archived symbols outside `build/` and tracked via GitHub Issues.
- [ ] Tag the merged `main` commit `final`, push the tag, verify green GitHub Actions run on `final`, and publish the GitHub Release with the signed APK attached.
