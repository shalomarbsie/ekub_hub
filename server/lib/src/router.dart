import 'dart:convert';

import 'package:shelf/shelf.dart';

import 'payout_service.dart';
import 'store.dart';

const _corsHeaders = <String, String>{
  'access-control-allow-origin': '*',
  'access-control-allow-methods': 'GET, POST, OPTIONS',
  'access-control-allow-headers': 'content-type, authorization, x-user-id',
};

/// Creates the Shelf [Handler] for the Ekub Hub payout REST service.
///
/// When [allowDevUserHeader] is `true` (emulator or in-memory mode), requests
/// may identify the caller using `X-User-Id` if no Bearer JWT is provided.
///
/// NOTE on JWT verification: pure Dart without a JWKS/Admin SDK package does
/// not verify the RS256 signature here. We always check token expiry (`exp`)
/// when present and, when [expectedProjectId] is provided in live mode, also
/// check `aud` and `iss` against that Firebase project. Cryptographic
/// verification is enforced by Firestore security rules when the Bearer token
/// is forwarded on every Firestore REST read and write.
Handler createPayoutHandler(
  PayoutService service, {
  bool allowDevUserHeader = false,
  String? expectedProjectId,
  DateTime Function()? now,
}) {
  final clock = now ?? () => DateTime.now().toUtc();
  return (Request request) async {
    if (request.method == 'OPTIONS') {
      return Response.ok('', headers: _corsHeaders);
    }

    try {
      final segments = request.url.pathSegments;

      if (request.method == 'GET' &&
          segments.length == 1 &&
          segments[0] == 'health') {
        return _json(200, {'status': 'ok'});
      }

      if (segments.length == 3 && segments[0] == 'equbs') {
        final equbId = Uri.decodeComponent(segments[1]);
        final action = segments[2];

        if (equbId.isEmpty) {
          throw const ApiException(400, 'invalid_equb_id', 'Equb ID is required.');
        }

        if (request.method == 'GET' && action == 'readiness') {
          final auth = _extractCaller(
            request,
            allowDevUserHeader: allowDevUserHeader,
            expectedProjectId: expectedProjectId,
            now: clock(),
          );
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
          final auth = _extractCaller(
            request,
            allowDevUserHeader: allowDevUserHeader,
            expectedProjectId: expectedProjectId,
            now: clock(),
          );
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
          final auth = _extractCaller(
            request,
            allowDevUserHeader: allowDevUserHeader,
            expectedProjectId: expectedProjectId,
            now: clock(),
          );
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

Future<String> _readRoundId(Request request) async {
  final raw = await request.readAsString();
  if (raw.trim().isEmpty) {
    throw const ApiException(
      400,
      'invalid_request',
      'Request body must include roundId.',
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

({String uid, String? token}) _extractCaller(
  Request request, {
  required bool allowDevUserHeader,
  required String? expectedProjectId,
  required DateTime now,
}) {
  final authHeader = request.headers['authorization'];
  if (authHeader != null && authHeader.toLowerCase().startsWith('bearer ')) {
    final token = authHeader.substring(7).trim();
    if (token.isNotEmpty) {
      final uid = _decodeAndValidateJwtUid(
        token,
        expectedProjectId: expectedProjectId,
        now: now,
      );
      if (uid != null && uid.isNotEmpty) {
        return (uid: uid, token: token);
      }
      throw const ApiException(
        401,
        'invalid_token',
        'Authorization bearer token could not be decoded.',
      );
    }
  }

  if (allowDevUserHeader) {
    final devUid = request.headers['x-user-id']?.trim();
    if (devUid != null && devUid.isNotEmpty) {
      return (uid: devUid, token: null);
    }
  }

  throw const ApiException(
    401,
    'unauthenticated',
    'Authentication required. Provide a Firebase ID token or X-User-Id in dev mode.',
  );
}

String? _decodeAndValidateJwtUid(
  String token, {
  required String? expectedProjectId,
  required DateTime now,
}) {
  final parts = token.split('.');
  if (parts.length != 3) {
    return null;
  }
  Map<String, dynamic> payload;
  try {
    final normalized = base64Url.normalize(parts[1]);
    final decoded = jsonDecode(utf8.decode(base64Url.decode(normalized)));
    if (decoded is! Map<String, dynamic>) {
      return null;
    }
    payload = decoded;
  } on FormatException {
    return null;
  }

  final exp = payload['exp'];
  if (exp != null) {
    if (exp is! num) {
      throw const ApiException(
        401,
        'invalid_token',
        'Authorization bearer token has an invalid expiry claim.',
      );
    }
    final nowSeconds = now.toUtc().millisecondsSinceEpoch ~/ 1000;
    if (exp.toInt() <= nowSeconds) {
      throw const ApiException(
        401,
        'token_expired',
        'Authorization bearer token has expired. Sign in again and retry.',
      );
    }
  }

  if (expectedProjectId != null && expectedProjectId.isNotEmpty) {
    final aud = payload['aud'];
    final iss = payload['iss'];
    final expectedIssuer = 'https://securetoken.google.com/$expectedProjectId';
    if (aud != expectedProjectId || iss != expectedIssuer) {
      throw const ApiException(
        401,
        'invalid_token',
        'Authorization bearer token does not match this Firebase project.',
      );
    }
  }

  final uid = payload['user_id'] ?? payload['sub'];
  return uid is String && uid.isNotEmpty ? uid : null;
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
