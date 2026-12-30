import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:ekub_hub/features/auth/domain/auth_repository.dart';
import 'package:ekub_hub/features/auth/domain/profile_repository.dart';
import 'package:ekub_hub/features/auth/domain/user.dart';
import 'package:ekub_hub/features/auth/presentation/providers/auth_session_provider.dart';
import 'package:ekub_hub/features/contributions/data/firestore_contribution_repository.dart';
import 'package:ekub_hub/features/contributions/domain/contribution_record.dart';
import 'package:ekub_hub/features/contributions/domain/contribution_repository.dart';
import 'package:ekub_hub/features/contributions/presentation/contribution_providers.dart';
import 'package:ekub_hub/features/equbs/data/in_memory_equb_repository.dart';
import 'package:ekub_hub/features/equbs/domain/cycle_period.dart';
import 'package:ekub_hub/features/equbs/domain/equb_group.dart';
import 'package:ekub_hub/features/equbs/domain/equb_repository.dart';
import 'package:ekub_hub/features/equbs/domain/equb_roster_entry.dart'
    as roster;
import 'package:ekub_hub/features/equbs/domain/membership.dart';
import 'package:ekub_hub/features/equbs/presentation/equb_screens.dart';
import 'package:ekub_hub/features/equbs/presentation/providers/equb_providers.dart';
import 'package:ekub_hub/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Firebase Auth + live stream Equb & Contribution flows', () {
    const organizerUid = 'uid-organizer';
    const memberUid = 'uid-member';

    late _FakeAuthRepository auth;
    late _FakeProfileRepository profiles;
    late InMemoryEqubRepository equbs;
    late _LiveContributionRepository contributions;

    setUp(() {
      auth = _FakeAuthRepository();
      profiles = _FakeProfileRepository({
        organizerUid: User(
          id: organizerUid,
          fullName: 'Abebe Organizer',
          email: 'organizer@example.test',
          phone: '+251900000001',
          createdAt: DateTime.utc(2026, 12, 20),
        ),
        memberUid: User(
          id: memberUid,
          fullName: 'Kebede Member',
          email: 'member@example.test',
          phone: '+251900000002',
          createdAt: DateTime.utc(2026, 12, 20),
        ),
      });
      equbs = InMemoryEqubRepository();
      contributions = _LiveContributionRepository();
    });

    tearDown(() async {
      await auth.dispose();
      await contributions.dispose();
    });

    List<dynamic> buildOverrides({
      EqubRepository? equbRepo,
      ContributionRepository? contribRepo,
    }) {
      return [
        firebaseAuthEnabledProvider.overrideWithValue(true),
        authRepositoryProvider.overrideWithValue(auth),
        profileRepositoryProvider.overrideWithValue(profiles),
        equbRepositoryProvider.overrideWithValue(equbRepo ?? equbs),
        contributionRepositoryProvider.overrideWithValue(
          contribRepo ?? contributions,
        ),
      ];
    }

    testWidgets(
      'Full two-account member submit -> organizer approval -> live member status update',
      (tester) async {
        final createdGroup = await equbs.createEqubAsync(
          title: 'Live Firestore Equb',
          contributionAmount: 2000,
          frequency: EqubFrequency.weekly,
          memberLimit: 6,
          organizerId: organizerUid,
          startDate: DateTime.utc(2026, 12, 21),
        );
        equbs.addMembership(
          Membership(
            id: memberUid,
            equbId: createdGroup.id,
            userId: memberUid,
            role: MembershipRole.member,
            status: MembershipStatus.active,
            joinedAt: DateTime.utc(2026, 12, 21),
          ),
        );
        // Ensure roster displays profile names in fake mode via accountRepository or displayName
        final round = equbs.roundsForEqub(createdGroup.id).first;

        final container = ProviderContainer(
          overrides: [
            firebaseAuthEnabledProvider.overrideWithValue(true),
            authRepositoryProvider.overrideWithValue(auth),
            profileRepositoryProvider.overrideWithValue(profiles),
            equbRepositoryProvider.overrideWithValue(
              _NamedEqubRepository(equbs, profiles),
            ),
            contributionRepositoryProvider.overrideWithValue(contributions),
          ],
        );
        addTearDown(container.dispose);

        // 1. Member signs in and submits a contribution declaration.
        await auth.signIn(
          email: 'member@example.test',
          password: 'test-password',
        );
        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: const EqubHubApp(),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Live Firestore Equb'), findsOneWidget);
        await tester.tap(find.text('Live Firestore Equb'));
        await tester.pumpAndSettle();

        expect(find.text('Equb Details'), findsOneWidget);
        expect(find.text('Kebede Member'), findsOneWidget);
        expect(find.text('Contribution Review'), findsNothing);

        await tester.tap(find.text('Contribution Submission'));
        await tester.pumpAndSettle();

        final sendBtn = find.byKey(const ValueKey('send-for-review-button'));
        await tester.ensureVisible(sendBtn);
        await tester.tap(sendBtn);
        await tester.pumpAndSettle();

        expect(find.text('Pending review'), findsOneWidget);
        expect(find.text('Submitted (Pending review)'), findsOneWidget);

        // 2. Member signs out, Organizer signs in and approves the declaration.
        await tester.tap(find.byType(DrawerButton));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Sign out'));
        await tester.pumpAndSettle();

        await auth.signIn(
          email: 'organizer@example.test',
          password: 'test-password',
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text('Live Firestore Equb'));
        await tester.pumpAndSettle();

        final reviewTile = find.text('Contribution Review');
        await tester.ensureVisible(reviewTile);
        await tester.tap(reviewTile);
        await tester.pumpAndSettle();

        final pendingRecord = contributions
            .getContributionsForRound(
              equbId: createdGroup.id,
              cyclePeriodId: round.id,
            )
            .single;
        expect(pendingRecord.status, ContributionStatus.pending);

        final approveBtn = find.byKey(
          ValueKey('approve-btn-${pendingRecord.id}'),
        );
        await tester.ensureVisible(approveBtn);
        await tester.tap(approveBtn);
        await tester.pumpAndSettle();

        // 3. Navigate back to Equb Details: Kebede Member is now Paid live!
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();

        expect(find.text('Equb Details'), findsOneWidget);
        expect(find.text('Paid'), findsOneWidget);

        // 4. Member signs back in and sees Approved status live.
        await tester.tap(find.byType(DrawerButton));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Sign out'));
        await tester.pumpAndSettle();

        await auth.signIn(
          email: 'member@example.test',
          password: 'test-password',
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text('Live Firestore Equb'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Contribution Submission'));
        await tester.pumpAndSettle();

        expect(find.text('Approved'), findsOneWidget);
        expect(find.text('Approved for this round'), findsOneWidget);
      },
    );

    test(
      'Regular member cannot approve a contribution declaration',
      () async {
        final createdGroup = await equbs.createEqubAsync(
          title: 'Authz Equb',
          contributionAmount: 1000,
          frequency: EqubFrequency.weekly,
          memberLimit: 5,
          organizerId: organizerUid,
          startDate: DateTime.utc(2026, 12, 21),
        );
        equbs.addMembership(
          Membership(
            id: memberUid,
            equbId: createdGroup.id,
            userId: memberUid,
            role: MembershipRole.member,
            status: MembershipStatus.active,
            joinedAt: DateTime.utc(2026, 12, 21),
          ),
        );
        final round = equbs.roundsForEqub(createdGroup.id).first;

        final container = ProviderContainer(
          overrides: [
            firebaseAuthEnabledProvider.overrideWithValue(true),
            authRepositoryProvider.overrideWithValue(auth),
            profileRepositoryProvider.overrideWithValue(profiles),
            equbRepositoryProvider.overrideWithValue(equbs),
            contributionRepositoryProvider.overrideWithValue(contributions),
          ],
        );
        addTearDown(container.dispose);

        container.listen(authSessionProvider, (_, _) {});
        container.listen(
          equbMembershipsStreamProvider(createdGroup.id),
          (_, _) {},
        );
        container.listen(equbRoundsStreamProvider(createdGroup.id), (_, _) {});

        await auth.signIn(
          email: 'member@example.test',
          password: 'test-password',
        );
        await container.pump();
        await container.read(profileByUidProvider(memberUid).future);
        await container.read(
          equbMembershipsStreamProvider(createdGroup.id).future,
        );
        await container.read(equbRoundsStreamProvider(createdGroup.id).future);

        final submitted = await container
            .read(contributionsProvider.notifier)
            .submitContributionForCurrentUserAsync(
              equbId: createdGroup.id,
              roundId: round.id,
              declaredAmount: 1000,
            );

        expect(
          () => container
              .read(contributionsProvider.notifier)
              .approveContributionAsync(
                equbId: createdGroup.id,
                contributionId: submitted.id,
              ),
          throwsA(
            isA<ContributionValidationException>().having(
              (e) => e.message,
              'message',
              'Only an active organizer of this Equb can review contributions.',
            ),
          ),
        );

        final stored = contributions
            .getContributionsForRound(
              equbId: createdGroup.id,
              cyclePeriodId: round.id,
            )
            .single;
        expect(stored.status, ContributionStatus.pending);
      },
    );

    testWidgets(
      'Dashboard handles loading, empty, and error states explicitly',
      (tester) async {
        final controller = StreamController<List<EqubGroup>>.broadcast();
        addTearDown(controller.close);

        await auth.signIn(
          email: 'member@example.test',
          password: 'test-password',
        );

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              ...buildOverrides(),
              dashboardEqubsAsyncProvider.overrideWith(
                (ref) => controller.stream,
              ),
            ],
            child: const MaterialApp(home: Scaffold(body: DashboardScreen())),
          ),
        );
        await tester.pump();

        expect(find.byType(CircularProgressIndicator), findsOneWidget);

        controller.add(const []);
        await tester.pump();
        await tester.pump();
        expect(find.text('No Equbs yet'), findsOneWidget);

        controller.addError(Exception('Network offline'));
        await tester.pumpAndSettle();
        expect(find.text('Could not load Equbs'), findsOneWidget);
        expect(find.text('Retry'), findsOneWidget);
      },
    );

    testWidgets(
      'EqubDetailsScreen handles loading and error states explicitly',
      (tester) async {
        final controller = StreamController<EqubGroup?>.broadcast();
        addTearDown(controller.close);

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              ...buildOverrides(),
              equbStreamProvider('equb-1').overrideWith(
                (ref) => controller.stream,
              ),
            ],
            child: const MaterialApp(
              home: Scaffold(body: EqubDetailsScreen(equbId: 'equb-1')),
            ),
          ),
        );
        await tester.pump();

        expect(find.byType(CircularProgressIndicator), findsOneWidget);

        controller.addError(StateError('Firestore unavailable'));
        await tester.pumpAndSettle();
        expect(find.text('Could not load Equb details'), findsOneWidget);
        expect(find.text('Retry'), findsOneWidget);
      },
    );

    test(
      'Split status collection hides private notes from roster while keeping them for submitter and organizer',
      () async {
        final createdGroup = await equbs.createEqubAsync(
          title: 'Private Note Equb',
          contributionAmount: 1500,
          frequency: EqubFrequency.weekly,
          memberLimit: 5,
          organizerId: organizerUid,
          startDate: DateTime.utc(2026, 12, 21),
        );
        equbs.addMembership(
          Membership(
            id: memberUid,
            equbId: createdGroup.id,
            userId: memberUid,
            role: MembershipRole.member,
            status: MembershipStatus.active,
            joinedAt: DateTime.utc(2026, 12, 21),
          ),
        );
        final round = equbs.roundsForEqub(createdGroup.id).first;

        final container = ProviderContainer(
          overrides: [
            firebaseAuthEnabledProvider.overrideWithValue(true),
            authRepositoryProvider.overrideWithValue(auth),
            profileRepositoryProvider.overrideWithValue(profiles),
            equbRepositoryProvider.overrideWithValue(equbs),
            contributionRepositoryProvider.overrideWithValue(contributions),
          ],
        );
        addTearDown(container.dispose);

        container.listen(authSessionProvider, (_, _) {});
        container.listen(
          equbMembershipsStreamProvider(createdGroup.id),
          (_, _) {},
        );
        container.listen(equbRoundsStreamProvider(createdGroup.id), (_, _) {});
        container.listen(
          roundContributionStatusesStreamProvider((
            equbId: createdGroup.id,
            roundId: round.id,
          )),
          (_, _) {},
        );
        container.listen(
          memberContributionStreamProvider((
            equbId: createdGroup.id,
            roundId: round.id,
            memberId: memberUid,
          )),
          (_, _) {},
        );

        await auth.signIn(
          email: 'member@example.test',
          password: 'test-password',
        );
        await container.pump();
        await container.read(profileByUidProvider(memberUid).future);
        await container.read(
          equbMembershipsStreamProvider(createdGroup.id).future,
        );
        await container.read(equbRoundsStreamProvider(createdGroup.id).future);

        await container
            .read(contributionsProvider.notifier)
            .submitContributionForCurrentUserAsync(
              equbId: createdGroup.id,
              roundId: round.id,
              declaredAmount: 1500,
              note: 'Private Telebirr ref #9988',
            );
        await container.pump();

        // Roster-safe status stream must NOT expose the private note.
        final statuses = container.read(
          contributionStatusesForRoundProvider((
            equbId: createdGroup.id,
            roundId: round.id,
          )),
        );
        expect(statuses, hasLength(1));
        expect(statuses.single.status, ContributionStatus.pending);
        expect(statuses.single.note, isNull);
        expect(statuses.single.rejectionReason, isNull);

        // Submitter's own contribution stream still includes their private note.
        final ownRecord = container.read(
          memberEqubRoundContributionProvider((
            equbId: createdGroup.id,
            roundId: round.id,
            memberId: memberUid,
          )),
        );
        expect(ownRecord?.note, 'Private Telebirr ref #9988');
        // Regular member never triggered the organizer-only full-round stream.
        expect(contributions.fullRoundWatchCount, 0);
      },
    );

    test(
      'Submitting to a closed or missing round is rejected without writing records',
      () async {
        equbs.addMembership(
          Membership(
            id: memberUid,
            equbId: 'equb-family',
            userId: memberUid,
            role: MembershipRole.member,
            status: MembershipStatus.active,
            joinedAt: DateTime.utc(2026, 12, 21),
          ),
        );
        // Family Equb has only a completed round (DemoIds.familyRoundId).
        final container = ProviderContainer(
          overrides: [
            firebaseAuthEnabledProvider.overrideWithValue(true),
            authRepositoryProvider.overrideWithValue(auth),
            profileRepositoryProvider.overrideWithValue(profiles),
            equbRepositoryProvider.overrideWithValue(equbs),
            contributionRepositoryProvider.overrideWithValue(contributions),
          ],
        );
        addTearDown(container.dispose);

        container.listen(authSessionProvider, (_, _) {});
        container.listen(equbMembershipsStreamProvider('equb-family'), (_, _) {});
        container.listen(equbRoundsStreamProvider('equb-family'), (_, _) {});

        await auth.signIn(
          email: 'member@example.test',
          password: 'test-password',
        );
        await container.pump();
        await container.read(profileByUidProvider(memberUid).future);
        await container.read(equbMembershipsStreamProvider('equb-family').future);
        await container.read(equbRoundsStreamProvider('equb-family').future);

        await expectLater(
          () => container
              .read(contributionsProvider.notifier)
              .submitContributionForCurrentUserAsync(
                equbId: 'equb-family',
                roundId: 'round-family-02',
                declaredAmount: 500,
              ),
          throwsA(
            isA<ContributionValidationException>().having(
              (e) => e.message,
              'message',
              'Contributions can only be submitted for an open round.',
            ),
          ),
        );

        await expectLater(
          () => container
              .read(contributionsProvider.notifier)
              .submitContributionForCurrentUserAsync(
                equbId: 'equb-family',
                roundId: 'round-does-not-exist',
                declaredAmount: 500,
              ),
          throwsA(isA<ContributionValidationException>()),
        );

        expect(contributions.getAllContributions(), isEmpty);
      },
    );

    test(
      'FirestoreContributionRepository checks contribution_statuses and batch-writes both docs on first submit and resubmission',
      () async {
        final fakeFirestore = _FakeFirestore();
        fakeFirestore.seedDoc(
          'equbs/equb-1/rounds/round-01',
          {'status': 'open'},
        );
        final repo = FirestoreContributionRepository(fakeFirestore);
        const docId = 'round-01_uid-member';

        // First-time submission with no prior declaration.
        final created = await repo.submitContributionAsync(
          equbId: 'equb-1',
          cyclePeriodId: 'round-01',
          memberId: 'uid-member',
          declaredAmount: 1500,
          note: 'Cash in person',
        );

        expect(created.id, docId);
        expect(created.status, ContributionStatus.pending);
        expect(
          fakeFirestore.getReads,
          equals([
            'equbs/equb-1/rounds/round-01',
            'equbs/equb-1/contribution_statuses/$docId',
          ]),
        );
        expect(
          fakeFirestore.getReads,
          isNot(contains('equbs/equb-1/contributions/$docId')),
        );
        expect(fakeFirestore.batchCommits, 1);

        final contribDoc = fakeFirestore.docs['equbs/equb-1/contributions/$docId']!;
        final statusDoc =
            fakeFirestore.docs['equbs/equb-1/contribution_statuses/$docId']!;
        expect(contribDoc['status'], 'pending');
        expect(contribDoc['note'], 'Cash in person');
        expect(contribDoc['rejectionReason'], isNull);
        expect(statusDoc['status'], 'pending');
        expect(statusDoc.containsKey('note'), isFalse);
        expect(statusDoc.containsKey('rejectionReason'), isFalse);

        // Duplicate pending submission is blocked via contribution_statuses.
        await expectLater(
          () => repo.submitContributionAsync(
            equbId: 'equb-1',
            cyclePeriodId: 'round-01',
            memberId: 'uid-member',
            declaredAmount: 1500,
          ),
          throwsA(isA<ContributionValidationException>()),
        );
        expect(fakeFirestore.batchCommits, 1);

        // Resubmission after rejection reads status doc and writes both atomically.
        statusDoc['status'] = 'rejected';
        fakeFirestore.getReads.clear();

        final resubmitted = await repo.submitContributionAsync(
          equbId: 'equb-1',
          cyclePeriodId: 'round-01',
          memberId: 'uid-member',
          declaredAmount: 2000,
          note: 'Updated amount',
        );

        expect(resubmitted.declaredAmount, 2000);
        expect(
          fakeFirestore.getReads,
          isNot(contains('equbs/equb-1/contributions/$docId')),
        );
        expect(fakeFirestore.batchCommits, 2);
        expect(
          fakeFirestore.docs['equbs/equb-1/contributions/$docId']!['declaredAmount'],
          2000,
        );
        expect(
          fakeFirestore
              .docs['equbs/equb-1/contribution_statuses/$docId']!['declaredAmount'],
          2000,
        );
      },
    );
  });
}

class _FakeAuthRepository implements AuthRepository {
  final _uidChanges = StreamController<String?>.broadcast();
  String? _currentUid;

  @override
  Stream<String?> watchAuthUid() async* {
    yield _currentUid;
    yield* _uidChanges.stream;
  }

  @override
  Future<void> signIn({required String email, required String password}) async {
    _currentUid = email.contains('organizer') ? 'uid-organizer' : 'uid-member';
    _uidChanges.add(_currentUid);
  }

  @override
  Future<String> register({
    required String email,
    required String password,
  }) async {
    throw UnsupportedError('Unused in test');
  }

  @override
  Future<void> signOut() async {
    _currentUid = null;
    _uidChanges.add(null);
  }

  Future<void> dispose() => _uidChanges.close();
}

class _FakeProfileRepository implements ProfileRepository {
  _FakeProfileRepository(this._profiles);

  final Map<String, User> _profiles;

  @override
  Future<User?> getByUid(String uid) async => _profiles[uid];

  @override
  Future<void> upsertOwnProfile(User profile) async {
    _profiles[profile.id] = profile;
  }
}

class _NamedEqubRepository implements EqubRepository {
  _NamedEqubRepository(this._inner, this._profiles);

  final InMemoryEqubRepository _inner;
  final _FakeProfileRepository _profiles;

  @override
  String? memberDisplayName(String equbId, String userId) =>
      _profiles._profiles[userId]?.fullName;

  @override
  void addMembership(Membership membership) => _inner.addMembership(membership);

  @override
  List<EqubGroup> allEqubs() => _inner.allEqubs();

  @override
  Map<String, roster.ContributionStatus> contributionStatusesForEqub(
    String equbId,
  ) => _inner.contributionStatusesForEqub(equbId);

  @override
  EqubGroup createEqub({
    required String title,
    required int contributionAmount,
    required EqubFrequency frequency,
    required int memberLimit,
    required String organizerId,
    required DateTime startDate,
    String? description,
  }) => _inner.createEqub(
    title: title,
    contributionAmount: contributionAmount,
    frequency: frequency,
    memberLimit: memberLimit,
    organizerId: organizerId,
    startDate: startDate,
    description: description,
  );

  @override
  Future<EqubGroup> createEqubAsync({
    required String title,
    required int contributionAmount,
    required EqubFrequency frequency,
    required int memberLimit,
    required String organizerId,
    required DateTime startDate,
    String? description,
    String? organizerDisplayName,
    String? inviteCode,
  }) => _inner.createEqubAsync(
    title: title,
    contributionAmount: contributionAmount,
    frequency: frequency,
    memberLimit: memberLimit,
    organizerId: organizerId,
    startDate: startDate,
    description: description,
    organizerDisplayName: organizerDisplayName,
    inviteCode: inviteCode,
  );

  @override
  Future<Membership> requestMembershipAsync({
    required String equbId,
    required String userId,
    required String inviteCode,
    String? displayName,
  }) => _inner.requestMembershipAsync(
    equbId: equbId,
    userId: userId,
    inviteCode: inviteCode,
    displayName: displayName,
  );

  @override
  EqubGroup? findEqub(String equbId) => _inner.findEqub(equbId);

  @override
  List<Membership> membershipsForEqub(String equbId) =>
      _inner.membershipsForEqub(equbId);

  @override
  List<CyclePeriod> roundsForEqub(String equbId) => _inner.roundsForEqub(equbId);

  @override
  Stream<EqubGroup?> watchEqub(String equbId) => _inner.watchEqub(equbId);

  @override
  Stream<List<Membership>> watchMemberships(String equbId) =>
      _inner.watchMemberships(equbId);

  @override
  Stream<List<CyclePeriod>> watchRounds(String equbId) =>
      _inner.watchRounds(equbId);

  @override
  Stream<List<EqubGroup>> watchUserEqubs(String userId) =>
      _inner.watchUserEqubs(userId);
}

class _LiveContributionRepository implements ContributionRepository {
  final _records = <ContributionRecord>[];
  final _changes = StreamController<void>.broadcast();
  int _nextId = 1;
  int fullRoundWatchCount = 0;

  @override
  List<ContributionRecord> getAllContributions() =>
      List<ContributionRecord>.unmodifiable(_records);

  @override
  List<ContributionRecord> getContributionsForRound({
    required String equbId,
    required String cyclePeriodId,
  }) => List<ContributionRecord>.unmodifiable(
    _records.where(
      (r) => r.equbId == equbId && r.cyclePeriodId == cyclePeriodId,
    ),
  );

  @override
  Stream<List<ContributionRecord>> watchContributionsForRound({
    required String equbId,
    required String cyclePeriodId,
  }) async* {
    fullRoundWatchCount++;
    yield getContributionsForRound(
      equbId: equbId,
      cyclePeriodId: cyclePeriodId,
    );
    await for (final _ in _changes.stream) {
      yield getContributionsForRound(
        equbId: equbId,
        cyclePeriodId: cyclePeriodId,
      );
    }
  }

  @override
  Stream<List<ContributionRecord>> watchContributionStatusesForRound({
    required String equbId,
    required String cyclePeriodId,
  }) async* {
    List<ContributionRecord> statuses() => getContributionsForRound(
      equbId: equbId,
      cyclePeriodId: cyclePeriodId,
    ).map((r) => r.copyWith(note: null, rejectionReason: null)).toList(
      growable: false,
    );

    yield statuses();
    await for (final _ in _changes.stream) {
      yield statuses();
    }
  }

  @override
  Stream<ContributionRecord?> watchMemberContributionForRound({
    required String equbId,
    required String cyclePeriodId,
    required String memberId,
  }) async* {
    yield getMemberContribution(
      cyclePeriodId: cyclePeriodId,
      memberId: memberId,
    );
    await for (final _ in _changes.stream) {
      yield getMemberContribution(
        cyclePeriodId: cyclePeriodId,
        memberId: memberId,
      );
    }
  }

  @override
  ContributionRecord? getMemberContribution({
    required String cyclePeriodId,
    required String memberId,
  }) {
    for (final record in _records) {
      if (record.cyclePeriodId == cyclePeriodId &&
          record.memberId == memberId) {
        return record;
      }
    }
    return null;
  }

  @override
  ContributionRecord submitContribution({
    required String equbId,
    required String cyclePeriodId,
    required String memberId,
    required double declaredAmount,
    String? note,
  }) {
    final created = ContributionRecord(
      id: 'contrib-${_nextId++}',
      equbId: equbId,
      cyclePeriodId: cyclePeriodId,
      memberId: memberId,
      declaredAmount: declaredAmount,
      note: note,
      status: ContributionStatus.pending,
      submittedAt: DateTime.utc(2026, 12, 21),
    );
    _records.add(created);
    _changes.add(null);
    return created;
  }

  @override
  Future<ContributionRecord> submitContributionAsync({
    required String equbId,
    required String cyclePeriodId,
    required String memberId,
    required double declaredAmount,
    String? note,
  }) async => submitContribution(
    equbId: equbId,
    cyclePeriodId: cyclePeriodId,
    memberId: memberId,
    declaredAmount: declaredAmount,
    note: note,
  );

  @override
  ContributionRecord approveContribution({
    required String contributionId,
    required String reviewerId,
  }) {
    final index = _records.indexWhere((r) => r.id == contributionId);
    final updated = _records[index].copyWith(
      status: ContributionStatus.approved,
      reviewerId: reviewerId,
      reviewedAt: DateTime.utc(2026, 12, 21),
    );
    _records[index] = updated;
    _changes.add(null);
    return updated;
  }

  @override
  Future<ContributionRecord> approveContributionAsync({
    required String equbId,
    required String contributionId,
    required String reviewerId,
  }) async => approveContribution(
    contributionId: contributionId,
    reviewerId: reviewerId,
  );

  @override
  ContributionRecord rejectContribution({
    required String contributionId,
    required String reviewerId,
    required String reason,
  }) {
    final index = _records.indexWhere((r) => r.id == contributionId);
    final updated = _records[index].copyWith(
      status: ContributionStatus.rejected,
      reviewerId: reviewerId,
      reviewedAt: DateTime.utc(2026, 12, 21),
      rejectionReason: reason,
    );
    _records[index] = updated;
    _changes.add(null);
    return updated;
  }

  @override
  Future<ContributionRecord> rejectContributionAsync({
    required String equbId,
    required String contributionId,
    required String reviewerId,
    required String reason,
  }) async => rejectContribution(
    contributionId: contributionId,
    reviewerId: reviewerId,
    reason: reason,
  );

  Future<void> dispose() => _changes.close();
}

// Lightweight Fake Firestore for exercising FirestoreContributionRepository
// without a live Firebase Emulator (firebase CLI is unavailable in this env).
class _FakeFirestore extends Fake implements FirebaseFirestore {
  final Map<String, Map<String, dynamic>> docs = {};
  final List<String> getReads = [];
  int batchCommits = 0;

  void seedDoc(String path, Map<String, dynamic> data) {
    docs[path] = Map<String, dynamic>.from(data);
  }

  @override
  CollectionReference<Map<String, dynamic>> collection(String collectionPath) {
    return _FakeCollectionRef(this, collectionPath);
  }

  @override
  WriteBatch batch() => _FakeWriteBatch(this);
}

// ignore: subtype_of_sealed_class
class _FakeCollectionRef extends Fake
    implements CollectionReference<Map<String, dynamic>> {
  _FakeCollectionRef(this._store, this._path);

  final _FakeFirestore _store;
  final String _path;

  @override
  DocumentReference<Map<String, dynamic>> doc([String? path]) {
    return _FakeDocumentRef(_store, '$_path/${path ?? 'auto'}');
  }
}

// ignore: subtype_of_sealed_class
class _FakeDocumentRef extends Fake
    implements DocumentReference<Map<String, dynamic>> {
  _FakeDocumentRef(this._store, this._path);

  final _FakeFirestore _store;
  final String _path;

  @override
  String get path => _path;

  @override
  CollectionReference<Map<String, dynamic>> collection(String collectionPath) {
    return _FakeCollectionRef(_store, '$_path/$collectionPath');
  }

  @override
  Future<DocumentSnapshot<Map<String, dynamic>>> get([
    GetOptions? options,
  ]) async {
    _store.getReads.add(_path);
    return _FakeDocumentSnapshot(_store.docs[_path]);
  }
}

// ignore: subtype_of_sealed_class
class _FakeDocumentSnapshot extends Fake
    implements DocumentSnapshot<Map<String, dynamic>> {
  _FakeDocumentSnapshot(this._data);

  final Map<String, dynamic>? _data;

  @override
  bool get exists => _data != null;

  @override
  Map<String, dynamic>? data() => _data;
}

class _FakeWriteBatch extends Fake implements WriteBatch {
  _FakeWriteBatch(this._store);

  final _FakeFirestore _store;
  final List<void Function()> _ops = [];

  @override
  void set<T>(
    DocumentReference<T> document,
    T data, [
    SetOptions? options,
  ]) {
    final docPath = (document as _FakeDocumentRef).path;
    final payload = Map<String, dynamic>.from(data as Map<String, dynamic>);
    _ops.add(() => _store.docs[docPath] = payload);
  }

  @override
  Future<void> commit() async {
    for (final op in _ops) {
      op();
    }
    _store.batchCommits++;
  }
}
