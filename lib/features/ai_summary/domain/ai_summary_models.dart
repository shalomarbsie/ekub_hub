import 'package:flutter/foundation.dart';

import '../../equbs/domain/cycle_period.dart';
import '../../equbs/domain/equb_group.dart';

/// Exact non-sensitive Equb rules & schedule fields allowed to leave the device
/// when the user explicitly consents to an AI summary.
///
/// Member names, emails, phone numbers, user IDs, and contribution notes are
/// intentionally excluded.
@immutable
class AiRulesInput {
  const AiRulesInput({
    required this.title,
    required this.description,
    required this.contributionAmount,
    required this.frequency,
    required this.memberLimit,
    this.roundNumber,
    this.roundStatus,
    this.roundDeadline,
  });

  factory AiRulesInput.fromEqub({
    required EqubGroup equb,
    CyclePeriod? round,
  }) {
    return AiRulesInput(
      title: equb.title,
      description: equb.description,
      contributionAmount: equb.contributionAmount,
      frequency: equb.frequency.name,
      memberLimit: equb.memberLimit,
      roundNumber: round?.periodNumber,
      roundStatus: round?.status.name,
      roundDeadline: round?.deadline.toUtc(),
    );
  }

  final String title;
  final String description;
  final int contributionAmount;
  final String frequency;
  final int memberLimit;
  final int? roundNumber;
  final String? roundStatus;
  final DateTime? roundDeadline;

  Map<String, dynamic> toJson() => {
    'title': title,
    'description': description,
    'contributionAmount': contributionAmount,
    'frequency': frequency,
    'memberLimit': memberLimit,
    if (roundNumber != null) 'roundNumber': roundNumber,
    if (roundStatus != null) 'roundStatus': roundStatus,
    if (roundDeadline != null)
      'roundDeadlineIso': roundDeadline!.toUtc().toIso8601String(),
  };

  @override
  bool operator ==(Object other) {
    return other is AiRulesInput &&
        other.title == title &&
        other.description == description &&
        other.contributionAmount == contributionAmount &&
        other.frequency == frequency &&
        other.memberLimit == memberLimit &&
        other.roundNumber == roundNumber &&
        other.roundStatus == roundStatus &&
        other.roundDeadline == roundDeadline;
  }

  @override
  int get hashCode => Object.hash(
    title,
    description,
    contributionAmount,
    frequency,
    memberLimit,
    roundNumber,
    roundStatus,
    roundDeadline,
  );
}

@immutable
class AiRulesSummary {
  const AiRulesSummary({
    required this.summary,
    required this.keyPoints,
    required this.disclaimer,
    required this.model,
    required this.generatedAt,
  });

  final String summary;
  final List<String> keyPoints;
  final String disclaimer;
  final String model;
  final DateTime generatedAt;
}

enum AiSummaryFailureKind {
  slow,
  refused,
  unusable,
  offline,
  notConfigured,
  unavailable,
}

class AiSummaryException implements Exception {
  const AiSummaryException(this.kind, this.message);

  final AiSummaryFailureKind kind;
  final String message;

  @override
  String toString() => message;
}
