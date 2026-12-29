import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:flutter/services.dart';

import '../domain/payout_draw.dart';
import '../domain/payout_repository.dart';
import 'payout_dto.dart';

/// Resolves the Shelf URL for the selected app flavour.
String defaultShelfBaseUrl({
  String? flavor = appFlavor,
  String configured = const String.fromEnvironment('SHELF_BASE_URL'),
}) {
  final url = configured.trim();

  if (flavor == 'production') {
    final uri = Uri.tryParse(url);
    if (uri == null ||
        uri.scheme != 'https' ||
        uri.host.isEmpty ||
        uri.userInfo.isNotEmpty ||
        uri.hasQuery ||
        uri.hasFragment) {
      throw const PayoutServiceException(
        'Production payouts require an HTTPS SHELF_BASE_URL.',
        isRetryable: false,
      );
    }
  }

  if (url.isNotEmpty) {
    return url.endsWith('/') ? url.substring(0, url.length - 1) : url;
  }
  if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
    return 'http://10.0.2.2:8080';
  }
  return 'http://127.0.0.1:8080';
}

class RestPayoutRepository implements PayoutRepository {
  RestPayoutRepository({
    required String baseUrl,
    http.Client? client,
    this.timeout = const Duration(seconds: 10),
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

  Uri _uri(String path, [Map<String, String>? queryParameters]) {
    final parsed = Uri.parse('$_baseUrl$path');
    if (queryParameters == null || queryParameters.isEmpty) {
      return parsed;
    }
    return parsed.replace(queryParameters: queryParameters);
  }

  @override
  Future<PayoutReadiness> fetchReadiness({
    required String equbId,
    required String roundId,
    String? userId,
    String? authToken,
  }) async {
    final encodedEqubId = Uri.encodeComponent(equbId);
    final response = await _send(
      () => _client.get(
        _uri('/equbs/$encodedEqubId/readiness', {'roundId': roundId}),
        headers: _headers(userId: userId, authToken: authToken),
      ),
    );
    final json = _decodeObjectResponse(response);
    try {
      return PayoutReadinessDto.fromJson(json).toDomain();
    } on Object {
      throw const PayoutServiceException(
        'Received an unexpected readiness response from the payout service.',
      );
    }
  }

  @override
  Future<PayoutDraw> executeDrawAsync({
    required String equbId,
    required String roundId,
    String? userId,
    String? authToken,
  }) async {
    final encodedEqubId = Uri.encodeComponent(equbId);
    final response = await _send(
      () => _client.post(
        _uri('/equbs/$encodedEqubId/draw'),
        headers: _headers(userId: userId, authToken: authToken),
        body: jsonEncode({'roundId': roundId}),
      ),
    );
    final json = _decodeObjectResponse(response);
    final drawJson = json['draw'];
    try {
      if (drawJson is Map<String, dynamic>) {
        return PayoutDrawDto.fromJson(drawJson).toDomain();
      }
      return PayoutDrawDto.fromJson(json).toDomain();
    } on Object {
      throw const PayoutServiceException(
        'Received an unexpected draw response from the payout service.',
      );
    }
  }

  @override
  Future<List<PayoutHistoryItem>> fetchDrawsForEqub({
    required String equbId,
    String? userId,
    String? authToken,
  }) async {
    final encodedEqubId = Uri.encodeComponent(equbId);
    final response = await _send(
      () => _client.get(
        _uri('/equbs/$encodedEqubId/draws'),
        headers: _headers(userId: userId, authToken: authToken),
      ),
    );
    final json = _decodeObjectResponse(response);
    final rawDraws = json['draws'];
    try {
      if (rawDraws is! List) {
        throw const FormatException('Missing draws list.');
      }
      return rawDraws
          .map(
            (item) =>
                PayoutHistoryItemDto.fromJson(item as Map<String, dynamic>)
                    .toDomain(),
          )
          .toList(growable: false);
    } on Object {
      throw const PayoutServiceException(
        'Received an unexpected draw history response from the payout service.',
      );
    }
  }

  Future<http.Response> _send(Future<http.Response> Function() request) async {
    try {
      return await request().timeout(timeout);
    } on TimeoutException {
      throw const PayoutServiceException(
        'Payout service timed out. Check that the server is running and try again.',
      );
    } on SocketException {
      throw const PayoutServiceException(
        'Unable to reach the payout service. Check your connection and try again.',
      );
    } on http.ClientException {
      throw const PayoutServiceException(
        'Payout service is unavailable right now. Please try again.',
      );
    }
  }

  Map<String, dynamic> _decodeObjectResponse(http.Response response) {
    final statusCode = response.statusCode;
    Map<String, dynamic>? decoded;
    try {
      final value = jsonDecode(response.body);
      if (value is Map<String, dynamic>) {
        decoded = value;
      }
    } on FormatException {
      decoded = null;
    }

    if (statusCode >= 200 && statusCode < 300) {
      if (decoded == null) {
        throw const PayoutServiceException(
          'Received an invalid response from the payout service.',
        );
      }
      return decoded;
    }

    final serverMessage = decoded?['message'];
    final message = serverMessage is String && serverMessage.trim().isNotEmpty
        ? serverMessage.trim()
        : null;

    if (statusCode >= 500) {
      throw PayoutServiceException(
        message ?? 'Payout service encountered an error. Please try again.',
        statusCode: statusCode,
      );
    }

    throw PayoutValidationException(
      message ?? 'Payout request failed (HTTP $statusCode).',
    );
  }

  @override
  List<PayoutDraw> getAllDraws() => const [];

  @override
  List<PayoutDraw> getDrawsForEqub(String equbId) => const [];

  @override
  PayoutDraw? getDrawForRound({
    required String equbId,
    required String cyclePeriodId,
  }) => null;

  @override
  PayoutDraw executeDraw({
    required String equbId,
    required String cyclePeriodId,
    required int periodNumber,
    required List<String> eligibleMemberIds,
  }) {
    throw UnsupportedError('Use executeDrawAsync with RestPayoutRepository.');
  }
}
