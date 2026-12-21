import '../../equbs/domain/membership.dart';
import '../domain/payout_draw.dart';

class PayoutDrawDto {
  const PayoutDrawDto({
    required this.id,
    required this.equbId,
    required this.cyclePeriodId,
    required this.periodNumber,
    required this.eligibleMemberIds,
    required this.selectedWinnerMemberId,
    required this.drawnAt,
  });

  factory PayoutDrawDto.fromJson(Map<String, dynamic> json) {
    final eligibleRaw = json['eligibleMemberIds'];
    if (eligibleRaw is! List) {
      throw const FormatException('Missing or invalid eligibleMemberIds.');
    }
    return PayoutDrawDto(
      id: _requireString(json, 'id'),
      equbId: _requireString(json, 'equbId'),
      cyclePeriodId: _requireString(json, 'cyclePeriodId'),
      periodNumber: _requireInt(json, 'periodNumber'),
      eligibleMemberIds: eligibleRaw
          .map((item) => item.toString())
          .toList(growable: false),
      selectedWinnerMemberId: _requireString(json, 'selectedWinnerMemberId'),
      drawnAt: DateTime.parse(_requireString(json, 'drawnAt')),
    );
  }

  final String id;
  final String equbId;
  final String cyclePeriodId;
  final int periodNumber;
  final List<String> eligibleMemberIds;
  final String selectedWinnerMemberId;
  final DateTime drawnAt;

  PayoutDraw toDomain() => PayoutDraw(
    id: id,
    equbId: equbId,
    cyclePeriodId: cyclePeriodId,
    periodNumber: periodNumber,
    eligibleMemberIds: eligibleMemberIds,
    selectedWinnerMemberId: selectedWinnerMemberId,
    drawnAt: drawnAt,
  );
}

class PayoutMemberInfoDto {
  const PayoutMemberInfoDto({
    required this.membership,
    required this.memberName,
    required this.hasWonInCycle,
  });

  factory PayoutMemberInfoDto.fromJson(Map<String, dynamic> json) {
    final membershipJson = json['membership'];
    if (membershipJson is! Map<String, dynamic>) {
      throw const FormatException('Missing or invalid membership.');
    }
    final joinedAtRaw = membershipJson['joinedAt'];
    final membership = Membership(
      id: _requireString(membershipJson, 'id'),
      equbId: _requireString(membershipJson, 'equbId'),
      userId: _requireString(membershipJson, 'userId'),
      role: MembershipRole.values.byName(_requireString(membershipJson, 'role')),
      status: MembershipStatus.values.byName(
        _requireString(membershipJson, 'status'),
      ),
      joinedAt: joinedAtRaw is String && joinedAtRaw.isNotEmpty
          ? DateTime.parse(joinedAtRaw)
          : null,
    );
    return PayoutMemberInfoDto(
      membership: membership,
      memberName: _requireString(json, 'memberName'),
      hasWonInCycle: json['hasWonInCycle'] as bool? ?? false,
    );
  }

  final Membership membership;
  final String memberName;
  final bool hasWonInCycle;

  PayoutMemberInfo toDomain() => PayoutMemberInfo(
    membership: membership,
    memberName: memberName,
    hasWonInCycle: hasWonInCycle,
  );
}

class PayoutHistoryItemDto {
  const PayoutHistoryItemDto({required this.draw, required this.winnerName});

  factory PayoutHistoryItemDto.fromJson(Map<String, dynamic> json) {
    final drawJson = json['draw'];
    if (drawJson is! Map<String, dynamic>) {
      throw const FormatException('Missing or invalid draw.');
    }
    return PayoutHistoryItemDto(
      draw: PayoutDrawDto.fromJson(drawJson),
      winnerName: _requireString(json, 'winnerName'),
    );
  }

  final PayoutDrawDto draw;
  final String winnerName;

  PayoutHistoryItem toDomain() =>
      PayoutHistoryItem(draw: draw.toDomain(), winnerName: winnerName);
}

class PayoutReadinessDto {
  const PayoutReadinessDto({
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

  factory PayoutReadinessDto.fromJson(Map<String, dynamic> json) {
    final eligibleRaw = json['eligibleMembers'];
    final pastRaw = json['pastDraws'];
    if (eligibleRaw is! List || pastRaw is! List) {
      throw const FormatException(
        'Missing or invalid eligibleMembers or pastDraws.',
      );
    }
    final currentRaw = json['currentRoundDraw'];
    return PayoutReadinessDto(
      totalActiveMembers: _requireInt(json, 'totalActiveMembers'),
      approvedCount: _requireInt(json, 'approvedCount'),
      pendingCount: _requireInt(json, 'pendingCount'),
      rejectedCount: _requireInt(json, 'rejectedCount'),
      notSubmittedCount: _requireInt(json, 'notSubmittedCount'),
      isContributionComplete: _requireBool(json, 'isContributionComplete'),
      eligibleMembers: eligibleRaw
          .map(
            (item) =>
                PayoutMemberInfoDto.fromJson(item as Map<String, dynamic>),
          )
          .toList(growable: false),
      pastDraws: pastRaw
          .map(
            (item) =>
                PayoutHistoryItemDto.fromJson(item as Map<String, dynamic>),
          )
          .toList(growable: false),
      currentRoundDraw: currentRaw == null
          ? null
          : PayoutHistoryItemDto.fromJson(currentRaw as Map<String, dynamic>),
    );
  }

  final int totalActiveMembers;
  final int approvedCount;
  final int pendingCount;
  final int rejectedCount;
  final int notSubmittedCount;
  final bool isContributionComplete;
  final List<PayoutMemberInfoDto> eligibleMembers;
  final List<PayoutHistoryItemDto> pastDraws;
  final PayoutHistoryItemDto? currentRoundDraw;

  PayoutReadiness toDomain() => PayoutReadiness(
    totalActiveMembers: totalActiveMembers,
    approvedCount: approvedCount,
    pendingCount: pendingCount,
    rejectedCount: rejectedCount,
    notSubmittedCount: notSubmittedCount,
    isContributionComplete: isContributionComplete,
    eligibleMembers: eligibleMembers
        .map((item) => item.toDomain())
        .toList(growable: false),
    pastDraws: pastDraws.map((item) => item.toDomain()).toList(growable: false),
    currentRoundDraw: currentRoundDraw?.toDomain(),
  );
}

String _requireString(Map<String, dynamic> json, String key) {
  final value = json[key];
  if (value is String && value.isNotEmpty) {
    return value;
  }
  throw FormatException('Missing or invalid string field "$key".');
}

int _requireInt(Map<String, dynamic> json, String key) {
  final value = json[key];
  if (value is int) {
    return value;
  }
  if (value is num) {
    return value.toInt();
  }
  throw FormatException('Missing or invalid integer field "$key".');
}

bool _requireBool(Map<String, dynamic> json, String key) {
  final value = json[key];
  if (value is bool) {
    return value;
  }
  throw FormatException('Missing or invalid boolean field "$key".');
}
