import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:ekub_hub/features/auth/domain/auth_repository.dart';
import 'package:ekub_hub/features/auth/domain/profile_repository.dart';
import 'package:ekub_hub/features/auth/domain/user.dart';
import 'package:ekub_hub/features/auth/presentation/providers/auth_session_provider.dart';
import 'package:ekub_hub/features/contributions/data/firestore_contribution_repository.dart';
import 'package:ekub_hub/features/contributions/domain/contribution_record.dart';
import 'package:ekub_hub/features/contributions/domain/contribution_repository.dart';
import 'package:ekub_hub/features/equbs/data/firestore_equb_repository.dart';
import 'package:ekub_hub/features/equbs/domain/equb_group.dart';
import 'package:ekub_hub/features/equbs/domain/equb_repository.dart';
import 'package:ekub_hub/features/equbs/domain/membership.dart';
import 'package:ekub_hub/features/equbs/presentation/providers/equb_providers.dart';
import 'package:ekub_hub/features/invitations/data/firestore_invitation_repository.dart';
import 'package:ekub_hub/features/invitations/domain/invitation.dart';
import 'package:ekub_hub/features/invitations/domain/invitation_repository.dart';
import 'package:ekub_hub/features/invitations/presentation/providers/join_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('FirestoreContributionRepository review batch writes', () {
    const equbId = 'equb-1';
    const roundId = 'round-01';
    const memberUid = 'uid-member';
    const organizerUid = 'uid-organizer';
    const docId = '${roundId}_$memberUid';

    late _FakeFirestore store;
    late FirestoreContributionRepository repo;

    setUp(() {
      store = _FakeFirestore();
      final submittedAt = Timestamp.fromDate(DateTime.utc(2026, 12, 20));
      final base = <String, dynamic>{
        'equbId': equbId,
        'cyclePeriodId': roundId,
        'memberId': memberUid,
        'declaredAmount': 1500.0,
        'status': 'pending',
        'submittedAt': submittedAt,
        'reviewerId': null,
        'reviewedAt': null,
      };
      store.seedDoc('equbs/$equbId/contributions/$docId', {
        ...base,
        'note': 'Private note',
        'rejectionReason': null,
      });
      store.seedDoc('equbs/$equbId/contribution_statuses/$docId', base);
      repo = FirestoreContributionRepository(store);
    });

    test('approveContributionAsync atomically updates both docs', () async {
      final updated = await repo.approveContributionAsync(
        equbId: equbId,
        contributionId: docId,
        reviewerId: organizerUid,
      );

      expect(updated.status, ContributionStatus.approved);
      expect(updated.reviewerId, organizerUid);
      expect(store.batchCommits, 1);

      final contrib = store.docs['equbs/$equbId/contributions/$docId']!;
      final status = store.docs['equbs/$equbId/contribution_statuses/$docId']!;
      expect(contrib['status'], 'approved');
      expect(contrib['reviewerId'], organizerUid);
      expect(contrib['rejectionReason'], isNull);
      expect(contrib['note'], 'Private note');
      expect(status['status'], 'approved');
      expect(status['reviewerId'], organizerUid);
      expect(status.containsKey('note'), isFalse);
      expect(status.containsKey('rejectionReason'), isFalse);

      // Approving an already approved record is rejected.
      await expectLater(
        () => repo.approveContributionAsync(
          equbId: equbId,
          contributionId: docId,
          reviewerId: organizerUid,
        ),
        throwsA(isA<ContributionValidationException>()),
      );
      expect(store.batchCommits, 1);
    });

    test(
      'rejectContributionAsync requires reason and keeps reason private',
      () async {
        await expectLater(
          () => repo.rejectContributionAsync(
            equbId: equbId,
            contributionId: docId,
            reviewerId: organizerUid,
            reason: '   ',
          ),
          throwsA(isA<ContributionValidationException>()),
        );
        expect(store.batchCommits, 0);

        final rejected = await repo.rejectContributionAsync(
          equbId: equbId,
          contributionId: docId,
          reviewerId: organizerUid,
          reason: 'Receipt mismatch',
        );

        expect(rejected.status, ContributionStatus.rejected);
        expect(rejected.rejectionReason, 'Receipt mismatch');
        expect(store.batchCommits, 1);

        final contrib = store.docs['equbs/$equbId/contributions/$docId']!;
        final status =
            store.docs['equbs/$equbId/contribution_statuses/$docId']!;
        expect(contrib['status'], 'rejected');
        expect(contrib['rejectionReason'], 'Receipt mismatch');
        expect(status['status'], 'rejected');
        expect(status.containsKey('rejectionReason'), isFalse);
        expect(status.containsKey('note'), isFalse);
      },
    );
  });

  group('FirestoreEqubRepository & FirestoreInvitationRepository', () {
    late _FakeFirestore store;
    late FirestoreEqubRepository equbRepo;
    late FirestoreInvitationRepository inviteRepo;

    setUp(() {
      store = _FakeFirestore();
      equbRepo = FirestoreEqubRepository(store);
      inviteRepo = FirestoreInvitationRepository(store);
    });

    test(
      'createEqubAsync atomically writes group, organizer membership, Round 1, and invitation',
      () async {
        final created = await equbRepo.createEqubAsync(
          title: 'Friends Equb',
          contributionAmount: 1000,
          frequency: EqubFrequency.weekly,
          memberLimit: 6,
          organizerId: 'uid-org',
          organizerDisplayName: 'Demo Organizer',
          startDate: DateTime.utc(2026, 12, 30),
          inviteCode: 'FRND26',
        );

        expect(store.batchCommits, 1);
        expect(store.docs['equbs/${created.id}']?['inviteCode'], 'FRND26');
        expect(
          store.docs['equbs/${created.id}/memberships/uid-org']?['role'],
          'organizer',
        );
        expect(
          store.docs['equbs/${created.id}/rounds/round-01']?['status'],
          'open',
        );

        final inviteDoc = store.docs['invitations/FRND26'];
        expect(inviteDoc, isNotNull);
        expect(inviteDoc?['equbId'], created.id);
        expect(inviteDoc?['equbTitle'], 'Friends Equb');

        final preview = await inviteRepo.previewByCodeAsync('frnd26');
        expect(preview, isNotNull);
        expect(preview?.invitation.inviteCode, 'FRND26');
        expect(preview?.equb?.title, 'Friends Equb');
        expect(preview?.equb?.contributionAmount, 1000);
        expect(preview?.equb?.memberLimit, 6);
      },
    );

    test(
      'requestMembershipAsync writes pending member and blocks duplicates',
      () async {
        final membership = await equbRepo.requestMembershipAsync(
          equbId: 'equb-1',
          userId: 'uid-prospect',
          inviteCode: 'frnd26',
          displayName: 'Prospect User',
        );

        expect(membership.status, MembershipStatus.pending);
        expect(membership.role, MembershipRole.member);

        final doc = store.docs['equbs/equb-1/memberships/uid-prospect']!;
        expect(doc['status'], 'pending');
        expect(doc['role'], 'member');
        expect(doc['inviteCode'], 'FRND26');
        expect(doc['joinedAt'], isNull);

        await expectLater(
          () => equbRepo.requestMembershipAsync(
            equbId: 'equb-1',
            userId: 'uid-prospect',
            inviteCode: 'FRND26',
          ),
          throwsA(
            isA<MembershipRequestException>().having(
              (e) => e.code,
              'code',
              'already_requested',
            ),
          ),
        );

        doc['status'] = 'active';
        await expectLater(
          () => equbRepo.requestMembershipAsync(
            equbId: 'equb-1',
            userId: 'uid-prospect',
            inviteCode: 'FRND26',
          ),
          throwsA(
            isA<MembershipRequestException>().having(
              (e) => e.code,
              'code',
              'already_member',
            ),
          ),
        );
      },
    );
  });

  group('Live JoinController (Firebase mode)', () {
    test('previews invite, requests pending join, and surfaces errors', () async {
      final store = _FakeFirestore();
      final equbRepo = FirestoreEqubRepository(store);
      final inviteRepo = FirestoreInvitationRepository(store);
      final auth = _FakeAuthRepository();
      final prospect = User(
        id: 'uid-prospect',
        fullName: 'Prospect User',
        email: 'prospect@example.test',
        phone: '+251900000099',
        createdAt: DateTime.utc(2026, 12, 30),
      );
      final profiles = _FakeProfileRepository({prospect.id: prospect});

      addTearDown(auth.dispose);

      final group = await equbRepo.createEqubAsync(
        title: 'Live Join Equb',
        contributionAmount: 2500,
        frequency: EqubFrequency.monthly,
        memberLimit: 8,
        organizerId: 'uid-org',
        startDate: DateTime.utc(2026, 12, 30),
        inviteCode: 'JOIN99',
      );

      final container = ProviderContainer(
        overrides: [
          firebaseAuthEnabledProvider.overrideWithValue(true),
          authRepositoryProvider.overrideWithValue(auth),
          profileRepositoryProvider.overrideWithValue(profiles),
          equbRepositoryProvider.overrideWithValue(equbRepo),
          invitationRepositoryProvider.overrideWithValue(inviteRepo),
        ],
      );
      addTearDown(container.dispose);

      container.listen(authSessionProvider, (_, _) {});
      container.listen(activeUserProvider, (_, _) {});
      await container.pump();
      final controller = container.read(joinControllerProvider.notifier);

      // Signed-out guard.
      expect(await controller.submitAsync(), JoinOutcome.signedOut);

      await auth.signIn(
        email: prospect.email,
        password: 'test-password',
      );
      await container.pump();
      expect(container.read(authUidProvider).asData?.value, prospect.id);
      await container.read(profileByUidProvider(prospect.id).future);
      await container.pump();
      expect(container.read(activeUserProvider)?.id, prospect.id);

      // Invalid code.
      controller.setInviteCode('bad');
      expect(await controller.submitAsync(), JoinOutcome.invalidCode);

      // Valid preview + not-found code.
      controller.setInviteCode('NOPE99');
      await container.pump();
      expect(await controller.submitAsync(), JoinOutcome.notFound);

      // Valid invite code creates pending membership.
      controller.setInviteCode('JOIN99');
      await container.pump();
      expect(
        container.read(joinControllerProvider).previewEqub?.title,
        'Live Join Equb',
      );
      expect(await controller.submitAsync(), JoinOutcome.requested);
      expect(
        store.docs['equbs/${group.id}/memberships/${prospect.id}']?['status'],
        'pending',
      );

      // Submitting again reports alreadyRequested.
      expect(await controller.submitAsync(), JoinOutcome.alreadyRequested);

      // Errors surface cleanly as JoinOutcome.error.
      final errorContainer = ProviderContainer(
        overrides: [
          firebaseAuthEnabledProvider.overrideWithValue(true),
          authRepositoryProvider.overrideWithValue(auth),
          profileRepositoryProvider.overrideWithValue(profiles),
          equbRepositoryProvider.overrideWithValue(equbRepo),
          invitationRepositoryProvider.overrideWithValue(
            _ThrowingInvitationRepository(),
          ),
        ],
      );
      addTearDown(errorContainer.dispose);
      errorContainer.listen(authSessionProvider, (_, _) {});
      errorContainer.listen(activeUserProvider, (_, _) {});
      await errorContainer.pump();
      await errorContainer.read(profileByUidProvider(prospect.id).future);
      await errorContainer.pump();

      final errController = errorContainer.read(joinControllerProvider.notifier);
      errController.setInviteCode('JOIN99');
      expect(await errController.submitAsync(), JoinOutcome.error);
      expect(
        errorContainer.read(joinControllerProvider).errorMessage,
        contains('Could not send join request'),
      );
    });

    test(
      'omits active member count when roster is denied (never shows 0/N)',
      () async {
        final store = _FakeFirestore();
        final equbRepo = FirestoreEqubRepository(store);
        final inviteRepo = FirestoreInvitationRepository(store);
        final auth = _FakeAuthRepository();
        final prospect = User(
          id: 'uid-prospect',
          fullName: 'Prospect User',
          email: 'prospect@example.test',
          phone: '+251900000099',
          createdAt: DateTime.utc(2026, 12, 30),
        );
        final profiles = _FakeProfileRepository({prospect.id: prospect});
        addTearDown(auth.dispose);

        await equbRepo.createEqubAsync(
          title: 'Occupied Equb',
          contributionAmount: 1000,
          frequency: EqubFrequency.weekly,
          memberLimit: 4,
          organizerId: 'uid-org',
          startDate: DateTime.utc(2026, 12, 30),
          inviteCode: 'OCCU01',
        );

        final container = ProviderContainer(
          overrides: [
            firebaseAuthEnabledProvider.overrideWithValue(true),
            authRepositoryProvider.overrideWithValue(auth),
            profileRepositoryProvider.overrideWithValue(profiles),
            equbRepositoryProvider.overrideWithValue(equbRepo),
            invitationRepositoryProvider.overrideWithValue(inviteRepo),
          ],
        );
        addTearDown(container.dispose);

        container.listen(authSessionProvider, (_, _) {});
        container.listen(activeUserProvider, (_, _) {});
        await container.pump();
        await auth.signIn(email: prospect.email, password: 'pw');
        await container.pump();
        await container.read(profileByUidProvider(prospect.id).future);
        await container.pump();

        final controller = container.read(joinControllerProvider.notifier);
        controller.setInviteCode('OCCU01');
        await container.pump();
        await pumpEventQueue();

        final state = container.read(joinControllerProvider);
        expect(state.previewEqub?.title, 'Occupied Equb');
        expect(state.previewActiveCount, isNull);
      },
    );

    test(
      'full Equb rejects join request without writing a pending membership',
      () async {
        final store = _FakeFirestore();
        final equbRepo = FirestoreEqubRepository(store);
        final inviteRepo = FirestoreInvitationRepository(store);
        final auth = _FakeAuthRepository();
        final prospect = User(
          id: 'uid-prospect',
          fullName: 'Prospect User',
          email: 'prospect@example.test',
          phone: '+251900000099',
          createdAt: DateTime.utc(2026, 12, 30),
        );
        final profiles = _FakeProfileRepository({prospect.id: prospect});
        addTearDown(auth.dispose);

        final group = await equbRepo.createEqubAsync(
          title: 'Full Equb',
          contributionAmount: 1000,
          frequency: EqubFrequency.weekly,
          memberLimit: 2,
          organizerId: 'uid-org',
          startDate: DateTime.utc(2026, 12, 30),
          inviteCode: 'FULL02',
        );
        // Simulate a full group (2/2 members in memberUids).
        store.docs['equbs/${group.id}']!['memberUids'] = [
          'uid-org',
          'uid-member-2',
        ];

        await expectLater(
          () => equbRepo.requestMembershipAsync(
            equbId: group.id,
            userId: prospect.id,
            inviteCode: 'FULL02',
          ),
          throwsA(
            isA<MembershipRequestException>().having(
              (e) => e.code,
              'code',
              'equb_full',
            ),
          ),
        );
        expect(
          store.docs.containsKey('equbs/${group.id}/memberships/${prospect.id}'),
          isFalse,
        );

        final container = ProviderContainer(
          overrides: [
            firebaseAuthEnabledProvider.overrideWithValue(true),
            authRepositoryProvider.overrideWithValue(auth),
            profileRepositoryProvider.overrideWithValue(profiles),
            equbRepositoryProvider.overrideWithValue(equbRepo),
            invitationRepositoryProvider.overrideWithValue(inviteRepo),
          ],
        );
        addTearDown(container.dispose);

        container.listen(authSessionProvider, (_, _) {});
        container.listen(activeUserProvider, (_, _) {});
        await container.pump();
        await pumpEventQueue();
        await auth.signIn(email: prospect.email, password: 'pw');
        await container.pump();
        await container.read(profileByUidProvider(prospect.id).future);
        await container.pump();
        expect(container.read(activeUserProvider)?.id, prospect.id);

        final controller = container.read(joinControllerProvider.notifier);
        controller.setInviteCode('FULL02');
        await pumpEventQueue();
        expect(await controller.submitAsync(), JoinOutcome.equbFull);
        expect(
          store.docs.containsKey('equbs/${group.id}/memberships/${prospect.id}'),
          isFalse,
        );
      },
    );

    test(
      'FirestoreEqubRepository propagates commit and read errors',
      () async {
        final store = _FakeFirestore();
        final equbRepo = FirestoreEqubRepository(store);

        store.nextCommitError = FirebaseException(
          plugin: 'cloud_firestore',
          code: 'permission-denied',
        );
        await expectLater(
          () => equbRepo.createEqubAsync(
            title: 'Blocked Equb',
            contributionAmount: 1000,
            frequency: EqubFrequency.weekly,
            memberLimit: 4,
            organizerId: 'uid-org',
            startDate: DateTime.utc(2026, 12, 30),
            inviteCode: 'BLCK01',
          ),
          throwsA(isA<FirebaseException>()),
        );
        expect(store.docs, isEmpty);

        store.nextCommitError = null;
        store.nextGetError = FirebaseException(
          plugin: 'cloud_firestore',
          code: 'unavailable',
        );
        await expectLater(
          () => equbRepo.requestMembershipAsync(
            equbId: 'equb-1',
            userId: 'uid-prospect',
            inviteCode: 'BLCK01',
          ),
          throwsA(isA<FirebaseException>()),
        );
      },
    );
  });
}

class _ThrowingInvitationRepository implements InvitationRepository {
  @override
  Invitation? findByCode(String code) => throw StateError('Offline');

  @override
  Future<Invitation?> findByCodeAsync(String code) async =>
      throw StateError('Offline');

  @override
  Future<InvitationPreview?> previewByCodeAsync(String code) async =>
      throw StateError('Offline');

  @override
  Future<Invitation> createInvitationAsync({
    required String equbId,
    required String inviteCode,
    EqubGroup? equb,
  }) async => throw StateError('Offline');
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
    _currentUid = 'uid-prospect';
    _uidChanges.add(_currentUid);
  }

  @override
  Future<String> register({
    required String email,
    required String password,
  }) async => throw UnsupportedError('Unused');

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

class _FakeFirestore extends Fake implements FirebaseFirestore {
  final Map<String, Map<String, dynamic>> docs = {};
  FirebaseException? nextGetError;
  FirebaseException? nextCommitError;
  int batchCommits = 0;
  int _autoId = 1;

  void seedDoc(String path, Map<String, dynamic> data) {
    docs[path] = Map<String, dynamic>.from(data);
  }

  @override
  CollectionReference<Map<String, dynamic>> collection(String collectionPath) {
    return _FakeCollectionRef(this, collectionPath);
  }

  @override
  WriteBatch batch() => _FakeWriteBatch(this);

  String nextId() => 'auto-${_autoId++}';
}

// ignore: subtype_of_sealed_class
class _FakeCollectionRef extends Fake
    implements CollectionReference<Map<String, dynamic>> {
  _FakeCollectionRef(this._store, this._path);

  final _FakeFirestore _store;
  final String _path;

  @override
  DocumentReference<Map<String, dynamic>> doc([String? path]) {
    final id = path ?? _store.nextId();
    return _FakeDocumentRef(_store, '$_path/$id', id);
  }
}

// ignore: subtype_of_sealed_class
class _FakeDocumentRef extends Fake
    implements DocumentReference<Map<String, dynamic>> {
  _FakeDocumentRef(this._store, this._path, this._id);

  final _FakeFirestore _store;
  final String _path;
  final String _id;

  @override
  String get id => _id;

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
    if (_store.nextGetError != null) throw _store.nextGetError!;
    return _FakeDocumentSnapshot(_id, _store.docs[_path]);
  }

  @override
  Future<void> set(Map<String, dynamic> data, [SetOptions? options]) async {
    _store.docs[_path] = Map<String, dynamic>.from(data);
  }

  @override
  Future<void> update(Map<Object, Object?> data) async {
    final current = _store.docs[_path]!;
    data.forEach((k, v) => current[k.toString()] = v);
  }
}

// ignore: subtype_of_sealed_class
class _FakeDocumentSnapshot extends Fake
    implements DocumentSnapshot<Map<String, dynamic>> {
  _FakeDocumentSnapshot(this._id, this._data);

  final String _id;
  final Map<String, dynamic>? _data;

  @override
  String get id => _id;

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
  void update<T>(DocumentReference<T> document, T data) {
    final docPath = (document as _FakeDocumentRef).path;
    final updates = Map<Object, Object?>.from(data as Map<Object, Object?>);
    _ops.add(() {
      final current = _store.docs[docPath]!;
      updates.forEach((k, v) => current[k.toString()] = v);
    });
  }

  @override
  Future<void> commit() async {
    if (_store.nextCommitError != null) throw _store.nextCommitError!;
    for (final op in _ops) {
      op();
    }
    _store.batchCommits++;
  }
}
