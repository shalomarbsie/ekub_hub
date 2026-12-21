import 'package:cloud_firestore/cloud_firestore.dart';

import '../domain/profile_repository.dart';
import '../domain/user.dart';

class FirestoreProfileRepository implements ProfileRepository {
  FirestoreProfileRepository(this._firestore);

  final FirebaseFirestore _firestore;

  @override
  Future<User?> getByUid(String uid) async {
    final snapshot = await _firestore.collection('users').doc(uid).get();
    final data = snapshot.data();
    if (data == null) {
      return null;
    }

    return User(
      id: snapshot.id,
      fullName: data['fullName'] as String,
      email: data['email'] as String,
      phone: data['phone'] as String,
      createdAt: (data['createdAt'] as Timestamp).toDate(),
    );
  }

  @override
  Future<void> upsertOwnProfile(User profile) {
    final document = _firestore.collection('users').doc(profile.id);

    return _firestore.runTransaction<void>((transaction) async {
      final existing = await transaction.get(document);
      transaction.set(document, {
        'fullName': profile.fullName.trim(),
        'email': profile.email.trim().toLowerCase(),
        'phone': profile.phone.trim(),
        if (!existing.exists)
          'createdAt': Timestamp.fromDate(profile.createdAt),
      }, SetOptions(merge: true));
    });
  }
}
