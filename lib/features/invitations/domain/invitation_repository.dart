import '../../equbs/domain/equb_group.dart';
import 'invitation.dart';

class InvitationPreview {
  const InvitationPreview({required this.invitation, this.equb});

  final Invitation invitation;
  final EqubGroup? equb;
}

abstract interface class InvitationRepository {
  Invitation? findByCode(String code);

  Future<Invitation?> findByCodeAsync(String code);

  Future<InvitationPreview?> previewByCodeAsync(String code);

  Future<Invitation> createInvitationAsync({
    required String equbId,
    required String inviteCode,
    EqubGroup? equb,
  });
}
