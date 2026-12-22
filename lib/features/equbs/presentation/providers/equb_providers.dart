import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../auth/presentation/providers/auth_session_provider.dart';
import '../../../auth/presentation/providers/session_provider.dart';
import '../../../contributions/domain/contribution_record.dart'
    as contributions;
import '../../../contributions/presentation/contribution_providers.dart';
import '../../data/firestore_equb_repository.dart';
import '../../data/in_memory_equb_repository.dart';
import '../../domain/cycle_period.dart';
import '../../domain/equb_group.dart';
import '../../domain/equb_repository.dart';
import '../../domain/equb_roster_entry.dart';
import '../../domain/membership.dart';

typedef EqubRoundKey = ({String equbId, String roundId});

final equbRepositoryProvider = Provider<EqubRepository>((ref) {
  if (ref.watch(firebaseAuthEnabledProvider)) {
    return FirestoreEqubRepository(FirebaseFirestore.instance);
  }
  return InMemoryEqubRepository();
});

final equbGroupsProvider =
    NotifierProvider<EqubGroupsController, List<EqubGroup>>(
      EqubGroupsController.new,
    );

class EqubGroupsController extends Notifier<List<EqubGroup>> {
  @override
  List<EqubGroup> build() {
    return ref.watch(equbRepositoryProvider).allEqubs();
  }

  EqubGroup createEqub({
    required String title,
    required int contributionAmount,
    required EqubFrequency frequency,
    required int memberLimit,
    required String organizerId,
    required DateTime startDate,
    String? description,
  }) {
    final created = ref
        .read(equbRepositoryProvider)
        .createEqub(
          title: title,
          contributionAmount: contributionAmount,
          frequency: frequency,
          memberLimit: memberLimit,
          organizerId: organizerId,
          startDate: startDate,
          description: description,
        );
    state = ref.read(equbRepositoryProvider).allEqubs();
    return created;
  }

  Future<EqubGroup> createEqubAsync({
    required String title,
    required int contributionAmount,
    required EqubFrequency frequency,
    required int memberLimit,
    required String organizerId,
    required DateTime startDate,
    String? description,
    String? organizerDisplayName,
  }) async {
    final created = await ref
        .read(equbRepositoryProvider)
        .createEqubAsync(
          title: title,
          contributionAmount: contributionAmount,
          frequency: frequency,
          memberLimit: memberLimit,
          organizerId: organizerId,
          startDate: startDate,
          description: description,
          organizerDisplayName: organizerDisplayName,
        );
    state = ref.read(equbRepositoryProvider).allEqubs();
    return created;
  }
}

final dashboardEqubsAsyncProvider = StreamProvider<List<EqubGroup>>((ref) {
  final user = ref.watch(activeUserProvider);
  if (user == null) {
    return Stream.value(const <EqubGroup>[]);
  }
  return ref.watch(equbRepositoryProvider).watchUserEqubs(user.id);
}, retry: (_, _) => null);

final dashboardEqubsProvider = Provider<List<EqubGroup>>((ref) {
  final streamGroups = ref.watch(dashboardEqubsAsyncProvider).asData?.value;
  if (streamGroups != null) {
    return streamGroups;
  }

  final allGroups = ref.watch(equbGroupsProvider);
  final user = ref.watch(activeUserProvider);
  if (user == null) {
    return const [];
  }

  return allGroups
      .where(
        (group) =>
            ref.watch(currentMembershipProvider(group.id))?.status ==
            MembershipStatus.active,
      )
      .toList(growable: false);
});

final equbStreamProvider = StreamProvider.family<EqubGroup?, String>((
  ref,
  equbId,
) {
  return ref.watch(equbRepositoryProvider).watchEqub(equbId);
}, retry: (_, _) => null);

final equbMembershipsStreamProvider =
    StreamProvider.family<List<Membership>, String>((ref, equbId) {
      return ref.watch(equbRepositoryProvider).watchMemberships(equbId);
    }, retry: (_, _) => null);

final equbRoundsStreamProvider =
    StreamProvider.family<List<CyclePeriod>, String>((ref, equbId) {
      return ref.watch(equbRepositoryProvider).watchRounds(equbId);
    }, retry: (_, _) => null);

final equbProvider = Provider.family<EqubGroup?, String>((ref, equbId) {
  final streamed = ref.watch(equbStreamProvider(equbId)).asData?.value;
  if (streamed != null) {
    return streamed;
  }

  final groups = ref.watch(equbGroupsProvider);
  for (final group in groups) {
    if (group.id == equbId) {
      return group;
    }
  }
  return null;
});

final membershipsForEqubProvider = Provider.family<List<Membership>, String>((
  ref,
  equbId,
) {
  final streamed = ref.watch(equbMembershipsStreamProvider(equbId)).asData?.value;
  if (streamed != null) {
    return streamed;
  }
  ref.watch(equbGroupsProvider);
  return ref.watch(equbRepositoryProvider).membershipsForEqub(equbId);
});

final currentMembershipProvider = Provider.family<Membership?, String>((
  ref,
  equbId,
) {
  final user = ref.watch(activeUserProvider);
  if (user == null) {
    return null;
  }

  final memberships = ref.watch(membershipsForEqubProvider(equbId));
  for (final membership in memberships) {
    if (membership.userId == user.id) {
      return membership;
    }
  }
  return null;
});

final activeRoundProvider = Provider.family<CyclePeriod?, String>((
  ref,
  equbId,
) {
  final rounds =
      ref.watch(equbRoundsStreamProvider(equbId)).asData?.value ??
      (() {
        ref.watch(equbGroupsProvider);
        return ref.watch(equbRepositoryProvider).roundsForEqub(equbId);
      })();
  for (final round in rounds) {
    if (round.status == CyclePeriodStatus.open) {
      return round;
    }
  }
  return null;
});

final roundProvider = Provider.family<CyclePeriod?, EqubRoundKey>((ref, key) {
  final rounds =
      ref.watch(equbRoundsStreamProvider(key.equbId)).asData?.value ??
      (() {
        ref.watch(equbGroupsProvider);
        return ref.watch(equbRepositoryProvider).roundsForEqub(key.equbId);
      })();
  for (final round in rounds) {
    if (round.id == key.roundId) {
      return round;
    }
  }
  return null;
});

final latestCompletedRoundProvider = Provider.family<CyclePeriod?, String>((
  ref,
  equbId,
) {
  final rounds =
      ref.watch(equbRoundsStreamProvider(equbId)).asData?.value ??
      (() {
        ref.watch(equbGroupsProvider);
        return ref.watch(equbRepositoryProvider).roundsForEqub(equbId);
      })();
  CyclePeriod? latest;

  for (final round in rounds) {
    if (round.status == CyclePeriodStatus.completed &&
        (latest == null || round.periodNumber > latest.periodNumber)) {
      latest = round;
    }
  }

  return latest;
});

final equbRosterProvider = Provider.family<List<EqubRosterEntry>, String>((
  ref,
  equbId,
) {
  final memberships = ref.watch(membershipsForEqubProvider(equbId));
  final targetRound =
      ref.watch(activeRoundProvider(equbId)) ??
      ref.watch(latestCompletedRoundProvider(equbId));
  final roundRecords = targetRound == null
      ? const <contributions.ContributionRecord>[]
      : ref.watch(
          contributionStatusesForRoundProvider((
            equbId: equbId,
            roundId: targetRound.id,
          )),
        );
  final recordByMemberId = {
    for (final record in roundRecords) record.memberId: record,
  };
  final equbRepository = ref.watch(equbRepositoryProvider);
  final accountRepository = ref.watch(accountRepositoryProvider);

  return memberships
      .where((membership) => membership.status == MembershipStatus.active)
      .map((membership) {
        final record = recordByMemberId[membership.id];
        final status =
            record?.status == contributions.ContributionStatus.approved
            ? ContributionStatus.paid
            : ContributionStatus.pending;

        final displayName =
            equbRepository.memberDisplayName(equbId, membership.userId) ??
            accountRepository.findById(membership.userId)?.fullName ??
            membership.userId;

        return EqubRosterEntry(
          membershipId: membership.id,
          userId: membership.userId,
          displayName: displayName,
          role: membership.role,
          contributionStatus: status,
        );
      })
      .toList(growable: false);
});

final equbAiSummaryProvider = Provider.family<String?, String>((ref, equbId) {
  final group = ref.watch(equbProvider(equbId));
  if (group == null) {
    return null;
  }

  final roster = ref.watch(equbRosterProvider(equbId));
  final round =
      ref.watch(activeRoundProvider(equbId)) ??
      ref.watch(latestCompletedRoundProvider(equbId));

  return buildEqubAiSummary(group: group, roster: roster, round: round);
});

String buildEqubAiSummary({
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
