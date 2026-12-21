import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart' as firebase;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/firebase_auth_repository.dart';
import '../../data/firestore_profile_repository.dart';
import '../../domain/auth_repository.dart';
import '../../domain/profile_repository.dart';
import '../../domain/user.dart';
import 'session_provider.dart';

final firebaseAuthEnabledProvider = Provider<bool>((ref) => false);

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  return FirebaseAuthRepository(firebase.FirebaseAuth.instance);
});

final profileRepositoryProvider = Provider<ProfileRepository>((ref) {
  return FirestoreProfileRepository(FirebaseFirestore.instance);
});

final authUidProvider = StreamProvider<String?>((ref) {
  return ref.watch(authRepositoryProvider).watchAuthUid();
});

class ProfileRequired implements Exception {
  const ProfileRequired(this.uid);

  final String uid;
}

final profileByUidProvider = FutureProvider.autoDispose.family<User, String>((
  ref,
  uid,
) async {
  final profile = await ref.watch(profileRepositoryProvider).getByUid(uid);
  if (profile == null) {
    throw ProfileRequired(uid);
  }
  return profile;
}, retry: (_, _) => null);

final authSessionProvider = Provider<AsyncValue<User?>>((ref) {
  return ref
      .watch(authUidProvider)
      .when<AsyncValue<User?>>(
        loading: () => const AsyncLoading<User?>(),
        error: (error, stackTrace) => AsyncError<User?>(error, stackTrace),
        data: (uid) {
          if (uid == null) {
            return const AsyncData<User?>(null);
          }
          return ref.watch(profileByUidProvider(uid));
        },
      );
});

final activeUserProvider = Provider<User?>((ref) {
  if (ref.watch(firebaseAuthEnabledProvider)) {
    return ref.watch(authSessionProvider).asData?.value;
  }
  return ref.watch(sessionProvider);
});
