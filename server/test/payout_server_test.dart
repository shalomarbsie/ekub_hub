import 'dart:convert';
import 'dart:math';

import 'package:ekub_hub_server/ekub_hub_server.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shelf/shelf.dart';
import 'package:test/test.dart';

void main() {
  late InMemoryEqubDataStore store;
  late Handler handler;

  setUp(() {
    store = InMemoryEqubDataStore.seeded();
    final service = PayoutService(
      store,
      random: Random(0),
      now: () => DateTime.utc(2026, 12, 21, 12, 0),
    );
    handler = createPayoutHandler(service, allowDevUserHeader: true);
  });

  Request req(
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

  String fakeJwt(
    String uid, {
    int? exp,
    String? aud,
    String? iss,
  }) {
    final header = base64Url.encode(utf8.encode('{"alg":"none","typ":"JWT"}'));
    final payload = base64Url.encode(
      utf8.encode(
        jsonEncode({
          'user_id': uid,
          if (exp != null) 'exp': exp,
          if (aud != null) 'aud': aud,
          if (iss != null) 'iss': iss,
        }),
      ),
    );
    return '$header.$payload.sig';
  }

  test('GET /health returns 200 ok', () async {
    final response = await handler(req('GET', '/health'));
    expect(response.statusCode, 200);
    final body = await readJson(response);
    expect(body['status'], 'ok');
  });

  test('requires authentication and active membership', () async {
    final unauth = await handler(req('GET', '/equbs/equb-merchant/readiness'));
    expect(unauth.statusCode, 401);

    final nonMember = await handler(
      req(
        'GET',
        '/equbs/equb-merchant/readiness',
        headers: {'x-user-id': 'u-stranger'},
      ),
    );
    expect(nonMember.statusCode, 403);

    final missingEqub = await handler(
      req(
        'GET',
        '/equbs/does-not-exist/readiness',
        headers: {'x-user-id': 'u-organizer'},
      ),
    );
    expect(missingEqub.statusCode, 404);
  });

  test('accepts Bearer JWT identity and rejects X-User-Id when disabled', () async {
    final strictHandler = createPayoutHandler(
      PayoutService(store),
      allowDevUserHeader: false,
    );

    final devHeaderResp = await strictHandler(
      req(
        'GET',
        '/equbs/equb-merchant/readiness',
        headers: {'x-user-id': 'u-organizer'},
      ),
    );
    expect(devHeaderResp.statusCode, 401);

    final jwtResp = await strictHandler(
      req(
        'GET',
        '/equbs/equb-merchant/readiness',
        headers: {'authorization': 'Bearer ${fakeJwt('u-member')}'},
      ),
    );
    expect(jwtResp.statusCode, 200);
    final body = await readJson(jwtResp);
    expect(body['cyclePeriodId'], 'round-merchant-03');
  });

  test('validates JWT expiry and project claims in live mode', () async {
    final fixedNow = DateTime.utc(2026, 12, 22, 12, 0);
    final nowSeconds = fixedNow.millisecondsSinceEpoch ~/ 1000;
    final strictHandler = createPayoutHandler(
      PayoutService(store),
      allowDevUserHeader: false,
      expectedProjectId: 'ekub-hub-ab37a',
      now: () => fixedNow,
    );

    final expiredResp = await strictHandler(
      req(
        'GET',
        '/equbs/equb-merchant/readiness',
        headers: {
          'authorization':
              'Bearer ${fakeJwt('u-member', exp: nowSeconds - 10, aud: 'ekub-hub-ab37a', iss: 'https://securetoken.google.com/ekub-hub-ab37a')}',
        },
      ),
    );
    expect(expiredResp.statusCode, 401);
    expect((await readJson(expiredResp))['error'], 'token_expired');

    final wrongProjectResp = await strictHandler(
      req(
        'GET',
        '/equbs/equb-merchant/readiness',
        headers: {
          'authorization':
              'Bearer ${fakeJwt('u-member', exp: nowSeconds + 3600, aud: 'other-project', iss: 'https://securetoken.google.com/other-project')}',
        },
      ),
    );
    expect(wrongProjectResp.statusCode, 401);
    expect((await readJson(wrongProjectResp))['error'], 'invalid_token');

    final validResp = await strictHandler(
      req(
        'GET',
        '/equbs/equb-merchant/readiness',
        headers: {
          'authorization':
              'Bearer ${fakeJwt('u-member', exp: nowSeconds + 3600, aud: 'ekub-hub-ab37a', iss: 'https://securetoken.google.com/ekub-hub-ab37a')}',
        },
      ),
    );
    expect(validResp.statusCode, 200);
  });

  test('readiness flips to ready after the last contribution is approved', () async {
    final beforeResp = await handler(
      req(
        'GET',
        '/equbs/equb-merchant/readiness?roundId=round-merchant-03',
        headers: {'x-user-id': 'u-member'},
      ),
    );
    expect(beforeResp.statusCode, 200);
    final before = await readJson(beforeResp);
    expect(before['totalActiveMembers'], 2);
    expect(before['approvedCount'], 1);
    expect(before['notSubmittedCount'], 1);
    expect(before['isContributionComplete'], isFalse);
    expect(before['isReadyForDraw'], isFalse);
    expect((before['eligibleMembers'] as List).single['memberName'], 'Demo Member');

    // Member submits -> still not ready.
    store.setContributionStatus(
      const ServerContributionStatus(
        id: 'round-merchant-03_m-merchant-member',
        equbId: 'equb-merchant',
        cyclePeriodId: 'round-merchant-03',
        memberId: 'm-merchant-member',
        status: 'pending',
      ),
    );
    final pendingResp = await handler(
      req(
        'GET',
        '/equbs/equb-merchant/readiness?roundId=round-merchant-03',
        headers: {'x-user-id': 'u-organizer'},
      ),
    );
    final pending = await readJson(pendingResp);
    expect(pending['pendingCount'], 1);
    expect(pending['isReadyForDraw'], isFalse);

    // Organizer approves -> ready!
    store.setContributionStatus(
      const ServerContributionStatus(
        id: 'round-merchant-03_m-merchant-member',
        equbId: 'equb-merchant',
        cyclePeriodId: 'round-merchant-03',
        memberId: 'm-merchant-member',
        status: 'approved',
      ),
    );
    final readyResp = await handler(
      req(
        'GET',
        '/equbs/equb-merchant/readiness?roundId=round-merchant-03',
        headers: {'x-user-id': 'u-organizer'},
      ),
    );
    final ready = await readJson(readyResp);
    expect(ready['approvedCount'], 2);
    expect(ready['isContributionComplete'], isTrue);
    expect(ready['isReadyForDraw'], isTrue);
  });

  test('enforces organizer permission, approval gate, and single draw', () async {
    // Non-organizer cannot run draw.
    final memberDraw = await handler(
      req(
        'POST',
        '/equbs/equb-merchant/draw',
        headers: {'x-user-id': 'u-member', 'content-type': 'application/json'},
        body: {'roundId': 'round-merchant-03'},
      ),
    );
    expect(memberDraw.statusCode, 403);

    // Organizer cannot run draw while contributions are incomplete.
    final incompleteDraw = await handler(
      req(
        'POST',
        '/equbs/equb-merchant/draw',
        headers: {'x-user-id': 'u-organizer', 'content-type': 'application/json'},
        body: {'roundId': 'round-merchant-03'},
      ),
    );
    expect(incompleteDraw.statusCode, 409);
    expect((await readJson(incompleteDraw))['error'], 'contributions_incomplete');

    // Approve last contribution and execute draw.
    store.setContributionStatus(
      const ServerContributionStatus(
        id: 'round-merchant-03_m-merchant-member',
        equbId: 'equb-merchant',
        cyclePeriodId: 'round-merchant-03',
        memberId: 'm-merchant-member',
        status: 'approved',
      ),
    );
    final drawResp = await handler(
      req(
        'POST',
        '/equbs/equb-merchant/draw',
        headers: {'x-user-id': 'u-organizer', 'content-type': 'application/json'},
        body: {'roundId': 'round-merchant-03'},
      ),
    );
    expect(drawResp.statusCode, 201);
    final drawBody = await readJson(drawResp);
    final draw = drawBody['draw'] as Map<String, dynamic>;
    final readiness = drawBody['readiness'] as Map<String, dynamic>;
    expect(draw['selectedWinnerMemberId'], 'm-merchant-member');
    expect(readiness['roundStatus'], 'completed');
    expect(readiness['isReadyForDraw'], isFalse);
    // Current round winner appears in currentRoundDraw only, not duplicated in pastDraws.
    expect((readiness['currentRoundDraw'] as Map)['winnerName'], 'Demo Member');
    expect((readiness['pastDraws'] as List), hasLength(1));
    expect(
      ((readiness['pastDraws'] as List).single as Map)['winnerName'],
      'Demo Organizer',
    );

    // Duplicate draw for same round is rejected.
    final dupResp = await handler(
      req(
        'POST',
        '/equbs/equb-merchant/draw',
        headers: {'x-user-id': 'u-organizer', 'content-type': 'application/json'},
        body: {'roundId': 'round-merchant-03'},
      ),
    );
    expect(dupResp.statusCode, 409);
    expect((await readJson(dupResp))['error'], 'draw_already_completed');

    // History endpoint returns newest round first.
    final historyResp = await handler(
      req(
        'GET',
        '/equbs/equb-merchant/draws',
        headers: {'x-user-id': 'u-member'},
      ),
    );
    expect(historyResp.statusCode, 200);
    final draws = (await readJson(historyResp))['draws'] as List;
    expect(draws, hasLength(2));
    expect((draws.first as Map)['winnerName'], 'Demo Member');
    expect(((draws.first as Map)['draw'] as Map)['periodNumber'], 3);
  });

  test('resets winner eligibility after every active member has won', () async {
    store.setContributionStatus(
      const ServerContributionStatus(
        id: 'round-merchant-03_m-merchant-member',
        equbId: 'equb-merchant',
        cyclePeriodId: 'round-merchant-03',
        memberId: 'm-merchant-member',
        status: 'approved',
      ),
    );
    await handler(
      req(
        'POST',
        '/equbs/equb-merchant/draw',
        headers: {'x-user-id': 'u-organizer', 'content-type': 'application/json'},
        body: {'roundId': 'round-merchant-03'},
      ),
    );

    // Add round 4 -> both members have won once, so both should be eligible again.
    store.addRound(
      ServerRound(
        id: 'round-merchant-04',
        equbId: 'equb-merchant',
        periodNumber: 4,
        deadline: DateTime.utc(2026, 12, 25, 18),
        status: 'open',
      ),
    );

    final nextResp = await handler(
      req(
        'GET',
        '/equbs/equb-merchant/readiness?roundId=round-merchant-04',
        headers: {'x-user-id': 'u-organizer'},
      ),
    );
    expect(nextResp.statusCode, 200);
    final nextBody = await readJson(nextResp);
    expect(nextBody['eligibleMembers'] as List, hasLength(2));
    expect(nextBody['pastDraws'] as List, hasLength(2));
  });

  test('FirestoreRestDataStore reads subcollections and commits draw atomically', () async {
    Map<String, dynamic>? capturedCommit;
    final capturedAuthHeaders = <String>[];

    final mockClient = MockClient((request) async {
      final auth = request.headers['authorization'];
      if (auth != null) {
        capturedAuthHeaders.add(auth);
      }

      if (request.url.path.endsWith('/equbs/e1')) {
        return http.Response(
          jsonEncode({
            'name': 'projects/ekub-hub-ab37a/databases/(default)/documents/equbs/e1',
            'fields': {
              'title': {'stringValue': 'Live Test Equb'},
              'organizerId': {'stringValue': 'uid-org'},
              'contributionAmount': {'integerValue': '1000'},
              'memberLimit': {'integerValue': '5'},
            },
          }),
          200,
        );
      }
      if (request.url.path.endsWith('/equbs/e1/memberships')) {
        return http.Response(
          jsonEncode({
            'documents': [
              {
                'name': 'projects/ekub-hub-ab37a/databases/(default)/documents/equbs/e1/memberships/uid-org',
                'fields': {
                  'equbId': {'stringValue': 'e1'},
                  'userId': {'stringValue': 'uid-org'},
                  'displayName': {'stringValue': 'Org'},
                  'role': {'stringValue': 'organizer'},
                  'status': {'stringValue': 'active'},
                },
              },
            ],
          }),
          200,
        );
      }
      if (request.url.path.endsWith('/equbs/e1/rounds')) {
        return http.Response(
          jsonEncode({
            'documents': [
              {
                'name': 'projects/ekub-hub-ab37a/databases/(default)/documents/equbs/e1/rounds/round-01',
                'fields': {
                  'equbId': {'stringValue': 'e1'},
                  'periodNumber': {'integerValue': '1'},
                  'deadline': {'timestampValue': '2026-12-30T18:00:00Z'},
                  'status': {'stringValue': 'open'},
                  'winnerMemberId': {'nullValue': null},
                },
              },
            ],
          }),
          200,
        );
      }
      if (request.url.path.endsWith('/equbs/e1/contribution_statuses')) {
        return http.Response(
          jsonEncode({
            'documents': [
              {
                'name': 'projects/ekub-hub-ab37a/databases/(default)/documents/equbs/e1/contribution_statuses/round-01_uid-org',
                'fields': {
                  'equbId': {'stringValue': 'e1'},
                  'cyclePeriodId': {'stringValue': 'round-01'},
                  'memberId': {'stringValue': 'uid-org'},
                  'status': {'stringValue': 'approved'},
                },
              },
            ],
          }),
          200,
        );
      }
      if (request.url.path.endsWith('/equbs/e1/draws')) {
        return http.Response(jsonEncode({'documents': []}), 200);
      }
      if (request.url.path.endsWith(':commit')) {
        capturedCommit = jsonDecode(request.body) as Map<String, dynamic>;
        return http.Response(jsonEncode({'writeResults': [{}, {}]}), 200);
      }
      return http.Response('Not Found', 404);
    });

    final fsStore = FirestoreRestDataStore(
      projectId: 'ekub-hub-ab37a',
      emulatorHost: '127.0.0.1:8081',
      client: mockClient,
    );
    final fsService = PayoutService(
      fsStore,
      now: () => DateTime.utc(2026, 12, 21, 15, 0),
    );

    final result = await fsService.executeDraw(
      equbId: 'e1',
      roundId: 'round-01',
      callerUid: 'uid-org',
    );

    expect(result.draw.selectedWinnerMemberId, 'uid-org');
    expect(capturedAuthHeaders.every((h) => h == 'Bearer owner'), isTrue);
    expect(capturedCommit, isNotNull);
    final writes = capturedCommit!['writes'] as List<dynamic>;
    expect(writes, hasLength(2));
    expect((writes[0] as Map)['currentDocument'], {'exists': false});
    expect(
      ((writes[1] as Map)['updateMask'] as Map)['fieldPaths'],
      ['status', 'winnerMemberId'],
    );
  });
}
