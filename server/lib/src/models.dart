class ServerEqub {
  const ServerEqub({
    required this.id,
    required this.title,
    required this.organizerId,
    required this.contributionAmount,
    required this.memberLimit,
  });

  final String id;
  final String title;
  final String organizerId;
  final int contributionAmount;
  final int memberLimit;
}

class ServerMembership {
  const ServerMembership({
    required this.id,
    required this.equbId,
    required this.userId,
    required this.displayName,
    required this.role,
    required this.status,
    this.joinedAt,
  });

  final String id;
  final String equbId;
  final String userId;
  final String displayName;
  final String role; // 'organizer' | 'member'
  final String status; // 'active' | 'pending' | 'removed'
  final DateTime? joinedAt;

  bool get isActive => status == 'active';
  bool get isOrganizer => isActive && role == 'organizer';

  Map<String, dynamic> toJson() => {
    'id': id,
    'equbId': equbId,
    'userId': userId,
    'role': role,
    'status': status,
    'joinedAt': joinedAt?.toUtc().toIso8601String(),
  };
}

class ServerRound {
  const ServerRound({
    required this.id,
    required this.equbId,
    required this.periodNumber,
    required this.deadline,
    required this.status,
    this.winnerMemberId,
  });

  final String id;
  final String equbId;
  final int periodNumber;
  final DateTime deadline;
  final String status; // 'open' | 'completed'
  final String? winnerMemberId;

  bool get isOpen => status == 'open';

  ServerRound copyWith({String? status, String? winnerMemberId}) => ServerRound(
    id: id,
    equbId: equbId,
    periodNumber: periodNumber,
    deadline: deadline,
    status: status ?? this.status,
    winnerMemberId: winnerMemberId ?? this.winnerMemberId,
  );
}

class ServerContributionStatus {
  const ServerContributionStatus({
    required this.id,
    required this.equbId,
    required this.cyclePeriodId,
    required this.memberId,
    required this.status,
  });

  final String id;
  final String equbId;
  final String cyclePeriodId;
  final String memberId;
  final String status; // 'pending' | 'approved' | 'rejected'
}

class ServerPayoutDraw {
  const ServerPayoutDraw({
    required this.id,
    required this.equbId,
    required this.cyclePeriodId,
    required this.periodNumber,
    required this.eligibleMemberIds,
    required this.selectedWinnerMemberId,
    required this.drawnAt,
  });

  final String id;
  final String equbId;
  final String cyclePeriodId;
  final int periodNumber;
  final List<String> eligibleMemberIds;
  final String selectedWinnerMemberId;
  final DateTime drawnAt;

  Map<String, dynamic> toJson() => {
    'id': id,
    'equbId': equbId,
    'cyclePeriodId': cyclePeriodId,
    'periodNumber': periodNumber,
    'eligibleMemberIds': eligibleMemberIds,
    'selectedWinnerMemberId': selectedWinnerMemberId,
    'drawnAt': drawnAt.toUtc().toIso8601String(),
  };
}

class ServerPayoutMemberInfo {
  const ServerPayoutMemberInfo({
    required this.membership,
    required this.memberName,
    required this.hasWonInCycle,
  });

  final ServerMembership membership;
  final String memberName;
  final bool hasWonInCycle;

  Map<String, dynamic> toJson() => {
    'membership': membership.toJson(),
    'memberName': memberName,
    'hasWonInCycle': hasWonInCycle,
  };
}

class ServerPayoutHistoryItem {
  const ServerPayoutHistoryItem({
    required this.draw,
    required this.winnerName,
  });

  final ServerPayoutDraw draw;
  final String winnerName;

  Map<String, dynamic> toJson() => {
    'draw': draw.toJson(),
    'winnerName': winnerName,
  };
}

class ServerPayoutReadiness {
  const ServerPayoutReadiness({
    required this.equbId,
    required this.cyclePeriodId,
    required this.periodNumber,
    required this.roundStatus,
    required this.totalActiveMembers,
    required this.approvedCount,
    required this.pendingCount,
    required this.rejectedCount,
    required this.notSubmittedCount,
    required this.isContributionComplete,
    required this.eligibleMembers,
    required this.pastDraws,
    this.currentRoundDraw,
  });

  final String equbId;
  final String cyclePeriodId;
  final int periodNumber;
  final String roundStatus;
  final int totalActiveMembers;
  final int approvedCount;
  final int pendingCount;
  final int rejectedCount;
  final int notSubmittedCount;
  final bool isContributionComplete;
  final List<ServerPayoutMemberInfo> eligibleMembers;
  final List<ServerPayoutHistoryItem> pastDraws;
  final ServerPayoutHistoryItem? currentRoundDraw;

  bool get isReadyForDraw =>
      isContributionComplete &&
      currentRoundDraw == null &&
      eligibleMembers.isNotEmpty;

  Map<String, dynamic> toJson() => {
    'equbId': equbId,
    'cyclePeriodId': cyclePeriodId,
    'periodNumber': periodNumber,
    'roundStatus': roundStatus,
    'totalActiveMembers': totalActiveMembers,
    'approvedCount': approvedCount,
    'pendingCount': pendingCount,
    'rejectedCount': rejectedCount,
    'notSubmittedCount': notSubmittedCount,
    'isContributionComplete': isContributionComplete,
    'isReadyForDraw': isReadyForDraw,
    'eligibleMembers': [for (final m in eligibleMembers) m.toJson()],
    'pastDraws': [for (final d in pastDraws) d.toJson()],
    'currentRoundDraw': currentRoundDraw?.toJson(),
  };
}
