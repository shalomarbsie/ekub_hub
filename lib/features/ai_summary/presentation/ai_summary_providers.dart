import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../auth/presentation/providers/auth_session_provider.dart';
import '../../payouts/domain/payout_repository.dart';
import '../../payouts/presentation/payout_providers.dart';
import '../data/fake_ai_summary_service.dart';
import '../data/rest_ai_summary_service.dart';
import '../domain/ai_summary_models.dart';
import '../domain/ai_summary_service.dart';

final aiSummaryServiceProvider = Provider<AiSummaryService>((ref) {
  if (ref.watch(useRestPayoutsProvider)) {
    return RestAiSummaryService(
      baseUrl: ref.watch(shelfBaseUrlProvider),
      client: ref.watch(payoutHttpClientProvider),
    );
  }
  return FakeAiSummaryService();
});

@immutable
class AiSummaryUiState {
  const AiSummaryUiState({
    this.isLoading = false,
    this.summary,
    this.errorKind,
    this.errorMessage,
  });

  final bool isLoading;
  final AiRulesSummary? summary;
  final AiSummaryFailureKind? errorKind;
  final String? errorMessage;

  bool get hasError => errorMessage != null;
  bool get hasSummary => summary != null;
}

class AiSummaryController extends Notifier<AiSummaryUiState> {
  AiSummaryController(this.equbId);

  final String equbId;

  @override
  AiSummaryUiState build() => const AiSummaryUiState();

  /// Sends only the allowlisted non-sensitive [input] after explicit user consent.
  Future<void> summarizeAfterConsent(AiRulesInput input) async {
    state = AiSummaryUiState(isLoading: true, summary: state.summary);

    try {
      final service = ref.read(aiSummaryServiceProvider);
      final user = ref.read(activeUserProvider);
      final getToken = ref.read(payoutAuthTokenGetterProvider);
      final authToken = await getToken();

      final result = await service.summarizeRules(
        equbId: equbId,
        input: input,
        userId: user?.id,
        authToken: authToken,
      );
      if (!ref.mounted) {
        return;
      }
      state = AiSummaryUiState(summary: result);
    } on AiSummaryException catch (error) {
      if (!ref.mounted) {
        return;
      }
      state = AiSummaryUiState(
        errorKind: error.kind,
        errorMessage: error.message,
      );
    } on PayoutValidationException catch (error) {
      if (!ref.mounted) {
        return;
      }
      state = AiSummaryUiState(
        errorKind: AiSummaryFailureKind.unavailable,
        errorMessage: error.message,
      );
    } on PayoutServiceException catch (error) {
      if (!ref.mounted) {
        return;
      }
      state = AiSummaryUiState(
        errorKind: AiSummaryFailureKind.notConfigured,
        errorMessage: error.message,
      );
    } on Object {
      if (!ref.mounted) {
        return;
      }
      state = const AiSummaryUiState(
        errorKind: AiSummaryFailureKind.unavailable,
        errorMessage:
            'The AI assistant is unavailable right now. Showing the local summary instead.',
      );
    }
  }

  void clear() {
    state = const AiSummaryUiState();
  }
}

final aiSummaryControllerProvider = NotifierProvider.autoDispose
    .family<AiSummaryController, AiSummaryUiState, String>(
      AiSummaryController.new,
    );
