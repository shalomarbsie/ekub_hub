import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../auth/presentation/providers/auth_session_provider.dart';
import '../../../contributions/presentation/contribution_providers.dart';
import '../../data/drift_local_equb_cache_repository.dart';
import '../../data/local_equb_database.dart';
import '../../domain/cycle_period.dart';
import '../../domain/equb_details_snapshot.dart';
import '../../domain/equb_group.dart';
import '../../domain/equb_roster_entry.dart';
import '../../domain/local_equb_cache_repository.dart';
import '../../domain/membership.dart';
import 'equb_providers.dart';

final localEqubDatabaseProvider = Provider<LocalEqubDatabase>((ref) {
  final db = LocalEqubDatabase();
  ref.onDispose(db.close);
  return db;
});

final localEqubCacheRepositoryProvider = Provider<LocalEqubCacheRepository>((
  ref,
) {
  return DriftLocalEqubCacheRepository(ref.watch(localEqubDatabaseProvider));
});

/// Scopes the local cache to the signed-in account, falling back to the
/// persisted Firebase Auth UID if the remote profile lookup fails offline.
final cacheAccountIdProvider = Provider<String?>((ref) {
  final activeUser = ref.watch(activeUserProvider);
  if (activeUser != null) {
    return activeUser.id;
  }
  if (ref.watch(firebaseAuthEnabledProvider)) {
    return ref.watch(authUidProvider).asData?.value;
  }
  return null;
});

final cachedEqubSnapshotProvider =
    FutureProvider.family<EqubDetailsSnapshot?, String>((ref, equbId) async {
      final accountId = ref.watch(cacheAccountIdProvider);
      if (accountId == null) {
        return null;
      }

      try {
        return await ref
            .watch(localEqubCacheRepositoryProvider)
            .getEqubSnapshot(accountId: accountId, equbId: equbId);
      } on MissingPluginException {
        return null;
      }
    });

@immutable
class EqubDetailsViewState {
  const EqubDetailsViewState({
    this.isLoading = false,
    this.equb,
    this.round,
    this.roster = const [],
    this.isFromCache = false,
    this.isRefreshing = false,
    this.cachedAt,
    this.notFound = false,
    this.isActiveMember = false,
    this.canReview = false,
    this.aiSummary,
  });

  final bool isLoading;
  final EqubGroup? equb;
  final CyclePeriod? round;
  final List<EqubRosterEntry> roster;
  final bool isFromCache;
  final bool isRefreshing;
  final DateTime? cachedAt;
  final bool notFound;
  final bool isActiveMember;
  final bool canReview;
  final String? aiSummary;
}

class _SnapshotWriteDeduper {
  final Map<String, String> _lastSignatures = {};

  bool shouldWrite(EqubDetailsSnapshot snapshot) {
    final key = '${snapshot.accountId}::${snapshot.equb.id}';
    final signature = _signatureFor(snapshot);
    if (_lastSignatures[key] == signature) {
      return false;
    }
    _lastSignatures[key] = signature;
    return true;
  }

  String _signatureFor(EqubDetailsSnapshot snapshot) {
    final equb = snapshot.equb;
    final round = snapshot.round;
    final rosterPart = snapshot.roster
        .map(
          (entry) =>
              '${entry.membershipId}:${entry.userId}:${entry.displayName}:'
              '${entry.role.name}:${entry.contributionStatus.name}',
        )
        .join('|');
    return '${equb.title}|${equb.description}|${equb.contributionAmount}|'
        '${equb.frequency.name}|${equb.memberLimit}|'
        '${round?.id}:${round?.periodNumber}:${round?.status.name}:'
        '${round?.winnerMemberId}|$rosterPart';
  }
}

final _snapshotWriteDeduperProvider = Provider<_SnapshotWriteDeduper>((ref) {
  return _SnapshotWriteDeduper();
});

final equbDetailsViewProvider = Provider.family<EqubDetailsViewState, String>((
  ref,
  equbId,
) {
  final accountId = ref.watch(cacheAccountIdProvider);
  final asyncGroup = ref.watch(equbStreamProvider(equbId));
  final asyncMemberships = ref.watch(equbMembershipsStreamProvider(equbId));
  final asyncRounds = ref.watch(equbRoundsStreamProvider(equbId));
  final asyncCached = ref.watch(cachedEqubSnapshotProvider(equbId));

  // Guard against Riverpod retaining the previous account's FutureProvider data
  // while reloading after an account switch.
  final rawCached = asyncCached.asData?.value;
  final cached =
      rawCached != null && accountId != null && rawCached.accountId == accountId
      ? rawCached
      : null;

  final hasLiveError =
      asyncGroup.hasError ||
      asyncMemberships.hasError ||
      asyncRounds.hasError;
  final isLiveLoading =
      asyncGroup.isLoading ||
      asyncMemberships.isLoading ||
      asyncRounds.isLoading;
  final liveGroup = asyncGroup.asData?.value;

  if (!hasLiveError &&
      !isLiveLoading &&
      asyncGroup is AsyncData<EqubGroup?> &&
      liveGroup == null) {
    return const EqubDetailsViewState(notFound: true);
  }

  if (liveGroup != null && !hasLiveError && !isLiveLoading) {
    return _resolveLiveViewState(
      ref: ref,
      equbId: equbId,
      accountId: accountId,
      liveGroup: liveGroup,
      cached: cached,
    );
  }

  if (cached != null) {
    return _buildCachedViewState(
      cached: cached,
      accountId: accountId,
      isRefreshing: isLiveLoading && !hasLiveError,
    );
  }

  if (hasLiveError) {
    return const EqubDetailsViewState();
  }

  if (isLiveLoading || asyncCached.isLoading) {
    return const EqubDetailsViewState(isLoading: true);
  }

  return const EqubDetailsViewState();
});

EqubDetailsViewState _resolveLiveViewState({
  required Ref ref,
  required String equbId,
  required String? accountId,
  required EqubGroup liveGroup,
  required EqubDetailsSnapshot? cached,
}) {
  final targetRound =
      ref.watch(activeRoundProvider(equbId)) ??
      ref.watch(latestCompletedRoundProvider(equbId));
  final roundStatusesAsync = targetRound == null
      ? null
      : ref.watch(
          roundContributionStatusesStreamProvider((
            equbId: equbId,
            roundId: targetRound.id,
          )),
        );

  if (roundStatusesAsync != null &&
      (roundStatusesAsync.hasError || roundStatusesAsync.isLoading)) {
    if (cached != null) {
      return _buildCachedViewState(
        cached: cached,
        accountId: accountId,
        isRefreshing: roundStatusesAsync.isLoading,
      );
    }
    if (roundStatusesAsync.isLoading) {
      return const EqubDetailsViewState(isLoading: true);
    }
  }

  final roster = ref.watch(equbRosterProvider(equbId));
  final membership = ref.watch(currentMembershipProvider(equbId));
  final isActiveMember = membership?.status == MembershipStatus.active;
  final canReview =
      isActiveMember && membership?.role == MembershipRole.organizer;

  if (accountId != null) {
    _scheduleSnapshotSave(
      ref: ref,
      equbId: equbId,
      snapshot: EqubDetailsSnapshot(
        accountId: accountId,
        equb: liveGroup,
        round: targetRound,
        roster: roster,
        cachedAt: DateTime.now().toUtc(),
      ),
    );
  }

  return EqubDetailsViewState(
    equb: liveGroup,
    round: targetRound,
    roster: roster,
    isActiveMember: isActiveMember,
    canReview: canReview,
    aiSummary: _buildAiSummary(
      group: liveGroup,
      roster: roster,
      round: targetRound,
    ),
  );
}

void _scheduleSnapshotSave({
  required Ref ref,
  required String equbId,
  required EqubDetailsSnapshot snapshot,
}) {
  if (!ref.read(_snapshotWriteDeduperProvider).shouldWrite(snapshot)) {
    return;
  }

  var isDisposed = false;
  ref.onDispose(() => isDisposed = true);
  Future.microtask(() async {
    try {
      await ref
          .read(localEqubCacheRepositoryProvider)
          .saveEqubSnapshot(snapshot);
      if (!isDisposed) {
        ref.invalidate(cachedEqubSnapshotProvider(equbId));
      }
    } on MissingPluginException {
      // Widget tests without a SQLite/path_provider override skip disk writes.
    }
  });
}

EqubDetailsViewState _buildCachedViewState({
  required EqubDetailsSnapshot cached,
  required String? accountId,
  required bool isRefreshing,
}) {
  EqubRosterEntry? currentEntry;
  if (accountId != null) {
    for (final entry in cached.roster) {
      if (entry.userId == accountId) {
        currentEntry = entry;
        break;
      }
    }
  }
  final isActiveMember = currentEntry != null;
  final canReview =
      isActiveMember && currentEntry.role == MembershipRole.organizer;

  return EqubDetailsViewState(
    equb: cached.equb,
    round: cached.round,
    roster: cached.roster,
    isFromCache: true,
    isRefreshing: isRefreshing,
    cachedAt: cached.cachedAt,
    isActiveMember: isActiveMember,
    canReview: canReview,
    aiSummary: _buildAiSummary(
      group: cached.equb,
      roster: cached.roster,
      round: cached.round,
    ),
  );
}

String _buildAiSummary({
  required EqubGroup group,
  required List<EqubRosterEntry> roster,
  required CyclePeriod? round,
}) {
  final totalCount = roster.length;
  final paidCount = roster
      .where((entry) => entry.contributionStatus == ContributionStatus.paid)
      .length;
  final collectedAmount = paidCount * group.contributionAmount;
  final targetAmount = totalCount * group.contributionAmount;

  if (round != null && round.status == CyclePeriodStatus.open) {
    final pendingCount = totalCount - paidCount;
    return 'Round ${round.periodNumber} is open: $paidCount of '
        '$totalCount active members have paid ($collectedAmount of '
        '$targetAmount ETB). $pendingCount contribution(s) remaining.';
  }

  if (round != null && round.status == CyclePeriodStatus.completed) {
    return 'Round ${round.periodNumber} is complete: $paidCount of '
        '$totalCount active members contributed ($targetAmount ETB total).';
  }

  return '${group.title} has $totalCount active member(s) with a '
      '${group.contributionAmount} ETB ${group.frequency.name} contribution.';
}
