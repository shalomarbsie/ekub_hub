import 'ai_summary_models.dart';

abstract interface class AiSummaryService {
  Future<AiRulesSummary> summarizeRules({
    required String equbId,
    required AiRulesInput input,
    String? userId,
    String? authToken,
  });
}
