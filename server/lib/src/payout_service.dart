import 'dart:math';

import 'models.dart';
import 'store.dart';

class ApiException implements Exception {
  const ApiException(this.statusCode, this.code, this.message);

  final int statusCode;
  final String code;
  final String message;

  Map<String, dynamic> toJson() => {'error': code, 'message': message};

  @override
  String toString() => 'ApiException($statusCode, $code): $message';
}

class PayoutService {
  PayoutService(
    this._store, {
    Random? random,
    DateTime Function()? now,
  }) : _random = random ?? Random(),
       _now = now ?? _defaultNow;

  static DateTime _defaultNow() => DateTime.now().toUtc();

  final EqubDataStore _store;
  final Random _random;
  final DateTime Function() _now;

  Future<ServerPayoutReadiness> getReadiness({
    required String equbId,
    String? roundId,
    required String callerUid,
    String? authToken,
  }) async {
    final equb = await _store.getEqub(equbId, authToken: authToken);
    if (equb == null) {
      throw const ApiException(404, 'equb_not_found', 'Equb could not be found.');
    }

    final memberships = await _store.getMemberships(equbId, authToken: authToken);
    _requireActiveMember(memberships, callerUid);

    final rounds = await _store.getRounds(equbId, authToken: authToken);
    final round = _selectRound(rounds, roundId);
    if (round == null) {
      throw const ApiException(404, 'round_not_found', 'Round could not be found.');
    }

    final statuses = await _store.getContributionStatuses(
      equbId,
      round.id,
      authToken: authToken,
    );
    final draws = await _store.getDraws(equbId, authToken: authToken);

    return _buildReadiness(
      equbId: equbId,
      round: round,
      memberships: memberships,
      statuses: statuses,
      draws: draws,
    );
  }

  Future<List<ServerPayoutHistoryItem>> getDrawHistory({
    required String equbId,
    required String callerUid,
    String? authToken,
  }) async {
    final equb = await _store.getEqub(equbId, authToken: authToken);
    if (equb == null) {
      throw const ApiException(404, 'equb_not_found', 'Equb could not be found.');
    }

    final memberships = await _store.getMemberships(equbId, authToken: authToken);
    _requireActiveMember(memberships, callerUid);

    final nameByMemberId = {
      for (final m in memberships) m.id: m.displayName,
    };
    final draws = List<ServerPayoutDraw>.from(
      await _store.getDraws(equbId, authToken: authToken),
    )..sort((a, b) => b.periodNumber.compareTo(a.periodNumber));

    return draws
        .map(
          (draw) => ServerPayoutHistoryItem(
            draw: draw,
            winnerName:
                nameByMemberId[draw.selectedWinnerMemberId] ??
                draw.selectedWinnerMemberId,
          ),
        )
        .toList(growable: false);
  }

  Future<({ServerPayoutDraw draw, ServerPayoutReadiness readiness})>
  executeDraw({
    required String equbId,
    required String roundId,
    required String callerUid,
    String? authToken,
  }) async {
    final equb = await _store.getEqub(equbId, authToken: authToken);
    if (equb == null) {
      throw const ApiException(404, 'equb_not_found', 'Equb could not be found.');
    }

    final memberships = await _store.getMemberships(equbId, authToken: authToken);
    final caller = _requireActiveMember(memberships, callerUid);
    if (!caller.isOrganizer) {
      throw const ApiException(
        403,
        'organizer_required',
        'Only an active organizer of this Equb can run the payout draw.',
      );
    }

    final rounds = await _store.getRounds(equbId, authToken: authToken);
    final round = _selectRound(rounds, roundId);
    if (round == null) {
      throw const ApiException(404, 'round_not_found', 'Round could not be found.');
    }

    final statuses = await _store.getContributionStatuses(
      equbId,
      round.id,
      authToken: authToken,
    );
    final existingDraws = await _store.getDraws(equbId, authToken: authToken);
    final currentReadiness = _buildReadiness(
      equbId: equbId,
      round: round,
      memberships: memberships,
      statuses: statuses,
      draws: existingDraws,
    );

    if (currentReadiness.currentRoundDraw != null) {
      throw const ApiException(
        409,
        'draw_already_completed',
        'A payout draw has already been completed for this round.',
      );
    }
    if (!round.isOpen) {
      throw const ApiException(
        409,
        'round_not_open',
        'A payout draw can only be run for an open round.',
      );
    }
    if (!currentReadiness.isContributionComplete) {
      throw const ApiException(
        409,
        'contributions_incomplete',
        'All active members must have approved contributions before running the draw.',
      );
    }
    if (currentReadiness.eligibleMembers.isEmpty) {
      throw const ApiException(
        409,
        'no_eligible_members',
        'No eligible members remain for this draw.',
      );
    }

    final eligibleIds = [
      for (final member in currentReadiness.eligibleMembers) member.membership.id,
    ];
    final winnerId = eligibleIds[_random.nextInt(eligibleIds.length)];
    final created = ServerPayoutDraw(
      id: round.id,
      equbId: equbId,
      cyclePeriodId: round.id,
      periodNumber: round.periodNumber,
      eligibleMemberIds: eligibleIds,
      selectedWinnerMemberId: winnerId,
      drawnAt: _now().toUtc(),
    );

    await _store.saveDrawAndCompleteRound(equbId, created, authToken: authToken);

    final updatedRound = round.copyWith(
      status: 'completed',
      winnerMemberId: winnerId,
    );
    final updatedReadiness = _buildReadiness(
      equbId: equbId,
      round: updatedRound,
      memberships: memberships,
      statuses: statuses,
      draws: [...existingDraws, created],
    );

    return (draw: created, readiness: updatedReadiness);
  }

  ServerMembership _requireActiveMember(
    List<ServerMembership> memberships,
    String callerUid,
  ) {
    for (final membership in memberships) {
      if (membership.userId == callerUid && membership.isActive) {
        return membership;
      }
    }
    throw const ApiException(
      403,
      'membership_required',
      'Only active members of this Equb can access payout information.',
    );
  }

  ServerRound? _selectRound(List<ServerRound> rounds, String? roundId) {
    if (roundId != null && roundId.isNotEmpty) {
      for (final round in rounds) {
        if (round.id == roundId) {
          return round;
        }
      }
      return null;
    }

    for (final round in rounds) {
      if (round.isOpen) {
        return round;
      }
    }
    if (rounds.isEmpty) {
      return null;
    }
    final sorted = List<ServerRound>.from(rounds)
      ..sort((a, b) => b.periodNumber.compareTo(a.periodNumber));
    return sorted.first;
  }

  ServerPayoutReadiness _buildReadiness({
    required String equbId,
    required ServerRound round,
    required List<ServerMembership> memberships,
    required List<ServerContributionStatus> statuses,
    required List<ServerPayoutDraw> draws,
  }) {
    final activeMemberships = memberships
        .where((m) => m.isActive)
        .toList(growable: false);
    final activeMemberIds = {for (final m in activeMemberships) m.id};

    final nameByMemberId = {
      for (final membership in memberships) membership.id: membership.displayName,
    };

    final statusByMemberId = {
      for (final status in statuses) status.memberId: status.status,
    };

    var approvedCount = 0;
    var pendingCount = 0;
    var rejectedCount = 0;
    var notSubmittedCount = 0;
    for (final membership in activeMemberships) {
      switch (statusByMemberId[membership.id]) {
        case 'approved':
          approvedCount++;
        case 'pending':
          pendingCount++;
        case 'rejected':
          rejectedCount++;
        default:
          notSubmittedCount++;
      }
    }

    final isContributionComplete =
        activeMemberships.isNotEmpty &&
        approvedCount == activeMemberships.length;

    final equbDraws = List<ServerPayoutDraw>.from(draws)
      ..sort((a, b) => a.periodNumber.compareTo(b.periodNumber));

    final wonInCurrentCycle = <String>{};
    ServerPayoutDraw? currentRoundDraw;

    for (final draw in equbDraws) {
      if (draw.cyclePeriodId == round.id) {
        currentRoundDraw = draw;
      }
      if (draw.periodNumber > round.periodNumber) {
        continue;
      }
      if (activeMemberIds.contains(draw.selectedWinnerMemberId)) {
        if (wonInCurrentCycle.length >= activeMemberIds.length) {
          wonInCurrentCycle.clear();
        }
        wonInCurrentCycle.add(draw.selectedWinnerMemberId);
      }
    }

    // Reset turns once every active member has received a payout before a new draw.
    if (currentRoundDraw == null &&
        activeMemberIds.isNotEmpty &&
        wonInCurrentCycle.length >= activeMemberIds.length) {
      wonInCurrentCycle.clear();
    }

    final eligibleMembers = activeMemberships
        .where((m) => !wonInCurrentCycle.contains(m.id))
        .map(
          (m) => ServerPayoutMemberInfo(
            membership: m,
            memberName: nameByMemberId[m.id] ?? m.userId,
            hasWonInCycle: false,
          ),
        )
        .toList(growable: false);

    // Exclude the current round's draw so it is not duplicated across the
    // winner banner and the Past Winners list. GET /equbs/{id}/draws still
    // returns the complete draw history including the current round.
    final pastDraws = equbDraws.reversed
        .where((draw) => draw.cyclePeriodId != round.id)
        .map(
          (draw) => ServerPayoutHistoryItem(
            draw: draw,
            winnerName:
                nameByMemberId[draw.selectedWinnerMemberId] ??
                draw.selectedWinnerMemberId,
          ),
        )
        .toList(growable: false);

    final currentDrawItem = currentRoundDraw == null
        ? null
        : ServerPayoutHistoryItem(
            draw: currentRoundDraw,
            winnerName:
                nameByMemberId[currentRoundDraw.selectedWinnerMemberId] ??
                currentRoundDraw.selectedWinnerMemberId,
          );

    return ServerPayoutReadiness(
      equbId: equbId,
      cyclePeriodId: round.id,
      periodNumber: round.periodNumber,
      roundStatus: round.status,
      totalActiveMembers: activeMemberships.length,
      approvedCount: approvedCount,
      pendingCount: pendingCount,
      rejectedCount: rejectedCount,
      notSubmittedCount: notSubmittedCount,
      isContributionComplete: isContributionComplete,
      eligibleMembers: eligibleMembers,
      pastDraws: pastDraws,
      currentRoundDraw: currentDrawItem,
    );
  }
}
