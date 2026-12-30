import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../ai_summary/presentation/ai_rules_assistant_card.dart';
import '../../contributions/presentation/contribution_providers.dart';
import '../domain/cycle_period.dart';
import '../domain/equb_group.dart';
import '../domain/equb_roster_entry.dart';
import '../domain/membership.dart';
import 'providers/equb_cache_providers.dart';
import 'providers/equb_providers.dart';

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final asyncGroups = ref.watch(dashboardEqubsAsyncProvider);
    final theme = Theme.of(context);

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text('Dashboard', style: theme.textTheme.headlineSmall),
        const SizedBox(height: 12),
        ...asyncGroups.when(
          loading: () => const [
            Padding(
              padding: EdgeInsets.symmetric(vertical: 32),
              child: Center(child: CircularProgressIndicator()),
            ),
          ],
          error: (error, _) => [
            Card(
              child: ListTile(
                leading: const Icon(Icons.error_outline),
                title: const Text('Could not load Equbs'),
                subtitle: Text('$error'),
                trailing: TextButton(
                  onPressed: () => ref.invalidate(dashboardEqubsAsyncProvider),
                  child: const Text('Retry'),
                ),
              ),
            ),
          ],
          data: (groups) {
            if (groups.isEmpty) {
              return const [Card(child: ListTile(title: Text('No Equbs yet')))];
            }
            return [
              for (final group in groups)
                Card(
                  margin: const EdgeInsets.only(bottom: 12),
                  child: ListTile(
                    title: Text(group.title),
                    subtitle: Text(
                      '${group.contributionAmount} ETB • '
                      '${_frequencyLabel(group.frequency)} • '
                      '${group.memberLimit} members max',
                    ),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => context.pushNamed(
                      'equbDetails',
                      pathParameters: {'equbId': group.id},
                    ),
                  ),
                ),
            ];
          },
        ),
      ],
    );
  }
}

class EqubDetailsScreen extends ConsumerWidget {
  const EqubDetailsScreen({super.key, required this.equbId});

  final String equbId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final viewState = ref.watch(equbDetailsViewProvider(equbId));
    final group = viewState.equb;
    final targetRound = viewState.round;
    final activeRoundId =
        targetRound?.status == CyclePeriodStatus.open ? targetRound?.id : null;
    final payoutRoundId = targetRound?.id;
    final roster = viewState.roster;
    final aiSummary = viewState.aiSummary;

    void refresh() {
      final roundToRefresh =
          targetRound ??
          ref.read(activeRoundProvider(equbId)) ??
          ref.read(latestCompletedRoundProvider(equbId));
      ref.invalidate(equbStreamProvider(equbId));
      ref.invalidate(equbMembershipsStreamProvider(equbId));
      ref.invalidate(equbRoundsStreamProvider(equbId));
      if (roundToRefresh != null) {
        ref.invalidate(
          roundContributionStatusesStreamProvider((
            equbId: equbId,
            roundId: roundToRefresh.id,
          )),
        );
      }
      ref.invalidate(cachedEqubSnapshotProvider(equbId));
    }

    void openRoundScreen(String routeName, String roundId) {
      context.pushNamed(
        routeName,
        pathParameters: {'equbId': equbId, 'roundId': roundId},
      );
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Equb Details', style: theme.textTheme.headlineSmall),
          const SizedBox(height: 4),
          Text('Equb ID: $equbId', style: theme.textTheme.bodySmall),
          const SizedBox(height: 12),
          if (viewState.isLoading)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 32),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (viewState.notFound)
            const Card(child: ListTile(title: Text('Equb group not found.')))
          else if (group == null)
            Card(
              key: const Key('equb-offline-empty'),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.cloud_off_outlined),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Could not load Equb details',
                            style: theme.textTheme.titleMedium,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'No offline cache for this Equb yet. Connect to the internet to load and save its details.',
                    ),
                    const SizedBox(height: 12),
                    FilledButton.tonal(
                      key: const Key('equb-retry-button'),
                      onPressed: refresh,
                      child: const Text('Retry'),
                    ),
                  ],
                ),
              ),
            )
          else ...[
            if (viewState.isFromCache) ...[
              _CachedBannerCard(
                cachedAt: viewState.cachedAt,
                isRefreshing: viewState.isRefreshing,
                onRefresh: refresh,
              ),
              const SizedBox(height: 12),
            ],
            _GroupInfoCard(
              group: group,
              activeMemberCount: roster.length,
              roundSummary: targetRound == null
                  ? null
                  : targetRound.status == CyclePeriodStatus.open
                  ? 'Round ${targetRound.periodNumber} • Open'
                  : 'Round ${targetRound.periodNumber} • Completed',
            ),
            const SizedBox(height: 12),
            if (viewState.isActiveMember &&
                (activeRoundId != null || payoutRoundId != null)) ...[
              Card(
                child: Column(
                  children: [
                    if (activeRoundId != null)
                      _RoundActionTile(
                        title: 'Contribution Submission',
                        isOffline: viewState.isFromCache,
                        onTap: () => openRoundScreen(
                          'submitContribution',
                          activeRoundId,
                        ),
                      ),
                    if (viewState.canReview && activeRoundId != null)
                      _RoundActionTile(
                        title: 'Contribution Review',
                        isOffline: viewState.isFromCache,
                        onTap: () => openRoundScreen(
                          'reviewContributions',
                          activeRoundId,
                        ),
                      ),
                    if (payoutRoundId != null)
                      _RoundActionTile(
                        title: 'Payout & Draw',
                        isOffline: viewState.isFromCache,
                        onTap: () =>
                            openRoundScreen('payoutDraw', payoutRoundId),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
            ],
            if (aiSummary != null) ...[
              AiRulesAssistantCard(
                equb: group,
                round: targetRound,
                localSummary: aiSummary,
                isOffline: viewState.isFromCache,
              ),
              const SizedBox(height: 16),
            ],
            Text('Member Roster', style: theme.textTheme.titleMedium),
            const SizedBox(height: 8),
            if (roster.isEmpty)
              const Card(
                child: ListTile(title: Text('No active members yet.')),
              )
            else
              Card(
                child: Column(
                  children: [
                    for (var i = 0; i < roster.length; i++) ...[
                      if (i > 0) const Divider(height: 1),
                      _RosterTile(entry: roster[i]),
                    ],
                  ],
                ),
              ),
          ],
        ],
      ),
    );
  }
}

class _RoundActionTile extends StatelessWidget {
  const _RoundActionTile({
    required this.title,
    required this.isOffline,
    required this.onTap,
  });

  final String title;
  final bool isOffline;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      dense: true,
      enabled: !isOffline,
      title: Text(title),
      subtitle: isOffline ? const Text('Available when online') : null,
      trailing: const Icon(Icons.chevron_right),
      onTap: isOffline ? null : onTap,
    );
  }
}

class _CachedBannerCard extends StatelessWidget {
  const _CachedBannerCard({
    required this.cachedAt,
    required this.isRefreshing,
    required this.onRefresh,
  });

  final DateTime? cachedAt;
  final bool isRefreshing;
  final VoidCallback onRefresh;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final timestamp = cachedAt == null ? null : _formatTimestamp(cachedAt!);
    final subtitle = isRefreshing
        ? 'Showing cached data while refreshing...'
        : timestamp == null
        ? 'Offline mode • Showing saved snapshot'
        : 'Offline mode • Saved $timestamp';

    return Card(
      key: const Key('cached-snapshot-banner'),
      color: theme.colorScheme.tertiaryContainer,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            MergeSemantics(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ExcludeSemantics(
                    child: Icon(
                      Icons.offline_pin_outlined,
                      color: theme.colorScheme.onTertiaryContainer,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Cached snapshot',
                          style: theme.textTheme.titleSmall?.copyWith(
                            color: theme.colorScheme.onTertiaryContainer,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          subtitle,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onTertiaryContainer,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 4),
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: TextButton(
                key: const Key('cached-refresh-button'),
                onPressed: onRefresh,
                child: Text(
                  'Refresh',
                  style: TextStyle(
                    color: theme.colorScheme.onTertiaryContainer,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _formatTimestamp(DateTime utcTime) {
    final local = utcTime.toLocal();
    final month = local.month.toString().padLeft(2, '0');
    final day = local.day.toString().padLeft(2, '0');
    final hour = local.hour.toString().padLeft(2, '0');
    final minute = local.minute.toString().padLeft(2, '0');
    return '${local.year}-$month-$day $hour:$minute';
  }
}

class _GroupInfoCard extends StatelessWidget {
  const _GroupInfoCard({
    required this.group,
    required this.activeMemberCount,
    this.roundSummary,
  });

  final EqubGroup group;
  final int activeMemberCount;
  final String? roundSummary;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(group.title, style: theme.textTheme.titleLarge),
            const SizedBox(height: 6),
            Text(group.description, style: theme.textTheme.bodyMedium),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                Chip(label: Text('${group.contributionAmount} ETB')),
                Chip(label: Text(_frequencyLabel(group.frequency))),
                Chip(label: Text('$activeMemberCount / ${group.memberLimit} members')),
                if (roundSummary != null) Chip(label: Text(roundSummary!)),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _RosterTile extends StatelessWidget {
  const _RosterTile({required this.entry});

  final EqubRosterEntry entry;

  @override
  Widget build(BuildContext context) {
    final initial = entry.displayName.isNotEmpty
        ? entry.displayName[0].toUpperCase()
        : '?';

    return ListTile(
      leading: CircleAvatar(child: Text(initial)),
      title: Text(entry.displayName),
      subtitle: Text(_roleLabel(entry.role)),
      trailing: _ContributionStatusChip(status: entry.contributionStatus),
    );
  }
}

class _ContributionStatusChip extends StatelessWidget {
  const _ContributionStatusChip({required this.status});

  final ContributionStatus status;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isPaid = status == ContributionStatus.paid;

    return Chip(
      label: Text(isPaid ? 'Paid' : 'Pending'),
      backgroundColor: isPaid
          ? theme.colorScheme.primaryContainer
          : theme.colorScheme.surfaceContainerHighest,
      labelStyle: TextStyle(
        color: isPaid
            ? theme.colorScheme.onPrimaryContainer
            : theme.colorScheme.onSurfaceVariant,
      ),
      side: BorderSide.none,
    );
  }
}

String _frequencyLabel(EqubFrequency frequency) {
  return switch (frequency) {
    EqubFrequency.weekly => 'Weekly',
    EqubFrequency.monthly => 'Monthly',
  };
}

String _roleLabel(MembershipRole role) {
  return switch (role) {
    MembershipRole.organizer => 'Organizer',
    MembershipRole.member => 'Member',
  };
}
