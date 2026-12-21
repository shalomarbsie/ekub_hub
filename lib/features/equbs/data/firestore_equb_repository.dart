import 'package:cloud_firestore/cloud_firestore.dart';

import '../domain/cycle_period.dart';
import '../domain/equb_group.dart';
import '../domain/equb_repository.dart';
import '../domain/equb_roster_entry.dart';
import '../domain/membership.dart';

class FirestoreEqubRepository implements EqubRepository {
  FirestoreEqubRepository(this._firestore);

  final FirebaseFirestore _firestore;
  final Map<String, Map<String, String>> _displayNamesByEqub = {};

  CollectionReference<Map<String, dynamic>> get _equbs =>
      _firestore.collection('equbs');

  @override
  Stream<List<EqubGroup>> watchUserEqubs(String userId) {
    return _equbs
        .where('memberUids', arrayContains: userId)
        .snapshots()
        .map((snapshot) => snapshot.docs.map(_equbFromDoc).toList(growable: false));
  }

  @override
  Stream<EqubGroup?> watchEqub(String equbId) {
    return _equbs.doc(equbId).snapshots().map((doc) {
      if (!doc.exists || doc.data() == null) {
        return null;
      }
      return _equbFromDoc(doc);
    });
  }

  @override
  Stream<List<Membership>> watchMemberships(String equbId) {
    return _equbs.doc(equbId).collection('memberships').snapshots().map((
      snapshot,
    ) {
      final names = <String, String>{};
      final memberships = snapshot.docs
          .map((doc) {
            final data = doc.data();
            final userId = data['userId'] as String;
            final displayName = data['displayName'] as String?;
            if (displayName != null && displayName.trim().isNotEmpty) {
              names[userId] = displayName.trim();
            }
            return _membershipFromDoc(doc, equbId);
          })
          .toList(growable: false);
      _displayNamesByEqub[equbId] = names;
      return memberships;
    });
  }

  @override
  Stream<List<CyclePeriod>> watchRounds(String equbId) {
    return _equbs
        .doc(equbId)
        .collection('rounds')
        .orderBy('periodNumber')
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map((doc) => _roundFromDoc(doc, equbId))
              .toList(growable: false),
        );
  }

  @override
  String? memberDisplayName(String equbId, String userId) =>
      _displayNamesByEqub[equbId]?[userId];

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
  }) async {
    final equbDoc = _equbs.doc();
    final normalizedTitle = title.trim();
    final normalizedDescription = (description ?? '').trim().isNotEmpty
        ? description!.trim()
        : 'Members declare a ${frequency.name} contribution of $contributionAmount ETB.';

    final group = EqubGroup(
      id: equbDoc.id,
      title: normalizedTitle,
      description: normalizedDescription,
      contributionAmount: contributionAmount,
      frequency: frequency,
      memberLimit: memberLimit,
      organizerId: organizerId,
      createdAt: startDate,
    );

    final membershipDoc = equbDoc.collection('memberships').doc(organizerId);
    final roundDoc = equbDoc.collection('rounds').doc('round-01');
    final deadline = frequency == EqubFrequency.weekly
        ? startDate.add(const Duration(days: 7))
        : startDate.add(const Duration(days: 30));

    final batch = _firestore.batch();
    batch.set(equbDoc, {
      'title': group.title,
      'description': group.description,
      'contributionAmount': group.contributionAmount,
      'frequency': group.frequency.name,
      'memberLimit': group.memberLimit,
      'organizerId': group.organizerId,
      'memberUids': [organizerId],
      'createdAt': Timestamp.fromDate(group.createdAt),
    });
    batch.set(membershipDoc, {
      'equbId': equbDoc.id,
      'userId': organizerId,
      if (organizerDisplayName != null && organizerDisplayName.trim().isNotEmpty)
        'displayName': organizerDisplayName.trim(),
      'role': MembershipRole.organizer.name,
      'status': MembershipStatus.active.name,
      'joinedAt': Timestamp.fromDate(startDate),
    });
    batch.set(roundDoc, {
      'equbId': equbDoc.id,
      'periodNumber': 1,
      'deadline': Timestamp.fromDate(deadline),
      'status': CyclePeriodStatus.open.name,
      'winnerMemberId': null,
    });
    await batch.commit();

    return group;
  }

  @override
  List<EqubGroup> allEqubs() => const [];

  @override
  EqubGroup? findEqub(String equbId) => null;

  @override
  List<Membership> membershipsForEqub(String equbId) => const [];

  @override
  void addMembership(Membership membership) {
    throw UnsupportedError(
      'Use Firestore membership writes instead of synchronous addMembership.',
    );
  }

  @override
  List<CyclePeriod> roundsForEqub(String equbId) => const [];

  @override
  Map<String, ContributionStatus> contributionStatusesForEqub(String equbId) =>
      const {};

  @override
  EqubGroup createEqub({
    required String title,
    required int contributionAmount,
    required EqubFrequency frequency,
    required int memberLimit,
    required String organizerId,
    required DateTime startDate,
    String? description,
  }) {
    throw UnsupportedError('Use createEqubAsync with Firestore.');
  }

  static EqubGroup _equbFromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data()!;
    return EqubGroup(
      id: doc.id,
      title: data['title'] as String,
      description: data['description'] as String? ?? '',
      contributionAmount: (data['contributionAmount'] as num).toInt(),
      frequency: EqubFrequency.values.byName(data['frequency'] as String),
      memberLimit: (data['memberLimit'] as num).toInt(),
      organizerId: data['organizerId'] as String,
      createdAt: (data['createdAt'] as Timestamp).toDate(),
    );
  }

  static Membership _membershipFromDoc(
    DocumentSnapshot<Map<String, dynamic>> doc,
    String equbId,
  ) {
    final data = doc.data()!;
    final joinedAt = data['joinedAt'] as Timestamp?;
    return Membership(
      id: doc.id,
      equbId: data['equbId'] as String? ?? equbId,
      userId: data['userId'] as String,
      role: MembershipRole.values.byName(data['role'] as String),
      status: MembershipStatus.values.byName(data['status'] as String),
      joinedAt: joinedAt?.toDate(),
    );
  }

  static CyclePeriod _roundFromDoc(
    DocumentSnapshot<Map<String, dynamic>> doc,
    String equbId,
  ) {
    final data = doc.data()!;
    return CyclePeriod(
      id: doc.id,
      equbId: data['equbId'] as String? ?? equbId,
      periodNumber: (data['periodNumber'] as num).toInt(),
      deadline: (data['deadline'] as Timestamp).toDate(),
      status: CyclePeriodStatus.values.byName(data['status'] as String),
      winnerMemberId: data['winnerMemberId'] as String?,
    );
  }
}
