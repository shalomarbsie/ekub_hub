# Privacy policy and data safety — Ekub Hub

First pass completed for **Milestone 2 (`m2`)**. Every row reflects what the Milestone 2 code actually stores or transmits. Re-verify before Final Submission when camera QR scanning and the AI rules summary proxy are added.

## Privacy policy

1. **Who we are.** Ekub Hub is an educational rotating-savings coordination app built by Shalom Arbsie, Nebiyu Amare, Yonatan Azmir, and Yanet Geleta (repo: [shalomarbsie/ekub_hub](https://github.com/shalomarbsie/ekub_hub)). For questions, contact any team member listed in `project.yaml`.
2. **What the app collects.**
   - Account credentials: your email address and password (handled by Firebase Authentication; passwords are never stored in Firestore or the local app database).
   - Profile details: your full name, email address, phone number, and account creation timestamp.
   - Equb participation records: group titles, descriptions, contribution amounts, cycle frequency, member limits, round deadlines, membership roles/statuses, contribution declarations (declared amount, optional reference note, timestamps, approval/rejection status, reviewer ID, rejection reason), and payout draw results.
   - Ekub Hub **does not** collect bank account credentials, Telebirr PINs, or payment transfers — it only records member-declared contribution statuses.
3. **Why.** To authenticate your account, show your Equbs and round rosters, let organizers review contribution declarations, verify payout readiness, run unbiased random draws, and keep an offline snapshot of Equb details you opened.
4. **Where it is stored, and who can see it.**
   - **Firebase Authentication & Cloud Firestore (`ekub-hub-ab37a`):**
     - `users/{uid}` is readable and editable **only by you**.
     - `equbs/{equbId}`, `memberships`, `rounds`, `contribution_statuses`, and `draws` are readable only by **active members of that Equb**.
     - Full `contributions/{docId}` declarations (including your optional payment note) are readable **only by you (the submitter) and the Equb's active organizer**.
   - **Shelf REST backend (`server/`):** Reads shared Equb, membership, round, contribution status, and draw records to compute readiness and record draws. It does **not** store personal notes or keep a separate database when running against Firestore.
   - **On your phone only (Drift SQLite database `ekub_hub_cache`):** Stores your last viewed Equb summary, round, and roster, strictly scoped by `(accountId, equbId)` so another account signing in on the same phone cannot view your cached snapshot.
5. **What leaves the phone without being stored.**
   - When you open **Payout & Draw** or tap **Run draw**, your Firebase ID token and Equb/round IDs are sent to the Shelf REST service to authenticate the request.
   - When you tap **Summarize rules with AI** on **Equb Details** and confirm the consent dialog, **only** non-sensitive group settings (group title, rules description, contribution amount, cycle frequency, member limit, and current round schedule) are sent to Ekub Hub's Shelf server on Render, which forwards them to Google's Gemini API (`gemini-3.5-flash-lite`) to generate an informational summary and does not store them. Member names, emails, phone numbers, user IDs, and contribution notes are never sent. See `AI_FEATURE.md` for full details.
6. **How to delete it.** There is no in-app account deletion or cache-clearing button yet in Milestone 2. During Milestone 2, test data runs primarily on local emulators (which reset when stopped); for live Firebase data, contact a team member listed in `project.yaml` to remove your Auth account and Firestore records. You can clear the local offline cache via Android app storage settings.
7. **Changes.** Updates to this policy are committed to `PRIVACY.md` in the repository before each milestone or release tag.

## Data-safety table

"Collected" means the data leaves the phone.

| Data | Collected? | Why | Shared with a third party? | Optional for the user? | Encrypted in transit? | Can the user delete it? | Where in the code |
|---|---|---|---|---|---|---|---|
| Email address & password | Yes | Account registration, sign-in, session restore | Processed by Google Firebase Auth | No (required for accounts) | Yes (TLS on live Firebase; localhost HTTP in local emulator only) | By team request / emulator reset (in-app delete planned) | `lib/features/auth/data/firebase_auth_repository.dart` |
| Full name, email, phone (`users/{uid}`) | Yes | Profile identity and membership display name | Stored in Google Cloud Firestore | No | Yes (TLS on live Firebase) | By team request / emulator reset | `lib/features/auth/data/firestore_profile_repository.dart`, `firestore.rules` |
| Equb group details, rounds, memberships | Yes | Coordinate savings groups and rosters | Stored in Google Cloud Firestore; read by project Shelf service | No (when using a group) | Yes on live Firebase/HTTPS; HTTP in local dev emulator | No in-app delete yet | `lib/features/equbs/data/firestore_equb_repository.dart`, `server/lib/src/store.dart` |
| Contribution declaration amount & status | Yes | Track payment declarations and check payout readiness | Stored in Google Cloud Firestore; status read by Shelf service | No (when declaring) | Yes on live Firebase/HTTPS; HTTP in local dev emulator | No (ledger auditability; rejected records can be resubmitted) | `lib/features/contributions/data/firestore_contribution_repository.dart` |
| Contribution reference note | Yes | Help the organizer verify a declared payment | Stored in Google Cloud Firestore (owner + organizer only) | Yes (optional field) | Yes (TLS on live Firebase) | No (only submitter and organizer can read) | `lib/features/contributions/data/firestore_contribution_repository.dart`, `firestore.rules` |
| Payout draw history & winner ID | Yes | Record transparent random draw results | Stored in Google Cloud Firestore; written by Shelf service | No (when draw runs) | Yes on live Firebase/HTTPS; HTTP in local dev emulator | No (immutable ledger) | `server/lib/src/store.dart`, `lib/features/payouts/data/rest_payout_repository.dart` |
| Firebase ID token (JWT) | Yes | Authenticate Shelf REST requests | Sent to project Shelf service, verified with Google Firebase Auth (`accounts:lookup`), & forwarded to Firestore | No | Yes on HTTPS (production); HTTP in local dev emulator only | Expires automatically; cleared on sign-out | `lib/features/payouts/data/rest_payout_repository.dart`, `lib/features/ai_summary/data/rest_ai_summary_service.dart`, `server/lib/src/token_verifier.dart` |
| Equb rules & schedule text (for AI summary) | Yes (only on explicit user consent) | Generate plain-language informational summary of group rules and round schedule | Sent to Ekub Hub's Shelf server on Render and proxied to Google's Gemini API (no PII included) | Yes (opt-in button + consent dialog; local summary works offline) | Yes (HTTPS in production; localhost HTTP in local emulator only) | Not stored by Shelf or retained by Ekub Hub | `lib/features/ai_summary/domain/ai_summary_models.dart`, `lib/features/ai_summary/data/rest_ai_summary_service.dart`, `server/lib/src/ai_summary_service.dart` |

**Stays on the phone (not collected):**
- Cached Equb summary, active/latest round, roster entries, and `cachedAt` timestamp stored in Drift SQLite (`ekub_hub_cache`), strictly partitioned by `(accountId, equbId)` (`lib/features/equbs/data/local_equb_database.dart`, `drift_local_equb_cache_repository.dart`).
- In-memory demo fixtures used when running automated tests or demo mode (`lib/core/demo/demo_ids.dart`).

## Permissions and why each is needed

| Permission (from `AndroidManifest.xml`) | Used for | Data it gives the app |
|---|---|---|
| `android.permission.INTERNET` (`android/app/src/main/AndroidManifest.xml`) | Connect to Firebase Auth, Cloud Firestore, and the Shelf REST service | Network responses from the app's own backend services |
| `android.permission.CAMERA` (`android:required="false"` for camera hardware) | Scanning Equb invitation QR codes (`mobile_scanner`) | Frames are processed on the device to read the QR payload text only; no photos or video are saved or uploaded |
