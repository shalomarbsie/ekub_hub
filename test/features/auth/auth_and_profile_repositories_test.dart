import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:ekub_hub/features/auth/data/firebase_auth_repository.dart';
import 'package:ekub_hub/features/auth/data/firestore_profile_repository.dart';
import 'package:ekub_hub/features/auth/domain/auth_repository.dart';
import 'package:ekub_hub/features/auth/domain/user.dart' as domain;
import 'package:firebase_auth/firebase_auth.dart' as fb;
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('FirebaseAuthRepository', () {
    late _FakeFirebaseAuth fakeAuth;
    late FirebaseAuthRepository repo;

    setUp(() {
      fakeAuth = _FakeFirebaseAuth();
      repo = FirebaseAuthRepository(fakeAuth);
    });

    tearDown(() => fakeAuth.dispose());

    test('watchAuthUid emits distinct UIDs and null on sign-out', () async {
      final emitted = <String?>[];
      final sub = repo.watchAuthUid().listen(emitted.add);
      addTearDown(sub.cancel);

      fakeAuth.emitUser(null);
      fakeAuth.emitUser(_FakeFbUser('uid-1'));
      fakeAuth.emitUser(_FakeFbUser('uid-1'));
      fakeAuth.emitUser(_FakeFbUser('uid-2'));
      fakeAuth.emitUser(null);
      await pumpEventQueue();

      expect(emitted, [null, 'uid-1', 'uid-2', null]);
    });

    test('register normalizes email and returns uid on success', () async {
      fakeAuth.nextCredential = _FakeUserCredential(_FakeFbUser('uid-new'));

      final uid = await repo.register(
        email: '  New@Example.Test ',
        password: 'password123',
      );

      expect(uid, 'uid-new');
      expect(fakeAuth.lastEmail, 'new@example.test');
    });

    test('register throws AuthFailure on FirebaseAuthException and null user', () async {
      fakeAuth.nextError = fb.FirebaseAuthException(
        code: 'email-already-in-use',
      );
      await expectLater(
        () => repo.register(email: 'a@b.com', password: 'password123'),
        throwsA(
          isA<AuthFailure>().having(
            (e) => e.message,
            'message',
            'That email is already registered.',
          ),
        ),
      );

      fakeAuth.nextError = null;
      fakeAuth.nextCredential = _FakeUserCredential(null);
      await expectLater(
        () => repo.register(email: 'a@b.com', password: 'password123'),
        throwsA(
          isA<AuthFailure>().having(
            (e) => e.message,
            'message',
            'Could not resolve the new account.',
          ),
        ),
      );
    });

    test('signIn succeeds and maps error codes to AuthFailure', () async {
      await repo.signIn(email: '  User@Example.Test ', password: 'pw');
      expect(fakeAuth.lastEmail, 'user@example.test');

      fakeAuth.nextError = fb.FirebaseAuthException(code: 'wrong-password');
      await expectLater(
        () => repo.signIn(email: 'u@e.test', password: 'bad'),
        throwsA(
          isA<AuthFailure>().having(
            (e) => e.message,
            'message',
            'Wrong email or password.',
          ),
        ),
      );

      fakeAuth.nextError = fb.FirebaseAuthException(
        code: 'network-request-failed',
      );
      await expectLater(
        () => repo.signIn(email: 'u@e.test', password: 'bad'),
        throwsA(
          isA<AuthFailure>().having(
            (e) => e.message,
            'message',
            'Check your connection and try again.',
          ),
        ),
      );
    });

    test('signOut succeeds and maps FirebaseAuthException', () async {
      await repo.signOut();
      expect(fakeAuth.signOutCalls, 1);

      fakeAuth.nextError = fb.FirebaseAuthException(code: 'internal-error');
      await expectLater(
        () => repo.signOut(),
        throwsA(
          isA<AuthFailure>().having(
            (e) => e.message,
            'message',
            'Authentication failed. Please try again.',
          ),
        ),
      );
    });
  });

  group('FirestoreProfileRepository', () {
    late _FakeProfileFirestore store;
    late FirestoreProfileRepository repo;

    setUp(() {
      store = _FakeProfileFirestore();
      repo = FirestoreProfileRepository(store);
    });

    test('getByUid returns null when missing and maps User when present', () async {
      expect(await repo.getByUid('uid-missing'), isNull);

      final createdAt = DateTime.utc(2026, 12, 18);
      store.docs['users/uid-1'] = {
        'fullName': 'Abebe Bikila',
        'email': 'abebe@example.test',
        'phone': '+251900000001',
        'createdAt': Timestamp.fromDate(createdAt),
      };

      final user = await repo.getByUid('uid-1');
      expect(user, isNotNull);
      expect(user?.id, 'uid-1');
      expect(user?.fullName, 'Abebe Bikila');
      expect(user?.email, 'abebe@example.test');
      expect(user?.phone, '+251900000001');
      expect(user?.createdAt.toUtc(), createdAt);
    });

    test('upsertOwnProfile creates profile and preserves createdAt on update', () async {
      final firstDate = DateTime.utc(2026, 12, 1);
      await repo.upsertOwnProfile(
        domain.User(
          id: 'uid-1',
          fullName: '  Abebe  ',
          email: '  ABEBE@Example.Test ',
          phone: ' +251900000001 ',
          createdAt: firstDate,
        ),
      );

      final created = store.docs['users/uid-1']!;
      expect(created['fullName'], 'Abebe');
      expect(created['email'], 'abebe@example.test');
      expect(created['phone'], '+251900000001');
      expect((created['createdAt'] as Timestamp).toDate().toUtc(), firstDate);

      await repo.upsertOwnProfile(
        domain.User(
          id: 'uid-1',
          fullName: 'Abebe Updated',
          email: 'abebe@example.test',
          phone: '+251900000002',
          createdAt: DateTime.utc(2026, 12, 30),
        ),
      );

      final updated = store.docs['users/uid-1']!;
      expect(updated['fullName'], 'Abebe Updated');
      expect(updated['phone'], '+251900000002');
      expect((updated['createdAt'] as Timestamp).toDate().toUtc(), firstDate);
    });

    test('propagates FirebaseException on read and write failures', () async {
      store.nextError = FirebaseException(
        plugin: 'cloud_firestore',
        code: 'permission-denied',
      );
      await expectLater(
        () => repo.getByUid('uid-1'),
        throwsA(isA<FirebaseException>()),
      );

      store.nextError = FirebaseException(
        plugin: 'cloud_firestore',
        code: 'unavailable',
      );
      await expectLater(
        () => repo.upsertOwnProfile(
          domain.User(
            id: 'uid-1',
            fullName: 'Abebe',
            email: 'a@b.test',
            phone: '+251900000001',
            createdAt: DateTime.utc(2026, 12, 1),
          ),
        ),
        throwsA(isA<FirebaseException>()),
      );
    });
  });
}

class _FakeFbUser extends Fake implements fb.User {
  _FakeFbUser(this._uid);
  final String _uid;

  @override
  String get uid => _uid;
}

class _FakeUserCredential extends Fake implements fb.UserCredential {
  _FakeUserCredential(this._user);
  final fb.User? _user;

  @override
  fb.User? get user => _user;
}

class _FakeFirebaseAuth extends Fake implements fb.FirebaseAuth {
  final _controller = StreamController<fb.User?>.broadcast();
  fb.FirebaseAuthException? nextError;
  fb.UserCredential? nextCredential;
  String? lastEmail;
  int signOutCalls = 0;

  void emitUser(fb.User? user) => _controller.add(user);

  @override
  Stream<fb.User?> authStateChanges() => _controller.stream;

  @override
  Future<fb.UserCredential> createUserWithEmailAndPassword({
    required String email,
    required String password,
  }) async {
    lastEmail = email;
    if (nextError != null) throw nextError!;
    return nextCredential ?? _FakeUserCredential(_FakeFbUser('uid-default'));
  }

  @override
  Future<fb.UserCredential> signInWithEmailAndPassword({
    required String email,
    required String password,
  }) async {
    lastEmail = email;
    if (nextError != null) throw nextError!;
    return nextCredential ?? _FakeUserCredential(_FakeFbUser('uid-default'));
  }

  @override
  Future<void> signOut() async {
    signOutCalls++;
    if (nextError != null) throw nextError!;
  }

  Future<void> dispose() => _controller.close();
}

class _FakeProfileFirestore extends Fake implements FirebaseFirestore {
  final Map<String, Map<String, dynamic>> docs = {};
  FirebaseException? nextError;

  @override
  CollectionReference<Map<String, dynamic>> collection(String collectionPath) {
    return _FakeCollectionRef(this, collectionPath);
  }

  @override
  Future<T> runTransaction<T>(
    TransactionHandler<T> transactionHandler, {
    Duration timeout = const Duration(seconds: 30),
    int maxAttempts = 5,
  }) async {
    if (nextError != null) throw nextError!;
    return transactionHandler(_FakeTransaction(this));
  }
}

// ignore: subtype_of_sealed_class
class _FakeCollectionRef extends Fake
    implements CollectionReference<Map<String, dynamic>> {
  _FakeCollectionRef(this._store, this._path);
  final _FakeProfileFirestore _store;
  final String _path;

  @override
  DocumentReference<Map<String, dynamic>> doc([String? path]) {
    final id = path ?? 'auto';
    return _FakeDocRef(_store, '$_path/$id', id);
  }
}

// ignore: subtype_of_sealed_class
class _FakeDocRef extends Fake
    implements DocumentReference<Map<String, dynamic>> {
  _FakeDocRef(this._store, this._path, this._id);
  final _FakeProfileFirestore _store;
  final String _path;
  final String _id;

  @override
  String get id => _id;

  @override
  String get path => _path;

  @override
  Future<DocumentSnapshot<Map<String, dynamic>>> get([
    GetOptions? options,
  ]) async {
    if (_store.nextError != null) throw _store.nextError!;
    return _FakeDocSnapshot(_id, _store.docs[_path]);
  }
}

// ignore: subtype_of_sealed_class
class _FakeDocSnapshot extends Fake
    implements DocumentSnapshot<Map<String, dynamic>> {
  _FakeDocSnapshot(this._id, this._data);
  final String _id;
  final Map<String, dynamic>? _data;

  @override
  String get id => _id;

  @override
  bool get exists => _data != null;

  @override
  Map<String, dynamic>? data() => _data;
}

class _FakeTransaction extends Fake implements Transaction {
  _FakeTransaction(this._store);
  final _FakeProfileFirestore _store;

  @override
  Future<DocumentSnapshot<T>> get<T extends Object?>(
    DocumentReference<T> documentReference,
  ) async {
    final ref = documentReference as _FakeDocRef;
    final snap = _FakeDocSnapshot(ref.id, _store.docs[ref.path]);
    return snap as DocumentSnapshot<T>;
  }

  @override
  Transaction set<T>(
    DocumentReference<T> documentReference,
    T data, [
    SetOptions? options,
  ]) {
    final ref = documentReference as _FakeDocRef;
    final incoming = Map<String, dynamic>.from(data as Map<String, dynamic>);
    if (options?.merge == true && _store.docs.containsKey(ref.path)) {
      _store.docs[ref.path] = {..._store.docs[ref.path]!, ...incoming};
    } else {
      _store.docs[ref.path] = incoming;
    }
    return this;
  }
}
