import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:ekub_hub_server/ekub_hub_server.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shelf/shelf.dart';
import 'package:test/test.dart';

void main() {
  final fixedNow = DateTime.utc(2026, 12, 29, 15, 0);
  final nowSeconds = fixedNow.millisecondsSinceEpoch ~/ 1000;

  String makeJwt({
    required String uid,
    int? exp,
    String aud = 'ekub-hub-ab37a',
    String iss = 'https://securetoken.google.com/ekub-hub-ab37a',
  }) {
    final header = base64Url.encode(utf8.encode('{"alg":"RS256","typ":"JWT"}'));
    final payload = base64Url.encode(
      utf8.encode(
        jsonEncode({
          'user_id': uid,
          'sub': uid,
          'aud': aud,
          'iss': iss,
          'exp': exp ?? (nowSeconds + 3600),
        }),
      ),
    );
    return '$header.$payload.fakesig';
  }

  Request makeReq(
    String method,
    String path, {
    Map<String, String>? headers,
    Object? body,
  }) {
    return Request(
      method,
      Uri.parse('http://localhost:8080$path'),
      headers: headers,
      body: body == null ? null : jsonEncode(body),
    );
  }

  Future<Map<String, dynamic>> readJson(Response response) async {
    return jsonDecode(await response.readAsString()) as Map<String, dynamic>;
  }

  group('FirebaseRestTokenVerifier (production auth)', () {
    test('verifies valid ID token via accounts:lookup and rejects X-User-Id', () async {
      http.Request? captured;
      final verifier = FirebaseRestTokenVerifier(
        projectId: 'ekub-hub-ab37a',
        webApiKey: 'test-web-key',
        now: () => fixedNow,
        client: MockClient((request) async {
          captured = request;
          return http.Response(
            jsonEncode({
              'users': [
                {'localId': 'u-organizer', 'disabled': false},
              ],
            }),
            200,
          );
        }),
      );

      // X-User-Id is never accepted in production mode.
      await expectLater(
        verifier.verify(
          makeReq(
            'GET',
            '/equbs/equb-merchant/readiness',
            headers: {'x-user-id': 'u-organizer'},
          ),
        ),
        throwsA(
          isA<ApiException>()
              .having((e) => e.statusCode, 'statusCode', 401)
              .having((e) => e.code, 'code', 'unauthenticated'),
        ),
      );

      final token = makeJwt(uid: 'u-organizer');
      final caller = await verifier.verify(
        makeReq(
          'GET',
          '/equbs/equb-merchant/readiness',
          headers: {'authorization': 'Bearer $token'},
        ),
      );

      expect(caller.uid, 'u-organizer');
      expect(caller.token, token);
      expect(captured!.url.host, 'identitytoolkit.googleapis.com');
      expect(captured!.url.queryParameters['key'], 'test-web-key');
      expect(jsonDecode(captured!.body), {'idToken': token});
    });

    test('rejects expired, wrong-project, revoked, and disabled accounts', () async {
      var networkCalls = 0;
      final verifier = FirebaseRestTokenVerifier(
        projectId: 'ekub-hub-ab37a',
        webApiKey: 'test-web-key',
        now: () => fixedNow,
        client: MockClient((request) async {
          networkCalls++;
          final body = jsonDecode(request.body) as Map<String, dynamic>;
          final token = body['idToken'] as String;
          if (token.contains('disabled')) {
            return http.Response(
              jsonEncode({
                'users': [
                  {'localId': 'u-disabled', 'disabled': true},
                ],
              }),
              200,
            );
          }
          return http.Response(
            jsonEncode({
              'error': {'code': 400, 'message': 'INVALID_ID_TOKEN'},
            }),
            400,
          );
        }),
      );

      // Expired rejected before any network call.
      await expectLater(
        verifier.verify(
          makeReq(
            'GET',
            '/equbs/equb-merchant/readiness',
            headers: {
              'authorization': 'Bearer ${makeJwt(uid: 'u-org', exp: nowSeconds - 5)}',
            },
          ),
        ),
        throwsA(
          isA<ApiException>()
              .having((e) => e.statusCode, 'statusCode', 401)
              .having((e) => e.code, 'code', 'token_expired'),
        ),
      );
      expect(networkCalls, 0);

      // Wrong project rejected before any network call.
      await expectLater(
        verifier.verify(
          makeReq(
            'GET',
            '/equbs/equb-merchant/readiness',
            headers: {
              'authorization':
                  'Bearer ${makeJwt(uid: 'u-org', aud: 'wrong-proj', iss: 'https://securetoken.google.com/wrong-proj')}',
            },
          ),
        ),
        throwsA(isA<ApiException>().having((e) => e.statusCode, 'statusCode', 401)),
      );
      expect(networkCalls, 0);

      // Revoked / invalid signature rejected by Firebase Auth with 400 -> 401.
      await expectLater(
        verifier.verify(
          makeReq(
            'GET',
            '/equbs/equb-merchant/readiness',
            headers: {'authorization': 'Bearer ${makeJwt(uid: 'u-revoked')}'},
          ),
        ),
        throwsA(isA<ApiException>().having((e) => e.statusCode, 'statusCode', 401)),
      );
      expect(networkCalls, 1);

      // Disabled user rejected.
      await expectLater(
        verifier.verify(
          makeReq(
            'GET',
            '/equbs/equb-merchant/readiness',
            headers: {
              'authorization': 'Bearer ${makeJwt(uid: 'u-disabled')}.disabled',
            },
          ),
        ),
        throwsA(isA<ApiException>().having((e) => e.statusCode, 'statusCode', 401)),
      );
    });
  });

  group('POST /equbs/{id}/ai-summary (Shelf-to-Gemini proxy)', () {
    const validPayload = {
      'title': 'Merchant Equb',
      'description': 'Weekly 2000 ETB rotation. Pay before Friday 6 PM.',
      'contributionAmount': 2000,
      'frequency': 'weekly',
      'memberLimit': 10,
      'roundNumber': 3,
      'roundStatus': 'open',
      'roundDeadlineIso': '2026-12-31T18:00:00.000Z',
    };

    Handler buildHandler(GeminiClient geminiClient) {
      final store = InMemoryEqubDataStore.seeded();
      return createPayoutHandler(
        PayoutService(store),
        allowDevUserHeader: true,
        aiSummaryService: ServerAiSummaryService(
          store: store,
          geminiClient: geminiClient,
          now: () => fixedNow,
        ),
      );
    }

    test('forwards only allowlisted fields + server API key and returns structured advice', () async {
      http.Request? capturedGemini;
      final gemini = HttpGeminiClient(
        apiKey: 'secret-server-gemini-key',
        model: 'gemini-3.5-flash-lite',
        client: MockClient((request) async {
          capturedGemini = request;
          return http.Response(
            jsonEncode({
              'candidates': [
                {
                  'finishReason': 'STOP',
                  'content': {
                    'parts': [
                      {
                        'text': jsonEncode({
                          'summary':
                              'Merchant Equb collects 2000 ETB every week from up to 10 members, with Round 3 open until Dec 31.',
                          'keyPoints': [
                            'Weekly contribution: 2000 ETB',
                            'Round 3 deadline: Dec 31, 2026',
                          ],
                        }),
                      },
                    ],
                  },
                },
              ],
            }),
            200,
          );
        }),
      );

      final handler = buildHandler(gemini);
      final resp = await handler(
        makeReq(
          'POST',
          '/equbs/equb-merchant/ai-summary',
          headers: {'x-user-id': 'u-member', 'content-type': 'application/json'},
          body: validPayload,
        ),
      );

      expect(resp.statusCode, 200);
      final body = await readJson(resp);
      expect(body['summary'], contains('2000 ETB'));
      expect(body['keyPoints'], hasLength(2));
      expect(body['disclaimer'], defaultAiDisclaimer);
      expect(body['model'], 'gemini-3.5-flash-lite');

      expect(capturedGemini!.headers['x-goog-api-key'], 'secret-server-gemini-key');
      final sentBody = jsonDecode(capturedGemini!.body) as Map<String, dynamic>;
      expect(sentBody['systemInstruction'], isNotNull);
      final sentText =
          ((((sentBody['contents'] as List).first as Map)['parts'] as List).first
              as Map)['text'] as String;
      expect(sentText, contains('<equb_rules_data>'));
      expect(sentText, contains('Merchant Equb'));
      expect(sentText, isNot(contains('Demo Member')));
    });

    test('rejects PII fields, non-members, and unconfigured API key', () async {
      final unconfiguredHandler = buildHandler(
        HttpGeminiClient(apiKey: ''),
      );

      // Non-member rejected with 403.
      final nonMember = await unconfiguredHandler(
        makeReq(
          'POST',
          '/equbs/equb-merchant/ai-summary',
          headers: {'x-user-id': 'u-stranger'},
          body: validPayload,
        ),
      );
      expect(nonMember.statusCode, 403);

      // Forbidden PII field rejected with 400 pii_not_allowed.
      final withPii = await unconfiguredHandler(
        makeReq(
          'POST',
          '/equbs/equb-merchant/ai-summary',
          headers: {'x-user-id': 'u-member'},
          body: {...validPayload, 'memberNames': ['Alice', 'Bob']},
        ),
      );
      expect(withPii.statusCode, 400);
      expect((await readJson(withPii))['error'], 'pii_not_allowed');

      // Missing server API key -> 503 ai_not_configured.
      final noKey = await unconfiguredHandler(
        makeReq(
          'POST',
          '/equbs/equb-merchant/ai-summary',
          headers: {'x-user-id': 'u-member'},
          body: validPayload,
        ),
      );
      expect(noKey.statusCode, 503);
      expect((await readJson(noKey))['error'], 'ai_not_configured');
    });

    test('classifies slow/timeout, safety refusal, unusable output, and network errors', () async {
      // Timeout -> 504 ai_timeout.
      final slowHandler = buildHandler(
        HttpGeminiClient(
          apiKey: 'k',
          timeout: const Duration(milliseconds: 10),
          client: MockClient((_) async {
            await Future<void>.delayed(const Duration(milliseconds: 80));
            return http.Response('{}', 200);
          }),
        ),
      );
      final slowResp = await slowHandler(
        makeReq(
          'POST',
          '/equbs/equb-merchant/ai-summary',
          headers: {'x-user-id': 'u-member'},
          body: validPayload,
        ),
      );
      expect(slowResp.statusCode, 504);
      expect((await readJson(slowResp))['error'], 'ai_timeout');

      // Safety block -> 422 ai_refused.
      final refusedHandler = buildHandler(
        HttpGeminiClient(
          apiKey: 'k',
          client: MockClient(
            (_) async => http.Response(
              jsonEncode({
                'promptFeedback': {'blockReason': 'SAFETY'},
              }),
              200,
            ),
          ),
        ),
      );
      final refusedResp = await refusedHandler(
        makeReq(
          'POST',
          '/equbs/equb-merchant/ai-summary',
          headers: {'x-user-id': 'u-member'},
          body: validPayload,
        ),
      );
      expect(refusedResp.statusCode, 422);
      expect((await readJson(refusedResp))['error'], 'ai_refused');

      // Malformed / non-JSON text -> 502 ai_unusable_response.
      final unusableHandler = buildHandler(
        HttpGeminiClient(
          apiKey: 'k',
          client: MockClient(
            (_) async => http.Response(
              jsonEncode({
                'candidates': [
                  {
                    'finishReason': 'STOP',
                    'content': {
                      'parts': [
                        {'text': 'not valid json'},
                      ],
                    },
                  },
                ],
              }),
              200,
            ),
          ),
        ),
      );
      final unusableResp = await unusableHandler(
        makeReq(
          'POST',
          '/equbs/equb-merchant/ai-summary',
          headers: {'x-user-id': 'u-member'},
          body: validPayload,
        ),
      );
      expect(unusableResp.statusCode, 502);
      expect((await readJson(unusableResp))['error'], 'ai_unusable_response');

      // Socket error -> 503 ai_unavailable.
      final offlineHandler = buildHandler(
        HttpGeminiClient(
          apiKey: 'k',
          client: MockClient((_) async => throw const SocketException('offline')),
        ),
      );
      final offlineResp = await offlineHandler(
        makeReq(
          'POST',
          '/equbs/equb-merchant/ai-summary',
          headers: {'x-user-id': 'u-member'},
          body: validPayload,
        ),
      );
      expect(offlineResp.statusCode, 503);
      expect((await readJson(offlineResp))['error'], 'ai_unavailable');
    });

    test('returns 503 store_error instead of 500 when Firestore is unreachable', () async {
      final unreachableStore = FirestoreRestDataStore(
        projectId: 'ekub-hub-ab37a',
        emulatorHost: '127.0.0.1:8081',
        client: MockClient(
          (_) async => throw const SocketException('Connection refused'),
        ),
      );
      final handler = createPayoutHandler(
        PayoutService(unreachableStore),
        allowDevUserHeader: true,
        aiSummaryService: ServerAiSummaryService(
          store: unreachableStore,
          geminiClient: HttpGeminiClient(apiKey: 'k'),
        ),
      );

      final resp = await handler(
        makeReq(
          'POST',
          '/equbs/equb-merchant/ai-summary',
          headers: {'x-user-id': 'u-member'},
          body: validPayload,
        ),
      );
      expect(resp.statusCode, 503);
      final body = await readJson(resp);
      expect(body['error'], 'store_error');
      expect(body['message'], contains('Unable to reach the database'));
    });
  });
}
