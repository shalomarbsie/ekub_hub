import '../domain/ai_summary_models.dart';
import '../domain/ai_summary_service.dart';

/// Deterministic fake [AiSummaryService] for demo mode and automated tests.
class FakeAiSummaryService implements AiSummaryService {
  FakeAiSummaryService({
    this.nextSummary,
    this.nextException,
    this.delay = Duration.zero,
  });

  AiRulesSummary? nextSummary;
  AiSummaryException? nextException;
  Duration delay;

  int callCount = 0;
  AiRulesInput? lastInput;
  String? lastEqubId;

  @override
  Future<AiRulesSummary> summarizeRules({
    required String equbId,
    required AiRulesInput input,
    String? userId,
    String? authToken,
  }) async {
    callCount++;
    lastEqubId = equbId;
    lastInput = input;

    if (delay > Duration.zero) {
      await Future<void>.delayed(delay);
    }

    if (nextException != null) {
      throw nextException!;
    }

    if (nextSummary != null) {
      return nextSummary!;
    }

    final roundText = input.roundNumber == null
        ? 'No active round is scheduled yet.'
        : 'Round ${input.roundNumber} is currently ${input.roundStatus ?? 'open'}.';

    return AiRulesSummary(
      summary:
          '${input.title} asks each member for ${input.contributionAmount} ETB '
          '${input.frequency} (up to ${input.memberLimit} members). $roundText',
      keyPoints: [
        'Contribution: ${input.contributionAmount} ETB (${input.frequency})',
        'Member cap: ${input.memberLimit} active members',
        if (input.roundNumber != null)
          'Current round: Round ${input.roundNumber} (${input.roundStatus ?? 'open'})',
      ],
      disclaimer:
          'AI-generated advice only. Verify rules and deadlines with your Equb organizer.',
      model: 'fake-local-summary',
      generatedAt: DateTime.utc(2026, 12, 29, 12, 0),
    );
  }
}
