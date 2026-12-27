import 'dart:convert';
import 'dart:io';

import 'package:ekub_hub/features/equbs/domain/membership.dart';
import 'package:ekub_hub/features/payouts/data/rest_payout_repository.dart';
import 'package:ekub_hub/features/payouts/domain/payout_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  group('Shelf base URL', () {
    test('development defaults to the Android emulator host', () {
      final previous = debugDefaultTargetPlatformOverride;
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      addTearDown(() => debugDefaultTargetPlatformOverride = previous);

      expect(
        defaultShelfBaseUrl(flavor: 'development', configured: ''),
        'http://10.0.2.2:8080',
      );
    });

    test('development accepts a local HTTP override', () {
      expect(
        defaultShelfBaseUrl(
          flavor: 'development',
          configured: 'http://10.0.2.2:8082/',
        ),
        'http://10.0.2.2:8082',
      );
    });

    test('production accepts a configured HTTPS base URL', () {
      expect(
        defaultShelfBaseUrl(
          flavor: 'production',
          configured: ' https://shelf.example.test/api/ ',
        ),
        'https://shelf.example.test/api',
      );
    });

    for (final invalid in [
      '',
      'http://10.0.2.2:8080',
      'shelf.example.test',
      'https://',
      'https://shelf.example.test?env=prod',
    ]) {
      test('production rejects "$invalid"', () {
        expect(
          () => defaultShelfBaseUrl(flavor: 'production', configured: invalid),
          throwsA(
            isA<PayoutServiceException>().having(
              (error) => error.isRetryable,
              'isRetryable',
              isFalse,
            ),
          ),
        );
      });
    }
  });
  group('RestPayoutRepository', () {
    test(
      'maps readiness JSON into domain model and sends auth headers',
      () async {
        http.Request? capturedRequest;
        final client = MockClient((request) async {
          capturedRequest = request;
          return http.Response(
            jsonEncode({
              'equbId': 'equb-merchant',
              'cyclePeriodId': 'round-merchant-03',
              'periodNumber': 3,
              'roundStatus': 'open',
              'totalActiveMembers': 2,
              'approvedCount': 2,
              'pendingCount': 0,
              'rejectedCount': 0,
              'notSubmittedCount': 0,
              'isContributionComplete': true,
              'isReadyForDraw': true,
              'eligibleMembers': [
                {
                  'membership': {
                    'id': 'm-merchant-member',
                    'equbId': 'equb-merchant',
                    'userId': 'u-member',
                    'role': 'member',
                    'status': 'active',
                    'joinedAt': '2026-11-02T00:00:00.000Z',
                  },
                  'memberName': 'Demo Member',
                  'hasWonInCycle': false,
                },
              ],
              'pastDraws': [
                {
                  'draw': {
                    'id': 'draw-merchant-01',
                    'equbId': 'equb-merchant',
                    'cyclePeriodId': 'round-merchant-01',
                    'periodNumber': 1,
                    'eligibleMemberIds': [
                      'm-merchant-org',
                      'm-merchant-member',
                    ],
                    'selectedWinnerMemberId': 'm-merchant-org',
                    'drawnAt': '2026-11-15T16:00:00.000Z',
                  },
                  'winnerName': 'Demo Organizer',
                },
              ],
              'currentRoundDraw': null,
            }),
            200,
          );
        });

        final repo = RestPayoutRepository(
          baseUrl: 'http://10.0.2.2:8080/',
          client: client,
        );

        final readiness = await repo.fetchReadiness(
          equbId: 'equb-merchant',
          roundId: 'round-merchant-03',
          userId: 'u-organizer',
          authToken: 'test-token',
        );

        expect(
          capturedRequest!.url.toString(),
          'http://10.0.2.2:8080/equbs/equb-merchant/readiness?roundId=round-merchant-03',
        );
        expect(capturedRequest!.headers['authorization'], 'Bearer test-token');
        expect(capturedRequest!.headers['x-user-id'], 'u-organizer');
        expect(readiness.totalActiveMembers, 2);
        expect(readiness.approvedCount, 2);
        expect(readiness.isReadyForDraw, isTrue);
        expect(readiness.eligibleMembers, hasLength(1));
        expect(readiness.eligibleMembers.single.memberName, 'Demo Member');
        expect(
          readiness.eligibleMembers.single.membership.role,
          MembershipRole.member,
        );
        expect(readiness.pastDraws.single.winnerName, 'Demo Organizer');
        expect(readiness.currentRoundDraw, isNull);
      },
    );

    test('executes draw and maps draw history', () async {
      final client = MockClient((request) async {
        if (request.method == 'POST' &&
            request.url.path == '/equbs/equb-merchant/draw') {
          expect(jsonDecode(request.body), {'roundId': 'round-merchant-03'});
          return http.Response(
            jsonEncode({
              'draw': {
                'id': 'round-merchant-03',
                'equbId': 'equb-merchant',
                'cyclePeriodId': 'round-merchant-03',
                'periodNumber': 3,
                'eligibleMemberIds': ['m-merchant-member'],
                'selectedWinnerMemberId': 'm-merchant-member',
                'drawnAt': '2026-12-21T12:00:00.000Z',
              },
            }),
            201,
          );
        }
        if (request.method == 'GET' &&
            request.url.path == '/equbs/equb-merchant/draws') {
          return http.Response(
            jsonEncode({
              'draws': [
                {
                  'draw': {
                    'id': 'round-merchant-03',
                    'equbId': 'equb-merchant',
                    'cyclePeriodId': 'round-merchant-03',
                    'periodNumber': 3,
                    'eligibleMemberIds': ['m-merchant-member'],
                    'selectedWinnerMemberId': 'm-merchant-member',
                    'drawnAt': '2026-12-21T12:00:00.000Z',
                  },
                  'winnerName': 'Demo Member',
                },
              ],
            }),
            200,
          );
        }
        return http.Response('Not Found', 404);
      });

      final repo = RestPayoutRepository(
        baseUrl: 'http://127.0.0.1:8080',
        client: client,
      );

      final draw = await repo.executeDrawAsync(
        equbId: 'equb-merchant',
        roundId: 'round-merchant-03',
        userId: 'u-organizer',
      );
      expect(draw.selectedWinnerMemberId, 'm-merchant-member');
      expect(draw.periodNumber, 3);

      final history = await repo.fetchDrawsForEqub(
        equbId: 'equb-merchant',
        userId: 'u-member',
      );
      expect(history, hasLength(1));
      expect(history.single.winnerName, 'Demo Member');
    });

    test(
      'throws retryable PayoutServiceException on network, 5xx, or bad JSON',
      () async {
        final offlineRepo = RestPayoutRepository(
          baseUrl: 'http://127.0.0.1:8080',
          client: MockClient((_) async => throw const SocketException('down')),
        );
        await expectLater(
          offlineRepo.fetchReadiness(
            equbId: 'equb-merchant',
            roundId: 'round-merchant-03',
          ),
          throwsA(
            isA<PayoutServiceException>().having(
              (e) => e.isRetryable,
              'isRetryable',
              isTrue,
            ),
          ),
        );

        final serverErrorRepo = RestPayoutRepository(
          baseUrl: 'http://127.0.0.1:8080',
          client: MockClient(
            (_) async => http.Response(
              jsonEncode({'message': 'Database unavailable'}),
              503,
            ),
          ),
        );
        await expectLater(
          serverErrorRepo.fetchReadiness(
            equbId: 'equb-merchant',
            roundId: 'round-merchant-03',
          ),
          throwsA(
            isA<PayoutServiceException>()
                .having((e) => e.statusCode, 'statusCode', 503)
                .having((e) => e.isRetryable, 'isRetryable', isTrue),
          ),
        );

        final badJsonRepo = RestPayoutRepository(
          baseUrl: 'http://127.0.0.1:8080',
          client: MockClient((_) async => http.Response('not-json', 200)),
        );
        await expectLater(
          badJsonRepo.fetchReadiness(
            equbId: 'equb-merchant',
            roundId: 'round-merchant-03',
          ),
          throwsA(isA<PayoutServiceException>()),
        );
      },
    );

    test(
      'maps 403 and 409 server errors to PayoutValidationException',
      () async {
        final forbiddenRepo = RestPayoutRepository(
          baseUrl: 'http://127.0.0.1:8080',
          client: MockClient(
            (_) async => http.Response(
              jsonEncode({
                'error': 'organizer_required',
                'message': 'Only an active organizer can run the draw.',
              }),
              403,
            ),
          ),
        );
        await expectLater(
          forbiddenRepo.executeDrawAsync(
            equbId: 'equb-merchant',
            roundId: 'round-merchant-03',
          ),
          throwsA(
            isA<PayoutValidationException>().having(
              (e) => e.message,
              'message',
              'Only an active organizer can run the draw.',
            ),
          ),
        );
      },
    );
  });
}
