abstract interface class AuthRepository {
  Stream<String?> watchAuthUid();

  Future<String> register({required String email, required String password});

  Future<void> signIn({required String email, required String password});

  Future<void> signOut();
}

class AuthFailure implements Exception {
  const AuthFailure(this.message);

  final String message;

  @override
  String toString() => message;
}
