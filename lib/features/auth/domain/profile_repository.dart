import 'user.dart';

abstract interface class ProfileRepository {
  Future<User?> getByUid(String uid);
  Future<void> upsertOwnProfile(User profile);
}
