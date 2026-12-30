# AI usage disclosure

**Ekub Hub · Final Submission (`final`)**

*(Milestone 1 and Milestone 2 disclosures are preserved in repository history at tags [`m1`](https://github.com/shalomarbsie/ekub_hub/tree/m1) and [`m2`](https://github.com/shalomarbsie/ekub_hub/tree/m2).)*

---

## Shalom Arbsie (`shalomarbsie`)

In Milestone 2, I updated the project setup and demo instructions in [PR #10](https://github.com/shalomarbsie/ekub_hub/pull/10), added email/password authentication, a Firestore user-profile repository, Riverpod session state, and Firebase Emulator configuration in [PR #11](https://github.com/shalomarbsie/ekub_hub/pull/11) (`feat/m2-firebase-auth`), and reviewed [PR #12](https://github.com/shalomarbsie/ekub_hub/pull/12). For the final submission, I authored [PR #16](https://github.com/shalomarbsie/ekub_hub/pull/16) (`feat/final-release-ci`), setting up Android `development` and `production` flavours with separate application IDs and Firebase configs, launcher icon and splash screen resources, local production release signing, and GitHub Actions CI on Flutter `3.47.7`.

### Tools used

| Tool | Version / model | Used for |
|---|---|---|
| Codex | Sol 6.2 | Explaining how Firebase Auth and Firestore profile loading fit together in Riverpod, reviewing registration and emulator setup, explaining Android Gradle product flavour / release signing syntax and GitHub Actions YAML structure, and drafting repetitive test and CI boilerplate. |

### What was generated and where

| File / function | Member | AI-use level | What the tool produced | What we changed | How we verified it |
|---|---|---|---|---|---|
| `lib/features/auth/presentation/providers/auth_session_provider.dart` | Shalom | 1 Explain only | An explanation of why an Auth UID can arrive before the Firestore profile and how a `StreamProvider` and a UID-keyed `FutureProvider` fit together. | I wrote the providers after tracing the states. A null UID means signed out. A UID with no profile raises `ProfileRequired` so the screen can offer profile completion. | Trace the signed-out, missing-profile, recovered-profile, and sign-out states in `test/features/auth/firebase_session_test.dart`. |
| `lib/features/auth/presentation/firebase_auth_screen.dart` and `lib/features/auth/data/firestore_profile_repository.dart` | Shalom | 2 Review | Feedback on the registration flow I had written, especially what happens when Auth creates an account and the profile write fails. | I kept the created UID so a retry could save the profile for the same account. After a successful save, I invalidated the profile provider. I used a merge write inside a transaction to preserve the original `createdAt` on updates. | With the local emulators and a synthetic account, sign in with a UID that has no profile, complete the profile, and check that the dashboard opens after the save. Review the repository write against its profile rules. |
| `lib/main.dart` and `firebase.json` | Shalom | 1 Explain only | An explanation of why an Android emulator uses `10.0.2.2` to reach services on the development machine, and how Flutter's `appFlavor` selects emulator vs live Firebase at runtime. | I wired both Firebase services to the configured emulator host when `appFlavor == 'development'` and kept the Auth and Firestore ports aligned with `firebase.json`, removing the old shared `lib/firebase_options.dart`. | Start the local emulators and check that the same synthetic account appears in Auth and has a matching `users/{uid}` document in Firestore; also verified a production debug account in live Firebase. |
| `test/features/auth/firebase_session_test.dart` | Shalom | 3 Draft and verify | A starter Riverpod test using fake Auth and profile repositories. | I used provider overrides and a fake Auth stream. I added checks for `ProfileRequired`, a fresh profile read after saving, and a cleared session with the saved profile still present after sign-out. | Review the fake implementations against the repository interfaces, then run `flutter test test/features/auth/firebase_session_test.dart` and `flutter analyze --fatal-infos`. |
| `android/app/build.gradle.kts`, `android/key.properties.example`, `android/app/src/{development,production}/google-services.json`, launcher/splash resources | Shalom | 1 Explain only | Explanation of Kotlin DSL `productFlavors`, `signingConfigs`, and Android 12+ (`values-v31` / `values-night-v31`) splash screen attributes. | Configured `com.ekubhub.app.dev` (`Ekub Hub Dev`) and `com.ekubhub.app` (`Ekub Hub`), added the `validateProductionSigning` pre-build check so missing signing properties fail with a clear message, kept keystore/passwords outside Git, and added the Ekub Hub icon and splash assets. | Verified launcher icon, version `1.0.0 (1)`, and cold-start splash on a Pixel 8 emulator, and ran local Gradle signing checks. |
| `.github/workflows/ci.yml` | Shalom | 3 Draft and verify | Starter GitHub Actions workflow template for Flutter + Dart jobs. | Pinned `FLUTTER_VERSION: '3.47.7'`, configured triggers for PRs to `main`, pushes to `main`, and the `final` tag, added `flutter analyze --fatal-infos`, `flutter test --coverage` with `flutter-coverage` artifact upload, and a separate `server/` job. | Confirmed both `Flutter app` and `Shelf server` jobs passed in GitHub Actions on PR #16 and uploaded `coverage/lcov.info`. |
| `lib/features/payouts/data/rest_payout_repository.dart`, `payout_draw_screen.dart`, `test/features/payouts/*` | Shalom | 2 Review | Feedback on guarding missing or non-HTTPS `SHELF_BASE_URL` in production builds without breaking development emulator defaults. | Enforced HTTPS `SHELF_BASE_URL` for the `production` flavour and displayed a clear configuration message on Payout & Draw when the URL is missing or invalid; updated payout unit and widget tests accordingly. | Ran `flutter analyze --fatal-infos` and `flutter test` (`63/63` passing on PR #16). |

### Which tasks I did without an assistant first

I decided which data each service should own before asking for help (Firebase Auth supplies UIDs; Firestore stores profiles under `users/{uid}`) and documented the shared UID convention in `DECISIONS.md`. For the final phase, I planned the `development` vs `production` Android flavour split, registered both Android app IDs in the Firebase project (`ekub-hub-ab37a`), designed the launcher icon and splash palette, deployed the Firestore rules to the live project, and verified both flavours manually on the Android emulator.

### Problems found in AI output

- **Navigating before the profile loaded.** The example suggestion sent the user to the dashboard as soon as Auth returned a UID, skipping profile completion for an existing account without a profile document. The screen waits for a loaded `User` before navigating.
- **Retrying the whole registration after a failed save.** The example would call account creation again after the profile write failed. The app keeps the UID from the first attempt and uses it to retry the profile save.
- **Silent fallback to debug signing in release Gradle snippet.** An early Kotlin DSL signing example fell back to debug signing when `key.properties` was missing. I replaced it with the explicit `validateProductionSigning` check on `preProductionReleaseBuild` so an unsigned production build fails loudly instead of silently producing a debug-signed APK.

### Individual declaration

| Name | I wrote or reviewed and can explain these files | I entered no passwords, keys or personal data into an AI tool (yes / no) | Signature |
|---|---|---|---|
| Shalom Arbsie | `README.md`, `DECISIONS.md`, `RELEASE.md`, `.github/workflows/ci.yml`, `android/app/build.gradle.kts`, `android/key.properties.example`, `android/app/src/**`, `lib/main.dart`, `firebase.json`, `firestore.rules` (profile rules), `lib/features/auth/**`, `lib/features/payouts/data/rest_payout_repository.dart`, `test/features/auth/firebase_session_test.dart`, `test/features/payouts/**` | yes | Shalom Arbsie |

Date: 12/30/2026

---

## Nebiyu Amare (`Nebiyua`)

In [PR #12](https://github.com/shalomarbsie/ekub_hub/pull/12) (`feat/m2-firestore-equbs-contributions`), I implemented Firestore repositories (`FirestoreEqubRepository`, `FirestoreContributionRepository`), Riverpod live streams (`activeUserProvider`, `StreamProvider` wiring), Dashboard/Equb Details loading/empty/error UI states, `firestore.rules`, and unit/flow tests. I reviewed [PR #11](https://github.com/shalomarbsie/ekub_hub/pull/11) and [PR #13](https://github.com/shalomarbsie/ekub_hub/pull/13). For the final submission, I authored [PR #18](https://github.com/shalomarbsie/ekub_hub/pull/18) (`feat/final-firestore-invitations-tests`), adding direct repository tests (M2 report corrections), live Firestore invitations and pending join requests, Firestore security rules tests, and documentation alignment. I also reviewed and approved [PR #17](https://github.com/shalomarbsie/ekub_hub/pull/17).

### Tools used

| Tool | Version / model | Used for |
|---|---|---|
| Antigravity | AI Coding Agent (Gemini) | Inspecting the existing Auth/UID setup, implementing Firestore repositories, live invitations, and `firestore.rules`, wiring Riverpod providers/UI states, auditing PR #17 and stale M2 docs, and drafting unit and security-rules tests. |
| GitHub Copilot | PR Review | Inspecting PR #13 diff against existing payout patterns and security boundaries. |

### What was generated and where

| File / function | Member | AI-use level | What the tool produced | What we changed | How we verified it |
|---|---|---|---|---|---|
| `firestore_equb_repository.dart`, `firestore_contribution_repository.dart`, `equb_repository.dart`, `contribution_repository.dart` | Nebiyu | 3 Draft and verify | Stream methods (`watchUserEqubs`, `watchEqub`, `watchMemberships`, `watchRounds`, `watchContributionsForRound`), atomic `WriteBatch` Equb creation, and Firestore contribution mutations. | Kept `displayName` denormalized on membership docs so `/users/{uid}` stays owner-only; checked compatibility with in-memory repositories and `firebaseAuthEnabledProvider`. | Ran `flutter analyze --fatal-infos` and `flutter test` (`41/41` passed on PR #12). |
| `equb_providers.dart`, `contribution_providers.dart`, `equb_screens.dart` | Nebiyu | 3 Draft and verify | Riverpod `StreamProvider`s and loading/empty/error UI states with `Retry`. | Fixed Riverpod 3 backoff retrying errored streams by adding `retry: (_, _) => null` so error states surface immediately. | Verified loading, empty, and error states in `test/features/equbs/firestore_equb_contribution_flow_test.dart`. |
| `firestore.rules` | Nebiyu | 3 Draft and verify | Security rules for Equbs, memberships, rounds, contribution declarations, and `/invitations/{inviteCode}` + pending membership join requests. | Following Shalom's PR reviews: restricted full declaration reads (notes) to submitter + organizer, introduced atomic `contribution_statuses/{id}` docs with `getAfter(...)`, added `isRoundOpen(roundId)`, switched pre-write check to `contribution_statuses`, and split `allow get` / `allow list`. | Reviewed rules manually, wrote automated emulator tests in `test/firestore_rules/firestore_rules_test.mjs`, and verified via the Firestore Emulator Suite in PR 5. |
| `test/features/equbs/firestore_equb_contribution_flow_test.dart` | Nebiyu | 3 Draft and verify | Two-account flow, non-organizer approval blocking, loading/empty/error, split status privacy, and closed-round rejection tests using a fake Firestore double. | Adjusted assertions to match final `allow get` / status-doc behavior. | Ran `flutter analyze --fatal-infos` (no issues) and `flutter test`. |
| PR #13 review (`server/lib/src/payout_service.dart`, `router.dart`) | Nebiyu | 2 Review | Copilot diff inspection against payout patterns and security boundaries. | Flagged duplicate current-round draw in `pastDraws` and missing JWT expiry/issuer/audience checks, re-checked follow-up commits, and submitted the GitHub Approve review. | Verified updated PR #13 commits and test output before approving. |
| PR #17 review (`feat/final-hosted-shelf-ai`) | Nebiyu | 2 Review | Read-only code audit across auth (`TokenVerifier`), AI proxy security (`ai_summary_service.dart`), Flutter AI consent/fallback UX, `AI_FEATURE.md`, `PRIVACY.md`, and local dev config (`10.0.2.2` vs `127.0.0.1`). | Verified findings directly against the diff and posted an approval comment with 3 minor non-blocking follow-ups (`PRIVACY.md` stale Milestone 2 lines, `adb reverse` docs in `README.md`, and optional `exp != null` check in `DevTokenVerifier`). | Verified diff, tests, and CI status before approving PR #17. |
| `firestore_invitation_repository.dart`, `join_providers.dart`, `join_equb_screen.dart`, `firestore_equb_repository.dart` (PR #18) | Nebiyu | 3 Draft and verify | Drafted `FirestoreInvitationRepository`, async `JoinController`/`JoinEqubScreen` wiring, atomic `WriteBatch` invite seeding in `createEqubAsync`, `requestMembershipAsync`, and `/invitations/{inviteCode}` + pending membership rules. | Scoped changes strictly to avoid touching `EqubDetailsScreen` or PR #17 files; removed accidentally staged `server/.env` before pushing; fixed denied-roster invite preview (`previewActiveCount` nullable so it shows `Up to N members` instead of `0/N`) and restored the full-group capacity check (`JoinOutcome.equbFull`). | Verified `flutter analyze --fatal-infos` (`No issues found!`) and `flutter test` (`79/79` passed on PR #18). |
| `auth_and_profile_repositories_test.dart`, `firestore_repositories_test.dart`, `test/firestore_rules/firestore_rules_test.mjs`, `MILESTONE.md`, `DECISIONS.md` (PR #18) | Nebiyu | 3 Draft and verify | Direct unit tests for `FirebaseAuthRepository`, `FirestoreProfileRepository`, `FirestoreEqubRepository`, Firestore security rules tests, and stale M2 doc audit. | Confirmed doc fixes matched `RELEASE.md`, `lib/main.dart` (`appFlavor == 'development'`), and `firestore.rules` subcollections; documented the emulator command for running `firestore_rules_test.mjs` (physical Android device testing with `adb reverse` froze an 8 GB RAM workstation, so verification on that machine used static analysis and unit tests). | Ran `flutter analyze --fatal-infos` and `flutter test` (`79/79` passed on PR #18); `firestore_rules_test.mjs` executed against the Firebase Firestore Emulator in PR 5. |

### Problems found in AI output

- **Riverpod 3 automatic stream retries:** Errored `StreamProvider`s retried with backoff, hiding UI error states and causing `pumpAndSettle` timeouts until `retry: (_, _) => null` was added.
- **Overly broad declaration reads & missing-doc `PERMISSION_DENIED`:** Initial rules let any active member read declaration notes, and initial `submitContributionAsync` read `/contributions/{id}` before creation. Fixed by splitting `contribution_statuses/{id}` and checking existence there.
- **Denied-roster invite preview & missing capacity check:** Initial invite preview rendered `0/N` when a prospective member could not read active memberships and omitted the `JoinOutcome.equbFull` check in `requestMembershipAsync`; both were fixed and tested in PR #18.

### Individual declaration

| Name | I wrote or reviewed and can explain these files | I entered no passwords, keys or personal data into an AI tool (yes / no) | Signature |
|---|---|---|---|
| Nebiyu Amare | `firestore.rules`, `firestore_equb_repository.dart`, `firestore_contribution_repository.dart`, `firestore_invitation_repository.dart`, `equb_repository.dart`, `contribution_repository.dart`, `invitation_repository.dart`, `equb_providers.dart`, `contribution_providers.dart`, `join_providers.dart`, `join_equb_screen.dart`, `equb_screens.dart`, `DECISIONS.md`, `test/features/equbs/firestore_equb_contribution_flow_test.dart`, `test/features/equbs/firestore_repositories_test.dart`, `test/features/auth/auth_and_profile_repositories_test.dart`, `test/firestore_rules/firestore_rules_test.mjs`, and reviewed PR #11, PR #13, and PR #17 | yes | Nebiyu Amare |

Date: 12/30/2026

---

## Yonatan Azmir (`Ezmir12`)

In [PR #14](https://github.com/shalomarbsie/ekub_hub/pull/14) (`feat/m2-drift-equb-cache`), I added account-scoped Drift caching for Equb details, offline fallback and refresh handling in `EqubDetailsScreen`, and persistence/widget tests, and I reviewed [PR #15](https://github.com/shalomarbsie/ekub_hub/pull/15). For the final submission, I authored [PR #19](https://github.com/shalomarbsie/ekub_hub/pull/19) (`feat/final-qr-and-accessibility`): the real camera QR scanner behind the existing `QrScannerService` interface, handling for every camera-permission outcome (granted, denied, permanently denied, unavailable) with manual invite-code fallback and an Open Settings action, light and dark themes with accessibility fixes, and the automated accessibility and layout test suite. I also reviewed [PR #16](https://github.com/shalomarbsie/ekub_hub/pull/16) (release foundation, Android flavours, distinct application IDs, signing setup, and GitHub Actions on Flutter 3.47.7).

### Tools used

| Tool | Version / model | Used for |
|---|---|---|
| Google Antigravity | Gemini 4 Hydrogen (Medium) | Explaining Drift/Riverpod behavior, drafting boilerplate for the cache layer, camera permission client, scanner service/UI, light/dark themes, and accessibility & layout tests, and debugging tests. |
| Claude | Sonnet 5.6 | Reviewing offline fallback and error-handling edge cases. |

### What was generated and where

| File / function | Member | AI-use level | What the tool produced | What I changed | How I verified it |
|---|---|---|---|---|---|
| `local_equb_database.dart`, `drift_local_equb_cache_repository.dart` | Yonatan Azmir | 3 Draft and verify | Starter Drift tables and transactional cache repository. | Keyed all tables by `(accountId, equbId)`, unified enum parsing, and used batch inserts. | Ran `build_runner` and `drift_local_equb_cache_repository_test.dart`. |
| `equb_cache_providers.dart` | Yonatan Azmir | 2 Review | Review feedback on combining live streams with Drift cache. | Added account-switch guards, skipped caching on status stream errors, and marked write signatures only after save succeeds. | Verified offline/online transitions in `offline_equb_details_test.dart`. |
| `equb_screens.dart`, `equb_providers.dart` (`buildEqubAiSummary`) | Yonatan Azmir | 1 Explain only | Explanation of offline banner/empty states and sharing the summary helper. | Added `Cached snapshot` banner, empty/retry state, status stream invalidation on refresh, and disabled offline actions. | Ran `flutter analyze --fatal-infos`, `flutter test`, and tested on Android. |
| `drift_local_equb_cache_repository_test.dart`, `offline_equb_details_test.dart` | Yonatan Azmir | 3 Draft and verify | Starter SQLite close/reopen and offline widget tests. | Aligned fake repositories and added `round: null` and status-error retry tests. | Ran `flutter analyze --fatal-infos` and `flutter test` (`54/54` passed). |
| `camera_permission_client.dart`, `permission_handler_camera_client.dart`, `camera_qr_scanner_service.dart` | Yonatan Azmir | 3 Draft and verify | Draft permission-state mapping and scanner service skeleton. | Kept the scanner behind the `QrScannerService` interface, mapped all four permission outcomes to distinct results, and treated `MissingPluginException`/`PlatformException` as `unavailable` so tests without a camera never crash. | `test/features/invitations/camera_qr_scanner_service_test.dart` covers granted, denied, permanently denied, unavailable, and platform-exception paths. |
| `qr_scanner_screen.dart`, `join_equb_screen.dart`, `join_providers.dart` | Yonatan Azmir | 2 Review | Review feedback on scanner screen wiring and permission messages. | Added Open Settings for permanently-denied, kept manual 6-character code entry working in every state, and cleared stale scan status on app resume without losing manual-code error states. | `test/join_equb_screen_test.dart` and `test/join_controller_test.dart` (scan success, permission-denied without clearing the manual code, unavailable on scanner exception, and invalid code). |
| `main.dart` (themes), `payout_draw_screen.dart`, `equb_screens.dart` (a11y fixes), `test/accessibility_and_layout_test.dart` | Yonatan Azmir | 3 Draft and verify | Starter light/dark `ThemeData` and tap-target/contrast/overflow test scaffolds. | Migrated banners to theme `ColorScheme` tokens, added `MergeSemantics`/`ExcludeSemantics` grouping, semantics labels for icon-only buttons and the draw progress indicator, and the disabled-draw hint text. | Automated suite passes tap-target, labelled-tap-target, and contrast guidelines in light and dark, plus zero overflow at 360 px and 900 px under 2.0x text scale. |

### Which tasks I did without an assistant first

I defined the Drift cache scope (`accountId`, `equbId`, summary, round, roster) from `DECISIONS.md` before coding, handled the Git workflow, resolved the `pubspec.yaml` conflict with `main` (PR #13), and tested the offline restart flow on Android. For the final stage, I reviewed [PR #16](https://github.com/shalomarbsie/ekub_hub/pull/16) (release foundation, Android flavours, CI workflow, and local launch setup), defined the permission-outcome state machine and manual-fallback/Settings behavior from the task division before asking an assistant to draft code, resolved PR #18 merge conflicts, and handled the Git workflow myself.

### Problems found in AI output

- **Wrong provider and import paths.** Initial code watched `contributionStatusesForRoundProvider` instead of `roundContributionStatusesStreamProvider` and used a wrong relative import in `equb_screens.dart` (caught by `flutter analyze`).
- **Unsafe fallback on errors and account switches.** Early logic saved all-`Pending` data when the status stream errored and briefly showed the previous account's cache mid-switch (caught in tests and PR review).
- **Scanner draft dropped the manual invite code on permission denial.** The first generated `scanInvite` overwrote `inviteCode` with an empty string on `permissionDenied`, deleting what the user had typed (caught by `scanInvite surfaces permissionDenied without clearing manual code`).

### Individual declaration

| Name | I wrote or reviewed and can explain these files | I entered no passwords, keys or personal data into an AI tool (yes / no) | Signature |
|---|---|---|---|
| Yonatan Azmir | `local_equb_cache_repository.dart`, `local_equb_database.dart`, `drift_local_equb_cache_repository.dart`, `equb_cache_providers.dart`, `equb_screens.dart`, `drift_local_equb_cache_repository_test.dart`, `offline_equb_details_test.dart`, `qr_scanner_service.dart`, `camera_permission_client.dart`, `permission_handler_camera_client.dart`, `camera_qr_scanner_service.dart`, `qr_scanner_screen.dart`, `join_equb_screen.dart`, `join_providers.dart`, `lib/main.dart`, `payout_draw_screen.dart`, `ACCESSIBILITY.md`, `PRIVACY.md`, `USER_TEST.md`, `test/accessibility_and_layout_test.dart`, `test/features/invitations/camera_qr_scanner_service_test.dart`, `test/join_equb_screen_test.dart`, `test/join_controller_test.dart`, and reviewed PR #15 & PR #16 | yes | Yonatan Azmir |

Date: 12/30/2026

---

## Yanet Geleta (`yanetgeleta`)

In [PR #13](https://github.com/shalomarbsie/ekub_hub/pull/13) (`feat/m2-shelf-rest-payout`), I built the Dart Shelf REST service (`server/`) and connected `Payout & Draw` to it through a REST repository and DTOs. I reviewed [PR #14](https://github.com/shalomarbsie/ekub_hub/pull/14) and authored [PR #15](https://github.com/shalomarbsie/ekub_hub/pull/15) (Milestone 2 integration and submission docs). For the final submission, I authored [PR #17](https://github.com/shalomarbsie/ekub_hub/pull/17) (`feat/final-hosted-shelf-ai`), deploying Shelf over HTTPS on Render, adding production Firebase ID-token verification, building the Shelf-to-Gemini rules & schedule assistant with explicit consent and fallback handling, and writing `AI_FEATURE.md` plus the AI privacy disclosures in `PRIVACY.md`. I reviewed and approved [PR #19](https://github.com/shalomarbsie/ekub_hub/pull/19) (`feat/final-qr-and-accessibility`) and assembled the final verification, screenshots, release build, and submission docs in the final PR.

### Tools used

| Tool | Version / model | Used for |
|---|---|---|
| Google Antigravity | Gemini (Neon / Helium) | Explaining unfamiliar Dart Shelf, Firestore REST API, Riverpod async/lifecycle, Docker/Render deployment, and Firebase Identity Toolkit token-verification concepts; helping troubleshoot local setup and emulator errors; drafting repetitive test boilerplate and doc table templates; and double-checking PR review edge cases. |

### What was generated and where

| File / function | Member | AI-use level | What the tool produced | What I changed | How we verified it |
|---|---|---|---|---|---|
| `server/lib/src/store.dart` (`FirestoreRestDataStore`) | Yanet | 1 Explain only | Explanation of how the Firestore REST API encodes field types (`stringValue`, `timestampValue`, `integerValue`), how batch `:commit` writes work without an Admin SDK in Dart, and why unreachable-host `SocketException`s were turning into `500`s. | I aligned the paths to PR #12's actual subcollection layout (`/equbs/{equbId}/memberships`, `rounds`, `contribution_statuses`, `draws`), kept emulator vs live auth headers separate, and later wrapped HTTP calls so unreachable Firestore returns `503 store_error`. | Ran `server/test/payout_server_test.dart` (verifying atomic `:commit` payload, subcollection decoding, and `503` handling) and tested Shelf against the local Firestore emulator and hosted Render URL. |
| `server/lib/src/payout_service.dart` & `server/lib/src/router.dart` | Yanet | 2 Review | Feedback on error status codes (`401`/`403`/`404`/`409`) and how to read a caller UID from a Bearer token in pure Dart. | After Nebiyu's review on PR #13, I excluded the current-round draw from `pastDraws` so it isn't duplicated in both the winner banner and Past Winners, and added `exp`/`aud`/`iss` claim checks in live mode. | Ran `cd server && dart analyze --fatal-infos && dart test`, including tests for expired and wrong-project tokens and non-duplicated `pastDraws`. |
| `lib/features/payouts/data/payout_dto.dart`, `rest_payout_repository.dart` | Yanet | 1 Explain only | Explanation of separating JSON DTO parsing from Freezed domain models, using `--dart-define` with `10.0.2.2` on Android, and catching `FirebaseAuthException` when a cached emulator refresh token expires. | I defined `PayoutServiceException` (`isRetryable`, `statusCode`) so unreachable/5xx/bad-JSON errors are distinct from validation errors (`403`/`409`), and surfaced a clear sign-in-again message when ID token refresh fails. | Ran `test/features/payouts/rest_payout_repository_test.dart` with `MockClient` and verified the session-expired path on the Android emulator. |
| `lib/features/payouts/presentation/payout_providers.dart`, `payout_draw_screen.dart` | Yanet | 2 Review | Explanation of how to keep M1 in-memory providers working alongside async `FutureProvider` REST state in Riverpod 3, and why a non-autoDispose provider kept stale `0 of 1` readiness after approving a contribution. | Wired `useRestPayoutsProvider` to `firebaseAuthEnabledProvider`, added a loading spinner, retryable error card with **Retry**, `_isRunningDraw` double-tap guard, switched `payoutReadinessAsyncProvider` to `autoDispose.family`, and added an explicit Refresh icon button. | Ran `flutter test test/features/payouts/payout_test.dart` and manually verified on Android that approving a contribution updates readiness on Payout & Draw. |
| `server/Dockerfile`, `render.yaml`, `server/lib/src/token_verifier.dart`, `server/bin/server.dart` | Yanet | 1 Explain only | Explanation of multi-stage Dart Docker builds for Render (`PORT` env var) and verifying Firebase ID tokens server-side via Firebase Auth `accounts:lookup` without needing a service-account Admin SDK. | Configured Render deployment with environment variables (keeping `GEMINI_API_KEY` and `FIREBASE_WEB_API_KEY` outside Git via `.env.example` and `.gitignore`), enforced verified tokens in production mode, and kept local emulator shortcuts gated to dev/test flags. | Deployed Shelf to Render (`https://ekub-hub-shelf.onrender.com`), verified `GET /health` (`{"status":"ok","mode":"production","aiConfigured":true}`), and ran `server/test/ai_and_auth_server_test.dart`. |
| `server/lib/src/ai_summary_service.dart`, `lib/features/ai_summary/**`, `lib/features/equbs/presentation/equb_screens.dart` | Yanet | 2 Review | Explanation of calling the Gemini `generateContent` REST endpoint from Shelf and structuring the Flutter service interface, consent sheet, and advisory/fallback states. | Built `AiSummaryService`, `RestAiSummaryService`, `FakeAiSummaryService`, and `AiRulesAssistantCard` so only approved rules and schedule fields are sent after explicit user consent, advice is clearly labeled, and timeouts/refusals/unusable replies/offline states fall back cleanly. Updated the default model to `gemini-3.5-flash-lite` after testing live responses. | Tested live summaries and failure/offline flows on the Android emulator and ran `rest_ai_summary_service_test.dart` and `ai_rules_assistant_widget_test.dart`. |
| `server/test/payout_server_test.dart`, `server/test/ai_and_auth_server_test.dart`, `test/features/payouts/rest_payout_repository_test.dart`, `test/features/ai_summary/**` | Yanet | 3 Draft and verify | Starter fake-client, Shelf handler, and widget test scaffolds for repetitive error/consent test matrices. | Edited assertions to match our exact domain models, HTTP status codes (`401`/`403`/`503`/`504`), consent opt-in checks, refusal/malformed-response handling, and PR review fixes. | Ran `cd server && dart analyze --fatal-infos && dart test` and `flutter analyze --fatal-infos && flutter test` (all passing locally and in GitHub Actions). |
| `README.md`, `MILESTONE.md`, `RELEASE.md`, `PRIVACY.md`, `ACCESSIBILITY.md`, `AI_FEATURE.md`, `docs/screenshots/*` | Yanet | 2 Review | Checklist structure, Mermaid architecture diagram syntax, and markdown table formatting for the course documentation templates. | Wrote Ekub Hub's exact emulator ports, Render/Shelf env setup, AI feature boundaries, exact data-sent vs never-sent list in `AI_FEATURE.md` and `PRIVACY.md`, PR links, screenshots, and real verification command outputs. | Reviewed every file against the actual codebase and verified all links, commands, and checks cleanly. |

### Which tasks I did without an assistant first

- Decided the payout and AI endpoint paths (`GET /equbs/{id}/readiness`, `POST /equbs/{id}/draw`, `GET /equbs/{id}/draws`, `POST /equbs/{id}/ai-summary`) and reused the eligibility/rotation rules I had already built in Milestone 1 (`PR #7`).
- Chose to keep `InMemoryPayoutRepository` and `FakeAiSummaryService` working for demo mode and widget tests while gating real network calls behind environment/provider flags.
- Decided the exact rule and schedule fields allowed in the AI summary prompt (excluding member emails, UIDs, payment notes, and private account details) and designed the explicit consent flow before sending any data to Gemini.
- Set up Render and local `.env` secrets manually (never committing keys), ran end-to-end Android emulator tests for payouts, AI summaries, and offline mode, and checked out [PR #14](https://github.com/shalomarbsie/ekub_hub/pull/14) and [PR #19](https://github.com/shalomarbsie/ekub_hub/pull/19) locally to run `flutter analyze` and `flutter test` before approving them.

### Problems found in AI output

- **Schema mismatch in `DECISIONS.md` vs PR #12:** Early suggestions followed the drafted top-level collections (`equb_groups`, `cycle_periods`) from `DECISIONS.md`, whereas PR #12 actually implemented subcollections under `/equbs/{equbId}`. I checked the merged Firestore code and matched Shelf to the real schema.
- **Duplicate current-round winner & JWT expiry check:** Caught in Nebiyu's review on PR #13 — `pastDraws` included the current round's winner alongside the banner, and `router.dart` didn't check `exp`/`aud`/`iss`. Both were fixed and covered by tests.
- **Constructor arrow-syntax error in `PayoutService`:** An inline `now ?? () => DateTime.now().toUtc()` initializer failed to compile; fixed by extracting `_defaultNow()`.
- **Java version for `firebase-tools`:** Initial setup instructions installed `openjdk@21`, but `firebase-tools` 16.x requires Java 25+. Switched `~/.zshrc` to Android Studio's bundled OpenJDK 25 and verified the emulators started cleanly.
- **Deprecated Gemini model name (`404 NOT_FOUND`):** The first Gemini proxy draft defaulted to `gemini-2.5-flash-lite`, which returned `404` when tested live with my API key. I tested against the live endpoint, added upstream error logging, and switched the default to `gemini-3.5-flash-lite`.
- **Stale readiness cache & unhandled network errors:** During manual Android emulator testing, `Payout & Draw` kept showing `0 of 1` after approving a contribution because `payoutReadinessAsyncProvider` wasn't `autoDispose`, and stopping the Firestore emulator produced an unhandled `500` instead of `503`. Fixed both and added tests for them.

### Individual declaration

| Name | I wrote or reviewed and can explain these files | I entered no passwords, keys or personal data into an AI tool (yes / no) | Signature |
|---|---|---|---|
| Yanet Geleta | `server/**`, `render.yaml`, `.env.example`, `firestore.rules` (`draws` rule), `lib/features/payouts/**`, `lib/features/ai_summary/**`, `lib/features/equbs/presentation/equb_screens.dart` (AI summary integration), `test/features/payouts/**`, `test/features/ai_summary/**`, `AI_FEATURE.md`, `PRIVACY.md`, `README.md`, `MILESTONE.md`, `AI_USAGE.md`, `RELEASE.md`, `ACCESSIBILITY.md`, `docs/screenshots/**`, and reviewed PR #14 & PR #19 | yes | Yanet Geleta |

Date: 12/31/2026
