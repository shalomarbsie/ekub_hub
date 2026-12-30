# Ekub Hub decisions

## Milestone 2 — Firebase Auth and Firestore

**Status:** Implemented (aligned with PR #12, PR #13, and live invitations)

**Owners:** Shalom owns Firebase Auth, session state, profile storage, and emulator setup. Nebiyu owns group, membership, round, contribution, and invitation repositories and rules.

### Identity and document IDs

- Firebase Auth `uid` is the domain `User.id` and the document ID in `users/{uid}`. `Membership.userId`, `EqubGroup.organizerId`, and `ContributionRecord.reviewerId` also use Firebase UIDs.
- In Firestore, membership documents are keyed by `{uid}` under `/equbs/{equbId}/memberships/{uid}`, so `Membership.id` matches the member's `uid` within that Equb. `ContributionRecord.memberId` and `CyclePeriod.winnerMemberId` store that membership ID.
- Contribution documents use `{roundId}_{memberId}` under `/equbs/{equbId}/contributions/{contributionId}` and `/equbs/{equbId}/contribution_statuses/{contributionId}`. This gives each membership one declaration per round and enables atomic `getAfter(...)` consistency checks.
- Invitation documents live at top-level `/invitations/{inviteCode}` (keyed by the 6-character uppercase invite code) so prospective members can preview an invite before joining.
- Organizer permissions come from an active organizer membership (`status == "active"`, `role == "organizer"`) in the relevant Equb. A new account starts with zero memberships.

### Example Firestore documents

These examples use synthetic IDs and show the member’s record just after submission. `Timestamp(...)` represents a Firestore timestamp. The repository mapper reads each domain model’s `id` from its document ID.

```text
users/uid-member-example
  fullName: "Demo Member"
  email: "member@example.test"
  phone: "+251 000 000 002"
  createdAt: Timestamp("2026-12-17T09:00:00Z")

equbs/equb-merchant
  title: "Merchant Equb"
  description: "Weekly contribution declarations."
  contributionAmount: 2000
  frequency: "weekly"
  memberLimit: 10
  organizerId: "uid-organizer-example"
  memberUids: ["uid-organizer-example", "uid-member-example"]
  createdAt: Timestamp("2026-12-17T09:00:00Z")

equbs/equb-merchant/memberships/uid-organizer-example
  equbId: "equb-merchant"
  userId: "uid-organizer-example"
  displayName: "Demo Organizer"
  role: "organizer"
  status: "active"
  joinedAt: Timestamp("2026-12-17T09:00:00Z")

equbs/equb-merchant/memberships/uid-member-example
  equbId: "equb-merchant"
  userId: "uid-member-example"
  displayName: "Demo Member"
  role: "member"
  status: "active"
  joinedAt: Timestamp("2026-12-17T09:05:00Z")

equbs/equb-merchant/rounds/round-01
  equbId: "equb-merchant"
  periodNumber: 1
  deadline: Timestamp("2026-12-24T09:00:00Z")
  status: "open"
  winnerMemberId: null

equbs/equb-merchant/contributions/round-01_uid-member-example
  equbId: "equb-merchant"
  cyclePeriodId: "round-01"
  memberId: "uid-member-example"
  declaredAmount: 2000
  note: "Handed cash to the organizer."
  status: "pending"
  submittedAt: Timestamp("2026-12-17T10:00:00Z")
  reviewerId: null
  reviewedAt: null
  rejectionReason: null

equbs/equb-merchant/contribution_statuses/round-01_uid-member-example
  equbId: "equb-merchant"
  cyclePeriodId: "round-01"
  memberId: "uid-member-example"
  declaredAmount: 2000
  status: "pending"
  submittedAt: Timestamp("2026-12-17T10:00:00Z")
  reviewerId: null
  reviewedAt: null

invitations/EKUB01
  equbId: "equb-merchant"
  inviteCode: "EKUB01"
  qrPayload: "ekubhub://join?code=EKUB01"
  equbTitle: "Merchant Equb"
  equbDescription: "Weekly contribution declarations."
  contributionAmount: 2000
  frequency: "weekly"
  memberLimit: 10
```

### Queries, access, and writes

- **Dashboard** queries `/equbs` where `memberUids` contains the signed-in UID. **Equb Details** reads group-scoped subcollections (`memberships`, `rounds`, `contribution_statuses`, and `draws`).
- Users can read and update their own profile. Roster entries use the membership’s `displayName`. The submitter and active organizer can read a declaration’s full record (`contributions`). Active group members can read roster-safe status documents (`contribution_statuses`, no `note` or `rejectionReason`). A roster entry with no status document displays **Not submitted**.
- Creating an Equb writes the group, the creator’s organizer membership, Round 1, and its invitation document in one atomic `WriteBatch`. Submission requires an active membership and an open round. Approve and reject require the group’s active organizer and a pending record. Rejection requires a reason.
- Write the declaration and its status document together on submission, review, and resubmission. Rules reject a status write that disagrees with the corresponding declaration after the write (`getAfter(...)`). `submitContributionAsync` checks existence via the member-readable `contribution_statuses` document. A rejected declaration returns to `pending` under the same document ID when resubmitted.

[Firestore query rules](https://firebase.google.com/docs/firestore/security/rules-query) · [Atomic writes and rule validation](https://firebase.google.com/docs/firestore/manage-data/transactions#data_validation_for_atomic_operations)

### Repository and provider contracts

The live adapters map Firebase values to domain models. Tests can supply fakes through provider overrides. `EqubRoundKey` stays `({String equbId, String roundId})`.

| Owner | Provider or call | Value from `ref.watch` |
|---|---|---|
| Shalom | `authRepositoryProvider` | `AuthRepository` |
| Shalom | `profileRepositoryProvider` | `ProfileRepository` |
| Shalom | `authSessionProvider` | `AsyncValue<User?>` |
| Shalom | `activeUserProvider` | `User?` (switches between `authSessionProvider` and demo `sessionProvider`) |
| Nebiyu | `equbRepositoryProvider` | `EqubRepository` |
| Nebiyu | `contributionRepositoryProvider` | `ContributionRepository` |
| Nebiyu | `invitationRepositoryProvider` | `InvitationRepository` |
| Nebiyu | `dashboardEqubsAsyncProvider` | `AsyncValue<List<EqubGroup>>` |
| Nebiyu | `equbStreamProvider(equbId)` | `AsyncValue<EqubGroup?>` |
| Nebiyu | `currentMembershipProvider(equbId)` | `Membership?` |
| Nebiyu | `equbMembershipsStreamProvider(equbId)` | `AsyncValue<List<Membership>>` |
| Nebiyu | `equbRoundsStreamProvider(equbId)` | `AsyncValue<List<CyclePeriod>>` |
| Nebiyu | `roundContributionStatusesStreamProvider(EqubRoundKey)` | `AsyncValue<List<ContributionRecord>>` (roster-safe, no notes) |
| Nebiyu | `memberContributionStreamProvider(...)` | `AsyncValue<ContributionRecord?>` for the signed-in member |
| Nebiyu | `roundContributionsStreamProvider(EqubRoundKey)` | `AsyncValue<List<ContributionRecord>>` for the organizer |

- `AuthRepository` exposes `watchAuthUid() → Stream<String?>` and asynchronous `register`, `signIn`, and `signOut`. `ProfileRepository` exposes `getByUid(uid) → Future<User?>` and `upsertOwnProfile(profile) → Future<void>`.
- `authSessionProvider` is loading while Auth restores the session and the profile loads. `AsyncData(null)` means signed out. A missing profile for an authenticated UID sends the user to complete their profile. A failed profile read offers retry.
- Live Firestore repositories expose stream read methods alongside async write methods (`createEqubAsync`, `requestMembershipAsync`, `submitContributionAsync`, `approveContributionAsync`, `rejectContributionAsync`, `findByCodeAsync`, `createInvitationAsync`). Live screens handle loading, empty, and error states with `retry: (_, _) => null` on stream providers so errors surface immediately.
- The existing synchronous demo methods remain on the interfaces so unit tests and demo mode stay compatible. Live Firestore providers read `activeUserProvider`.

### Shared emulator fixture and acceptance test

Use the team’s agreed Firebase project ID for both emulators and the app. Auth runs on **9099**, Firestore on **8081**, and the Emulator UI on **4000**. Shalom provides the two test accounts and startup instructions. Nebiyu seeds Merchant Equb with an open round and memberships using those accounts’ actual emulator UIDs.

Start with the organizer’s declaration approved and the member’s unsubmitted. The shared test is **member signs in and submits → organizer signs in and approves → member signs in and sees the approved roster status**. Also verify that a regular member cannot approve a declaration or read another member’s declaration note.

---

## Final Submission — Hosted Shelf, AI Proxy, Camera QR & Flavours

**Status:** Implemented (PR #16, PR #17, PR #18, PR #19)

- **Android build flavours (`development` vs `production`):** `development` (`com.ekubhub.app.dev`, **Ekub Hub Dev**) points at local Auth (`9099`), Firestore (`8081`), and Shelf (`http://10.0.2.2:8080`). `production` (`com.ekubhub.app`, **Ekub Hub**) points at live Firebase (`ekub-hub-ab37a`) and requires an explicit HTTPS `SHELF_BASE_URL` (`https://ekub-hub-shelf.onrender.com`).
- **Production Shelf token verification:** Deployed via `server/Dockerfile` and `render.yaml` on Render. In production mode, `FirebaseRestTokenVerifier` verifies Bearer ID tokens against Google Firebase Auth's `accounts:lookup` endpoint (`FIREBASE_WEB_API_KEY` server-only) and rejects `X-User-Id` shortcuts, which remain restricted to local emulator and test modes.
- **AI Rules & Schedule Assistant:** Exposed behind `AiSummaryService` (`RestAiSummaryService` / `FakeAiSummaryService`) and `POST /equbs/{equbId}/ai-summary` on Shelf. The client asks for explicit user consent before sending only allowlisted group rules and round schedule fields (no member PII); Shelf proxies requests to Google's Gemini API (`gemini-3.5-flash-lite`) using a server-only `GEMINI_API_KEY` and enforces a strict PII rejection check (`400 pii_not_allowed`).
- **Camera QR scanner & permissions:** Real scanning (`mobile_scanner` + `permission_handler`) sits behind `QrScannerService` and `CameraPermissionClient` so tests run without camera hardware and all permission outcomes (`granted`, `denied`, `permanentlyDenied`, `unavailable`) keep manual invite-code entry working.
