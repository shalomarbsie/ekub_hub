import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../auth/presentation/providers/auth_session_provider.dart';
import '../../../equbs/domain/equb_group.dart';
import '../../../equbs/domain/equb_repository.dart';
import '../../../equbs/domain/membership.dart';
import '../../../equbs/presentation/providers/equb_providers.dart';
import '../../data/camera_qr_scanner_service.dart';
import '../../data/firestore_invitation_repository.dart';
import '../../data/in_memory_invitation_repository.dart';
import '../../data/permission_handler_camera_client.dart';
import '../../domain/camera_permission_client.dart';
import '../../domain/invitation_repository.dart';
import '../../domain/invite_payload_parser.dart';
import '../../domain/qr_scanner_service.dart';
import '../qr_scanner_screen.dart';

enum JoinOutcome {
  requested,
  invalidCode,
  notFound,
  alreadyMember,
  alreadyRequested,
  equbFull,
  signedOut,
  error,
}

class JoinState {
  const JoinState({
    this.inviteCode = '',
    this.isScanning = false,
    this.isLoadingPreview = false,
    this.isSubmitting = false,
    this.scanStatus,
    this.outcome,
    this.errorMessage,
    this.previewEqub,
    this.previewActiveCount,
  });

  final String inviteCode;
  final bool isScanning;
  final bool isLoadingPreview;
  final bool isSubmitting;
  final QrScanStatus? scanStatus;
  final JoinOutcome? outcome;
  final String? errorMessage;
  final EqubGroup? previewEqub;
  final int? previewActiveCount;
}

final invitationRepositoryProvider = Provider<InvitationRepository>((ref) {
  if (ref.watch(firebaseAuthEnabledProvider)) {
    return FirestoreInvitationRepository(FirebaseFirestore.instance);
  }
  return InMemoryInvitationRepository();
});

final cameraPermissionClientProvider = Provider<CameraPermissionClient>((ref) {
  return PermissionHandlerCameraClient();
});

final qrScannerServiceProvider = Provider<QrScannerService>((ref) {
  return CameraQrScannerService(
    permissionClient: ref.watch(cameraPermissionClientProvider),
    presentScanner: ref.watch(qrScannerPresenterProvider),
  );
});

final joinControllerProvider = NotifierProvider<JoinController, JoinState>(
  JoinController.new,
);

class JoinController extends Notifier<JoinState> {
  @override
  JoinState build() => const JoinState();

  void reset() {
    state = const JoinState();
  }

  void setInviteCode(String value) {
    if (ref.read(firebaseAuthEnabledProvider)) {
      final code = parseInviteCode(value);
      state = JoinState(
        inviteCode: value,
        isLoadingPreview: code != null,
      );
      if (code != null) {
        _loadPreviewAsync(value, code);
      }
      return;
    }

    final preview = _resolvePreview(value);
    state = JoinState(
      inviteCode: value,
      previewEqub: preview.equb,
      previewActiveCount: preview.activeCount,
    );
  }

  void clearScanStatus() {
    if (state.scanStatus == null) {
      return;
    }
    state = JoinState(
      inviteCode: state.inviteCode,
      isScanning: state.isScanning,
      isLoadingPreview: state.isLoadingPreview,
      isSubmitting: state.isSubmitting,
      outcome: state.outcome,
      errorMessage: state.errorMessage,
      previewEqub: state.previewEqub,
      previewActiveCount: state.previewActiveCount,
    );
  }

  Future<bool> openCameraSettings() {
    return ref.read(cameraPermissionClientProvider).openSettings();
  }

  Future<void> _loadPreviewAsync(String rawValue, String code) async {
    try {
      final preview = await ref
          .read(invitationRepositoryProvider)
          .previewByCodeAsync(code);
      if (!ref.mounted || state.inviteCode != rawValue) {
        return;
      }
      final equb =
          preview?.equb ??
          (preview == null
              ? null
              : ref.read(equbProvider(preview.invitation.equbId)));
      final activeCount = equb == null ? null : _readableActiveCount(equb.id);
      state = JoinState(
        inviteCode: rawValue,
        previewEqub: equb,
        previewActiveCount: activeCount,
      );
    } on Object catch (error) {
      if (!ref.mounted || state.inviteCode != rawValue) {
        return;
      }
      state = JoinState(
        inviteCode: rawValue,
        outcome: JoinOutcome.error,
        errorMessage: 'Could not look up invite code: $error',
      );
    }
  }

  /// Returns the active member count only when the caller can actually read
  /// the Equb's roster; returns `null` when unavailable/denied so the UI never
  /// shows a misleading `0/N`.
  int? _readableActiveCount(String equbId) {
    final memberships = ref
        .read(equbMembershipsStreamProvider(equbId))
        .asData
        ?.value;
    if (memberships == null || memberships.isEmpty) {
      return null;
    }
    return memberships
        .where((m) => m.status == MembershipStatus.active)
        .length;
  }

  Future<String?> scanInvite() async {
    state = JoinState(
      inviteCode: state.inviteCode,
      isScanning: true,
      previewEqub: state.previewEqub,
      previewActiveCount: state.previewActiveCount,
    );

    try {
      final result = await ref
          .read(qrScannerServiceProvider)
          .scanInvitePayload();
      if (result.status != QrScanStatus.scanned) {
        state = JoinState(
          inviteCode: state.inviteCode,
          scanStatus: result.status,
          previewEqub: state.previewEqub,
          previewActiveCount: state.previewActiveCount,
        );
        return null;
      }

      final code = parseInviteCode(result.payload ?? '');
      if (code == null) {
        state = JoinState(
          inviteCode: state.inviteCode,
          outcome: JoinOutcome.invalidCode,
          previewEqub: state.previewEqub,
          previewActiveCount: state.previewActiveCount,
        );
        return null;
      }

      if (ref.read(firebaseAuthEnabledProvider)) {
        state = JoinState(
          inviteCode: code,
          scanStatus: QrScanStatus.scanned,
          isLoadingPreview: true,
        );
        await _loadPreviewAsync(code, code);
        return code;
      }

      final preview = _resolvePreview(code);
      state = JoinState(
        inviteCode: code,
        scanStatus: QrScanStatus.scanned,
        previewEqub: preview.equb,
        previewActiveCount: preview.activeCount,
      );
      return code;
    } catch (_) {
      state = JoinState(
        inviteCode: state.inviteCode,
        scanStatus: QrScanStatus.unavailable,
        previewEqub: state.previewEqub,
        previewActiveCount: state.previewActiveCount,
      );
      return null;
    }
  }

  JoinOutcome submit() {
    // Keep this order: signedOut, invalidCode, notFound,
    // alreadyMember, alreadyRequested, equbFull, then requested.
    final user = ref.read(activeUserProvider);
    if (user == null) {
      return _finish(JoinOutcome.signedOut);
    }

    final code = parseInviteCode(state.inviteCode);
    if (code == null) {
      return _finish(JoinOutcome.invalidCode);
    }

    final invitation = ref.read(invitationRepositoryProvider).findByCode(code);
    if (invitation == null) {
      return _finish(JoinOutcome.notFound);
    }

    final equb = ref.read(equbProvider(invitation.equbId));
    if (equb == null) {
      return _finish(JoinOutcome.notFound);
    }

    final memberships = ref.read(membershipsForEqubProvider(invitation.equbId));
    var hasPendingRequest = false;
    for (final membership in memberships) {
      if (membership.userId != user.id) {
        continue;
      }
      if (membership.status == MembershipStatus.active) {
        return _finish(JoinOutcome.alreadyMember);
      }
      if (membership.status == MembershipStatus.pending) {
        hasPendingRequest = true;
      }
    }
    if (hasPendingRequest) {
      return _finish(JoinOutcome.alreadyRequested);
    }

    // Pending requests do not take a member slot until they become active.
    final activeCount = memberships
        .where((membership) => membership.status == MembershipStatus.active)
        .length;
    if (activeCount >= equb.memberLimit) {
      return _finish(JoinOutcome.equbFull);
    }

    ref
        .read(equbRepositoryProvider)
        .addMembership(
          Membership(
            id: 'membership-${equb.id}-${user.id}',
            equbId: equb.id,
            userId: user.id,
            role: MembershipRole.member,
            status: MembershipStatus.pending,
          ),
        );
    ref.invalidate(membershipsForEqubProvider(equb.id));

    return _finish(
      JoinOutcome.requested,
      previewEqub: equb,
      previewActiveCount: activeCount,
    );
  }

  Future<JoinOutcome> submitAsync() async {
    if (!ref.read(firebaseAuthEnabledProvider)) {
      return submit();
    }

    final user = ref.read(activeUserProvider);
    if (user == null) {
      return _finish(JoinOutcome.signedOut);
    }

    final code = parseInviteCode(state.inviteCode);
    if (code == null) {
      return _finish(JoinOutcome.invalidCode);
    }

    state = JoinState(
      inviteCode: state.inviteCode,
      isSubmitting: true,
      previewEqub: state.previewEqub,
      previewActiveCount: state.previewActiveCount,
    );

    try {
      final preview = await ref
          .read(invitationRepositoryProvider)
          .previewByCodeAsync(code);
      if (preview == null) {
        return _finish(JoinOutcome.notFound, clearPreview: true);
      }

      final knownEqub = preview.equb ?? state.previewEqub;
      final readableCount = _readableActiveCount(preview.invitation.equbId);
      if (knownEqub != null &&
          readableCount != null &&
          readableCount >= knownEqub.memberLimit) {
        return _finish(
          JoinOutcome.equbFull,
          previewEqub: knownEqub,
          previewActiveCount: readableCount,
        );
      }

      await ref
          .read(equbRepositoryProvider)
          .requestMembershipAsync(
            equbId: preview.invitation.equbId,
            userId: user.id,
            inviteCode: code,
            displayName: user.fullName,
          );
      ref.invalidate(equbMembershipsStreamProvider(preview.invitation.equbId));

      return _finish(
        JoinOutcome.requested,
        previewEqub: knownEqub,
        previewActiveCount: readableCount ?? state.previewActiveCount,
      );
    } on MembershipRequestException catch (error) {
      final outcome = switch (error.code) {
        'already_member' => JoinOutcome.alreadyMember,
        'already_requested' => JoinOutcome.alreadyRequested,
        'equb_full' => JoinOutcome.equbFull,
        'not_found' => JoinOutcome.notFound,
        _ => JoinOutcome.error,
      };
      return _finish(
        outcome,
        errorMessage: outcome == JoinOutcome.error ? error.message : null,
      );
    } on Object catch (error) {
      return _finish(
        JoinOutcome.error,
        errorMessage: 'Could not send join request: $error',
      );
    }
  }

  ({EqubGroup? equb, int activeCount}) _resolvePreview(String rawCode) {
    final code = parseInviteCode(rawCode);
    if (code == null) {
      return (equb: null, activeCount: 0);
    }
    final invitation = ref.read(invitationRepositoryProvider).findByCode(code);
    if (invitation == null) {
      return (equb: null, activeCount: 0);
    }
    final equb = ref.read(equbProvider(invitation.equbId));
    if (equb == null) {
      return (equb: null, activeCount: 0);
    }
    final activeCount = ref
        .read(membershipsForEqubProvider(equb.id))
        .where((membership) => membership.status == MembershipStatus.active)
        .length;
    return (equb: equb, activeCount: activeCount);
  }

  JoinOutcome _finish(
    JoinOutcome outcome, {
    EqubGroup? previewEqub,
    int? previewActiveCount,
    String? errorMessage,
    bool clearPreview = false,
  }) {
    final fallback = clearPreview || ref.read(firebaseAuthEnabledProvider)
        ? (
            equb: clearPreview ? null : state.previewEqub,
            activeCount: clearPreview ? null : state.previewActiveCount,
          )
        : _resolvePreview(state.inviteCode);
    state = JoinState(
      inviteCode: state.inviteCode,
      outcome: outcome,
      errorMessage: errorMessage,
      previewEqub: previewEqub ?? fallback.equb,
      previewActiveCount: previewActiveCount ?? fallback.activeCount,
    );
    return outcome;
  }
}
