import 'dart:async';
import 'dart:io';

import 'package:drift/native.dart';
import 'package:ekub_hub/features/auth/domain/auth_repository.dart';
import 'package:ekub_hub/features/auth/domain/profile_repository.dart';
import 'package:ekub_hub/features/auth/domain/user.dart';
import 'package:ekub_hub/features/auth/presentation/providers/auth_session_provider.dart';
import 'package:ekub_hub/features/contributions/domain/contribution_record.dart';
import 'package:ekub_hub/features/contributions/domain/contribution_repository.dart';
import 'package:ekub_hub/features/contributions/presentation/contribution_providers.dart';
import 'package:ekub_hub/features/equbs/data/local_equb_database.dart';
import 'package:ekub_hub/features/equbs/domain/cycle_period.dart';
import 'package:ekub_hub/features/equbs/domain/equb_group.dart';
import 'package:ekub_hub/features/equbs/domain/equb_repository.dart';
import 'package:ekub_hub/features/equbs/domain/equb_roster_entry.dart'
    as roster;
import 'package:ekub_hub/features/equbs/domain/membership.dart';
import 'package:ekub_hub/features/equbs/presentation/equb_screens.dart';
import 'package:ekub_hub/features/equbs/presentation/providers/equb_cache_providers.dart';
import 'package:ekub_hub/features/equbs/presentation/providers/equb_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late Directory tempDir;
  late File dbFile;

  setUp(() {
    tempDir = Directory.systemTemp.createTempSync('ekub_offline_ui_');
    dbFile = File('${tempDir.path}/ekub_ui_cache.sqlite');
  });

  tearDown(() {
    if (tempDir.existsSync()) {
      tempDir.deleteSync(recursive: true);
    }
  });

  const equbId = 'equb-merchant';
  const userA = 'uid-member-a';
  const userB = 'uid-member-b';
  const organizerId = 'uid-organizer';

  final sampleEqub = EqubGroup(
    id: equbId,
    title: 'Merchant Equb',
    description: 'Weekly contribution declarations.',
    contributionAmount: 2000,
    frequency: EqubFrequency.weekly,
    memberLimit: 10,
    organizerId: organizerId,
    createdAt: DateTime.utc(2026, 12, 1),
  );

  final sampleRound = CyclePeriod(
    id: 'round-03',
    equbId: equbId,
    periodNumber: 3,
    deadline: DateTime.utc(2026, 12, 25),
    status: CyclePeriodStatus.open,
  );

  final sampleMemberships = [
    Membership(
      id: 'm-org',
      equbId: equbId,
      userId: organizerId,
      role: MembershipRole.organizer,
      status: MembershipStatus.active,
      joinedAt: DateTime.utc(2026, 12, 1),
    ),
    Membership(
      id: 'm-a',
      equbId: equbId,
      userId: userA,
      role: MembershipRole.member,
      status: MembershipStatus.active,
      joinedAt: DateTime.utc(2026, 12, 2),
    ),
  ];

  testWidgets(
    'loads online -> persists to Drift -> reopens offline with cached label -> refreshes when online',
    (tester) async {
      // 1. Online session: load EqubDetailsScreen and persist snapshot to Drift.
      final dbOnline = LocalEqubDatabase(NativeDatabase(dbFile));
      final authOnline = _FakeAuthRepository(initialUid: userA);
      final profileOnline = _FakeProfileRepository({
        userA: User(
          id: userA,
          fullName: 'Kebede Member',
          email: 'a@example.test',
          phone: '+251900000002',
          createdAt: DateTime.utc(2026, 12, 1),
        ),
      });
      final equbRepoOnline = _ControllableEqubRepository(
        equb: sampleEqub,
        memberships: sampleMemberships,
        rounds: [sampleRound],
        displayNames: {organizerId: 'Abebe Organizer', userA: 'Kebede Member'},
      );
      final contribRepoOnline = _ControllableContributionRepository(
        initialRecords: [
          ContributionRecord(
            id: 'r-org',
            equbId: equbId,
            cyclePeriodId: sampleRound.id,
            memberId: 'm-org',
            declaredAmount: 2000,
            status: ContributionStatus.approved,
            submittedAt: DateTime.utc(2026, 12, 21),
          ),
        ],
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            firebaseAuthEnabledProvider.overrideWithValue(true),
            authRepositoryProvider.overrideWithValue(authOnline),
            profileRepositoryProvider.overrideWithValue(profileOnline),
            equbRepositoryProvider.overrideWithValue(equbRepoOnline),
            contributionRepositoryProvider.overrideWithValue(contribRepoOnline),
            localEqubDatabaseProvider.overrideWithValue(dbOnline),
          ],
          child: const MaterialApp(
            home: Scaffold(body: EqubDetailsScreen(equbId: equbId)),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Merchant Equb'), findsOneWidget);
      expect(find.text('Round 3 • Open'), findsOneWidget);
      expect(find.text('Abebe Organizer'), findsOneWidget);
      expect(find.text('Kebede Member'), findsOneWidget);
      expect(find.byKey(const Key('cached-snapshot-banner')), findsNothing);

      // Simulate fully closing the app and database.
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpAndSettle();
      await dbOnline.close();
      await authOnline.dispose();
      await equbRepoOnline.dispose();
      await contribRepoOnline.dispose();

      // 2. Reopen offline on a brand-new database instance (profile + equb streams fail).
      final dbOffline = LocalEqubDatabase(NativeDatabase(dbFile));
      final authOffline = _FakeAuthRepository(initialUid: userA);
      final profileOffline = _FakeProfileRepository({}, shouldThrow: true);
      final equbRepoOffline = _ControllableEqubRepository(
        equb: sampleEqub,
        memberships: sampleMemberships,
        rounds: [sampleRound],
        displayNames: {organizerId: 'Abebe Organizer', userA: 'Kebede Member'},
        startWithError: true,
      );
      final contribRepoOffline = _ControllableContributionRepository(
        startWithError: true,
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            firebaseAuthEnabledProvider.overrideWithValue(true),
            authRepositoryProvider.overrideWithValue(authOffline),
            profileRepositoryProvider.overrideWithValue(profileOffline),
            equbRepositoryProvider.overrideWithValue(equbRepoOffline),
            contributionRepositoryProvider.overrideWithValue(contribRepoOffline),
            localEqubDatabaseProvider.overrideWithValue(dbOffline),
          ],
          child: const MaterialApp(
            home: Scaffold(body: EqubDetailsScreen(equbId: equbId)),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('cached-snapshot-banner')), findsOneWidget);
      expect(find.text('Cached snapshot'), findsOneWidget);
      expect(find.text('Merchant Equb'), findsOneWidget);
      expect(find.text('Round 3 • Open'), findsOneWidget);
      expect(find.text('Abebe Organizer'), findsOneWidget);
      expect(find.text('Kebede Member'), findsOneWidget);
      expect(find.text('Available when online'), findsNWidgets(2));

      // 3. Connection returns: live stream emits updated title and approved status.
      final updatedEqub = sampleEqub.copyWith(title: 'Merchant Equb Live');
      equbRepoOffline.emitLive(
        equb: updatedEqub,
        memberships: sampleMemberships,
        rounds: [sampleRound],
      );
      contribRepoOffline.emitRecords([
        ContributionRecord(
          id: 'r-org',
          equbId: equbId,
          cyclePeriodId: sampleRound.id,
          memberId: 'm-org',
          declaredAmount: 2000,
          status: ContributionStatus.approved,
          submittedAt: DateTime.utc(2026, 12, 21),
        ),
        ContributionRecord(
          id: 'r-a',
          equbId: equbId,
          cyclePeriodId: sampleRound.id,
          memberId: 'm-a',
          declaredAmount: 2000,
          status: ContributionStatus.approved,
          submittedAt: DateTime.utc(2026, 12, 21),
        ),
      ]);

      await tester.tap(find.byKey(const Key('cached-refresh-button')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('cached-snapshot-banner')), findsNothing);
      expect(find.text('Merchant Equb Live'), findsOneWidget);
      expect(find.text('Paid'), findsNWidgets(2));

      await dbOffline.close();
      await authOffline.dispose();
      await equbRepoOffline.dispose();
      await contribRepoOffline.dispose();
    },
  );

  testWidgets(
    'shows clear empty state for another account or never-loaded Equb offline, and retries when online',
    (tester) async {
      final db = LocalEqubDatabase(NativeDatabase(dbFile));
      final auth = _FakeAuthRepository(initialUid: userA);
      final profiles = _FakeProfileRepository({
        userA: User(
          id: userA,
          fullName: 'Kebede Member',
          email: 'a@example.test',
          phone: '+251900000002',
          createdAt: DateTime.utc(2026, 12, 1),
        ),
        userB: User(
          id: userB,
          fullName: 'Selam Member',
          email: 'b@example.test',
          phone: '+251900000003',
          createdAt: DateTime.utc(2026, 12, 1),
        ),
      });
      final equbRepo = _ControllableEqubRepository(
        equb: sampleEqub,
        memberships: sampleMemberships,
        rounds: [sampleRound],
        displayNames: {organizerId: 'Abebe Organizer', userA: 'Kebede Member'},
      );
      final contribRepo = _ControllableContributionRepository();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            firebaseAuthEnabledProvider.overrideWithValue(true),
            authRepositoryProvider.overrideWithValue(auth),
            profileRepositoryProvider.overrideWithValue(profiles),
            equbRepositoryProvider.overrideWithValue(equbRepo),
            contributionRepositoryProvider.overrideWithValue(contribRepo),
            localEqubDatabaseProvider.overrideWithValue(db),
          ],
          child: const MaterialApp(
            home: Scaffold(body: EqubDetailsScreen(equbId: equbId)),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Merchant Equb'), findsOneWidget);

      // Switch to userB while offline (live streams emit offline error): userB must NOT see userA's cache.
      equbRepo.setOfflineError(true);
      await auth.signIn(email: 'b@example.test', password: 'pw');
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('equb-offline-empty')), findsOneWidget);
      expect(
        find.textContaining('No offline cache for this Equb yet'),
        findsOneWidget,
      );
      expect(find.text('Merchant Equb'), findsNothing);

      // Come back online and tap Retry.
      equbRepo.setOfflineError(false);
      await tester.tap(find.byKey(const Key('equb-retry-button')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('equb-offline-empty')), findsNothing);
      expect(find.text('Merchant Equb'), findsOneWidget);

      await db.close();
      await auth.dispose();
      await equbRepo.dispose();
      await contribRepo.dispose();
    },
  );

  testWidgets(
    'status stream error without cache skips saving bogus Pending data and recovers on Retry',
    (tester) async {
      final db = LocalEqubDatabase(NativeDatabase(dbFile));
      final auth = _FakeAuthRepository(initialUid: userA);
      final profiles = _FakeProfileRepository({
        userA: User(
          id: userA,
          fullName: 'Kebede Member',
          email: 'a@example.test',
          phone: '+251900000002',
          createdAt: DateTime.utc(2026, 12, 1),
        ),
      });
      final equbRepo = _ControllableEqubRepository(
        equb: sampleEqub,
        memberships: sampleMemberships,
        rounds: [sampleRound],
        displayNames: {organizerId: 'Abebe Organizer', userA: 'Kebede Member'},
      );
      final contribRepo = _ControllableContributionRepository(
        startWithError: true,
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            firebaseAuthEnabledProvider.overrideWithValue(true),
            authRepositoryProvider.overrideWithValue(auth),
            profileRepositoryProvider.overrideWithValue(profiles),
            equbRepositoryProvider.overrideWithValue(equbRepo),
            contributionRepositoryProvider.overrideWithValue(contribRepo),
            localEqubDatabaseProvider.overrideWithValue(db),
          ],
          child: const MaterialApp(
            home: Scaffold(body: EqubDetailsScreen(equbId: equbId)),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Should surface retry state and NOT cache bogus all-Pending statuses.
      expect(find.byKey(const Key('equb-offline-empty')), findsOneWidget);
      final cachedBeforeRetry = await db.select(db.cachedEqubSummaries).get();
      expect(cachedBeforeRetry, isEmpty);

      // Recover contribution statuses stream and tap Retry.
      contribRepo.emitRecords([
        ContributionRecord(
          id: 'r-org',
          equbId: equbId,
          cyclePeriodId: sampleRound.id,
          memberId: 'm-org',
          declaredAmount: 2000,
          status: ContributionStatus.approved,
          submittedAt: DateTime.utc(2026, 12, 21),
        ),
      ]);
      await tester.tap(find.byKey(const Key('equb-retry-button')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('equb-offline-empty')), findsNothing);
      expect(find.text('Merchant Equb'), findsOneWidget);
      expect(find.text('Paid'), findsOneWidget);

      await db.close();
      await auth.dispose();
      await equbRepo.dispose();
      await contribRepo.dispose();
    },
  );
}

class _FakeAuthRepository implements AuthRepository {
  _FakeAuthRepository({String? initialUid}) : _currentUid = initialUid {
    _controller.add(initialUid);
  }

  final _controller = StreamController<String?>.broadcast();
  String? _currentUid;

  @override
  Stream<String?> watchAuthUid() async* {
    yield _currentUid;
    yield* _controller.stream;
  }

  @override
  Future<String> register({
    required String email,
    required String password,
  }) async {
    _currentUid = 'uid-new';
    _controller.add(_currentUid);
    return _currentUid!;
  }

  @override
  Future<String> signIn({
    required String email,
    required String password,
  }) async {
    _currentUid = email.startsWith('b') ? 'uid-member-b' : 'uid-member-a';
    _controller.add(_currentUid);
    return _currentUid!;
  }

  @override
  Future<void> signOut() async {
    _currentUid = null;
    _controller.add(null);
  }

  Future<void> dispose() => _controller.close();
}

class _FakeProfileRepository implements ProfileRepository {
  _FakeProfileRepository(this._profiles, {this.shouldThrow = false});

  final Map<String, User> _profiles;
  final bool shouldThrow;

  @override
  Future<User?> getByUid(String uid) async {
    if (shouldThrow) {
      throw StateError('Offline profile read failed');
    }
    return _profiles[uid];
  }

  @override
  Future<void> upsertOwnProfile(User profile) async {
    _profiles[profile.id] = profile;
  }
}

class _ControllableEqubRepository implements EqubRepository {
  _ControllableEqubRepository({
    required this.equb,
    required this.memberships,
    required this.rounds,
    required this.displayNames,
    bool startWithError = false,
  }) : _offlineError = startWithError;

  EqubGroup equb;
  List<Membership> memberships;
  List<CyclePeriod> rounds;
  final Map<String, String> displayNames;
  bool _offlineError;

  final _equbController = StreamController<EqubGroup?>.broadcast();
  final _membershipsController =
      StreamController<List<Membership>>.broadcast();
  final _roundsController = StreamController<List<CyclePeriod>>.broadcast();

  void setOfflineError(bool value) {
    _offlineError = value;
    if (value) {
      _equbController.addError(StateError('Offline equb read'));
      _membershipsController.addError(StateError('Offline memberships read'));
      _roundsController.addError(StateError('Offline rounds read'));
    }
  }

  void emitLive({
    required EqubGroup equb,
    required List<Membership> memberships,
    required List<CyclePeriod> rounds,
  }) {
    _offlineError = false;
    this.equb = equb;
    this.memberships = memberships;
    this.rounds = rounds;
    _equbController.add(this.equb);
    _membershipsController.add(this.memberships);
    _roundsController.add(this.rounds);
  }

  @override
  Stream<EqubGroup?> watchEqub(String equbId) async* {
    if (_offlineError) {
      throw StateError('Offline equb read');
    }
    yield equb;
    yield* _equbController.stream;
  }

  @override
  Stream<List<Membership>> watchMemberships(String equbId) async* {
    if (_offlineError) {
      throw StateError('Offline memberships read');
    }
    yield memberships;
    yield* _membershipsController.stream;
  }

  @override
  Stream<List<CyclePeriod>> watchRounds(String equbId) async* {
    if (_offlineError) {
      throw StateError('Offline rounds read');
    }
    yield rounds;
    yield* _roundsController.stream;
  }

  @override
  Stream<List<EqubGroup>> watchUserEqubs(String userId) =>
      Stream.value([equb]);

  @override
  String? memberDisplayName(String equbId, String userId) =>
      displayNames[userId];

  @override
  List<EqubGroup> allEqubs() => [equb];

  @override
  EqubGroup? findEqub(String equbId) => equbId == equb.id ? equb : null;

  @override
  List<Membership> membershipsForEqub(String equbId) => memberships;

  @override
  List<CyclePeriod> roundsForEqub(String equbId) => rounds;

  @override
  Map<String, roster.ContributionStatus> contributionStatusesForEqub(
    String equbId,
  ) => const {};

  @override
  void addMembership(Membership membership) {}

  @override
  EqubGroup createEqub({
    required String title,
    required int contributionAmount,
    required EqubFrequency frequency,
    required int memberLimit,
    required String organizerId,
    required DateTime startDate,
    String? description,
  }) => equb;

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
  }) async => equb;

  @override
  Future<Membership> requestMembershipAsync({
    required String equbId,
    required String userId,
    required String inviteCode,
    String? displayName,
  }) async => Membership(
    id: userId,
    equbId: equbId,
    userId: userId,
    role: MembershipRole.member,
    status: MembershipStatus.pending,
  );

  Future<void> dispose() async {
    await _equbController.close();
    await _membershipsController.close();
    await _roundsController.close();
  }
}

class _ControllableContributionRepository implements ContributionRepository {
  _ControllableContributionRepository({
    List<ContributionRecord> initialRecords = const [],
    bool startWithError = false,
  }) : _records = initialRecords,
       _offlineError = startWithError;

  List<ContributionRecord> _records;
  bool _offlineError;
  final _controller = StreamController<List<ContributionRecord>>.broadcast();

  void emitRecords(List<ContributionRecord> records) {
    _offlineError = false;
    _records = records;
    _controller.add(_records);
  }

  @override
  Stream<List<ContributionRecord>> watchContributionStatusesForRound({
    required String equbId,
    required String cyclePeriodId,
  }) async* {
    if (_offlineError) {
      throw StateError('Offline statuses read');
    }
    yield _records;
    yield* _controller.stream;
  }

  @override
  Stream<List<ContributionRecord>> watchContributionsForRound({
    required String equbId,
    required String cyclePeriodId,
  }) => Stream.value(_records);

  @override
  Stream<ContributionRecord?> watchMemberContributionForRound({
    required String equbId,
    required String cyclePeriodId,
    required String memberId,
  }) => Stream.value(null);

  @override
  List<ContributionRecord> getAllContributions() => _records;

  @override
  List<ContributionRecord> getContributionsForRound({
    required String equbId,
    required String cyclePeriodId,
  }) => _records;

  @override
  ContributionRecord? getMemberContribution({
    required String cyclePeriodId,
    required String memberId,
  }) => null;

  @override
  ContributionRecord submitContribution({
    required String equbId,
    required String cyclePeriodId,
    required String memberId,
    required double declaredAmount,
    String? note,
  }) => throw UnimplementedError();

  @override
  Future<ContributionRecord> submitContributionAsync({
    required String equbId,
    required String cyclePeriodId,
    required String memberId,
    required double declaredAmount,
    String? note,
  }) async => throw UnimplementedError();

  @override
  ContributionRecord approveContribution({
    required String contributionId,
    required String reviewerId,
  }) => throw UnimplementedError();

  @override
  Future<ContributionRecord> approveContributionAsync({
    required String equbId,
    required String contributionId,
    required String reviewerId,
  }) async => throw UnimplementedError();

  @override
  ContributionRecord rejectContribution({
    required String contributionId,
    required String reviewerId,
    required String reason,
  }) => throw UnimplementedError();

  @override
  Future<ContributionRecord> rejectContributionAsync({
    required String equbId,
    required String contributionId,
    required String reviewerId,
    required String reason,
  }) async => throw UnimplementedError();

  Future<void> dispose() => _controller.close();
}
