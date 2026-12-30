import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../equbs/domain/equb_group.dart';
import '../domain/qr_scanner_service.dart';
import 'providers/join_providers.dart';

class JoinEqubScreen extends ConsumerStatefulWidget {
  const JoinEqubScreen({super.key});

  @override
  ConsumerState<JoinEqubScreen> createState() => _JoinEqubScreenState();
}

class _JoinEqubScreenState extends ConsumerState<JoinEqubScreen>
    with WidgetsBindingObserver {
  final _inviteCodeController = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    Future.microtask(() {
      if (mounted) {
        ref.read(joinControllerProvider.notifier).reset();
      }
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && mounted) {
      if (ref.read(joinControllerProvider).scanStatus ==
          QrScanStatus.permissionPermanentlyDenied) {
        ref.read(joinControllerProvider.notifier).clearScanStatus();
      }
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _inviteCodeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final joinState = ref.watch(joinControllerProvider);
    final theme = Theme.of(context);

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text('QR Scanner & Join', style: theme.textTheme.headlineSmall),
        const SizedBox(height: 6),
        Text(
          'Scan an organizer\'s QR code or enter the 6-character invite code below.',
          style: theme.textTheme.bodyMedium,
        ),
        const SizedBox(height: 16),
        OutlinedButton.icon(
          key: const Key('scan-button'),
          onPressed: joinState.isScanning
              ? null
              : () async {
                  final code = await ref
                      .read(joinControllerProvider.notifier)
                      .scanInvite();
                  if (mounted && code != null) {
                    _inviteCodeController.text = code;
                  }
                },
          icon: joinState.isScanning
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    semanticsLabel: 'Scanning QR code',
                  ),
                )
              : const Icon(Icons.qr_code_scanner),
          label: Text(
            joinState.isScanning ? 'Scanning...' : 'Scan QR code',
          ),
        ),
        if (joinState.scanStatus case final scanStatus?
            when scanStatus != QrScanStatus.scanned) ...[
          const SizedBox(height: 12),
          Card(
            key: const Key('scan-status'),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  MergeSemantics(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const ExcludeSemantics(
                          child: Icon(Icons.camera_alt_outlined),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(_scanStatusMessage(scanStatus)),
                        ),
                      ],
                    ),
                  ),
                  if (scanStatus ==
                      QrScanStatus.permissionPermanentlyDenied) ...[
                    const SizedBox(height: 8),
                    Align(
                      alignment: AlignmentDirectional.centerEnd,
                      child: TextButton(
                        key: const Key('open-settings-button'),
                        onPressed: () {
                          ref
                              .read(joinControllerProvider.notifier)
                              .openCameraSettings();
                        },
                        child: const Text('Open Settings'),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
        const SizedBox(height: 12),
        TextField(
          key: const Key('invite-code-field'),
          controller: _inviteCodeController,
          textCapitalization: TextCapitalization.characters,
          decoration: InputDecoration(
            labelText: 'Invite code',
            hintText: 'e.g. EKUB01',
            border: const OutlineInputBorder(),
            suffixIcon: joinState.inviteCode.isEmpty
                ? null
                : IconButton(
                    tooltip: 'Clear invite code',
                    onPressed: () {
                      _inviteCodeController.clear();
                      ref.read(joinControllerProvider.notifier).reset();
                    },
                    icon: const Icon(Icons.clear),
                  ),
          ),
          onChanged: ref.read(joinControllerProvider.notifier).setInviteCode,
        ),
        if (joinState.isLoadingPreview) ...[
          const SizedBox(height: 12),
          const Row(
            children: [
              SizedBox(
                width: 16,
                height: 16,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
              SizedBox(width: 10),
              Text('Looking up invite code...'),
            ],
          ),
        ],
        if (joinState.previewEqub case final equb?) ...[
          const SizedBox(height: 16),
          Card(
            key: const Key('equb-preview-card'),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(equb.title, style: theme.textTheme.titleMedium),
                  const SizedBox(height: 4),
                  Text(
                    joinState.previewActiveCount == null
                        ? '${equb.contributionAmount} ETB • '
                              '${_frequencyLabel(equb.frequency)} • '
                              'Up to ${equb.memberLimit} members'
                        : '${equb.contributionAmount} ETB • '
                              '${_frequencyLabel(equb.frequency)} • '
                              '${joinState.previewActiveCount}/${equb.memberLimit} members',
                    style: theme.textTheme.bodyMedium,
                  ),
                  if (equb.description.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Text(equb.description, style: theme.textTheme.bodySmall),
                  ],
                ],
              ),
            ),
          ),
        ],
        const SizedBox(height: 12),
        FilledButton(
          key: const Key('request-join-button'),
          onPressed: joinState.isSubmitting
              ? null
              : () => ref.read(joinControllerProvider.notifier).submitAsync(),
          child: Text(
            joinState.isSubmitting ? 'Sending request...' : 'Request to join',
          ),
        ),
        if (joinState.outcome case final outcome?) ...[
          const SizedBox(height: 16),
          Card(
            key: const Key('join-result'),
            child: ListTile(
              leading: Icon(
                outcome == JoinOutcome.requested
                    ? Icons.check_circle_outline
                    : outcome == JoinOutcome.error
                    ? Icons.error_outline
                    : Icons.info_outline,
              ),
              title: Text(
                _outcomeMessage(outcome, errorMessage: joinState.errorMessage),
              ),
            ),
          ),
        ],
      ],
    );
  }

  String _frequencyLabel(EqubFrequency frequency) {
    return switch (frequency) {
      EqubFrequency.weekly => 'Weekly',
      EqubFrequency.monthly => 'Monthly',
    };
  }

  String _scanStatusMessage(QrScanStatus status) {
    return switch (status) {
      QrScanStatus.scanned => '',
      QrScanStatus.cancelled =>
        'Scan cancelled. Enter the 6-character invite code below.',
      QrScanStatus.permissionDenied =>
        'Camera permission is needed to scan QR codes. You can enter the 6-character invite code manually.',
      QrScanStatus.permissionPermanentlyDenied =>
        'Camera permission is disabled in settings. Enable camera access in Settings or enter the invite code manually.',
      QrScanStatus.unavailable =>
        'Camera scanner is unavailable on this device. Enter the 6-character invite code manually.',
    };
  }

  String _outcomeMessage(JoinOutcome outcome, {String? errorMessage}) {
    return switch (outcome) {
      JoinOutcome.requested => 'Pending approval',
      JoinOutcome.invalidCode => 'Enter a valid 6-character invite code.',
      JoinOutcome.notFound => 'No Equb was found for that invite code.',
      JoinOutcome.alreadyMember => 'You are already a member of this Equb.',
      JoinOutcome.alreadyRequested =>
        'Your request is already pending approval.',
      JoinOutcome.equbFull => 'This Equb has reached its member limit.',
      JoinOutcome.signedOut => 'Sign in to request to join an Equb.',
      JoinOutcome.error =>
        errorMessage ?? 'Could not process your join request. Please try again.',
    };
  }
}
