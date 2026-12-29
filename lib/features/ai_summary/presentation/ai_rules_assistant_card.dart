import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../equbs/domain/cycle_period.dart';
import '../../equbs/domain/equb_group.dart';
import '../domain/ai_summary_models.dart';
import 'ai_summary_providers.dart';

const String aiConsentDialogTitle = 'Send group rules for AI summary?';

const String aiConsentDialogBody =
    'To generate a plain-language summary, Ekub Hub will send ONLY this '
    'group\'s title, rules description, contribution amount, cycle frequency, '
    'member limit, and current round schedule to the Ekub Hub server, which '
    'forwards it to Google\'s Gemini API.\n\n'
    'Member names, emails, phone numbers, user IDs, and contribution notes '
    'are NEVER sent. Do not put private personal details in the group '
    'description.\n\n'
    'The AI response is informational advice only and cannot approve '
    'contributions or run draws.';

const String aiConsentCancelLabel = 'Cancel';
const String aiConsentConfirmLabel = 'Send & summarize';

class AiRulesAssistantCard extends ConsumerWidget {
  const AiRulesAssistantCard({
    super.key,
    required this.equb,
    required this.round,
    required this.localSummary,
    required this.isOffline,
  });

  final EqubGroup equb;
  final CyclePeriod? round;
  final String localSummary;
  final bool isOffline;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final aiState = ref.watch(aiSummaryControllerProvider(equb.id));
    final input = AiRulesInput.fromEqub(equb: equb, round: round);

    final badgeLabel = aiState.hasSummary ? 'AI advice' : 'Local summary';

    return Card(
      key: const Key('ai-rules-assistant-card'),
      color: theme.colorScheme.secondaryContainer,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: 8,
              runSpacing: 6,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Icon(
                  Icons.auto_awesome_outlined,
                  size: 20,
                  color: theme.colorScheme.onSecondaryContainer,
                ),
                Text(
                  'AI Summary',
                  style: theme.textTheme.titleMedium?.copyWith(
                    color: theme.colorScheme.onSecondaryContainer,
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.surface,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(badgeLabel, style: theme.textTheme.labelSmall),
                ),
              ],
            ),
            const SizedBox(height: 10),
            if (aiState.isLoading) ...[
              Row(
                children: [
                  const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      semanticsLabel: 'Summarizing group rules with AI',
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Summarizing rules with AI...',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.onSecondaryContainer,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
            ],
            if (aiState.hasError) ...[
              _AiErrorNotice(
                kind: aiState.errorKind ?? AiSummaryFailureKind.unavailable,
                message: aiState.errorMessage!,
                onRetry: isOffline
                    ? null
                    : () => _requestWithConsent(context, ref, input),
              ),
              const SizedBox(height: 10),
            ],
            if (aiState.hasSummary) ...[
              _AiAdviceResult(summary: aiState.summary!),
              const SizedBox(height: 10),
            ],
            Text(
              aiState.hasSummary ? 'Local schedule overview:' : localSummary,
              style: aiState.hasSummary
                  ? theme.textTheme.labelMedium?.copyWith(
                      color: theme.colorScheme.onSecondaryContainer,
                    )
                  : theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onSecondaryContainer,
                    ),
            ),
            if (aiState.hasSummary) ...[
              const SizedBox(height: 4),
              Text(
                localSummary,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSecondaryContainer,
                ),
              ),
            ],
            const SizedBox(height: 12),
            if (isOffline)
              Text(
                'Offline mode: showing local rules summary. Connect to the internet to request an AI summary.',
                key: const Key('ai-offline-notice'),
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSecondaryContainer,
                ),
              ),
            if (isOffline) const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                FilledButton.tonalIcon(
                  key: const Key('summarize-with-ai-button'),
                  onPressed: isOffline || aiState.isLoading
                      ? null
                      : () => _requestWithConsent(context, ref, input),
                  icon: const Icon(Icons.auto_awesome, size: 18),
                  label: Text(
                    aiState.hasSummary
                        ? 'Refresh AI summary'
                        : 'Summarize rules with AI',
                  ),
                ),
                if (aiState.hasSummary || aiState.hasError)
                  TextButton(
                    key: const Key('clear-ai-summary-button'),
                    onPressed: aiState.isLoading
                        ? null
                        : () => ref
                              .read(
                                aiSummaryControllerProvider(equb.id).notifier,
                              )
                              .clear(),
                    child: const Text('Hide AI output'),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _requestWithConsent(
    BuildContext context,
    WidgetRef ref,
    AiRulesInput input,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text(aiConsentDialogTitle),
        content: const SingleChildScrollView(child: Text(aiConsentDialogBody)),
        actions: [
          TextButton(
            key: const Key('ai-consent-cancel-button'),
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text(aiConsentCancelLabel),
          ),
          FilledButton(
            key: const Key('ai-consent-confirm-button'),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text(aiConsentConfirmLabel),
          ),
        ],
      ),
    );

    if (confirmed != true || !context.mounted) {
      return;
    }

    await ref
        .read(aiSummaryControllerProvider(equb.id).notifier)
        .summarizeAfterConsent(input);
  }
}

class _AiAdviceResult extends StatelessWidget {
  const _AiAdviceResult({required this.summary});

  final AiRulesSummary summary;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      key: const Key('ai-advice-result'),
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(summary.summary, style: theme.textTheme.bodyMedium),
          if (summary.keyPoints.isNotEmpty) ...[
            const SizedBox(height: 8),
            for (final point in summary.keyPoints)
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('• '),
                    Expanded(
                      child: Text(point, style: theme.textTheme.bodySmall),
                    ),
                  ],
                ),
              ),
          ],
          const SizedBox(height: 8),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                Icons.info_outline,
                size: 16,
                color: theme.colorScheme.onSurfaceVariant,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  summary.disclaimer,
                  key: const Key('ai-advice-disclaimer'),
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _AiErrorNotice extends StatelessWidget {
  const _AiErrorNotice({
    required this.kind,
    required this.message,
    required this.onRetry,
  });

  final AiSummaryFailureKind kind;
  final String message;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final title = switch (kind) {
      AiSummaryFailureKind.slow => 'AI response timed out',
      AiSummaryFailureKind.refused => 'AI declined this request',
      AiSummaryFailureKind.unusable => 'AI response could not be used',
      AiSummaryFailureKind.offline => 'Offline — showing local summary',
      AiSummaryFailureKind.notConfigured => 'AI summary not configured yet',
      AiSummaryFailureKind.unavailable => 'AI service unavailable',
    };

    return Container(
      key: const Key('ai-error-notice'),
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: theme.colorScheme.errorContainer,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: theme.textTheme.titleSmall?.copyWith(
              color: theme.colorScheme.onErrorContainer,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            message,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onErrorContainer,
            ),
          ),
          if (onRetry != null) ...[
            const SizedBox(height: 8),
            TextButton(
              key: const Key('ai-error-retry-button'),
              onPressed: onRetry,
              child: const Text('Try again'),
            ),
          ],
        ],
      ),
    );
  }
}
