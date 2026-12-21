import 'dart:async';

import 'package:ekub_hub/features/auth/domain/auth_repository.dart';
import 'package:ekub_hub/features/auth/domain/profile_repository.dart';
import 'package:ekub_hub/features/auth/domain/user.dart';
import 'package:ekub_hub/features/auth/presentation/providers/auth_session_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'Recovers a missing Firebase profile and clears session on sign-out',
    () async {
      const uid = 'firebase-test-member';
      const email = 'member@example.test';
      final auth = _FakeAuthRepository(uid);
      final profiles = _FakeProfileRepository();

      final container = ProviderContainer(
        overrides: [
          authRepositoryProvider.overrideWithValue(auth),
          profileRepositoryProvider.overrideWithValue(profiles),
        ],
      );
      addTearDown(() async {
        container.dispose();
        await auth.dispose();
      });

      final session = container.listen(authSessionProvider, (_, _) {});
      expect(await container.read(authUidProvider.future), isNull);
      expect(session.read(), const AsyncData<User?>(null));

      await auth.signIn(email: email, password: 'local-test-password');
      await container.pump();
      expect(container.read(authUidProvider).asData?.value, uid);

      final profileLookup = profileByUidProvider(uid);
      final missingProfile = isA<ProfileRequired>().having(
        (error) => error.uid,
        'uid',
        uid,
      );
      await expectLater(
        container.read(profileLookup.future),
        throwsA(missingProfile),
      );
      await container.pump();
      expect(session.read().asError?.error, missingProfile);

      final profile = User(
        id: uid,
        fullName: 'Test Member',
        email: email,
        phone: '+251 000 000 001',
        createdAt: DateTime.utc(2026, 12, 18),
      );
      await profiles.upsertOwnProfile(profile);
      container.invalidate(profileLookup);
      expect(await container.read(profileLookup.future), profile);
      await container.pump();

      expect(session.read().asData?.value, profile);

      await auth.signOut();
      await container.pump();

      expect(container.read(authUidProvider).asData?.value, isNull);
      expect(session.read(), const AsyncData<User?>(null));
      expect(await profiles.getByUid(uid), profile);
    },
  );
}

class _FakeAuthRepository implements AuthRepository {
  _FakeAuthRepository(this.uid);

  final String uid;
  final _uidChanges = StreamController<String?>()..add(null);

  @override
  Stream<String?> watchAuthUid() => _uidChanges.stream;

  @override
  Future<void> signIn({required String email, required String password}) async {
    _uidChanges.add(uid);
  }

  @override
  Future<String> register({
    required String email,
    required String password,
  }) async {
    throw UnsupportedError('This test uses an existing Auth account.');
  }

  @override
  Future<void> signOut() async {
    _uidChanges.add(null);
  }

  Future<void> dispose() => _uidChanges.close();
}

class _FakeProfileRepository implements ProfileRepository {
  final _profiles = <String, User>{};

  @override
  Future<User?> getByUid(String uid) async => _profiles[uid];

  @override
  Future<void> upsertOwnProfile(User profile) async {
    _profiles[profile.id] = profile;
  }
}
