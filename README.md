# Ekub Hub

Ekub Hub is an Android app for coordinating an **Equb**, a traditional rotating
savings group. Members join via QR code or invite code, declare contributions,
and follow round schedules. Organizers create groups, review declarations, and
run a fair random draw once every active member's contribution is approved. The
app tracks records and draw results without collecting, holding, or transferring
money.

---

## Features

- **Firebase Auth & Profile Recovery:** Email/password registration, sign-in, sign-out, persistent sessions, owner-only profiles (`users/{uid}`), and missing-profile recovery (`ProfileRequired`).
- **Equb Creation & Live Roster:** Organizers create groups atomically (group document, organizer membership, Round 1, and invitation code) and monitor real-time Firestore streams with loading, empty, and retryable error states.
- **Contribution Declaration & Organizer Review:** Members declare round payments with optional reference notes stored privately (`contributions/{id}` readable only by submitter + organizer), while roster-safe statuses (`contribution_statuses/{id}`) update live for all active members.
- **Camera QR Scanner & Manual Join Flow:** Real camera QR scanning (`mobile_scanner`) with graceful handling for granted, denied, permanently denied (**Open Settings**), and unavailable camera states, plus manual 6-character invite-code entry and live Firestore invite preview / join requests.
- **Hosted Shelf Payout & Draw Service:** Dart Shelf REST API deployed over HTTPS on Render (`https://ekub-hub-shelf.onrender.com`) verifying Firebase ID tokens, computing payout readiness, enforcing organizer and rotation-eligibility checks, and committing draws atomically to Firestore.
- **AI Rules & Schedule Assistant:** Optional Gemini-powered plain-language summary (`POST /equbs/{id}/ai-summary` proxied through Shelf so `GEMINI_API_KEY` stays server-side) with an explicit consent dialog, strict non-PII allowlist, "AI-generated advice" disclosure, failure handling (slow/refused/unusable/offline), and local offline fallback.
- **Account-Scoped Offline Cache (Drift SQLite):** Persists the last opened Equb summary, active round, and roster locally per `(accountId, equbId)`, displaying a **Cached snapshot** banner offline and refreshing automatically on reconnect.
- **Light/Dark Themes & Accessibility:** Material 3 `ColorScheme.fromSeed` light and dark themes, semantic grouping (`MergeSemantics` / `ExcludeSemantics`), accessible labels on icon-only controls, and verified zero-overflow layouts at `360 px` and `900 px` under `2.0x` text scale.

---

## Screenshots

| Dashboard | Equb Details & AI Assistant | Payout & Draw | QR Scanner & Join |
| :---: | :---: | :---: | :---: |
| ![Dashboard](docs/screenshots/dashboard.png) | ![Equb Details & AI Assistant](docs/screenshots/equb_details_ai.png) | ![Payout & Draw](docs/screenshots/payout_draw.png) | ![QR Scanner & Join](docs/screenshots/join_equb.png) |

---

## Architecture

```mermaid
flowchart TB
    subgraph Client["Flutter Android App (Riverpod 3 · go_router · Freezed)"]
        UI["Screens\nAuth · Dashboard · Equb Details · Contributions\nQR Join · Payout & Draw · AI Rules Assistant"]
        Repo["Domain Repository & Service Interfaces\nAuth · Profile · Equb · Contribution · Invitation\nPayout · AiSummary · QrScanner · LocalEqubCache"]
        Drift[("Drift SQLite Cache\nekub_hub_cache\n(account-scoped offline snapshots)")]
        Cam["Camera / QR Scanner\n(mobile_scanner + permission_handler)"]
        UI --> Repo
        Repo --> Drift
        Repo --> Cam
    end

    subgraph Firebase["Firebase (ekub-hub-ab37a / Local Emulators in dev)"]
        Auth["Firebase Auth\n(Email/Password + ID Tokens)"]
        FS[("Cloud Firestore\nusers · equbs · memberships · rounds\ncontributions · contribution_statuses · draws · invitations")]
    end

    subgraph Backend["Hosted Dart Shelf REST Service (Render HTTPS)"]
        Shelf["Shelf Router & TokenVerifier\n(accounts:lookup in prod · DevTokenVerifier in dev)"]
        PayoutSvc["PayoutService\n/readiness · /draw · /draws"]
        AiSvc["ServerAiSummaryService\nPOST /equbs/{id}/ai-summary\n(allowlisted non-PII fields only)"]
        Shelf --> PayoutSvc
        Shelf --> AiSvc
    end

    Gemini["Google Gemini API\n(gemini-3.5-flash-lite · server-only GEMINI_API_KEY)"]

    Repo -->|"Auth & live streams"| Auth
    Repo -->|"Live reads & writes"| FS
    Repo -->|"HTTPS + Bearer Firebase ID Token"| Shelf
    Shelf -->|"Verify ID Token"| Auth
    PayoutSvc -->|"Firestore REST API + atomic :commit"| FS
    AiSvc -->|"Check active membership"| FS
    AiSvc -->|"Allowlisted rules + schedule only"| Gemini
```

| Layer | Technology | Purpose |
|---|---|---|
| **Client** | Flutter (`go_router`, Riverpod 3, Freezed) | Feature-sliced UI and state under `lib/features/<feature>/{domain,data,presentation}` |
| **Auth & Live DB** | Firebase Auth + Cloud Firestore (`ekub-hub-ab37a`) | Accounts, profiles, Equbs, memberships, rounds, contributions, invitations, and security rules |
| **REST Backend** | Dart **Shelf** service (`server/`, hosted on Render) | Production Firebase ID-token verification, payout readiness, atomic random draw execution, draw history, and Gemini AI proxy |
| **Local Cache** | **Drift** SQLite (`ekub_hub_cache`) | Account-scoped offline snapshots of Equb summary, round, and roster |

---

## Prerequisites

- **Flutter** `3.47.7` or later (Dart `^3.13.5` within Dart 3)
- **Android SDK** + emulator (or a physical Android phone with USB debugging enabled)
- **Firebase CLI** (`npm install -g firebase-tools`)
- **Java JDK 25+** (required by `firebase-tools` emulators — Android Studio bundles OpenJDK 25 under `jbr/Contents/Home` on macOS/Windows/Linux)
- **Node.js 20+** (only needed to run the Firestore security rules emulator test suite)

---

## Clean-Clone Setup & Run (Development Flavour: Local Emulators + Shelf)

### 1. Clone and install dependencies

```sh
git clone https://github.com/shalomarbsie/ekub_hub.git
cd ekub_hub
flutter pub get
cd server && dart pub get && cd ..
```

### 2. Terminal 1 — Start Firebase Auth & Firestore emulators

Ensure `java -version` reports JDK 25+ (or set `JAVA_HOME` to Android Studio's bundled `jbr/Contents/Home`), then run from the repo root:

```sh
firebase emulators:start --only auth,firestore --project ekub-hub-ab37a
```

Wait until you see **`All emulators ready!`**:
- Auth emulator: `http://127.0.0.1:9099`
- Firestore emulator: `http://127.0.0.1:8081`
- Emulator UI: `http://127.0.0.1:4000`

*(Ports and project ID are configured in `firebase.json` and `.firebaserc`.)*

### 3. Terminal 2 — Start the local Shelf REST service

Copy `server/.env.example` to `server/.env` if you want to test the AI Rules Assistant locally (fill in your own `GEMINI_API_KEY`; never commit `.env`), then start Shelf against the Firestore emulator:

```sh
cd server
FIRESTORE_EMULATOR_HOST=127.0.0.1:8081 dart run bin/server.dart
```

*(On Windows PowerShell: `$env:FIRESTORE_EMULATOR_HOST="127.0.0.1:8081"; dart run bin/server.dart`)*

- Health check: `http://127.0.0.1:8080/health` → `{"status":"ok","mode":"emulator",...}`
- Optional standalone demo mode (no Firebase emulator needed): `dart run bin/server.dart --in-memory`

### 4. Terminal 3 — Run the development flavour on Android

Start an Android emulator and check its device ID. From the repository root,
run the development flavour with the ID shown by `flutter devices`:

```sh
flutter devices
flutter run --flavor development -d <android-device-id>
```

The launcher shows **Ekub Hub Dev** (`com.ekubhub.app.dev`). It connects to the
local Firebase Auth and Firestore emulators on ports `9099` and `8081` and to
local Shelf on port `8080`. From an Android emulator, the host machine is
reached via `10.0.2.2`.

**Running on a physical Android device via USB:** forward the local emulator and
Shelf ports over ADB and override the host to `127.0.0.1`:

```sh
adb reverse tcp:9099 tcp:9099
adb reverse tcp:8081 tcp:8081
adb reverse tcp:8080 tcp:8080
flutter run --flavor development -d <device-id> \
  --dart-define=FIREBASE_EMULATOR_HOST=127.0.0.1 \
  --dart-define=SHELF_BASE_URL=http://127.0.0.1:8080
```

---

## Production Flavour & Hosted Shelf Backend

The production flavour appears as **Ekub Hub** (`com.ekubhub.app`), connects to
live Firebase (`ekub-hub-ab37a`), and talks to the hosted Render Shelf service
over HTTPS:

- **Hosted Shelf URL:** `https://ekub-hub-shelf.onrender.com`
- **Health check:** `GET https://ekub-hub-shelf.onrender.com/health` → `{"status":"ok","mode":"production","aiConfigured":true}`

### Run production flavour from source

```sh
flutter run --flavor production -d <android-device-id> \
  --dart-define=SHELF_BASE_URL=https://ekub-hub-shelf.onrender.com
```

### Build & install the signed production APK

1. Configure `android/key.properties` from `android/key.properties.example` pointing to the release keystore stored outside Git (see [RELEASE.md](RELEASE.md) for `keytool` and verification commands).
2. Build the obfuscated production APK:

```sh
flutter build apk --release --flavor production \
  --dart-define=SHELF_BASE_URL=https://ekub-hub-shelf.onrender.com \
  --obfuscate --split-debug-info=../ekub-hub-release-symbols
```

3. Install the signed APK on an Android device or emulator (or download `app-production-release.apk` from the GitHub Release for tag `final`):

```sh
adb install -r build/app/outputs/flutter-apk/app-production-release.apk
```

---

## Seeding Test Data (Two-Account Flow)

Seeding takes ~1 minute via the app and Emulator UI (`http://127.0.0.1:4000`):

1. **Register two accounts** in the app's **Register** screen:
   - Organizer: e.g. `org@example.test` / `password123` (name: `Demo Organizer`)
   - Member: e.g. `member@example.test` / `password123` (name: `Demo Member`)
2. **Create an Equb as Organizer:** open the drawer → **Create Equb**, create e.g. `Merchant Equb` (2000 ETB, weekly). This atomically writes `/equbs/{equbId}`, the organizer's membership doc, `rounds/round-01`, and `/invitations/{inviteCode}`.
3. **Add the Member account:** either join via the generated invite code in **Join Equb** (and approve the pending membership in Emulator UI by setting `status` to `active` and adding the UID to `memberUids`), or add the member directly under `equbs/{equbId}/memberships/{memberUid}` in `http://127.0.0.1:4000/firestore`.

---

## End-to-End Flows to Verify

1. **Auth & profile recovery:** Register a new account, sign out, test wrong-password error handling, and sign back in.
2. **QR scan & manual invite join:** Open **Join Equb**, test scanning a QR code (and camera permission denial → manual fallback), enter an invalid 6-character code, then enter a valid code and send a join request.
3. **Live contributions & review:** Submit and approve the organizer's declaration, submit the member's declaration, switch to organizer to approve it, and switch back to confirm the member's status updates to **Approved** / **Paid**.
4. **Hosted/local Shelf payout readiness & draw:** Open **Payout & Draw** after the first approval (**Waiting for contributions**, **Run draw** disabled). After approving the last declaration, reopen (**Ready for draw**, **Run draw** enabled) and tap **Run draw** to record the winner.
5. **AI Rules & Schedule Assistant:** On **Equb Details**, tap **Summarize rules with AI**, inspect the consent dialog (verify **Cancel** sends nothing), confirm **Send & summarize**, and verify the advisory summary + disclaimer render (and fall back cleanly when offline).
6. **Offline Drift cache:** Open **Equb Details** online so it caches to Drift, fully close the app, go offline, and reopen **Equb Details** to confirm the **Cached snapshot** banner appears with saved details and disabled online-only actions.

---

## Automated Checks

```sh
# 1. Flutter app (static analysis + unit/repository/widget/a11y tests + coverage)
flutter pub get
flutter analyze --fatal-infos
flutter test --coverage

# 2. Shelf REST server (payouts + production auth + Gemini AI proxy tests)
cd server
dart pub get
dart analyze --fatal-infos
dart test
cd ..

# 3. Firestore Security Rules emulator suite
npm install --no-save @firebase/rules-unit-testing firebase
firebase emulators:exec --only firestore --project ekub-hub-ab37a \
  "node --test test/firestore_rules/firestore_rules_test.mjs"
```

GitHub Actions runs the Flutter app and Shelf server checks on pull requests
targeting `main`, pushes to `main`, and pushes of the `final` tag. The Flutter
job uses Flutter `3.47.7` and uploads `coverage/lcov.info` as the
`flutter-coverage` artifact.

*(Note: `flutter test` runs with fake/in-memory repositories and a local SQLite temp file for Drift, so unit and widget tests pass without starting Firebase emulators or Shelf.)*

---

## Project Documentation

[Final submission report](MILESTONE.md) · [AI usage disclosure](AI_USAGE.md) · [AI feature design](AI_FEATURE.md) · [Architecture decisions](DECISIONS.md) · [Release checklist](RELEASE.md) · [Privacy & data safety](PRIVACY.md) · [Accessibility audit](ACCESSIBILITY.md) · [User test report](USER_TEST.md) · [Project proposal](PROPOSAL.md)
