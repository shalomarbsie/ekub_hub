import 'contribution_record.dart';

class ContributionValidationException implements Exception {
  const ContributionValidationException(this.message);

  final String message;

  @override
  String toString() => message;
}

abstract interface class ContributionRepository {
  List<ContributionRecord> getAllContributions();

  List<ContributionRecord> getContributionsForRound({
    required String equbId,
    required String cyclePeriodId,
  });

  Stream<List<ContributionRecord>> watchContributionsForRound({
    required String equbId,
    required String cyclePeriodId,
  });

  Stream<List<ContributionRecord>> watchContributionStatusesForRound({
    required String equbId,
    required String cyclePeriodId,
  });

  Stream<ContributionRecord?> watchMemberContributionForRound({
    required String equbId,
    required String cyclePeriodId,
    required String memberId,
  });

  ContributionRecord? getMemberContribution({
    required String cyclePeriodId,
    required String memberId,
  });

  ContributionRecord submitContribution({
    required String equbId,
    required String cyclePeriodId,
    required String memberId,
    required double declaredAmount,
    String? note,
  });

  Future<ContributionRecord> submitContributionAsync({
    required String equbId,
    required String cyclePeriodId,
    required String memberId,
    required double declaredAmount,
    String? note,
  });

  ContributionRecord approveContribution({
    required String contributionId,
    required String reviewerId,
  });

  Future<ContributionRecord> approveContributionAsync({
    required String equbId,
    required String contributionId,
    required String reviewerId,
  });

  ContributionRecord rejectContribution({
    required String contributionId,
    required String reviewerId,
    required String reason,
  });

  Future<ContributionRecord> rejectContributionAsync({
    required String equbId,
    required String contributionId,
    required String reviewerId,
    required String reason,
  });
}
