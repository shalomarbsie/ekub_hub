import 'package:ekub_hub/core/demo/demo_ids.dart';
import 'package:ekub_hub/features/auth/domain/user.dart';
import 'package:ekub_hub/features/auth/presentation/providers/auth_session_provider.dart';
import 'package:ekub_hub/features/auth/presentation/providers/session_provider.dart';
import 'package:ekub_hub/features/equbs/data/in_memory_equb_repository.dart';
import 'package:ekub_hub/features/equbs/presentation/providers/equb_providers.dart';
import 'package:ekub_hub/features/invitations/data/fake_qr_scanner_service.dart';
import 'package:ekub_hub/features/invitations/data/in_memory_invitation_repository.dart';
import 'package:ekub_hub/features/invitations/domain/camera_permission_client.dart';
import 'package:ekub_hub/features/invitations/domain/qr_scanner_service.dart';
import 'package:ekub_hub/features/invitations/presentation/join_equb_screen.dart';
import 'package:ekub_hub/features/invitations/presentation/providers/join_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _JoinScreenHarness extends ConsumerStatefulWidget {
  const _JoinScreenHarness();

  @override
  ConsumerState<_JoinScreenHarness> createState() => _JoinScreenHarnessState();
}

class _JoinScreenHarnessState extends ConsumerState<_JoinScreenHarness> {
  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      if (mounted) {
        ref.read(sessionProvider.notifier).signInAsDemo(DemoIds.prospectUserId);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return const MaterialApp(home: Scaffold(body: JoinEqubScreen()));
  }
}

class _SpyCameraPermissionClient implements CameraPermissionClient {
  int openSettingsCalls = 0;

  @override
  Future<CameraPermissionStatus> request() async =>
      CameraPermissionStatus.permanentlyDenied;

  @override
  Future<bool> openSettings() async {
    openSettingsCalls++;
    return true;
  }
}

void main() {
  testWidgets('scans, previews Equb, requests to join, and validates errors', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          qrScannerServiceProvider.overrideWithValue(FakeQrScannerService()),
        ],
        child: const _JoinScreenHarness(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Scan QR code'), findsOneWidget);
    await tester.tap(find.byKey(const Key('scan-button')));
    await tester.pumpAndSettle();
    final inviteField = tester.widget<TextField>(
      find.byKey(const Key('invite-code-field')),
    );
    expect(inviteField.controller?.text, DemoIds.merchantInviteCode);
    expect(find.byKey(const Key('equb-preview-card')), findsOneWidget);
    expect(find.text('Merchant Equb'), findsOneWidget);

    await tester.tap(find.byKey(const Key('request-join-button')));
    await tester.pumpAndSettle();
    expect(find.text('Pending approval'), findsOneWidget);

    await tester.enterText(
      find.byKey(const Key('invite-code-field')),
      'ZZZZZZ',
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('equb-preview-card')), findsNothing);

    await tester.tap(find.byKey(const Key('request-join-button')));
    await tester.pumpAndSettle();
    expect(
      find.text('No Equb was found for that invite code.'),
      findsOneWidget,
    );
  });

  testWidgets('permissionDenied shows fallback without Open Settings and allows manual entry', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          qrScannerServiceProvider.overrideWithValue(
            FakeQrScannerService(
              result: const QrScanResult.permissionDenied(),
            ),
          ),
        ],
        child: const _JoinScreenHarness(),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('scan-button')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('scan-status')), findsOneWidget);
    expect(
      find.textContaining('Camera permission is needed'),
      findsOneWidget,
    );
    expect(find.byKey(const Key('open-settings-button')), findsNothing);

    await tester.enterText(
      find.byKey(const Key('invite-code-field')),
      DemoIds.merchantInviteCode,
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('equb-preview-card')), findsOneWidget);

    await tester.tap(find.byKey(const Key('request-join-button')));
    await tester.pumpAndSettle();
    expect(find.text('Pending approval'), findsOneWidget);
  });

  testWidgets(
    'permissionPermanentlyDenied shows Open Settings, invokes settings, and clears on app resume',
    (tester) async {
      final permissionClient = _SpyCameraPermissionClient();
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            cameraPermissionClientProvider.overrideWithValue(permissionClient),
            qrScannerServiceProvider.overrideWithValue(
              FakeQrScannerService(
                result: const QrScanResult.permissionPermanentlyDenied(),
              ),
            ),
          ],
          child: const _JoinScreenHarness(),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('scan-button')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('scan-status')), findsOneWidget);
      expect(
        find.textContaining('Camera permission is disabled in settings'),
        findsOneWidget,
      );
      expect(find.byKey(const Key('open-settings-button')), findsOneWidget);

      await tester.tap(find.byKey(const Key('open-settings-button')));
      await tester.pumpAndSettle();
      expect(permissionClient.openSettingsCalls, 1);

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('scan-status')), findsNothing);
    },
  );

  testWidgets('cancelled and unavailable show clear messages without Open Settings', (
    tester,
  ) async {
    for (final entry in {
      const QrScanResult.cancelled(): 'Scan cancelled.',
      const QrScanResult.unavailable(): 'Camera scanner is unavailable',
    }.entries) {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            qrScannerServiceProvider.overrideWithValue(
              FakeQrScannerService(result: entry.key),
            ),
          ],
          child: const _JoinScreenHarness(),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('scan-button')));
      await tester.pumpAndSettle();
      expect(find.textContaining(entry.value), findsOneWidget);
      expect(find.byKey(const Key('open-settings-button')), findsNothing);
    }
  });

  testWidgets(
    'async live-invite flow: scans valid code, handles invalid/notFound, and submits join request',
    (tester) async {
      final equbRepo = InMemoryEqubRepository();
      final inviteRepo = InMemoryInvitationRepository();
      final prospect = User(
        id: DemoIds.prospectUserId,
        fullName: 'Demo Prospect',
        email: 'prospect@example.test',
        phone: '+251900000003',
        createdAt: DateTime.utc(2026, 12, 1),
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            firebaseAuthEnabledProvider.overrideWithValue(true),
            activeUserProvider.overrideWithValue(prospect),
            equbRepositoryProvider.overrideWithValue(equbRepo),
            invitationRepositoryProvider.overrideWithValue(inviteRepo),
            qrScannerServiceProvider.overrideWithValue(FakeQrScannerService()),
          ],
          child: const MaterialApp(home: Scaffold(body: JoinEqubScreen())),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('scan-button')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('equb-preview-card')), findsOneWidget);
      expect(find.text('Merchant Equb'), findsOneWidget);

      await tester.tap(find.byKey(const Key('request-join-button')));
      await tester.pumpAndSettle();
      expect(find.text('Pending approval'), findsOneWidget);

      await tester.enterText(find.byKey(const Key('invite-code-field')), 'bad');
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('request-join-button')));
      await tester.pumpAndSettle();
      expect(
        find.text('Enter a valid 6-character invite code.'),
        findsOneWidget,
      );

      await tester.enterText(
        find.byKey(const Key('invite-code-field')),
        'ZZZZZZ',
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('request-join-button')));
      await tester.pumpAndSettle();
      expect(
        find.text('No Equb was found for that invite code.'),
        findsOneWidget,
      );
    },
  );
}
