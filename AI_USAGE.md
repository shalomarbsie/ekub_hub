# AI usage disclosure

**Ekub Hub · Milestone 2**

*(Milestone 1 disclosures are preserved in the repository history at tag [`m1`](https://github.com/shalomarbsie/ekub_hub/tree/m1).)*

---

## Shalom Arbsie (`shalomarbsie`)

I updated the project setup and demo instructions in [PR #10](https://github.com/shalomarbsie/ekub_hub/pull/10). In [PR #11](https://github.com/shalomarbsie/ekub_hub/pull/11) (`feat/m2-firebase-auth`), I added email/password authentication, a Firestore user-profile repository, Riverpod session state, and Firebase Emulator configuration, and I reviewed [PR #12](https://github.com/shalomarbsie/ekub_hub/pull/12).

### Tools used

| Tool | Version / model | Used for |
|---|---|---|
| Codex | Sol 6.2 | Explaining how Firebase Auth and Firestore profile loading fit together in Riverpod, reviewing registration and emulator setup, and drafting a provider test. |

### What was generated and where

| File / function | Member | AI-use level | What the tool produced | What we changed | How we verified it |
|---|---|---|---|---|---|
| `lib/features/auth/presentation/providers/auth_session_provider.dart` | Shalom | 1 Explain only | An explanation of why an Auth UID can arrive before the Firestore profile and how a `StreamProvider` and a UID-keyed `FutureProvider` fit together. | I wrote the providers after tracing the states. A null UID means signed out. A UID with no profile raises `ProfileRequired` so the screen can offer profile completion. | Trace the signed-out, missing-profile, recovered-profile, and sign-out states in `test/features/auth/firebase_session_test.dart`. |
| `lib/features/auth/presentation/firebase_auth_screen.dart` and `lib/features/auth/data/firestore_profile_repository.dart` | Shalom | 2 Review | Feedback on the registration flow I had written, especially what happens when Auth creates an account and the profile write fails. | I kept the created UID so a retry could save the profile for the same account. After a successful save, I invalidated the profile provider. I used a merge write inside a transaction to preserve the original `createdAt` on updates. | With the local emulators and a synthetic account, sign in with a UID that has no profile, complete the profile, and check that the dashboard opens after the save. Review the repository write against its profile rules. |
| `lib/main.dart` and `firebase.json` | Shalom | 1 Explain only | An explanation of why an Android emulator uses `10.0.2.2` to reach services on the development machine. | I wired both Firebase services to the configured emulator host (originally gated by `USE_FIREBASE_EMULATOR`, later switched to `appFlavor == 'development'`) and kept the Auth and Firestore ports aligned with `firebase.json`. | Start the local emulators and check that the same synthetic account appears in Auth and has a matching `users/{uid}` document in Firestore. |
| `test/features/auth/firebase_session_test.dart` | Shalom | 3 Draft and verify | A starter Riverpod test using fake Auth and profile repositories. | I used provider overrides and a fake Auth stream. I added checks for `ProfileRequired`, a fresh profile read after saving, and a cleared session with the saved profile still present after sign-out. | Review the fake implementations against the repository interfaces, then run `flutter test test/features/auth/firebase_session_test.dart` and `flutter analyze --fatal-infos`. |

### Which tasks I did without an assistant first

I decided which data each service should own before asking for help. Firebase Auth handles credentials and supplies the UID. Firestore stores the profile under that UID. I sketched the difference between a signed-out user, a user whose profile is loading, and a signed-in user who still needs to complete their profile. I also documented the shared UID convention in `DECISIONS.md` because the group and contribution work needed to refer to the same accounts.

### Problems found in AI output

- **Navigating before the profile loaded.** The example suggestion sent the user to the dashboard as soon as Auth returned a UID, skipping profile completion for an existing account without a profile document. The screen waits for a loaded `User` before navigating.
- **Retrying the whole registration after a failed save.** The example would call account creation again after the profile write failed. The app keeps the UID from the first attempt and uses it to retry the profile save.

### Individual declaration

| Name | I wrote or reviewed and can explain these files | I entered no passwords, keys or personal data into an AI tool (yes / no) | Signature |
|---|---|---|---|
| Shalom Arbsie | `README.md`, `DECISIONS.md`, `lib/main.dart`, `firebase.json`, `firestore.rules` (profile rules), `lib/features/auth/domain/auth_repository.dart`, `lib/features/auth/domain/profile_repository.dart`, `lib/features/auth/data/firebase_auth_repository.dart`, `lib/features/auth/data/firestore_profile_repository.dart`, `lib/features/auth/presentation/firebase_auth_screen.dart`, `lib/features/auth/presentation/providers/auth_session_provider.dart`, `test/features/auth/firebase_session_test.dart` | yes | Shalom Arbsie |

Date: 12/30/2026

---

## Nebiyu Amare (`Nebiyua`)

In [PR #12](https://github.com/shalomarbsie/ekub_hub/pull/12) (`feat/m2-firestore-equbs-contributions`), I implemented Firestore repositories (`FirestoreEqubRepository`, `FirestoreContributionRepository`), Riverpod live streams (`activeUserProvider`, `StreamProvider` wiring), Dashboard/Equb Details loading/empty/error UI states, `firestore.rules`, and unit/flow tests. I reviewed [PR #11](https://github.com/shalomarbsie/ekub_hub/pull/11) and [PR #13](https://github.com/shalomarbsie/ekub_hub/pull/13).

### Tools used

| Tool | Version / model | Used for |
|---|---|---|
| Antigravity | AI Coding Agent | Inspecting the existing Auth/UID setup, extending repository interfaces, implementing Firestore repositories and `firestore.rules`, wiring Riverpod providers/UI states, and drafting tests. |
| GitHub Copilot | PR Review | Inspecting PR #13 diff against existing payout patterns and security boundaries. |

### What was generated and where

| File / function | Member | AI-use level | What the tool produced | What we changed | How we verified it |
|---|---|---|---|---|---|
| `firestore_equb_repository.dart`, `firestore_contribution_repository.dart`, `equb_repository.dart`, `contribution_repository.dart` | Nebiyu | 3 Draft and verify | Stream methods (`watchUserEqubs`, `watchEqub`, `watchMemberships`, `watchRounds`, `watchContributionsForRound`), atomic `WriteBatch` Equb creation, and Firestore contribution mutations. | Kept `displayName` denormalized on membership docs so `/users/{uid}` stays owner-only; checked compatibility with in-memory repositories and `firebaseAuthEnabledProvider`. | Ran `flutter analyze --fatal-infos` and `flutter test` (`41/41` passed on PR #12). |
| `equb_providers.dart`, `contribution_providers.dart`, `equb_screens.dart` | Nebiyu | 3 Draft and verify | Riverpod `StreamProvider`s and loading/empty/error UI states with `Retry`. | Fixed Riverpod 3 backoff retrying errored streams by adding `retry: (_, _) => null` so error states surface immediately. | Verified loading, empty, and error states in `test/features/equbs/firestore_equb_contribution_flow_test.dart`. |
| `firestore.rules` | Nebiyu | 3 Draft and verify | Security rules for Equbs, memberships, rounds, and contribution declarations. | Following Shalom's PR reviews: restricted full declaration reads (notes) to submitter + organizer, introduced atomic `contribution_statuses/{id}` docs with `getAfter(...)`, added `isRoundOpen(roundId)`, switched pre-write check to `contribution_statuses`, and split `allow get` / `allow list`. | Reviewed rules manually and verified privacy/round/resubmission checks via Dart fake-Firestore tests. Live Firebase Emulator rule verification is noted as a follow-up. |
| `test/features/equbs/firestore_equb_contribution_flow_test.dart` | Nebiyu | 3 Draft and verify | Two-account flow, non-organizer approval blocking, loading/empty/error, split status privacy, and closed-round rejection tests using a fake Firestore double. | Adjusted assertions to match final `allow get` / status-doc behavior. | Ran `flutter analyze --fatal-infos` (no issues) and `flutter test` (`41/41` passing). |
| PR #13 review (`server/lib/src/payout_service.dart`, `router.dart`) | Nebiyu | 2 Review | Copilot diff inspection against payout patterns and security boundaries. | Flagged duplicate current-round draw in `pastDraws` and missing JWT expiry/issuer/audience checks, re-checked follow-up commits, and submitted the GitHub Approve review. | Verified updated PR #13 commits and test output before approving. |

### Problems found in AI output

- **Riverpod 3 automatic stream retries:** Errored `StreamProvider`s retried with backoff, hiding UI error states and causing `pumpAndSettle` timeouts until `retry: (_, _) => null` was added.
- **Overly broad declaration reads & missing-doc `PERMISSION_DENIED`:** Initial rules let any active member read declaration notes, and initial `submitContributionAsync` read `/contributions/{id}` before creation. Fixed by splitting `contribution_statuses/{id}` and checking existence there.

### Individual declaration

| Name | I wrote or reviewed and can explain these files | I entered no passwords, keys or personal data into an AI tool (yes / no) | Signature |
|---|---|---|---|
| Nebiyu Amare | `firestore.rules`, `firestore_equb_repository.dart`, `firestore_contribution_repository.dart`, `equb_repository.dart`, `contribution_repository.dart`, `equb_providers.dart`, `contribution_providers.dart`, `equb_screens.dart`, `test/features/equbs/firestore_equb_contribution_flow_test.dart` | yes | Nebiyu Amare |

Date: 12/30/2026

---

## Yonatan Azmir (`Ezmir12`)

In [PR #14](https://github.com/shalomarbsie/ekub_hub/pull/14) (`feat/m2-drift-equb-cache`), I added account-scoped Drift caching for Equb details, offline fallback and refresh handling in `EqubDetailsScreen`, and persistence/widget tests.

For the final submission I authored [PR #19](https://github.com/shalomarbsie/ekub_hub/pull/19) (`feat/final-qr-and-accessibility`): the real camera QR scanner behind the existing `QrScannerService` interface, handling for every camera-permission outcome (granted, denied, permanently denied, unavailable) with manual invite-code fallback and an Open Settings action, the light/dark themes with accessibility fixes, and the automated accessibility/layout test suite. I also reviewed [PR #16](https://github.com/shalomarbsie/ekub_hub/pull/16) (release foundation, Android flavours, distinct application IDs, signing setup, GitHub Actions on Flutter 3.47.7) and integrated [PR #18](https://github.com/shalomarbsie/ekub_hub/pull/18)'s live Firestore invitations into my branch so scanned codes resolve real invitations.

### Tools used

| Tool | Version / model | Used for |
|---|---|---|
| Google Antigravity | Gemini 4 Hydrogen (Medium) | Explaining Drift/Riverpod behavior, drafting the camera permission client, scanner service/UI, accessibility & layout tests, and resolving the PR #18 merge integration in `join_providers.dart`. |
| Claude | Sonnet 5.6 | Reviewing offline fallback and error-handling edge cases. |

### What was generated and where

| File / function | Member | AI-use level | What the tool produced | What I changed | How I verified it |
|---|---|---|---|---|---|
| `local_equb_database.dart`, `drift_local_equb_cache_repository.dart` | Yonatan Azmir | 3 Draft and verify | Starter Drift tables and transactional cache repository. | Keyed all tables by `(accountId, equbId)`, unified enum parsing, and used batch inserts. | Ran `build_runner` and `drift_local_equb_cache_repository_test.dart`. |
| `equb_cache_providers.dart` | Yonatan Azmir | 2 Review | Review feedback on combining live streams with Drift cache. | Added account-switch guards, skipped caching on status stream errors, and marked write signatures only after save succeeds. | Verified offline/online transitions in `offline_equb_details_test.dart`. |
| `equb_screens.dart`, `equb_providers.dart` (`buildEqubAiSummary`) | Yonatan Azmir | 1 Explain only | Explanation of offline banner/empty states and sharing the summary helper. | Added `Cached snapshot` banner, empty/retry state, status stream invalidation on refresh, and disabled offline actions. | Ran `flutter analyze --fatal-infos`, `flutter test`, and tested on Android. |
| `drift_local_equb_cache_repository_test.dart`, `offline_equb_details_test.dart` | Yonatan Azmir | 3 Draft and verify | Starter SQLite close/reopen and offline widget tests. | Aligned fake repositories and added `round: null` and status-error retry tests. | Ran `flutter analyze --fatal-infos` and `flutter test` (`54/54` passed). |
| `camera_permission_client.dart`, `permission_handler_camera_client.dart`, `camera_qr_scanner_service.dart` | Yonatan Azmir | 3 Draft and verify | Draft permission-state mapping and scanner service skeleton. | Kept the scanner behind the `QrScannerService` interface, mapped all four permission outcomes to distinct results, and treated `MissingPluginException`/`PlatformException` as `unavailable` so tests without a camera never crash. | `test/features/invitations/camera_qr_scanner_service_test.dart` covers granted, denied, permanently denied, unavailable, and platform-exception paths. |
| `qr_scanner_screen.dart`, `join_equb_screen.dart`, `join_providers.dart` | Yonatan Azmir | 2 Review | Review feedback on scanner screen wiring and permission messages. | Added Open Settings for permanently-denied, kept manual 6-character code entry working in every state, cleared stale scan status on resume, and resolved PR 18's live preview lookup (`previewByCodeAsync`) into the scan path without losing the manual-code error states. | `test/join_equb_screen_test.dart` and `test/join_controller_test.dart` (scan success, permission-denied without clearing the manual code, unavailable on scanner exception, invalid code, preview and join-request errors). |
| `main.dart` (themes), `payout_draw_screen.dart`, `equb_screens.dart` (a11y fixes), `test/accessibility_and_layout_test.dart` | Yonatan Azmir | 3 Draft and verify | Starter light/dark `ThemeData` and tap-target/contrast/overflow test scaffolds. | Migrated banners to theme `ColorScheme` tokens, added `MergeSemantics`/`ExcludeSemantics` grouping, semantics labels for icon-only buttons and the draw progress indicator, and the disabled-draw hint text. | Automated suite passes tap-target, labelled-tap-target, and contrast guidelines in light and dark, plus zero overflow at 360 px and 900 px under 2.0x text scale. |

### Which tasks I did without an assistant first

I defined the Drift cache scope (`accountId`, `equbId`, summary, round, roster) from `DECISIONS.md` before coding. I also handled the Git workflow, resolved the `pubspec.yaml` conflict with `main` (PR #13), and tested the offline restart flow on Android. For the final phase I designed the permission-outcome state machine and the manual-fallback/Settings behavior from the assignment wording before asking any assistant to draft code, and I resolved the PR 18 merge conflicts myself.

### Problems found in AI output

- **Wrong provider and import paths.** Initial code watched `contributionStatusesForRoundProvider` instead of `roundContributionStatusesStreamProvider` and used a wrong relative import in `equb_screens.dart` (caught by `flutter analyze`).
- **Unsafe fallback on errors and account switches.** Early logic saved all-`Pending` data when the status stream errored and briefly showed the previous account's cache mid-switch (caught in tests and PR review).
- **Scanner draft dropped the manual invite code on permission denial.** The first generated `scanInvite` overwrote `inviteCode` with an empty string on `permissionDenied`, deleting what the user had typed (caught by `scanInvite surfaces permissionDenied without clearing manual code`).

### Individual declaration

| Name | I wrote or reviewed and can explain these files | I entered no passwords, keys or personal data into an AI tool (yes / no) | Signature |
|---|---|---|---|
| Yonatan Azmir | `local_equb_cache_repository.dart`, `local_equb_database.dart`, `drift_local_equb_cache_repository.dart`, `equb_cache_providers.dart`, `equb_screens.dart`, `drift_local_equb_cache_repository_test.dart`, `offline_equb_details_test.dart`, `qr_scanner_service.dart`, `camera_permission_client.dart`, `permission_handler_camera_client.dart`, `camera_qr_scanner_service.dart`, `qr_scanner_screen.dart`, `join_equb_screen.dart`, `join_providers.dart`, `lib/main.dart`, `payout_draw_screen.dart`, `ACCESSIBILITY.md`, `PRIVACY.md`, `test/accessibility_and_layout_test.dart`, `test/features/invitations/camera_qr_scanner_service_test.dart` | yes | Yonatan Azmir |

Date: 12/30/2026

---

## Yanet Geleta (`yanetgeleta`)

In [PR #13](https://github.com/shalomarbsie/ekub_hub/pull/13) (`feat/m2-shelf-rest-payout`), I built the Dart Shelf REST service (`server/`) and connected `Payout & Draw` to it through a REST repository and DTOs. I reviewed [PR #14](https://github.com/shalomarbsie/ekub_hub/pull/14) and authored [PR #15](https://github.com/shalomarbsie/ekub_hub/pull/15) (Milestone 2 integration and submission docs).

### Tools used

| Tool | Version / model | Used for |
|---|---|---|
| Google Antigravity | Gemini (Neon / Helium) | Explaining unfamiliar Dart Shelf, Firestore REST API, and Riverpod async patterns; helping troubleshoot local setup (Java 25 for Firebase emulators, Android emulator); reviewing PR #14's edge cases; and helping check test boilerplate and submission docs. |

### What was generated and where

| File / function | Member | AI-use level | What the tool produced | What I changed | How we verified it |
|---|---|---|---|---|---|
| `server/lib/src/store.dart` (`FirestoreRestDataStore`) | Yanet | 1 Explain only | Explanation of how the Firestore REST API encodes field types (`stringValue`, `timestampValue`, `integerValue`) and how batch `:commit` writes work without an Admin SDK in Dart. | I aligned the paths to PR #12's actual subcollection layout (`/equbs/{equbId}/memberships`, `rounds`, `contribution_statuses`, `draws`) and kept emulator vs live auth headers separate. | Ran `server/test/payout_server_test.dart` (verifying atomic `:commit` payload and subcollection decoding) and started Shelf against the local Firestore emulator (`/health` returned `200 ok`). |
| `server/lib/src/payout_service.dart` & `server/lib/src/router.dart` | Yanet | 2 Review | Feedback on error status codes (`401`/`403`/`404`/`409`) and how to read a caller UID from a Bearer token in pure Dart. | After Nebiyu's review on PR #13, I excluded the current-round draw from `pastDraws` so it isn't duplicated in both the winner banner and Past Winners, and added `exp`/`aud`/`iss` claim checks in live mode. | Ran `cd server && dart analyze --fatal-infos && dart test` (`8/8` passed), including tests for expired and wrong-project tokens and non-duplicated `pastDraws`. |
| `lib/features/payouts/data/payout_dto.dart`, `rest_payout_repository.dart` | Yanet | 1 Explain only | Explanation of separating JSON DTO parsing from Freezed domain models and using `--dart-define` with `10.0.2.2` on Android. | I defined `PayoutServiceException` (`isRetryable`, `statusCode`) so unreachable/5xx/bad-JSON errors are distinct from validation errors (`403`/`409`). | Ran `test/features/payouts/rest_payout_repository_test.dart` with `MockClient` (`4/4` passed). |
| `lib/features/payouts/presentation/payout_providers.dart`, `payout_draw_screen.dart` | Yanet | 2 Review | Explanation of how to keep M1 in-memory providers working alongside async `FutureProvider` REST state in Riverpod 3 without breaking existing tests. | Wired `useRestPayoutsProvider` to `firebaseAuthEnabledProvider`, added a loading spinner, retryable error card with **Retry**, and `_isRunningDraw` state to prevent double taps. | Ran `flutter test test/features/payouts/payout_test.dart` (loading → error → Retry → Run draw flow) and `flutter analyze --fatal-infos`. |
| `server/test/payout_server_test.dart`, `test/features/payouts/rest_payout_repository_test.dart` | Yanet | 3 Draft and verify | Starter fake-client and Shelf handler test cases. | Updated assertions to match our PR #13 review fixes (no duplicate `pastDraws`, JWT claim checks, `round: null` / empty past winners text). | Ran `dart test` (`8/8`) and `flutter test` (`54/54` after PR #14 merged). |
| `README.md`, `MILESTONE.md`, `RELEASE.md`, `PRIVACY.md`, `ACCESSIBILITY.md` | Yanet | 2 Review | Checklist structure adapted from the course starter templates and formatting of verification output. | Filled in Ekub Hub's exact emulator ports, PR #12 schema notes, `AndroidManifest.xml` permissions (`INTERNET` in debug manifest), PR links, and real command outputs from `main`. | Verified all links, commands, and pasted `flutter pub get`, `flutter analyze --fatal-infos`, and `flutter test --coverage` outputs. |

### Which tasks I did without an assistant first

- Decided the payout endpoint paths (`GET /equbs/{id}/readiness`, `POST /equbs/{id}/draw`, `GET /equbs/{id}/draws`) and reused the eligibility/rotation rules I had already built in Milestone 1 (`PR #7`).
- Chose to keep `InMemoryPayoutRepository` working for demo mode and M1 tests while gating Shelf behind `useRestPayoutsProvider`.
- Manually installed and configured Android Studio, tested the Firebase emulators locally, checked out PR #14 to run `flutter analyze` and `flutter test` before requesting fixes and later approving it, and handled PR review coordination with Nebiyu and Yonatan.

### Problems found in AI output

- **Schema mismatch in `DECISIONS.md` vs PR #12:** Early suggestions followed the drafted top-level collections (`equb_groups`, `cycle_periods`) from `DECISIONS.md`, whereas PR #12 actually implemented subcollections under `/equbs/{equbId}`. I checked the merged Firestore code and matched Shelf to the real schema.
- **Duplicate current-round winner & JWT expiry check:** Caught in Nebiyu's review on PR #13 — `pastDraws` included the current round's winner alongside the banner, and `router.dart` didn't check `exp`/`aud`/`iss`. Both were fixed and covered by tests.
- **Constructor arrow-syntax error in `PayoutService`:** An inline `now ?? () => DateTime.now().toUtc()` initializer failed to compile; fixed by extracting `_defaultNow()`.
- **Java version for `firebase-tools`:** Initial setup instructions installed `openjdk@21`, but `firebase-tools` 16.x requires Java 25+. Switched `~/.zshrc` to Android Studio's bundled OpenJDK 25 and verified the emulators started cleanly.

### Individual declaration

| Name | I wrote or reviewed and can explain these files | I entered no passwords, keys or personal data into an AI tool (yes / no) | Signature |
|---|---|---|---|
| Yanet Geleta | `server/**`, `firestore.rules` (`draws` rule), `lib/features/payouts/**`, `test/features/payouts/**`, `README.md`, `MILESTONE.md`, `AI_USAGE.md`, `RELEASE.md`, `PRIVACY.md`, `ACCESSIBILITY.md`, and reviewed PR #14 (`lib/features/equbs/**`) | yes | Yanet Geleta |

Date: 12/22/2026
