import 'dart:convert';

import 'package:shelf/shelf.dart';

import 'ai_summary_service.dart';
import 'payout_service.dart';
import 'store.dart';
import 'token_verifier.dart';

const _corsHeaders = <String, String>{
  'access-control-allow-origin': '*',
  'access-control-allow-methods': 'GET, POST, OPTIONS',
  'access-control-allow-headers': 'content-type, authorization, x-user-id',
};

/// Creates the Shelf [Handler] for the Ekub Hub payout and AI summary service.
///
/// In production, supply a [FirebaseRestTokenVerifier] via [tokenVerifier] so
/// every protected route cryptographically verifies Firebase ID tokens and
/// rejects `X-User-Id`.
///
/// When [tokenVerifier] is omitted, falls back to [DevTokenVerifier] using
/// [allowDevUserHeader], [expectedProjectId], and [now] for local emulator and
/// unit-test usage.
Handler createPayoutHandler(
  PayoutService service, {
  bool allowDevUserHeader = false,
  String? expectedProjectId,
  DateTime Function()? now,
  TokenVerifier? tokenVerifier,
  ServerAiSummaryService? aiSummaryService,
  String mode = 'dev',
}) {
  final verifier =
      tokenVerifier ??
      DevTokenVerifier(
        allowDevUserHeader: allowDevUserHeader,
        expectedProjectId: expectedProjectId,
        now: now,
      );

  return (Request request) async {
    if (request.method == 'OPTIONS') {
      return Response.ok('', headers: _corsHeaders);
    }

    try {
      final segments = request.url.pathSegments;

      if (request.method == 'GET' &&
          segments.length == 1 &&
          segments[0] == 'health') {
        return _json(200, {
          'status': 'ok',
          'mode': mode,
          'aiConfigured': aiSummaryService?.isConfigured ?? false,
        });
      }

      if (segments.length == 3 && segments[0] == 'equbs') {
        final equbId = Uri.decodeComponent(segments[1]);
        final action = segments[2];

        if (equbId.isEmpty) {
          throw const ApiException(
            400,
            'invalid_equb_id',
            'Equb ID is required.',
          );
        }

        if (request.method == 'GET' && action == 'readiness') {
          final auth = await verifier.verify(request);
          final roundId = request.url.queryParameters['roundId'];
          final readiness = await service.getReadiness(
            equbId: equbId,
            roundId: roundId,
            callerUid: auth.uid,
            authToken: auth.token,
          );
          return _json(200, readiness.toJson());
        }

        if (request.method == 'GET' && action == 'draws') {
          final auth = await verifier.verify(request);
          final history = await service.getDrawHistory(
            equbId: equbId,
            callerUid: auth.uid,
            authToken: auth.token,
          );
          return _json(200, {
            'draws': [for (final item in history) item.toJson()],
          });
        }

        if (request.method == 'POST' && action == 'draw') {
          final auth = await verifier.verify(request);
          final roundId = await _readRoundId(request);
          final result = await service.executeDraw(
            equbId: equbId,
            roundId: roundId,
            callerUid: auth.uid,
            authToken: auth.token,
          );
          return _json(201, {
            'draw': result.draw.toJson(),
            'readiness': result.readiness.toJson(),
          });
        }

        if (request.method == 'POST' && action == 'ai-summary') {
          final auth = await verifier.verify(request);
          final aiService = aiSummaryService;
          if (aiService == null) {
            throw const ApiException(
              503,
              'ai_not_configured',
              'AI rules summary is not configured on this server.',
            );
          }
          final body = await _readJsonObject(request);
          final input = ServerAiRulesInput.fromJson(body);
          final summary = await aiService.summarizeRules(
            equbId: equbId,
            input: input,
            callerUid: auth.uid,
            authToken: auth.token,
          );
          return _json(200, summary.toJson());
        }
      }

      return _json(404, {
        'error': 'not_found',
        'message': 'Endpoint not found: ${request.method} /${request.url.path}',
      });
    } on ApiException catch (error) {
      return _json(error.statusCode, error.toJson());
    } on StoreException catch (error) {
      return _json(error.statusCode, {
        'error': 'store_error',
        'message': error.message,
      });
    } on FormatException catch (error) {
      return _json(400, {
        'error': 'invalid_request',
        'message': error.message,
      });
    } catch (_) {
      return _json(500, {
        'error': 'internal_error',
        'message': 'An unexpected server error occurred.',
      });
    }
  };
}

Future<Map<String, dynamic>> _readJsonObject(Request request) async {
  final raw = await request.readAsString();
  if (raw.trim().isEmpty) {
    throw const ApiException(
      400,
      'invalid_request',
      'Request body must be a non-empty JSON object.',
    );
  }
  final decoded = jsonDecode(raw);
  if (decoded is! Map<String, dynamic>) {
    throw const ApiException(
      400,
      'invalid_request',
      'Request body must be a JSON object.',
    );
  }
  return decoded;
}

Future<String> _readRoundId(Request request) async {
  final decoded = await _readJsonObject(request);
  final roundId = decoded['roundId'];
  if (roundId is! String || roundId.trim().isEmpty) {
    throw const ApiException(
      400,
      'invalid_request',
      'roundId must be a non-empty string.',
    );
  }
  return roundId.trim();
}

Response _json(int statusCode, Map<String, dynamic> body) {
  return Response(
    statusCode,
    body: jsonEncode(body),
    headers: {
      ..._corsHeaders,
      'content-type': 'application/json; charset=utf-8',
    },
  );
}
