# Ekub Hub decisions

## Milestone 2 — Firebase Auth and Firestore

**Status:** Proposed for Nebiyu’s review

**Owners:** Shalom owns Firebase Auth, session state, profile storage, and emulator setup. Nebiyu owns group, membership, round, and contribution repositories and rules.

### Identity and document IDs

- Firebase Auth `uid` is the domain `User.id` and the document ID in `users/{uid}`. `Membership.userId`, `EqubGroup.organizerId`, and `ContributionRecord.reviewerId` also use Firebase UIDs.
- `ContributionRecord.memberId` and `CyclePeriod.winnerMemberId` use **membership IDs**.
- Use `{equbId}__{uid}` for a membership document ID and `{roundId}__{membershipId}` for a contribution document ID. This gives each account one membership per Equb and each membership one declaration per round.
- Use globally unique Equb and round IDs. Organizer permissions come from an active organizer membership in the relevant Equb. A new account starts with zero memberships.

### Example Firestore documents

These examples use synthetic IDs and show the member’s record just after submission. `Timestamp(...)` represents a Firestore timestamp. The repository mapper reads each domain model’s `id` from its document ID.

```text
users/uid-member-example
  fullName: "Demo Member"
  email: "member@example.test"
  phone: "+251 000 000 002"
  createdAt: Timestamp("2026-12-17T09:00:00Z")

equb_groups/equb-merchant
  title: "Merchant Equb"
  description: "Weekly contribution declarations."
  contributionAmount: 2000
  frequency: "weekly"
  memberLimit: 10
  organizerId: "uid-organizer-example"
  createdAt: Timestamp("2026-12-17T09:00:00Z")

memberships/equb-merchant__uid-organizer-example
  equbId: "equb-merchant"
  userId: "uid-organizer-example"
  displayName: "Demo Organizer"
  role: "organizer"
  status: "active"
  joinedAt: Timestamp("2026-12-17T09:00:00Z")

memberships/equb-merchant__uid-member-example
  equbId: "equb-merchant"
  userId: "uid-member-example"
  displayName: "Demo Member"
  role: "member"
  status: "active"
  joinedAt: Timestamp("2026-12-17T09:05:00Z")

cycle_periods/round-merchant-03
  equbId: "equb-merchant"
  periodNumber: 3
  deadline: Timestamp("2026-12-18T18:00:00Z")
  status: "open"
  winnerMemberId: null

contribution_records/round-merchant-03__equb-merchant__uid-member-example
  equbId: "equb-merchant"
  cyclePeriodId: "round-merchant-03"
  memberId: "equb-merchant__uid-member-example"
  declaredAmount: 2000
  note: "Handed cash to the organizer."
  status: "pending"
  submittedAt: Timestamp("2026-12-17T10:00:00Z")
  reviewerId: null
  reviewedAt: null
  rejectionReason: null

contribution_statuses/round-merchant-03__equb-merchant__uid-member-example
  equbId: "equb-merchant"
  cyclePeriodId: "round-merchant-03"
  memberId: "equb-merchant__uid-member-example"
  status: "pending"
```

### Queries, access, and writes

- **Dashboard** queries active memberships with `userId` equal to the signed-in UID, then loads those Equb documents by ID. **Equb Details** uses group-scoped queries for the roster and round data.
- Users can read and update their own profile. Roster entries use the membership’s `displayName`. The submitter and active organizer can read a declaration’s full record. Active group members can read the status document. A roster entry with no status document displays **Not submitted**.
- Creating an Equb writes the group, the creator’s organizer membership, and Round 1 in one atomic operation. Submission requires an active membership and an open round. Approve and reject require the group’s active organizer and a pending record. Rejection requires a reason.
- Write the declaration and its status document together on submission, review, and resubmission. Rules must reject a status write that disagrees with the corresponding declaration after the write. A rejected declaration returns to `pending` under the same document ID when resubmitted.

[Firestore query rules](https://firebase.google.com/docs/firestore/security/rules-query) · [Atomic writes and rule validation](https://firebase.google.com/docs/firestore/manage-data/transactions#data_validation_for_atomic_operations)

### Repository and provider contracts

The live adapters map Firebase values to domain models. Tests can supply fakes through provider overrides. `EqubRoundKey` stays `({String equbId, String roundId})`.

| Owner | Provider or call | Value from `ref.watch` |
|---|---|---|
| Shalom | `authRepositoryProvider` | `AuthRepository` |
| Shalom | `profileRepositoryProvider` | `ProfileRepository` |
| Shalom | `authSessionProvider` | `AsyncValue<User?>` |
| Nebiyu | `equbRepositoryProvider` | `EqubRepository` |
| Nebiyu | `contributionRepositoryProvider` | `ContributionRepository` |
| Nebiyu | `dashboardEqubsProvider` | `AsyncValue<List<EqubGroup>>` |
| Nebiyu | `equbProvider(equbId)` | `AsyncValue<EqubGroup?>` |
| Nebiyu | `currentMembershipProvider(equbId)` | `AsyncValue<Membership?>` |
| Nebiyu | `membershipsForEqubProvider(equbId)` | `AsyncValue<List<Membership>>` |
| Nebiyu | `activeRoundProvider(equbId)` | `AsyncValue<CyclePeriod?>` |
| Nebiyu | `roundProvider(EqubRoundKey)` | `AsyncValue<CyclePeriod?>` |
| Nebiyu | `roundContributionStatusesProvider(EqubRoundKey)` | `AsyncValue<Map<String, ContributionStatus>>`, keyed by membership ID |
| Nebiyu | `myRoundContributionProvider(EqubRoundKey)` | `AsyncValue<ContributionRecord?>` for the signed-in member |
| Nebiyu | `reviewQueueProvider(EqubRoundKey)` | `AsyncValue<List<ContributionRecord>>` for the organizer |

- `AuthRepository` exposes `watchAuthUid() → Stream<String?>` and asynchronous `register`, `signIn`, and `signOut`. `ProfileRepository` exposes `getByUid(uid) → Future<User?>` and `upsertOwnProfile(profile) → Future<void>`.
- `authSessionProvider` is loading while Auth restores the session and the profile loads. `AsyncData(null)` means signed out. A missing profile for an authenticated UID sends the user to complete their profile. A failed profile read offers retry.
- Equb and contribution read methods return streams. `createEqub` returns `Future<EqubGroup>`. `submitContribution`, `approveContribution`, and `rejectContribution` return `Future<ContributionRecord>`. Live screens handle loading, empty, and error states.
- The existing synchronous demo providers can support tests during the migration. Live Firestore providers read `authSessionProvider`.

### Shared emulator fixture and acceptance test

Use the team’s agreed Firebase project ID for both emulators and the app. Auth runs on **9099**, Firestore on **8081**, and the Emulator UI on **4000**. Shalom provides the two test accounts and startup instructions. Nebiyu seeds Merchant Equb with an open round and memberships using those accounts’ actual emulator UIDs.

Start with the organizer’s declaration approved and the member’s unsubmitted. The shared test is **member signs in and submits → organizer signs in and approves → member signs in and sees the approved roster status**. Also verify that a regular member cannot approve a declaration or read another member’s declaration note.