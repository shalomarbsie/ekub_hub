import 'payout_draw.dart';

class PayoutValidationException implements Exception {
  const PayoutValidationException(this.message);

  final String message;

  @override
  String toString() => message;
}

class PayoutServiceException implements Exception {
  const PayoutServiceException(
    this.message, {
    this.isRetryable = true,
    this.statusCode,
  });

  final String message;
  final bool isRetryable;
  final int? statusCode;

  @override
  String toString() => message;
}

abstract interface class PayoutRepository {
  List<PayoutDraw> getAllDraws();

  List<PayoutDraw> getDrawsForEqub(String equbId);

  PayoutDraw? getDrawForRound({
    required String equbId,
    required String cyclePeriodId,
  });

  PayoutDraw executeDraw({
    required String equbId,
    required String cyclePeriodId,
    required int periodNumber,
    required List<String> eligibleMemberIds,
  });

  Future<PayoutReadiness> fetchReadiness({
    required String equbId,
    required String roundId,
    String? userId,
    String? authToken,
  });

  Future<PayoutDraw> executeDrawAsync({
    required String equbId,
    required String roundId,
    String? userId,
    String? authToken,
  });

  Future<List<PayoutHistoryItem>> fetchDrawsForEqub({
    required String equbId,
    String? userId,
    String? authToken,
  });
}
