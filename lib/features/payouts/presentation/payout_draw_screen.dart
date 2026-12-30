import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_riverpod/misc.dart';

import '../../auth/presentation/providers/auth_session_provider.dart';
import '../../equbs/domain/cycle_period.dart';
import '../../equbs/domain/membership.dart';
import '../../equbs/presentation/providers/equb_providers.dart';
import '../domain/payout_draw.dart';
import '../domain/payout_repository.dart';
import 'payout_providers.dart';

class PayoutDrawScreen extends ConsumerStatefulWidget {
  const PayoutDrawScreen({
    super.key,
    required this.equbId,
    required this.roundId,
  });

  final String equbId;
  final String roundId;

  @override
  ConsumerState<PayoutDrawScreen> createState() => _PayoutDrawScreenState();
}

class _PayoutDrawScreenState extends ConsumerState<PayoutDrawScreen> {
  bool _isRunningDraw = false;

  EqubRoundKey get _key => (equbId: widget.equbId, roundId: widget.roundId);

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(activeUserProvider);
    final equb = ref.watch(equbProvider(widget.equbId));
    final round = ref.watch(roundProvider(_key));
    final membership = ref.watch(currentMembershipProvider(widget.equbId));
    final readinessAsync = ref.watch(payoutReadinessAsyncProvider(_key));

    if (equb == null || round == null) {
      return const Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _ScreenHeader(title: 'Payout & draw', subtitle: 'Round unavailable'),
          Padding(
            padding: EdgeInsets.all(16),
            child: Card(
              child: Padding(
                padding: EdgeInsets.all(16),
                child: Text('Equb or round could not be found.'),
              ),
            ),
          ),
        ],
      );
    }

    final isActiveMember =
        user != null &&
        membership != null &&
        membership.status == MembershipStatus.active;

    if (!isActiveMember) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _ScreenHeader(
            title: 'Payout & draw',
            subtitle: '${equb.title} · Round ${round.periodNumber}',
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: _AccessNoticeCard(
              message:
                  'Sign in as an active member of ${equb.title} to view payout readiness and draw results.',
              showSignInAction: user == null,
            ),
          ),
        ],
      );
    }

    final useRest = ref.watch(useRestPayoutsProvider);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _ScreenHeader(
          title: 'Payout & draw',
          subtitle: '${equb.title} · Round ${round.periodNumber}',
          onRefresh: useRest
              ? () => ref.invalidate(payoutReadinessRemoteProvider(_key))
              : null,
        ),
        Expanded(
          child: readinessAsync.when(
            loading: () => const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    CircularProgressIndicator(),
                    SizedBox(height: 12),
                    Text('Checking payout readiness...'),
                  ],
                ),
              ),
            ),
            error: (error, _) {
              var cause = error;
              while (cause is ProviderException) {
                cause = cause.exception;
              }

              final message = switch (cause) {
                PayoutServiceException e => e.message,
                PayoutValidationException e => e.message,
                _ => 'Unable to load payout readiness. Please try again.',
              };
              final canRetry =
                  cause is! PayoutServiceException || cause.isRetryable;

              return Padding(
                padding: const EdgeInsets.all(16),
                child: _RetryableErrorCard(
                  message: message,
                  onRetry: canRetry
                      ? () =>
                            ref.invalidate(payoutReadinessRemoteProvider(_key))
                      : null,
                ),
              );
            },
            data: (readiness) {
              if (readiness == null) {
                return const Padding(
                  padding: EdgeInsets.all(16),
                  child: Card(
                    child: Padding(
                      padding: EdgeInsets.all(16),
                      child: Text('Equb or round could not be found.'),
                    ),
                  ),
                );
              }
              return _buildContent(
                context,
                readiness: readiness,
                round: round,
                isOrganizer: membership.role == MembershipRole.organizer,
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildContent(
    BuildContext context, {
    required PayoutReadiness readiness,
    required CyclePeriod round,
    required bool isOrganizer,
  }) {
    final currentDraw = readiness.currentRoundDraw;
    final isRoundOpen = round.status == CyclePeriodStatus.open;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        if (currentDraw != null)
          _WinnerBannerCard(
            periodNumber: round.periodNumber,
            historyItem: currentDraw,
          )
        else
          _ReadinessBannerCard(readiness: readiness),
        const SizedBox(height: 16),
        Text(
          currentDraw != null
              ? 'Remaining eligible (${readiness.eligibleMembers.length})'
              : 'Eligible members (${readiness.eligibleMembers.length} not yet won)',
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: 8),
        if (readiness.eligibleMembers.isEmpty)
          const Card(
            child: Padding(
              padding: EdgeInsets.all(14),
              child: Text(
                'Cycle complete — all active members have received a turn. Eligibility resets next round.',
              ),
            ),
          )
        else
          Card(
            child: Column(
              children: [
                for (var i = 0; i < readiness.eligibleMembers.length; i++) ...[
                  if (i > 0) const Divider(height: 1),
                  ListTile(
                    dense: true,
                    leading: const Icon(Icons.person_outline),
                    title: Text(readiness.eligibleMembers[i].memberName),
                    subtitle: Text(
                      readiness.eligibleMembers[i].membership.role ==
                              MembershipRole.organizer
                          ? 'Organizer'
                          : 'Member',
                    ),
                  ),
                ],
              ],
            ),
          ),
        const SizedBox(height: 16),
        Text(
          'Past winners (${readiness.pastDraws.length})',
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: 8),
        if (readiness.pastDraws.isEmpty)
          const Card(
            child: Padding(
              padding: EdgeInsets.all(14),
              child: Text('No past payout draws yet.'),
            ),
          )
        else
          Card(
            child: Column(
              children: [
                for (var i = 0; i < readiness.pastDraws.length; i++) ...[
                  if (i > 0) const Divider(height: 1),
                  _PastWinnerTile(item: readiness.pastDraws[i]),
                ],
              ],
            ),
          ),
        const SizedBox(height: 20),
        if (currentDraw != null)
          OutlinedButton(
            key: const ValueKey('back-to-equb-button'),
            onPressed: () => _popRoute(context),
            child: const Text('Back to Equb'),
          )
        else if (isOrganizer) ...[
          Text(
            'Organizer only',
            style: Theme.of(context).textTheme.labelMedium,
          ),
          const SizedBox(height: 6),
          FilledButton(
            key: const ValueKey('run-draw-button'),
            style: FilledButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 14),
            ),
            onPressed:
                !_isRunningDraw && isRoundOpen && readiness.isReadyForDraw
                ? () => _runDraw(context, readiness)
                : null,
            child: _isRunningDraw
                ? SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Theme.of(context).colorScheme.onPrimary,
                      semanticsLabel: 'Running payout draw',
                    ),
                  )
                : const Text('Run draw'),
          ),
          if (isRoundOpen && !readiness.isReadyForDraw) ...[
            const SizedBox(height: 6),
            Text(
              'Approve all contributions to enable draw.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ] else
          const Text(
            'Organizer only: only the group organizer can run the draw once all contributions are approved.',
          ),
      ],
    );
  }

  Future<void> _runDraw(
    BuildContext context,
    PayoutReadiness previousReadiness,
  ) async {
    final useRest = ref.read(useRestPayoutsProvider);
    if (!useRest) {
      try {
        final result = ref
            .read(payoutDrawsProvider.notifier)
            .runDraw(equbId: widget.equbId, roundId: widget.roundId);
        final winnerName = ref
            .read(payoutReadinessProvider(_key))
            ?.currentRoundDraw
            ?.winnerName;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Round ${result.periodNumber} winner: ${winnerName ?? result.selectedWinnerMemberId}',
            ),
          ),
        );
      } on PayoutValidationException catch (error) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(error.message)));
      }
      return;
    }

    setState(() => _isRunningDraw = true);
    try {
      final result = await ref
          .read(payoutDrawsProvider.notifier)
          .runDrawAsync(equbId: widget.equbId, roundId: widget.roundId);
      if (!context.mounted) {
        return;
      }
      String? winnerName;
      for (final member in previousReadiness.eligibleMembers) {
        if (member.membership.id == result.selectedWinnerMemberId) {
          winnerName = member.memberName;
          break;
        }
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Round ${result.periodNumber} winner: ${winnerName ?? result.selectedWinnerMemberId}',
          ),
        ),
      );
    } on PayoutValidationException catch (error) {
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(error.message)));
      }
    } on PayoutServiceException catch (error) {
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(error.message)));
      }
    } finally {
      if (mounted) {
        setState(() => _isRunningDraw = false);
      }
    }
  }
}

class _RetryableErrorCard extends StatelessWidget {
  const _RetryableErrorCard({required this.message, required this.onRetry});

  final String message;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Card(
      color: colorScheme.errorContainer,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            MergeSemantics(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      ExcludeSemantics(
                        child: Icon(
                          Icons.cloud_off_outlined,
                          color: colorScheme.onErrorContainer,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Payout service unavailable',
                          style: Theme.of(context).textTheme.titleMedium
                              ?.copyWith(color: colorScheme.onErrorContainer),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    message,
                    style: TextStyle(color: colorScheme.onErrorContainer),
                  ),
                ],
              ),
            ),
            if (onRetry != null) ...[
              const SizedBox(height: 12),
              FilledButton.icon(
                key: const ValueKey('payout-retry-button'),
                onPressed: onRetry,
                icon: const Icon(Icons.refresh),
                label: const Text('Retry'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _ScreenHeader extends StatelessWidget {
  const _ScreenHeader({
    required this.title,
    required this.subtitle,
    this.onRefresh,
  });

  final String title;
  final String subtitle;
  final VoidCallback? onRefresh;

  @override
  Widget build(BuildContext context) {
    final router = GoRouter.maybeOf(context);
    final navigator = Navigator.maybeOf(context);
    final canPop = router?.canPop() ?? navigator?.canPop() ?? false;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (canPop)
                IconButton(
                  tooltip: 'Back',
                  onPressed: () => _popRoute(context),
                  icon: const Icon(Icons.arrow_back),
                ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: Theme.of(context).textTheme.headlineSmall,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                  ],
                ),
              ),
              if (onRefresh != null)
                IconButton(
                  key: const ValueKey('payout-refresh-button'),
                  tooltip: 'Refresh readiness',
                  onPressed: onRefresh,
                  icon: const Icon(Icons.refresh),
                ),
            ],
          ),
        ),
        const Divider(height: 1),
      ],
    );
  }
}

class _ReadinessBannerCard extends StatelessWidget {
  const _ReadinessBannerCard({required this.readiness});

  final PayoutReadiness readiness;

  @override
  Widget build(BuildContext context) {
    final ready = readiness.isReadyForDraw;
    final colorScheme = Theme.of(context).colorScheme;
    final background = ready
        ? colorScheme.primaryContainer
        : colorScheme.tertiaryContainer;
    final foreground = ready
        ? colorScheme.onPrimaryContainer
        : colorScheme.onTertiaryContainer;

    final summaryParts = <String>[
      '${readiness.approvedCount} of ${readiness.totalActiveMembers} approved',
      if (readiness.pendingCount > 0) '${readiness.pendingCount} pending',
      if (readiness.notSubmittedCount > 0)
        '${readiness.notSubmittedCount} not submitted',
      if (readiness.rejectedCount > 0) '${readiness.rejectedCount} rejected',
    ];

    return MergeSemantics(
      child: Card(
        color: background,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ExcludeSemantics(
                child: Icon(
                  ready ? Icons.check_circle_outline : Icons.hourglass_bottom,
                  color: foreground,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      ready ? 'Ready for draw' : 'Waiting for contributions',
                      style: Theme.of(context).textTheme.titleMedium
                          ?.copyWith(color: foreground),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      ready
                          ? 'All ${readiness.totalActiveMembers} contribution records approved'
                          : summaryParts.join(' · '),
                      style: TextStyle(color: foreground),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _WinnerBannerCard extends StatelessWidget {
  const _WinnerBannerCard({
    required this.periodNumber,
    required this.historyItem,
  });

  final int periodNumber;
  final PayoutHistoryItem historyItem;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return MergeSemantics(
      child: Card(
        color: colorScheme.primaryContainer,
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            children: [
              Text(
                'Round $periodNumber winner',
                style: Theme.of(context).textTheme.labelLarge
                    ?.copyWith(color: colorScheme.onPrimaryContainer),
              ),
              const SizedBox(height: 6),
              Text(
                historyItem.winnerName,
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  color: colorScheme.onPrimaryContainer,
                  fontWeight: FontWeight.w700,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 4),
              Text(
                'Drawn ${_formatDate(historyItem.draw.drawnAt)}',
                style: TextStyle(color: colorScheme.onPrimaryContainer),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PastWinnerTile extends StatelessWidget {
  const _PastWinnerTile({required this.item});

  final PayoutHistoryItem item;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      dense: true,
      leading: Text(
        'Round ${item.draw.periodNumber}',
        style: Theme.of(context).textTheme.labelLarge,
      ),
      title: Text(item.winnerName),
      trailing: Text(_formatDate(item.draw.drawnAt)),
    );
  }
}

class _AccessNoticeCard extends StatelessWidget {
  const _AccessNoticeCard({
    required this.message,
    required this.showSignInAction,
  });

  final String message;
  final bool showSignInAction;

  @override
  Widget build(BuildContext context) {
    final router = GoRouter.maybeOf(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(message),
            if (showSignInAction && router != null) ...[
              const SizedBox(height: 12),
              FilledButton(
                onPressed: () => router.goNamed('signIn'),
                child: const Text('Go to Sign In'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

void _popRoute(BuildContext context) {
  final router = GoRouter.maybeOf(context);
  if (router != null && router.canPop()) {
    router.pop();
  } else {
    Navigator.maybeOf(context)?.maybePop();
  }
}

String _formatDate(DateTime dateTime) {
  final local = dateTime.toLocal();
  const months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];
  return '${local.day} ${months[local.month - 1]} ${local.year}';
}
