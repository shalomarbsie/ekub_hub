import 'package:ekub_hub/features/ai_summary/data/fake_ai_summary_service.dart';
import 'package:ekub_hub/features/ai_summary/domain/ai_summary_models.dart';
import 'package:ekub_hub/features/ai_summary/presentation/ai_rules_assistant_card.dart';
import 'package:ekub_hub/features/ai_summary/presentation/ai_summary_providers.dart';
import 'package:ekub_hub/features/equbs/domain/cycle_period.dart';
import 'package:ekub_hub/features/equbs/domain/equb_group.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final sampleEqub = EqubGroup(
    id: 'equb-merchant',
    title: 'Merchant Equb',
    description: 'Members declare a weekly contribution of 2,000 ETB.',
    contributionAmount: 2000,
    frequency: EqubFrequency.weekly,
    memberLimit: 10,
    organizerId: 'u-organizer',
    createdAt: DateTime.utc(2026, 11, 1),
  );

  final sampleRound = CyclePeriod(
    id: 'round-merchant-03',
    equbId: 'equb-merchant',
    periodNumber: 3,
    deadline: DateTime.utc(2026, 12, 31, 18),
    status: CyclePeriodStatus.open,
  );

  const localFallback =
      'Round 3 is open: 1 of 2 active members have paid (2000 of 4000 ETB). 1 contribution(s) remaining.';

  Widget buildSubject({
    required FakeAiSummaryService fakeService,
    bool isOffline = false,
  }) {
    return ProviderScope(
      overrides: [aiSummaryServiceProvider.overrideWithValue(fakeService)],
      child: MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: AiRulesAssistantCard(
              equb: sampleEqub,
              round: sampleRound,
              localSummary: localFallback,
              isOffline: isOffline,
            ),
          ),
        ),
      ),
    );
  }

  group('AiRulesAssistantCard consent, advice, and failure states', () {
    testWidgets('canceling consent sends nothing; confirming displays advice & disclaimer', (
      tester,
    ) async {
      final fake = FakeAiSummaryService();
      await tester.pumpWidget(buildSubject(fakeService: fake));
      await tester.pumpAndSettle();

      // Local summary is shown immediately with zero AI calls.
      expect(find.text('Local summary'), findsOneWidget);
      expect(find.text(localFallback), findsOneWidget);
      expect(fake.callCount, 0);

      // Open consent dialog and cancel -> nothing sent.
      await tester.tap(find.byKey(const Key('summarize-with-ai-button')));
      await tester.pumpAndSettle();
      expect(find.text(aiConsentDialogTitle), findsOneWidget);
      expect(find.textContaining('NEVER sent'), findsOneWidget);

      await tester.tap(find.byKey(const Key('ai-consent-cancel-button')));
      await tester.pumpAndSettle();
      expect(fake.callCount, 0);
      expect(find.byKey(const Key('ai-advice-result')), findsNothing);

      // Open consent dialog and confirm -> displays advice + disclaimer.
      await tester.tap(find.byKey(const Key('summarize-with-ai-button')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('ai-consent-confirm-button')));
      await tester.pumpAndSettle();

      expect(fake.callCount, 1);
      expect(fake.lastEqubId, 'equb-merchant');
      expect(fake.lastInput?.title, 'Merchant Equb');
      expect(find.text('AI advice'), findsOneWidget);
      expect(find.byKey(const Key('ai-advice-result')), findsOneWidget);
      expect(find.byKey(const Key('ai-advice-disclaimer')), findsOneWidget);
      expect(find.text(localFallback), findsOneWidget);
    });

    for (final testCase in [
      (
        kind: AiSummaryFailureKind.slow,
        expectedTitle: 'AI response timed out',
        message: 'The AI assistant took too long to respond.',
      ),
      (
        kind: AiSummaryFailureKind.refused,
        expectedTitle: 'AI declined this request',
        message: 'The AI assistant refused to summarize this group text.',
      ),
      (
        kind: AiSummaryFailureKind.unusable,
        expectedTitle: 'AI response could not be used',
        message: 'The AI assistant returned an unusable answer.',
      ),
      (
        kind: AiSummaryFailureKind.offline,
        expectedTitle: 'Offline — showing local summary',
        message: 'Unable to reach the AI service.',
      ),
    ]) {
      testWidgets('handles ${testCase.kind.name} failure while preserving local fallback', (
        tester,
      ) async {
        final fake = FakeAiSummaryService(
          nextException: AiSummaryException(testCase.kind, testCase.message),
        );
        await tester.pumpWidget(buildSubject(fakeService: fake));
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const Key('summarize-with-ai-button')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('ai-consent-confirm-button')));
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('ai-error-notice')), findsOneWidget);
        expect(find.text(testCase.expectedTitle), findsOneWidget);
        expect(find.text(testCase.message), findsOneWidget);
        expect(find.text(localFallback), findsOneWidget);
        expect(find.byKey(const Key('ai-error-retry-button')), findsOneWidget);
      });
    }

    testWidgets('disables AI request when offline and renders cleanly at 360px and 900px', (
      tester,
    ) async {
      final fake = FakeAiSummaryService();

      for (final width in [360.0, 900.0]) {
        tester.view.physicalSize = Size(width, 800);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        await tester.pumpWidget(
          buildSubject(fakeService: fake, isOffline: true),
        );
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('ai-offline-notice')), findsOneWidget);
        expect(find.text(localFallback), findsOneWidget);
        final button = tester.widget<FilledButton>(
          find.byKey(const Key('summarize-with-ai-button')),
        );
        expect(button.onPressed, isNull);
        expect(tester.takeException(), isNull);
      }
    });
  });
}
