# Final Submission Report — Ekub Hub (`final`)

*(Milestone 1 and Milestone 2 reports are preserved in repository history at tags [`m1`](https://github.com/shalomarbsie/ekub_hub/tree/m1) and [`m2`](https://github.com/shalomarbsie/ekub_hub/tree/m2).)*

---

## What Is Done

- **Android Release Foundation, Flavours & CI ([PR #16](https://github.com/shalomarbsie/ekub_hub/pull/16)):**
  - Configured `development` (`com.ekubhub.app.dev`, **Ekub Hub Dev**, local Auth/Firestore emulators + local Shelf) and `production` (`com.ekubhub.app`, **Ekub Hub**, live Firebase `ekub-hub-ab37a` + HTTPS `SHELF_BASE_URL`) flavours with matching `google-services.json` files.
  - Added launcher icon, Android 12+ splash screen resources, version `1.0.0 (1)`, and dedicated production release signing (`android/key.properties` kept outside Git with a `validateProductionSigning` pre-build guard).
  - Added `.github/workflows/ci.yml` on Flutter `3.47.7` running strict analysis, tests, coverage upload (`flutter-coverage`), and Shelf server checks on PRs, pushes to `main`, and the `final` tag.
- **Hosted Shelf REST Service & AI Rules Assistant ([PR #17](https://github.com/shalomarbsie/ekub_hub/pull/17)):**
  - Deployed the Dart Shelf service over HTTPS on Render (`https://ekub-hub-shelf.onrender.com`, verified `GET /health` → `200 OK`, `{"status":"ok","mode":"production","aiConfigured":true}`) via `server/Dockerfile` and `render.yaml`.
  - Added production Firebase ID-token verification (`FirebaseRestTokenVerifier` via Google Firebase Auth `accounts:lookup`), confining `X-User-Id` shortcuts strictly to local/test mode.
  - Built the **AI Rules & Schedule Assistant** behind `AiSummaryService` (`RestAiSummaryService` / `FakeAiSummaryService`) and Shelf's `POST /equbs/{equbId}/ai-summary` Gemini proxy (`gemini-3.5-flash-lite`, `GEMINI_API_KEY` server-only), with explicit user consent, strict non-PII allowlist + server PII rejection (`400 pii_not_allowed`), inline "AI-generated advice" disclosure, failure handling (timeout, refusal, unusable output, offline fallback), `AI_FEATURE.md`, and updated `PRIVACY.md`.
- **M2 Report Corrections, Live Firestore Invitations & Security Rules Tests ([PR #18](https://github.com/shalomarbsie/ekub_hub/pull/18)):**
  - **M2 Report Correction #1:** Added direct unit tests with success and failure cases for `FirebaseAuthRepository`, `FirestoreProfileRepository`, and `FirestoreEqubRepository` in `test/features/auth/auth_and_profile_repositories_test.dart` and `test/features/equbs/firestore_repositories_test.dart`.
  - **M2 Report Correction #2:** Linked and expanded direct Drift local cache persistence & failure-case evidence in `test/features/equbs/drift_local_equb_cache_repository_test.dart` and `test/features/equbs/offline_equb_details_test.dart`.
  - Wired live Firestore invitations (`/invitations/{inviteCode}`) and pending membership join requests (`requestMembershipAsync`) with capacity, duplicate, and invalid/expired invite handling, plus automated Firestore Security Rules tests (`test/firestore_rules/firestore_rules_test.mjs`) verified against the Firebase Firestore Emulator (`6/6` passing).
- **Real Camera QR Scanner, Permissions, Light/Dark Themes & Accessibility ([PR #19](https://github.com/shalomarbsie/ekub_hub/pull/19)):**
  - Implemented `CameraQrScannerService` (`mobile_scanner` + `permission_handler`) behind `QrScannerService` and `CameraPermissionClient`, handling granted, denied, permanently denied (**Open Settings**), cancelled, and unavailable states while preserving manually entered invite codes.
  - Added Material 3 light and dark `ColorScheme.fromSeed` themes in `lib/main.dart`, migrated status banners to theme tokens, fixed narrow-screen / `2.0x` large-text layout issues (`_CachedBannerCard` Refresh stacking, `MergeSemantics` / `ExcludeSemantics`, disabled draw hint, icon tooltips), added automated tap-target/label/contrast/overflow tests (`test/accessibility_and_layout_test.dart`), and updated `ACCESSIBILITY.md` and `USER_TEST.md`.
- **Final Verification, Screenshots, Release Build & Documentation (Final Submission PR):**
  - Verified all automated suites (`112/112` Flutter tests at **67.7%** line coverage, `14/14` Shelf server tests, `6/6` Firestore Emulator rules tests, `0` analyzer issues), pinned `permission_handler: ^12.0.1` so Android release builds succeed cleanly against Android SDK 36 (`compileSdk 36`), verified the live Render endpoint (`https://ekub-hub-shelf.onrender.com/health`), built and verified the signed obfuscated production APK (`76.8 MB`, verified with `apksigner`), captured real app screenshots in `docs/screenshots/`, and finalized `README.md`, `MILESTONE.md`, `AI_USAGE.md`, `PRIVACY.md`, `RELEASE.md`, and `DECISIONS.md`.

---

## Who Did What (All Milestones & Final Submission)

| Member | Authored PRs | Reviewed PRs |
|---|---|---|
| **Shalom Arbsie** (`shalomarbsie`) | [PR #1](https://github.com/shalomarbsie/ekub_hub/pull/1), [PR #2](https://github.com/shalomarbsie/ekub_hub/pull/2), [PR #9](https://github.com/shalomarbsie/ekub_hub/pull/9) (M1); [PR #10](https://github.com/shalomarbsie/ekub_hub/pull/10), [PR #11](https://github.com/shalomarbsie/ekub_hub/pull/11) (M2 Firebase Auth & emulators); [PR #16](https://github.com/shalomarbsie/ekub_hub/pull/16) (Final flavours, signing, icon/splash & CI) | [PR #5](https://github.com/shalomarbsie/ekub_hub/pull/5), [PR #8](https://github.com/shalomarbsie/ekub_hub/pull/8) (M1); [PR #12](https://github.com/shalomarbsie/ekub_hub/pull/12) (M2 Firestore equbs, contributions & rules) |
| **Nebiyu Amare** (`Nebiyua`) | [PR #3](https://github.com/shalomarbsie/ekub_hub/pull/3), [PR #4](https://github.com/shalomarbsie/ekub_hub/pull/4) (M1); [PR #12](https://github.com/shalomarbsie/ekub_hub/pull/12) (M2 Firestore equbs, contributions & rules); [PR #18](https://github.com/shalomarbsie/ekub_hub/pull/18) (Final M2 correction repo tests, live invitations & Firestore rules tests) | [PR #1](https://github.com/shalomarbsie/ekub_hub/pull/1) (M1); [PR #11](https://github.com/shalomarbsie/ekub_hub/pull/11), [PR #13](https://github.com/shalomarbsie/ekub_hub/pull/13) (M2); [PR #17](https://github.com/shalomarbsie/ekub_hub/pull/17) (Final hosted Shelf & AI rules assistant) |
| **Yonatan Azmir** (`Ezmir12`) | [PR #6](https://github.com/shalomarbsie/ekub_hub/pull/6), [PR #8](https://github.com/shalomarbsie/ekub_hub/pull/8) (M1); [PR #14](https://github.com/shalomarbsie/ekub_hub/pull/14) (M2 Drift local cache & offline Equb Details); [PR #19](https://github.com/shalomarbsie/ekub_hub/pull/19) (Final camera QR scanner, permissions, light/dark themes & accessibility) | [PR #2](https://github.com/shalomarbsie/ekub_hub/pull/2), [PR #4](https://github.com/shalomarbsie/ekub_hub/pull/4) (M1); [PR #15](https://github.com/shalomarbsie/ekub_hub/pull/15) (M2); [PR #16](https://github.com/shalomarbsie/ekub_hub/pull/16) (Final release foundation & CI) |
| **Yanet Geleta** (`yanetgeleta`) | [PR #5](https://github.com/shalomarbsie/ekub_hub/pull/5), [PR #7](https://github.com/shalomarbsie/ekub_hub/pull/7) (M1); [PR #13](https://github.com/shalomarbsie/ekub_hub/pull/13), [PR #15](https://github.com/shalomarbsie/ekub_hub/pull/15) (M2 Shelf REST payout service & submission docs); [PR #17](https://github.com/shalomarbsie/ekub_hub/pull/17) (Final hosted Shelf on Render, Firebase token verification & AI rules assistant); Final submission PR (verification, screenshots, release APK & docs) | [PR #3](https://github.com/shalomarbsie/ekub_hub/pull/3), [PR #6](https://github.com/shalomarbsie/ekub_hub/pull/6) (M1); [PR #14](https://github.com/shalomarbsie/ekub_hub/pull/14) (M2 Drift cache); [PR #19](https://github.com/shalomarbsie/ekub_hub/pull/19) (Final camera QR & accessibility) |

---

## Group Self-Score (Final Submission Rubric)

| Rubric Area | Self-Score | Evidence |
|---|---|---|
| **Core Features & End-to-End Flows** | Full | All Equb workflows—Auth/profile recovery, atomic Equb creation, camera QR + manual invite join, live contribution declaration/review, hosted Shelf payout readiness/draw/history, Drift offline cache, and AI rules summary—are wired behind domain interfaces and verified end-to-end. |
| **Architecture, State & Data Layer** | Full | Feature-sliced domain/data/presentation layers separate Firebase Auth/Firestore, hosted Shelf REST (`https://ekub-hub-shelf.onrender.com`), Drift SQLite cache, Gemini AI proxy, and camera QR behind Riverpod 3 providers and explicit security rules (`firestore.rules`). |
| **Testing, Static Analysis & Coverage (≥ 60%)** | Full | `flutter analyze --fatal-infos` and `server/` `dart analyze --fatal-infos` pass with zero issues; `112/112` Flutter tests (**67.7%** line coverage, including direct M2-correction repository tests), `14/14` Shelf server tests, and `6/6` Firestore Emulator security-rules tests all pass. |
| **Platform Hardware, Permissions & Accessibility** | Full | Real `mobile_scanner` QR scanning handles granted, denied, permanently denied (**Open Settings**), and unavailable states with preserved manual fallback, while light/dark themes, semantic labels, and `360 px`/`900 px` `2.0x` large-text layouts pass `test/accessibility_and_layout_test.dart` (`ACCESSIBILITY.md`). |
| **AI Feature Design, Safety & Privacy** | Full | The AI Rules & Schedule Assistant keeps `GEMINI_API_KEY` server-side on Render, sends only allowlisted non-PII group rules after explicit user consent, labels output as advice, handles slow/refused/unusable/offline failures gracefully, and is fully documented in `AI_FEATURE.md` and `PRIVACY.md`. |
| **Release Engineering, CI & Documentation** | Full | Distinct `development`/`production` Android flavours, launcher icon/splash, local production keystore signing (kept outside Git), signed obfuscated production APK, green GitHub Actions CI on Flutter `3.47.7`, and complete `README.md` (with screenshots & architecture diagram), `RELEASE.md`, `DECISIONS.md`, `USER_TEST.md`, and `AI_USAGE.md` are all in place. |

---

## Known Notes / Follow-Ups
- **Local SDK note:** Local commands below were executed on **Flutter `3.47.9` / Dart `3.13.7`** (matching `sdk: ^3.13.5`); GitHub Actions CI verifies every PR, `main`, and tag `final` on exact **Flutter `3.47.7`**.
- **Live physical-device TalkBack & external user test:** Automated accessibility guidelines (tap targets, labels, light/dark contrast, and `2.0x` text scale at `360 px` and `900 px`) pass in `test/accessibility_and_layout_test.dart`, and the two pilot usability issues found during preparation were fixed in PR #19 (`USER_TEST.md`, `ACCESSIBILITY.md`); a physical-device TalkBack swipe pass remains noted in `ACCESSIBILITY.md`.

---

## Verification Output (`main` commit `af627f8` + final docs)

### 1. Flutter App (`flutter pub get`, `flutter analyze --fatal-infos`, `flutter test --coverage`)

```text
$ flutter pub get
Resolving dependencies...
Got dependencies!

$ flutter analyze --fatal-infos
Analyzing ekub_hub...
No issues found! (ran in 3.2s)

$ flutter test --coverage
00:00 +0: loading test/accessibility_and_layout_test.dart
...
00:17 +111: test/join_equb_screen_test.dart: async live-invite flow: scans valid code, handles invalid/notFound, and submits join request
00:17 +112: All tests passed!
```

### 2. Coverage Summary (`coverage/lcov.info` — Target ≥ 60%)

```text
TOTAL: 3024/4470 lines (67.7%)
  lib/core: 57/62 (91.9%)
  lib/features/ai_summary: 240/304 (78.9%)
  lib/features/auth: 142/253 (56.1%)
  lib/features/contributions: 620/761 (81.5%)
  lib/features/equbs: 1079/1995 (54.1%)
  lib/features/invitations: 323/458 (70.5%)
  lib/features/payouts: 555/621 (89.4%)
  lib/main.dart: 8/16 (50.0%)
```

### 3. Shelf REST Server (`server/`) & Hosted Render Health Check

```text
$ cd server && dart pub get && dart analyze --fatal-infos && dart test
Got dependencies!
Analyzing server...
No issues found!
00:00 +0: loading test/ai_and_auth_server_test.dart
...
00:00 +13: test/ai_and_auth_server_test.dart: POST /equbs/{id}/ai-summary (Shelf-to-Gemini proxy) returns 503 store_error instead of 500 when Firestore is unreachable
00:00 +14: All tests passed!

$ curl -i https://ekub-hub-shelf.onrender.com/health
HTTP/2 200
content-type: application/json; charset=utf-8
{"status":"ok","mode":"production","aiConfigured":true}
```

### 4. Firestore Security Rules Emulator Suite (`test/firestore_rules/firestore_rules_test.mjs`)

```text
$ firebase emulators:exec --only firestore --project ekub-hub-ab37a \
    "node --test test/firestore_rules/firestore_rules_test.mjs"
▶ /invitations/{inviteCode}
  ✔ allows get for signed-in users and denies unauthenticated get
  ✔ denies list for signed-in users
  ✔ allows create only by the organizer
✔ /invitations/{inviteCode}
▶ /equbs/{equbId}/memberships/{uid} pending join requests
  ✔ allows pending member creation with a valid matching invite code
  ✔ denies creation with missing, nonexistent, or mismatched invite code
  ✔ denies self-assigning active status or organizer role
✔ /equbs/{equbId}/memberships/{uid} pending join requests
ℹ tests 6
ℹ suites 2
ℹ pass 6
ℹ fail 0
✔  Script exited successfully (code 0)
```
