import '../../../core/demo/demo_ids.dart';
import '../../equbs/domain/equb_group.dart';
import '../domain/invitation.dart';
import '../domain/invitation_repository.dart';

class InMemoryInvitationRepository implements InvitationRepository {
  final Map<String, Invitation> _invitations = {
    DemoIds.merchantInviteCode: Invitation(
      id: DemoIds.merchantInvitationId,
      equbId: DemoIds.merchantEqubId,
      inviteCode: DemoIds.merchantInviteCode,
      qrPayload: 'ekubhub://join?code=${DemoIds.merchantInviteCode}',
    ),
  };

  @override
  Invitation? findByCode(String code) => _invitations[code];

  @override
  Future<Invitation?> findByCodeAsync(String code) async => findByCode(code);

  @override
  Future<InvitationPreview?> previewByCodeAsync(String code) async {
    final invitation = findByCode(code);
    if (invitation == null) {
      return null;
    }
    return InvitationPreview(invitation: invitation);
  }

  @override
  Future<Invitation> createInvitationAsync({
    required String equbId,
    required String inviteCode,
    EqubGroup? equb,
  }) async {
    final normalized = inviteCode.trim().toUpperCase();
    final invitation = Invitation(
      id: 'invite-$equbId-$normalized',
      equbId: equbId,
      inviteCode: normalized,
      qrPayload: 'ekubhub://join?code=$normalized',
    );
    _invitations[normalized] = invitation;
    return invitation;
  }
}
