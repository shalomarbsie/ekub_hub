import 'dart:convert';
import 'dart:io';

import 'package:ekub_hub/features/ai_summary/data/rest_ai_summary_service.dart';
import 'package:ekub_hub/features/ai_summary/domain/ai_summary_models.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  final sampleInput = AiRulesInput(
    title: 'Merchant Equb',
    description: 'Weekly 2000 ETB contribution declarations due Fridays.',
    contributionAmount: 2000,
    frequency: 'weekly',
    memberLimit: 10,
    roundNumber: 3,
    roundStatus: 'open',
    roundDeadline: DateTime.utc(2026, 12, 31, 18),
  );

  group('RestAiSummaryService', () {
    test('sends allowlisted payload + auth headers and parses AI advice', () async {
      http.Request? captured;
      final service = RestAiSummaryService(
        baseUrl: 'https://ekub-hub-shelf.onrender.com/',
        flavor: 'production',
        client: MockClient((request) async {
          captured = request;
          return http.Response(
            jsonEncode({
              'summary':
                  'Merchant Equb collects 2000 ETB weekly for up to 10 members.',
              'keyPoints': ['2000 ETB weekly', 'Round 3 open until Dec 31'],
              'disclaimer':
                  'AI-generated advice only. Verify with your organizer.',
              'model': 'gemini-3.5-flash-lite',
              'generatedAt': '2026-12-29T15:00:00.000Z',
            }),
            200,
          );
        }),
      );

      final result = await service.summarizeRules(
        equbId: 'equb-merchant',
        input: sampleInput,
        userId: 'u-member',
        authToken: 'live-firebase-token',
      );

      expect(
        captured!.url.toString(),
        'https://ekub-hub-shelf.onrender.com/equbs/equb-merchant/ai-summary',
      );
      expect(captured!.headers['authorization'], 'Bearer live-firebase-token');
      // Production flavor must NOT attach X-User-Id.
      expect(captured!.headers.containsKey('x-user-id'), isFalse);

      final sent = jsonDecode(captured!.body) as Map<String, dynamic>;
      expect(
        sent.keys.toSet(),
        {
          'title',
          'description',
          'contributionAmount',
          'frequency',
          'memberLimit',
          'roundNumber',
          'roundStatus',
          'roundDeadlineIso',
        },
      );
      expect(result.summary, contains('2000 ETB'));
      expect(result.keyPoints, hasLength(2));
      expect(result.disclaimer, contains('AI-generated advice'));
    });

    test('maps timeout and 504 to AiSummaryFailureKind.slow', () async {
      final clientTimeout = RestAiSummaryService(
        baseUrl: 'http://127.0.0.1:8080',
        timeout: const Duration(milliseconds: 10),
        client: MockClient((_) async {
          await Future<void>.delayed(const Duration(milliseconds: 60));
          return http.Response('{}', 200);
        }),
      );
      await expectLater(
        clientTimeout.summarizeRules(equbId: 'e1', input: sampleInput),
        throwsA(
          isA<AiSummaryException>().having(
            (e) => e.kind,
            'kind',
            AiSummaryFailureKind.slow,
          ),
        ),
      );

      final serverTimeout = RestAiSummaryService(
        baseUrl: 'http://127.0.0.1:8080',
        client: MockClient(
          (_) async => http.Response(
            jsonEncode({'error': 'ai_timeout', 'message': 'Model timed out.'}),
            504,
          ),
        ),
      );
      await expectLater(
        serverTimeout.summarizeRules(equbId: 'e1', input: sampleInput),
        throwsA(
          isA<AiSummaryException>().having(
            (e) => e.kind,
            'kind',
            AiSummaryFailureKind.slow,
          ),
        ),
      );
    });

    test('maps 422 refusal, 502/blank unusable output, SocketException offline, and 503', () async {
      final refused = RestAiSummaryService(
        baseUrl: 'http://127.0.0.1:8080',
        client: MockClient(
          (_) async => http.Response(
            jsonEncode({'error': 'ai_refused', 'message': 'Declined.'}),
            422,
          ),
        ),
      );
      await expectLater(
        refused.summarizeRules(equbId: 'e1', input: sampleInput),
        throwsA(
          isA<AiSummaryException>().having(
            (e) => e.kind,
            'kind',
            AiSummaryFailureKind.refused,
          ),
        ),
      );

      final unusableServer = RestAiSummaryService(
        baseUrl: 'http://127.0.0.1:8080',
        client: MockClient(
          (_) async => http.Response(
            jsonEncode({'error': 'ai_unusable_response', 'message': 'Bad JSON'}),
            502,
          ),
        ),
      );
      await expectLater(
        unusableServer.summarizeRules(equbId: 'e1', input: sampleInput),
        throwsA(
          isA<AiSummaryException>().having(
            (e) => e.kind,
            'kind',
            AiSummaryFailureKind.unusable,
          ),
        ),
      );

      final unusableBlank = RestAiSummaryService(
        baseUrl: 'http://127.0.0.1:8080',
        client: MockClient(
          (_) async => http.Response(jsonEncode({'summary': '   '}), 200),
        ),
      );
      await expectLater(
        unusableBlank.summarizeRules(equbId: 'e1', input: sampleInput),
        throwsA(
          isA<AiSummaryException>().having(
            (e) => e.kind,
            'kind',
            AiSummaryFailureKind.unusable,
          ),
        ),
      );

      final offline = RestAiSummaryService(
        baseUrl: 'http://127.0.0.1:8080',
        client: MockClient((_) async => throw const SocketException('offline')),
      );
      await expectLater(
        offline.summarizeRules(equbId: 'e1', input: sampleInput),
        throwsA(
          isA<AiSummaryException>().having(
            (e) => e.kind,
            'kind',
            AiSummaryFailureKind.offline,
          ),
        ),
      );

      final notConfigured = RestAiSummaryService(
        baseUrl: 'http://127.0.0.1:8080',
        client: MockClient(
          (_) async => http.Response(
            jsonEncode({'error': 'ai_not_configured', 'message': 'No key'}),
            503,
          ),
        ),
      );
      await expectLater(
        notConfigured.summarizeRules(equbId: 'e1', input: sampleInput),
        throwsA(
          isA<AiSummaryException>().having(
            (e) => e.kind,
            'kind',
            AiSummaryFailureKind.notConfigured,
          ),
        ),
      );
    });
  });
}
