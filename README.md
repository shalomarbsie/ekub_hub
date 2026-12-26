# Ekub Hub

Ekub Hub is an Android app for coordinating an Equb, a traditional rotating
savings group. Members declare contributions and follow round schedules.
Organizers create groups, review declarations, and run a fair random draw once
every active member's contribution is approved. The app tracks records and draw
results without collecting, holding, or transferring money.

## Architecture Overview

| Layer | Technology | Purpose |
|---|---|---|
| **Client** | Flutter (`go_router`, Riverpod 3, Freezed) | Screens and state under `lib/features/<feature>/{domain,data,presentation}` |
| **Auth & Live DB** | Firebase Auth + Cloud Firestore (`ekub-hub-ab37a`) | Accounts, profiles, Equb groups, memberships, rounds, contributions, and security rules |
| **REST Backend** | Dart **Shelf** service (`server/`) | Payout readiness, verifiable random draw execution, and draw history |
| **Local Cache** | **Drift** SQLite (`ekub_hub_cache`) | Account-scoped offline snapshots of Equb summary, round, and roster |

---

## Prerequisites

- **Flutter** `3.47.7` or later (Dart `^3.13.5` within Dart 3)
- **Android SDK** + emulator (or a physical Android phone with USB debugging enabled)
- **Firebase CLI** (`npm install -g firebase-tools`)
- **Java JDK 25+** (required by `firebase-tools` emulators — Android Studio bundles OpenJDK 25 under `jbr/Contents/Home` on macOS/Windows/Linux)

---

## Clean-Clone Setup & Run (Local Emulators + Shelf)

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

### 3. Terminal 2 — Start the Shelf REST service

Point Shelf at the Firestore emulator:

```sh
cd server
FIRESTORE_EMULATOR_HOST=127.0.0.1:8081 dart run bin/server.dart
```

*(On Windows PowerShell: `$env:FIRESTORE_EMULATOR_HOST="127.0.0.1:8081"; dart run bin/server.dart`)*

- Health check: `http://127.0.0.1:8080/health` → `{"status":"ok"}`
- Optional standalone demo mode (no Firebase emulator needed): `dart run bin/server.dart --in-memory`

### 4. Terminal 3 — Run the development flavour on Android

Start an Android emulator and check its device ID. From the repository root,
run the development flavour with the ID shown by `flutter devices`:

```sh
flutter devices
flutter run --flavor development -d <android-device-id>
```

The launcher shows **Ekub Hub Dev** (`com.ekubhub.app.dev`). The app connects
to the local Firebase Auth and Firestore emulators on ports `9099` and `8081`,
and to local Shelf on port `8080`. From an Android emulator, the host machine
is available at `10.0.2.2`.

If your local setup uses different addresses, pass
`--dart-define=FIREBASE_EMULATOR_HOST=<host>` or
`--dart-define=SHELF_BASE_URL=<url>` to `flutter run`.

### 5. Run the production flavour for a smoke test

The production app appears as **Ekub Hub** (`com.ekubhub.app`) and uses live
Firebase in the `ekub-hub-ab37a` project. Use a dedicated test account.

```sh
flutter run --flavor production -d <android-device-id>
```

To verify live Firebase, confirm that the test account appears in the Firebase
Console under Authentication and has a matching `users/{uid}` document in
Firestore.

Production payouts require the hosted HTTPS Shelf base URL. Once it is
available, supply it when launching the app:

```sh
flutter run --flavor production -d <android-device-id> --dart-define=SHELF_BASE_URL=https://<shelf-host>
```

With the URL missing or invalid, Payout & Draw shows a configuration message.
You can still verify live Firebase sign-in and profile creation.

---

## Seeding Test Data (Two-Account Flow)

There is no separate seed script yet; seeding takes ~1 minute via the app and Emulator UI (`http://127.0.0.1:4000`):

1. **Register two accounts** in the app's **Register** screen:
   - Organizer: e.g. `org@example.test` / `password123` (name: `Demo Organizer`)
   - Member: e.g. `member@example.test` / `password123` (name: `Demo Member`)
2. **Create an Equb as Organizer:** open the drawer → **Create Equb**, create e.g. `Merchant Equb` (2000 ETB, weekly). This atomically writes `/equbs/{equbId}`, the organizer's membership doc, and `rounds/round-01`.
3. **Add the Member account to that Equb in Emulator UI:**
   - Copy the Member's **User UID** from `http://127.0.0.1:4000/auth`.
   - In `http://127.0.0.1:4000/firestore` → `equbs/{equbId}`:
     - Append the Member's UID to the `memberUids` array.
     - Add subcollection `memberships`, document ID `<Member UID>`, with fields:
       - `equbId` (string): `<equbId>`
       - `userId` (string): `<Member UID>`
       - `displayName` (string): `Demo Member`
       - `role` (string): `member`
       - `status` (string): `active`
       - `joinedAt` (timestamp): current date/time

---

## End-to-End Flows to Verify

1. **Auth & profile recovery:** Register a new account, sign out, test wrong-password error handling, and sign back in.
2. **Live contributions & review:** Submit and approve the organizer's declaration, submit the member's declaration, switch to organizer to approve it, and switch back to confirm the member's status updates to **Approved** / **Paid**.
3. **Shelf payout readiness & draw:** Open **Payout & Draw** after the first approval (**Waiting for contributions**, **Run draw** disabled). After approving the last declaration, reopen (**Ready for draw**, **Run draw** enabled) and tap **Run draw** to record the winner in `/equbs/{equbId}/draws/round-01`. Stop Shelf (`Ctrl+C`) to confirm **Payout service unavailable** + **Retry**.
4. **Offline Drift cache:** Open **Equb Details** online so it caches to Drift, fully close the app, disconnect/stop the emulator, and reopen **Equb Details** to confirm the **Cached snapshot** banner appears with saved details and disabled online-only actions.

---

## Automated Checks

```sh
# Flutter app
flutter pub get
flutter analyze --fatal-infos
flutter test --coverage

# Shelf REST server
cd server
dart pub get
dart analyze --fatal-infos
dart test
```

GitHub Actions runs the Flutter app and Shelf server checks on pull requests
targeting `main`, pushes to `main`, and pushes of the `final` tag. The Flutter
job uses Flutter `3.47.7` and uploads `coverage/lcov.info` as the
`flutter-coverage` artifact.

*(Note: `test/` runs with fake/in-memory repositories and a local SQLite temp file for Drift, so tests pass without starting Firebase emulators or Shelf.)*

---

## Project Documentation

[Milestone 2 report](MILESTONE.md) · [AI usage disclosure](AI_USAGE.md) · [Architecture decisions](DECISIONS.md) · [Release checklist](RELEASE.md) · [Privacy & data safety](PRIVACY.md) · [Accessibility audit](ACCESSIBILITY.md) · [Project proposal](PROPOSAL.md)
