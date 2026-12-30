# Milestone 2 — Data, Backend, and Tests (`m2`)

*(Milestone 1 evidence is preserved at tag [`m1`](https://github.com/shalomarbsie/ekub_hub/tree/m1).)*

## What Is Done
- **Firebase Auth & profile sessions ([PR #11](https://github.com/shalomarbsie/ekub_hub/pull/11))**: Email/password registration, sign-in, sign-out, session restoration, missing-profile recovery (`ProfileRequired`), owner-only `users/{uid}` rules, Android Firebase configuration (`ekub-hub-ab37a`), and local Auth (`9099`) + Firestore (`8081`) emulator setup in `firebase.json` and `lib/main.dart`.
- **Cloud Firestore Equb groups, contributions & rules ([PR #12](https://github.com/shalomarbsie/ekub_hub/pull/12))**: Live `StreamProvider`s for Dashboard, Equb Details, memberships, rounds, and contributions behind `EqubRepository` and `ContributionRepository`, explicit loading/empty/error states with `Retry`, atomic Equb + organizer membership + Round 1 creation, split private `contributions/{id}` / roster-safe `contribution_statuses/{id}` documents, and `firestore.rules` enforcing membership, open rounds, and organizer-only review.
- **Shelf REST service & Payout & Draw ([PR #13](https://github.com/shalomarbsie/ekub_hub/pull/13))**: Standalone Dart **Shelf** service (`server/`) exposing `GET /health`, `GET /equbs/{id}/readiness`, `POST /equbs/{id}/draw`, and `GET /equbs/{id}/draws` with organizer, open-round, approval-gating, single-draw, and rotation-eligibility checks; `FirestoreRestDataStore` matching PR #12's subcollection schema with atomic `:commit` writes to `/equbs/{equbId}/draws/{roundId}` and round completion; `RestPayoutRepository` + JSON DTO mapping + retryable `PayoutServiceException` in Flutter; loading, retryable error + **Retry**, and in-flight draw execution states on `PayoutDrawScreen`.
- **Drift local persistence & offline Equb Details ([PR #14](https://github.com/shalomarbsie/ekub_hub/pull/14))**: Account-scoped Drift SQLite database (`ekub_hub_cache`) storing Equb summary, active/latest round, and roster behind `LocalEqubCacheRepository`, cross-account isolation guards, offline **Cached snapshot** banner with timestamp and **Refresh**, disabled online-only actions when cached, automatic live refresh on reconnect, and empty/retry state when never cached.
- **Tests & static analysis**: `flutter analyze --fatal-infos` clean, `54/54` Flutter unit/repository/widget/flow tests passing (**62.7%** line coverage, `2375/3788` lines), and `server/` `dart analyze --fatal-infos` clean with `8/8` Shelf tests passing.
- **Docs & first-pass checklists**: Updated `README.md` with clean-clone setup steps for Firebase emulators, Shelf, seeding, and tests; updated `AI_USAGE.md` with all four members' Milestone 2 disclosures; added first passes of `RELEASE.md`, `PRIVACY.md`, and `ACCESSIBILITY.md`.

## What Is Not Done Yet (Planned for Final Submission)
- Real camera QR scanning (`mobile_scanner` + `android.permission.CAMERA` runtime permission flow).
- Live AI rules summary behind a backend Gemini API proxy and offline cycle summary export.
- Automated Firestore Emulator security-rules test suite in CI and a dedicated seed script.
- Release readiness items tracked in `RELEASE.md`: HTTPS deployment for Shelf, release keystore/signing/obfuscation, live TalkBack + 200% font-scale pass (`ACCESSIBILITY.md`), and `USER_TEST.md` (distinct `development`/`production` `applicationId`s, flavors, and `INTERNET` permission in `src/main/AndroidManifest.xml` are now completed in `RELEASE.md`).
- Note: local checks below were run on **Flutter `3.47.9` / Dart `3.13.7`** (this machine's installed SDK). `pubspec.yaml` declares `sdk: ^3.13.5`, which is compatible with Flutter `3.47.7`.

## Who Did What (Milestone 2)

| Member | Authored PRs | Reviewed PRs |
|---|---|---|
| **Shalom Arbsie** (`shalomarbsie`) | [PR #10](https://github.com/shalomarbsie/ekub_hub/pull/10) (README update), [PR #11](https://github.com/shalomarbsie/ekub_hub/pull/11) (Firebase Auth, profiles, local emulator setup, `DECISIONS.md`) | [PR #12](https://github.com/shalomarbsie/ekub_hub/pull/12) (Firestore equbs, contributions & rules) |
| **Nebiyu Amare** (`Nebiyua`) | [PR #12](https://github.com/shalomarbsie/ekub_hub/pull/12) (Firestore equbs, contributions, live streams, `firestore.rules`) | [PR #11](https://github.com/shalomarbsie/ekub_hub/pull/11) (Firebase Auth & emulator setup), [PR #13](https://github.com/shalomarbsie/ekub_hub/pull/13) (Shelf REST payout service) |
| **Yonatan Azmir** (`Ezmir12`) | [PR #14](https://github.com/shalomarbsie/ekub_hub/pull/14) (Drift local cache & offline Equb Details) | [PR #15](https://github.com/shalomarbsie/ekub_hub/pull/15) (Milestone 2 integration & submission docs) |
| **Yanet Geleta** (`yanetgeleta`) | [PR #13](https://github.com/shalomarbsie/ekub_hub/pull/13) (Shelf REST service & Payout & Draw), [PR #15](https://github.com/shalomarbsie/ekub_hub/pull/15) (Integration & submission docs) | [PR #14](https://github.com/shalomarbsie/ekub_hub/pull/14) (Drift local cache & offline Equb Details) |

## Group Self-Score (Milestone 2 Mini-Rubric)

| Criterion | Max | Self-Score | Evidence |
|---|---:|---:|---|
| Local persistence correct across restarts | 2 | 2 | `DriftLocalEqubCacheRepository` stores account-scoped Equb summaries, rounds, and rosters in SQLite (`ekub_hub_cache`), verified across database close/reopen and offline widget restarts in `drift_local_equb_cache_repository_test.dart` and `offline_equb_details_test.dart`. |
| REST and Firebase sources each behind an interface; error and loading states handled | 2 | 2 | Auth (`AuthRepository`, `ProfileRepository`), Firestore (`EqubRepository`, `ContributionRepository`), and Shelf REST (`PayoutRepository` + `RestPayoutRepository` + DTOs) sit behind abstract interfaces, with explicit loading, empty, and retryable error states tested across Dashboard, Equb Details, and Payout & Draw. |
| Data-layer and flow tests passing | 2 | 2 | All `54/54` Flutter tests (62.7% line coverage) and `8/8` Shelf server tests pass with zero analyzer issues (`flutter analyze --fatal-infos` and `dart analyze --fatal-infos`), covering fakes, SQLite close/reopen, REST client errors, server checks, and cross-feature flows. |
| README setup steps work on a TA's machine | 1 | 1 | `README.md` provides step-by-step clean-clone instructions for Firebase emulators (JDK 25+ noted), Shelf REST server, test data seeding, Android app launch flags, and automated checks verified locally. |
| Individual oral check (recorded per member) | 3 | — | Pending (graded individually by the TA in the lab after the deadline). |
| **Total (excluding oral check)** | **7** | **7** | |

## One Thing We Will Change Before Final Submission
We will keep `DECISIONS.md` synchronized with any schema changes during PR review (in Milestone 2, `DECISIONS.md` drafted top-level collections while PR #12 implemented subcollections under `/equbs/{equbId}`, which we aligned in PR #13) and add a scriptable seed file plus live Firestore Emulator security-rules tests in CI so every PR validates rules automatically.

## Verification Output (`main` commit `9521b45`, Flutter `3.47.9` / Dart `3.13.7`)

### Flutter app (`flutter pub get`, `flutter analyze --fatal-infos`, `flutter test --coverage`)

```text
$ flutter pub get
Resolving dependencies...
Downloading packages...
  _fe_analyzer_shared 111.0.0 (112.0.0 available)
  analyzer 14.7.0 (14.8.0 available)
  build_runner 2.17.1 (2.17.2 available)
  code_assets 1.2.1 (2.2.0 available)
  cupertino_icons 1.0.9 (2.0.0 available)
  cupertino_ui 1.1.7 (1.1.8 available)
  go_router 18.1.4 (18.2.1 available)
  hooks 2.0.2 (2.2.0 available)
  http_parser 4.1.2 (4.1.3 available)
  material_color_utilities 0.13.0 (0.13.1 available)
  material_ui 1.11.1 (1.14.0 available)
  meta 1.18.3 (1.19.0 available)
  native_toolchain_c 0.19.2 (0.19.7 available)
  objective_c 9.5.0 (9.6.4 available)
  record_use 0.6.0 (1.1.1 available)
  sqlite3 3.5.2 (3.9.3 available)
  test_api 0.7.12 (0.7.16 available)
  uuid 4.6.0 (4.7.0 available)
  vector_math 2.4.0 (2.4.4 available)
Got dependencies!
19 packages have newer versions incompatible with dependency constraints.

$ flutter analyze --fatal-infos
Analyzing ekub_hub...
No issues found! (ran in 2.8s)

$ flutter test --coverage
00:00 +0: loading /Users/user/Documents/School files/Fourth Year first semester/Mobile App Develpment/ekub_hub/test/create_equb_test.dart
...
00:13 +53: /Users/user/Documents/School files/Fourth Year first semester/Mobile App Develpment/ekub_hub/test/dashboard_equb_details_test.dart: Dashboard renders Equb groups and tapping one opens Equb Details with roster and AI summary
00:14 +54: All tests passed!
```

### Coverage Summary (`coverage/lcov.info`)

```text
TOTAL: 2375/3788 lines (62.7%)
  lib/core: 55/60 (91.7%)
  lib/features/auth: 94/253 (37.2%)
  lib/features/contributions: 570/761 (74.9%)
  lib/features/equbs: 993/1939 (51.2%)
  lib/features/invitations: 161/182 (88.5%)
  lib/features/payouts: 499/569 (87.7%)
  lib/firebase_options.dart: 0/13 (0.0%)
  lib/main.dart: 3/11 (27.3%)
```

### Shelf REST service (`server/`)

```text
$ cd server && dart pub get --offline && dart analyze --fatal-infos && dart test
Got dependencies!
Analyzing server...
No issues found!
00:00 +0: test/payout_server_test.dart: GET /health returns 200 ok
00:00 +1: test/payout_server_test.dart: requires authentication and active membership
00:00 +2: test/payout_server_test.dart: accepts Bearer JWT identity and rejects X-User-Id when disabled
00:00 +3: test/payout_server_test.dart: validates JWT expiry and project claims in live mode
00:00 +4: test/payout_server_test.dart: readiness flips to ready after the last contribution is approved
00:00 +5: test/payout_server_test.dart: enforces organizer permission, approval gate, and single draw
00:00 +6: test/payout_server_test.dart: resets winner eligibility after every active member has won
00:00 +7: test/payout_server_test.dart: FirestoreRestDataStore reads subcollections and commits draw atomically
00:00 +8: All tests passed!
```
