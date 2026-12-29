import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;

import '../domain/ai_summary_models.dart';
import '../domain/ai_summary_service.dart';

class RestAiSummaryService implements AiSummaryService {
  RestAiSummaryService({
    required String baseUrl,
    http.Client? client,
    this.timeout = const Duration(seconds: 15),
    this.flavor = appFlavor,
  }) : _baseUrl = baseUrl.endsWith('/')
           ? baseUrl.substring(0, baseUrl.length - 1)
           : baseUrl,
       _client = client ?? http.Client();

  final String _baseUrl;
  final http.Client _client;
  final Duration timeout;
  final String? flavor;

  Map<String, String> _headers({String? userId, String? authToken}) {
    final allowDevHeader = flavor != 'production';
    return {
      'content-type': 'application/json',
      if (authToken != null && authToken.isNotEmpty)
        'authorization': 'Bearer $authToken',
      if (allowDevHeader && userId != null && userId.isNotEmpty)
        'x-user-id': userId,
    };
  }

  @override
  Future<AiRulesSummary> summarizeRules({
    required String equbId,
    required AiRulesInput input,
    String? userId,
    String? authToken,
  }) async {
    final encodedEqubId = Uri.encodeComponent(equbId);
    final uri = Uri.parse('$_baseUrl/equbs/$encodedEqubId/ai-summary');

    http.Response response;
    try {
      response = await _client
          .post(
            uri,
            headers: _headers(userId: userId, authToken: authToken),
            body: jsonEncode(input.toJson()),
          )
          .timeout(timeout);
    } on TimeoutException {
      throw const AiSummaryException(
        AiSummaryFailureKind.slow,
        'The AI assistant took too long to respond. Keep reading the local summary below or try again.',
      );
    } on SocketException {
      throw const AiSummaryException(
        AiSummaryFailureKind.offline,
        'You appear to be offline or the AI service is unreachable. Showing the local summary instead.',
      );
    } on http.ClientException {
      throw const AiSummaryException(
        AiSummaryFailureKind.offline,
        'Unable to connect to the AI service right now. Showing the local summary instead.',
      );
    }

    Map<String, dynamic>? decoded;
    try {
      final raw = jsonDecode(response.body);
      if (raw is Map<String, dynamic>) {
        decoded = raw;
      }
    } on FormatException {
      decoded = null;
    }

    if (response.statusCode >= 200 && response.statusCode < 300) {
      if (decoded == null) {
        throw const AiSummaryException(
          AiSummaryFailureKind.unusable,
          'The AI assistant returned an unusable answer, so it was not shown. Use the local summary below instead.',
        );
      }
      return _parseSummary(decoded);
    }

    final errorCode = decoded?['error'] as String? ?? '';
    final serverMessage = (decoded?['message'] as String? ?? '').trim();

    if (response.statusCode == 504 || errorCode == 'ai_timeout') {
      throw AiSummaryException(
        AiSummaryFailureKind.slow,
        serverMessage.isNotEmpty
            ? serverMessage
            : 'The AI assistant took too long to respond. Please try again.',
      );
    }

    if (response.statusCode == 422 || errorCode == 'ai_refused') {
      throw AiSummaryException(
        AiSummaryFailureKind.refused,
        serverMessage.isNotEmpty
            ? serverMessage
            : 'The AI assistant declined to summarize this group text. Check the local summary below instead.',
      );
    }

    if (response.statusCode == 502 || errorCode == 'ai_unusable_response') {
      throw AiSummaryException(
        AiSummaryFailureKind.unusable,
        serverMessage.isNotEmpty
            ? serverMessage
            : 'The AI assistant returned an unusable answer, so it was not shown. Use the local summary below instead.',
      );
    }

    if (errorCode == 'ai_not_configured') {
      throw AiSummaryException(
        AiSummaryFailureKind.notConfigured,
        serverMessage.isNotEmpty
            ? serverMessage
            : 'AI rules summary is not configured on the server yet. Showing the local summary instead.',
      );
    }

    throw AiSummaryException(
      AiSummaryFailureKind.unavailable,
      serverMessage.isNotEmpty
          ? serverMessage
          : 'The AI assistant is unavailable right now. Showing the local summary instead.',
    );
  }

  AiRulesSummary _parseSummary(Map<String, dynamic> json) {
    final summary = (json['summary'] as String? ?? '').trim();
    if (summary.length < 10 || summary.startsWith('{') || summary.startsWith('[')) {
      throw const AiSummaryException(
        AiSummaryFailureKind.unusable,
        'The AI assistant returned an unusable answer, so it was not shown. Use the local summary below instead.',
      );
    }

    final rawPoints = json['keyPoints'];
    final keyPoints = <String>[
      if (rawPoints is List)
        for (final item in rawPoints)
          if (item is String && item.trim().isNotEmpty) item.trim(),
    ];

    final disclaimer = (json['disclaimer'] as String? ?? '').trim();
    final model = (json['model'] as String? ?? 'gemini').trim();
    final generatedAtRaw = json['generatedAt'] as String?;
    final generatedAt = generatedAtRaw == null
        ? DateTime.now().toUtc()
        : (DateTime.tryParse(generatedAtRaw)?.toUtc() ??
              DateTime.now().toUtc());

    return AiRulesSummary(
      summary: summary,
      keyPoints: List.unmodifiable(keyPoints),
      disclaimer: disclaimer.isNotEmpty
          ? disclaimer
          : 'AI-generated advice only. Verify rules and deadlines with your Equb organizer.',
      model: model,
      generatedAt: generatedAt,
    );
  }
}
