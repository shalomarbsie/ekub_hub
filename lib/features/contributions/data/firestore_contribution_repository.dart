import 'package:cloud_firestore/cloud_firestore.dart';

import '../domain/contribution_record.dart';
import '../domain/contribution_repository.dart';

class FirestoreContributionRepository implements ContributionRepository {
  FirestoreContributionRepository(this._firestore);

  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> _contributions(String equbId) =>
      _firestore.collection('equbs').doc(equbId).collection('contributions');

  @override
  Stream<List<ContributionRecord>> watchContributionsForRound({
    required String equbId,
    required String cyclePeriodId,
  }) {
    return _contributions(equbId)
        .where('cyclePeriodId', isEqualTo: cyclePeriodId)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map((doc) => _recordFromDoc(doc, equbId))
              .toList(growable: false),
        );
  }

  @override
  Future<ContributionRecord> submitContributionAsync({
    required String equbId,
    required String cyclePeriodId,
    required String memberId,
    required double declaredAmount,
    String? note,
  }) async {
    if (!declaredAmount.isFinite || declaredAmount <= 0) {
      throw const ContributionValidationException(
        'Declared amount must be a finite number greater than zero.',
      );
    }

    final normalizedNote = _normalizeOptionalText(note);
    final docId = '${cyclePeriodId}_$memberId';
    final docRef = _contributions(equbId).doc(docId);
    final submittedAt = DateTime.now().toUtc();

    final existing = await docRef.get();
    if (existing.exists) {
      final status = existing.data()?['status'] as String?;
      if (status != ContributionStatus.rejected.name) {
        throw const ContributionValidationException(
          'A contribution record already exists for this round.',
        );
      }
    }

    final record = ContributionRecord(
      id: docId,
      equbId: equbId,
      cyclePeriodId: cyclePeriodId,
      memberId: memberId,
      declaredAmount: declaredAmount,
      note: normalizedNote,
      status: ContributionStatus.pending,
      submittedAt: submittedAt,
    );

    await docRef.set({
      'equbId': equbId,
      'cyclePeriodId': cyclePeriodId,
      'memberId': memberId,
      'declaredAmount': declaredAmount,
      'note': normalizedNote,
      'status': ContributionStatus.pending.name,
      'submittedAt': Timestamp.fromDate(submittedAt),
      'reviewerId': null,
      'reviewedAt': null,
      'rejectionReason': null,
    });

    return record;
  }

  @override
  Future<ContributionRecord> approveContributionAsync({
    required String equbId,
    required String contributionId,
    required String reviewerId,
  }) async {
    final docRef = _contributions(equbId).doc(contributionId);
    final snapshot = await docRef.get();
    if (!snapshot.exists || snapshot.data() == null) {
      throw const ContributionValidationException(
        'Contribution record could not be found.',
      );
    }
    final current = _recordFromDoc(snapshot, equbId);
    if (current.status != ContributionStatus.pending) {
      throw const ContributionValidationException(
        'Only pending contribution records can be reviewed.',
      );
    }

    final reviewedAt = DateTime.now().toUtc();
    await docRef.update({
      'status': ContributionStatus.approved.name,
      'reviewerId': reviewerId,
      'reviewedAt': Timestamp.fromDate(reviewedAt),
      'rejectionReason': null,
    });

    return current.copyWith(
      status: ContributionStatus.approved,
      reviewerId: reviewerId,
      reviewedAt: reviewedAt,
      rejectionReason: null,
    );
  }

  @override
  Future<ContributionRecord> rejectContributionAsync({
    required String equbId,
    required String contributionId,
    required String reviewerId,
    required String reason,
  }) async {
    final trimmedReason = reason.trim();
    if (trimmedReason.isEmpty) {
      throw const ContributionValidationException(
        'Rejection reason is required.',
      );
    }

    final docRef = _contributions(equbId).doc(contributionId);
    final snapshot = await docRef.get();
    if (!snapshot.exists || snapshot.data() == null) {
      throw const ContributionValidationException(
        'Contribution record could not be found.',
      );
    }
    final current = _recordFromDoc(snapshot, equbId);
    if (current.status != ContributionStatus.pending) {
      throw const ContributionValidationException(
        'Only pending contribution records can be reviewed.',
      );
    }

    final reviewedAt = DateTime.now().toUtc();
    await docRef.update({
      'status': ContributionStatus.rejected.name,
      'reviewerId': reviewerId,
      'reviewedAt': Timestamp.fromDate(reviewedAt),
      'rejectionReason': trimmedReason,
    });

    return current.copyWith(
      status: ContributionStatus.rejected,
      reviewerId: reviewerId,
      reviewedAt: reviewedAt,
      rejectionReason: trimmedReason,
    );
  }

  @override
  List<ContributionRecord> getAllContributions() => const [];

  @override
  List<ContributionRecord> getContributionsForRound({
    required String equbId,
    required String cyclePeriodId,
  }) => const [];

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
  }) {
    throw UnsupportedError('Use submitContributionAsync with Firestore.');
  }

  @override
  ContributionRecord approveContribution({
    required String contributionId,
    required String reviewerId,
  }) {
    throw UnsupportedError('Use approveContributionAsync with Firestore.');
  }

  @override
  ContributionRecord rejectContribution({
    required String contributionId,
    required String reviewerId,
    required String reason,
  }) {
    throw UnsupportedError('Use rejectContributionAsync with Firestore.');
  }

  static String? _normalizeOptionalText(String? value) {
    if (value == null) {
      return null;
    }
    final trimmed = value.trim();
    return trimmed.isEmpty ? null : trimmed;
  }

  static ContributionRecord _recordFromDoc(
    DocumentSnapshot<Map<String, dynamic>> doc,
    String equbId,
  ) {
    final data = doc.data()!;
    final reviewedAt = data['reviewedAt'] as Timestamp?;
    return ContributionRecord(
      id: doc.id,
      equbId: data['equbId'] as String? ?? equbId,
      cyclePeriodId: data['cyclePeriodId'] as String,
      memberId: data['memberId'] as String,
      declaredAmount: (data['declaredAmount'] as num).toDouble(),
      note: data['note'] as String?,
      status: ContributionStatus.values.byName(data['status'] as String),
      submittedAt: (data['submittedAt'] as Timestamp).toDate(),
      reviewerId: data['reviewerId'] as String?,
      reviewedAt: reviewedAt?.toDate(),
      rejectionReason: data['rejectionReason'] as String?,
    );
  }
}
