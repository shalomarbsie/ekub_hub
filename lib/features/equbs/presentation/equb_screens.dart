import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../domain/equb_group.dart';
import '../domain/equb_roster_entry.dart';
import '../domain/membership.dart';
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
    final asyncGroup = ref.watch(equbStreamProvider(equbId));
    final asyncMemberships = ref.watch(equbMembershipsStreamProvider(equbId));
    final membership = ref.watch(currentMembershipProvider(equbId));
    final isActiveMember = membership?.status == MembershipStatus.active;
    final canReview =
        isActiveMember && membership?.role == MembershipRole.organizer;

    final activeRound = ref.watch(activeRoundProvider(equbId));
    final completedRound = ref.watch(latestCompletedRoundProvider(equbId));
    final activeRoundId = activeRound?.id;
    final payoutRoundId = activeRoundId ?? completedRound?.id;

    final roster = ref.watch(equbRosterProvider(equbId));
    final aiSummary = ref.watch(equbAiSummaryProvider(equbId));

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
          ...asyncGroup.when(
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
                  title: const Text('Could not load Equb details'),
                  subtitle: Text('$error'),
                  trailing: TextButton(
                    onPressed: () => ref.invalidate(equbStreamProvider(equbId)),
                    child: const Text('Retry'),
                  ),
                ),
              ),
            ],
            data: (group) {
              if (group == null) {
                return const [
                  Card(child: ListTile(title: Text('Equb group not found.'))),
                ];
              }
              return [
                _GroupInfoCard(
                  group: group,
                  activeMemberCount: roster.length,
                  roundSummary: activeRound != null
                      ? 'Round ${activeRound.periodNumber} • Open'
                      : completedRound != null
                      ? 'Round ${completedRound.periodNumber} • Completed'
                      : null,
                ),
                const SizedBox(height: 12),
                if (aiSummary != null) ...[
                  _AiSummaryCard(summary: aiSummary),
                  const SizedBox(height: 12),
                ],
                if (isActiveMember &&
                    (activeRoundId != null || payoutRoundId != null)) ...[
                  Card(
                    child: Column(
                      children: [
                        if (isActiveMember && activeRoundId != null)
                          ListTile(
                            dense: true,
                            title: const Text('Contribution Submission'),
                            trailing: const Icon(Icons.chevron_right),
                            onTap: () => openRoundScreen(
                              'submitContribution',
                              activeRoundId,
                            ),
                          ),
                        if (canReview && activeRoundId != null)
                          ListTile(
                            dense: true,
                            title: const Text('Contribution Review'),
                            trailing: const Icon(Icons.chevron_right),
                            onTap: () => openRoundScreen(
                              'reviewContributions',
                              activeRoundId,
                            ),
                          ),
                        if (isActiveMember && payoutRoundId != null)
                          ListTile(
                            dense: true,
                            title: const Text('Payout & Draw'),
                            trailing: const Icon(Icons.chevron_right),
                            onTap: () =>
                                openRoundScreen('payoutDraw', payoutRoundId),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                ],
                Text('Member Roster', style: theme.textTheme.titleMedium),
                const SizedBox(height: 8),
                asyncMemberships.when(
                  loading: () => const Card(
                    child: Padding(
                      padding: EdgeInsets.all(16),
                      child: Center(child: CircularProgressIndicator()),
                    ),
                  ),
                  error: (error, _) => Card(
                    child: ListTile(
                      leading: const Icon(Icons.error_outline),
                      title: const Text('Could not load member roster'),
                      subtitle: Text('$error'),
                    ),
                  ),
                  data: (_) {
                    if (roster.isEmpty) {
                      return const Card(
                        child: ListTile(title: Text('No active members yet.')),
                      );
                    }
                    return Card(
                      child: Column(
                        children: [
                          for (var i = 0; i < roster.length; i++) ...[
                            if (i > 0) const Divider(height: 1),
                            _RosterTile(entry: roster[i]),
                          ],
                        ],
                      ),
                    );
                  },
                ),
              ];
            },
          ),
        ],
      ),
    );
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

class _AiSummaryCard extends StatelessWidget {
  const _AiSummaryCard({required this.summary});

  final String summary;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      color: theme.colorScheme.secondaryContainer,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.auto_awesome,
                  size: 20,
                  color: theme.colorScheme.onSecondaryContainer,
                ),
                const SizedBox(width: 8),
                Text(
                  'AI Summary',
                  style: theme.textTheme.titleMedium?.copyWith(
                    color: theme.colorScheme.onSecondaryContainer,
                  ),
                ),
                const Spacer(),
                Text(
                  'Sample',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: theme.colorScheme.onSecondaryContainer,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              summary,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSecondaryContainer,
              ),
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
