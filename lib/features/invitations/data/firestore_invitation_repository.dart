import 'package:cloud_firestore/cloud_firestore.dart';

import '../../equbs/domain/equb_group.dart';
import '../domain/invitation.dart';
import '../domain/invitation_repository.dart';

class FirestoreInvitationRepository implements InvitationRepository {
  FirestoreInvitationRepository(this._firestore);

  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> get _invitations =>
      _firestore.collection('invitations');

  @override
  Invitation? findByCode(String code) => null;

  @override
  Future<Invitation?> findByCodeAsync(String code) async {
    final normalized = code.trim().toUpperCase();
    if (normalized.isEmpty) {
      return null;
    }
    final snapshot = await _invitations.doc(normalized).get();
    final data = snapshot.data();
    if (!snapshot.exists || data == null) {
      return null;
    }
    return _invitationFromDoc(snapshot);
  }

  @override
  Future<InvitationPreview?> previewByCodeAsync(String code) async {
    final normalized = code.trim().toUpperCase();
    if (normalized.isEmpty) {
      return null;
    }
    final snapshot = await _invitations.doc(normalized).get();
    final data = snapshot.data();
    if (!snapshot.exists || data == null) {
      return null;
    }
    final invitation = _invitationFromDoc(snapshot);
    final equb = _previewEqubFromData(invitation.equbId, data);
    return InvitationPreview(invitation: invitation, equb: equb);
  }

  @override
  Future<Invitation> createInvitationAsync({
    required String equbId,
    required String inviteCode,
    EqubGroup? equb,
  }) async {
    final normalized = inviteCode.trim().toUpperCase();
    final invitation = Invitation(
      id: normalized,
      equbId: equbId,
      inviteCode: normalized,
      qrPayload: 'ekubhub://join?code=$normalized',
    );
    await _invitations.doc(normalized).set({
      'equbId': equbId,
      'inviteCode': normalized,
      'qrPayload': invitation.qrPayload,
      if (equb != null) ...{
        'equbTitle': equb.title,
        'equbDescription': equb.description,
        'contributionAmount': equb.contributionAmount,
        'frequency': equb.frequency.name,
        'memberLimit': equb.memberLimit,
        'organizerId': equb.organizerId,
        'createdAt': Timestamp.fromDate(equb.createdAt.toUtc()),
      },
    });
    return invitation;
  }

  static Invitation _invitationFromDoc(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data()!;
    final code = (data['inviteCode'] as String? ?? doc.id).toUpperCase();
    return Invitation(
      id: doc.id,
      equbId: data['equbId'] as String,
      inviteCode: code,
      qrPayload: data['qrPayload'] as String? ?? 'ekubhub://join?code=$code',
    );
  }

  static EqubGroup? _previewEqubFromData(
    String equbId,
    Map<String, dynamic> data,
  ) {
    final title = data['equbTitle'] as String?;
    final amount = data['contributionAmount'] as num?;
    final frequencyRaw = data['frequency'] as String?;
    final limit = data['memberLimit'] as num?;
    if (title == null ||
        amount == null ||
        frequencyRaw == null ||
        limit == null) {
      return null;
    }
    final createdAtRaw = data['createdAt'] as Timestamp?;
    return EqubGroup(
      id: equbId,
      title: title,
      description: data['equbDescription'] as String? ?? '',
      contributionAmount: amount.toInt(),
      frequency: EqubFrequency.values.byName(frequencyRaw),
      memberLimit: limit.toInt(),
      organizerId: data['organizerId'] as String? ?? '',
      createdAt: createdAtRaw?.toDate() ?? DateTime.fromMillisecondsSinceEpoch(0, isUtc: true),
    );
  }
}
