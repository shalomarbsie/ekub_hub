import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:shelf/shelf.dart';

import 'payout_service.dart';

class VerifiedCaller {
  const VerifiedCaller({required this.uid, this.token});

  final String uid;
  final String? token;
}

abstract interface class TokenVerifier {
  Future<VerifiedCaller> verify(Request request);
}

/// Verifies Firebase ID tokens for local emulator, `--in-memory`, and unit tests.
///
/// Never use [allowDevUserHeader] in production.
class DevTokenVerifier implements TokenVerifier {
  DevTokenVerifier({
    this.allowDevUserHeader = false,
    this.expectedProjectId,
    DateTime Function()? now,
  }) : _now = now ?? _defaultNow;

  static DateTime _defaultNow() => DateTime.now().toUtc();

  final bool allowDevUserHeader;
  final String? expectedProjectId;
  final DateTime Function() _now;

  @override
  Future<VerifiedCaller> verify(Request request) async {
    final token = _extractBearerToken(request);
    if (token != null) {
      final uid = decodeAndValidateJwtClaims(
        token,
        expectedProjectId: expectedProjectId,
        now: _now(),
      );
      if (uid != null && uid.isNotEmpty) {
        return VerifiedCaller(uid: uid, token: token);
      }
      throw const ApiException(
        401,
        'invalid_token',
        'Authorization bearer token could not be decoded.',
      );
    }

    if (allowDevUserHeader) {
      final devUid = request.headers['x-user-id']?.trim();
      if (devUid != null && devUid.isNotEmpty) {
        return VerifiedCaller(uid: devUid);
      }
    }

    throw const ApiException(
      401,
      'unauthenticated',
      'Authentication required. Provide a Firebase ID token or X-User-Id in dev mode.',
    );
  }
}

/// Production verifier that validates JWT claims locally and cryptographically
/// verifies the Firebase ID token via Google Firebase Auth's `accounts:lookup`
/// REST endpoint. Never accepts `X-User-Id`.
class FirebaseRestTokenVerifier implements TokenVerifier {
  FirebaseRestTokenVerifier({
    required this.projectId,
    required this.webApiKey,
    http.Client? client,
    DateTime Function()? now,
    this.timeout = const Duration(seconds: 8),
  }) : _client = client ?? http.Client(),
       _now = now ?? _defaultNow;

  static DateTime _defaultNow() => DateTime.now().toUtc();

  final String projectId;
  final String webApiKey;
  final http.Client _client;
  final DateTime Function() _now;
  final Duration timeout;

  @override
  Future<VerifiedCaller> verify(Request request) async {
    final token = _extractBearerToken(request);
    if (token == null) {
      throw const ApiException(
        401,
        'unauthenticated',
        'Authentication required. Provide a valid Firebase ID token.',
      );
    }

    final jwtUid = decodeAndValidateJwtClaims(
      token,
      expectedProjectId: projectId,
      now: _now(),
    );
    if (jwtUid == null || jwtUid.isEmpty) {
      throw const ApiException(
        401,
        'invalid_token',
        'Authorization bearer token could not be decoded.',
      );
    }

    final uri = Uri.https(
      'identitytoolkit.googleapis.com',
      '/v1/accounts:lookup',
      {'key': webApiKey},
    );

    http.Response response;
    try {
      response = await _client
          .post(
            uri,
            headers: const {'content-type': 'application/json'},
            body: jsonEncode({'idToken': token}),
          )
          .timeout(timeout);
    } on TimeoutException {
      throw const ApiException(
        503,
        'auth_verification_unavailable',
        'Authentication verification timed out. Please try again.',
      );
    } on SocketException {
      throw const ApiException(
        503,
        'auth_verification_unavailable',
        'Unable to reach Firebase Auth to verify token. Please try again.',
      );
    } on http.ClientException {
      throw const ApiException(
        503,
        'auth_verification_unavailable',
        'Unable to reach Firebase Auth to verify token. Please try again.',
      );
    }

    if (response.statusCode == 400 ||
        response.statusCode == 401 ||
        response.statusCode == 403) {
      throw const ApiException(
        401,
        'invalid_token',
        'Firebase ID token is invalid or expired. Sign in again and retry.',
      );
    }

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw const ApiException(
        503,
        'auth_verification_unavailable',
        'Firebase Auth verification failed temporarily. Please try again.',
      );
    }

    Map<String, dynamic> body;
    try {
      final decoded = jsonDecode(response.body);
      if (decoded is! Map<String, dynamic>) {
        throw const FormatException('Expected JSON object');
      }
      body = decoded;
    } on FormatException {
      throw const ApiException(
        503,
        'auth_verification_unavailable',
        'Received an unexpected response from Firebase Auth.',
      );
    }

    final users = body['users'];
    if (users is! List || users.isEmpty || users.first is! Map<String, dynamic>) {
      throw const ApiException(
        401,
        'invalid_token',
        'Firebase ID token does not match an active account.',
      );
    }

    final user = users.first as Map<String, dynamic>;
    final localId = user['localId'];
    final disabled = user['disabled'] == true;
    if (disabled || localId is! String || localId != jwtUid) {
      throw const ApiException(
        401,
        'invalid_token',
        'Firebase ID token is not valid for this account.',
      );
    }

    return VerifiedCaller(uid: localId, token: token);
  }
}

String? _extractBearerToken(Request request) {
  final authHeader = request.headers['authorization'];
  if (authHeader == null || !authHeader.toLowerCase().startsWith('bearer ')) {
    return null;
  }
  final token = authHeader.substring(7).trim();
  return token.isEmpty ? null : token;
}

String? decodeAndValidateJwtClaims(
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
