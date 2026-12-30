import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import 'models.dart';

class StoreException implements Exception {
  const StoreException(this.message, {this.statusCode = 502});

  final String message;
  final int statusCode;

  @override
  String toString() => 'StoreException($statusCode): $message';
}

abstract interface class EqubDataStore {
  Future<ServerEqub?> getEqub(String equbId, {String? authToken});

  Future<List<ServerMembership>> getMemberships(
    String equbId, {
    String? authToken,
  });

  Future<List<ServerRound>> getRounds(String equbId, {String? authToken});

  Future<List<ServerContributionStatus>> getContributionStatuses(
    String equbId,
    String roundId, {
    String? authToken,
  });

  Future<List<ServerPayoutDraw>> getDraws(String equbId, {String? authToken});

  Future<void> saveDrawAndCompleteRound(
    String equbId,
    ServerPayoutDraw draw, {
    String? authToken,
  });
}

class InMemoryEqubDataStore implements EqubDataStore {
  InMemoryEqubDataStore({
    Map<String, ServerEqub>? equbs,
    Map<String, List<ServerMembership>>? memberships,
    Map<String, List<ServerRound>>? rounds,
    Map<String, List<ServerContributionStatus>>? contributionStatuses,
    Map<String, List<ServerPayoutDraw>>? draws,
  }) : _equbs = Map.of(equbs ?? {}),
       _memberships = {
         for (final entry in (memberships ?? {}).entries)
           entry.key: List.of(entry.value),
       },
       _rounds = {
         for (final entry in (rounds ?? {}).entries)
           entry.key: List.of(entry.value),
       },
       _contributionStatuses = {
         for (final entry in (contributionStatuses ?? {}).entries)
           entry.key: List.of(entry.value),
       },
       _draws = {
         for (final entry in (draws ?? {}).entries)
           entry.key: List.of(entry.value),
       };

  /// Creates an in-memory store seeded with demo Equb records matching `DemoIds`.
  factory InMemoryEqubDataStore.seeded() {
    return InMemoryEqubDataStore(
      equbs: {
        'equb-merchant': const ServerEqub(
          id: 'equb-merchant',
          title: 'Merchant Equb',
          organizerId: 'u-organizer',
          contributionAmount: 2000,
          memberLimit: 10,
        ),
        'equb-family': const ServerEqub(
          id: 'equb-family',
          title: 'Family Equb',
          organizerId: 'u-organizer',
          contributionAmount: 5000,
          memberLimit: 8,
        ),
      },
      memberships: {
        'equb-merchant': [
          ServerMembership(
            id: 'm-merchant-org',
            equbId: 'equb-merchant',
            userId: 'u-organizer',
            displayName: 'Demo Organizer',
            role: 'organizer',
            status: 'active',
            joinedAt: DateTime.utc(2026, 11, 1),
          ),
          ServerMembership(
            id: 'm-merchant-member',
            equbId: 'equb-merchant',
            userId: 'u-member',
            displayName: 'Demo Member',
            role: 'member',
            status: 'active',
            joinedAt: DateTime.utc(2026, 11, 2),
          ),
        ],
        'equb-family': [
          ServerMembership(
            id: 'm-family-org',
            equbId: 'equb-family',
            userId: 'u-organizer',
            displayName: 'Demo Organizer',
            role: 'organizer',
            status: 'active',
            joinedAt: DateTime.utc(2026, 10, 1),
          ),
          ServerMembership(
            id: 'm-family-member',
            equbId: 'equb-family',
            userId: 'u-member',
            displayName: 'Demo Member',
            role: 'member',
            status: 'active',
            joinedAt: DateTime.utc(2026, 10, 2),
          ),
        ],
      },
      rounds: {
        'equb-merchant': [
          ServerRound(
            id: 'round-merchant-01',
            equbId: 'equb-merchant',
            periodNumber: 1,
            deadline: DateTime.utc(2026, 11, 15, 16),
            status: 'completed',
            winnerMemberId: 'm-merchant-org',
          ),
          ServerRound(
            id: 'round-merchant-03',
            equbId: 'equb-merchant',
            periodNumber: 3,
            deadline: DateTime.utc(2026, 12, 18, 18),
            status: 'open',
          ),
        ],
        'equb-family': [
          ServerRound(
            id: 'round-family-01',
            equbId: 'equb-family',
            periodNumber: 1,
            deadline: DateTime.utc(2026, 10, 8, 16),
            status: 'completed',
            winnerMemberId: 'm-family-org',
          ),
          ServerRound(
            id: 'round-family-02',
            equbId: 'equb-family',
            periodNumber: 2,
            deadline: DateTime.utc(2026, 11, 8, 16),
            status: 'completed',
            winnerMemberId: 'm-family-member',
          ),
        ],
      },
      contributionStatuses: {
        'equb-merchant': const [
          ServerContributionStatus(
            id: 'round-merchant-03_m-merchant-org',
            equbId: 'equb-merchant',
            cyclePeriodId: 'round-merchant-03',
            memberId: 'm-merchant-org',
            status: 'approved',
          ),
        ],
        'equb-family': const [
          ServerContributionStatus(
            id: 'round-family-02_m-family-org',
            equbId: 'equb-family',
            cyclePeriodId: 'round-family-02',
            memberId: 'm-family-org',
            status: 'approved',
          ),
          ServerContributionStatus(
            id: 'round-family-02_m-family-member',
            equbId: 'equb-family',
            cyclePeriodId: 'round-family-02',
            memberId: 'm-family-member',
            status: 'approved',
          ),
        ],
      },
      draws: {
        'equb-merchant': [
          ServerPayoutDraw(
            id: 'draw-merchant-01',
            equbId: 'equb-merchant',
            cyclePeriodId: 'round-merchant-01',
            periodNumber: 1,
            eligibleMemberIds: const ['m-merchant-org', 'm-merchant-member'],
            selectedWinnerMemberId: 'm-merchant-org',
            drawnAt: DateTime.utc(2026, 11, 15, 16),
          ),
        ],
        'equb-family': [
          ServerPayoutDraw(
            id: 'draw-family-01',
            equbId: 'equb-family',
            cyclePeriodId: 'round-family-01',
            periodNumber: 1,
            eligibleMemberIds: const ['m-family-org', 'm-family-member'],
            selectedWinnerMemberId: 'm-family-org',
            drawnAt: DateTime.utc(2026, 10, 8, 16),
          ),
          ServerPayoutDraw(
            id: 'draw-family-02',
            equbId: 'equb-family',
            cyclePeriodId: 'round-family-02',
            periodNumber: 2,
            eligibleMemberIds: const ['m-family-member'],
            selectedWinnerMemberId: 'm-family-member',
            drawnAt: DateTime.utc(2026, 11, 8, 16),
          ),
        ],
      },
    );
  }

  final Map<String, ServerEqub> _equbs;
  final Map<String, List<ServerMembership>> _memberships;
  final Map<String, List<ServerRound>> _rounds;
  final Map<String, List<ServerContributionStatus>> _contributionStatuses;
  final Map<String, List<ServerPayoutDraw>> _draws;

  void setContributionStatus(ServerContributionStatus status) {
    final list = _contributionStatuses.putIfAbsent(status.equbId, () => []);
    list.removeWhere(
      (s) =>
          s.cyclePeriodId == status.cyclePeriodId &&
          s.memberId == status.memberId,
    );
    list.add(status);
  }

  void addRound(ServerRound round) {
    final list = _rounds.putIfAbsent(round.equbId, () => []);
    list.removeWhere((r) => r.id == round.id);
    list.add(round);
  }

  @override
  Future<ServerEqub?> getEqub(String equbId, {String? authToken}) async =>
      _equbs[equbId];

  @override
  Future<List<ServerMembership>> getMemberships(
    String equbId, {
    String? authToken,
  }) async => List.unmodifiable(_memberships[equbId] ?? const []);

  @override
  Future<List<ServerRound>> getRounds(
    String equbId, {
    String? authToken,
  }) async => List.unmodifiable(_rounds[equbId] ?? const []);

  @override
  Future<List<ServerContributionStatus>> getContributionStatuses(
    String equbId,
    String roundId, {
    String? authToken,
  }) async {
    final all = _contributionStatuses[equbId] ?? const [];
    return all
        .where((status) => status.cyclePeriodId == roundId)
        .toList(growable: false);
  }

  @override
  Future<List<ServerPayoutDraw>> getDraws(
    String equbId, {
    String? authToken,
  }) async => List.unmodifiable(_draws[equbId] ?? const []);

  @override
  Future<void> saveDrawAndCompleteRound(
    String equbId,
    ServerPayoutDraw draw, {
    String? authToken,
  }) async {
    final draws = _draws.putIfAbsent(equbId, () => []);
    draws.add(draw);

    final rounds = _rounds[equbId];
    if (rounds != null) {
      for (var i = 0; i < rounds.length; i++) {
        if (rounds[i].id == draw.cyclePeriodId) {
          rounds[i] = rounds[i].copyWith(
            status: 'completed',
            winnerMemberId: draw.selectedWinnerMemberId,
          );
          break;
        }
      }
    }
  }
}

/// Reads and writes PR #12's Firestore subcollection layout over the REST API.
///
/// Paths used:
/// - `/equbs/{equbId}`
/// - `/equbs/{equbId}/memberships/{uid}`
/// - `/equbs/{equbId}/rounds/{roundId}`
/// - `/equbs/{equbId}/contribution_statuses/{docId}`
/// - `/equbs/{equbId}/draws/{roundId}`
class FirestoreRestDataStore implements EqubDataStore {
  FirestoreRestDataStore({
    required this.projectId,
    this.emulatorHost,
    http.Client? client,
    this.timeout = const Duration(seconds: 10),
  }) : _client = client ?? http.Client();

  final String projectId;
  final String? emulatorHost;
  final http.Client _client;
  final Duration timeout;

  bool get isEmulator => emulatorHost != null && emulatorHost!.isNotEmpty;

  String get _baseOrigin {
    if (isEmulator) {
      final host = emulatorHost!;
      return host.startsWith('http://') || host.startsWith('https://')
          ? host
          : 'http://$host';
    }
    return 'https://firestore.googleapis.com';
  }

  String get _documentsPrefix =>
      'projects/$projectId/databases/(default)/documents';

  Map<String, String> _headers(String? authToken) {
    final headers = <String, String>{'content-type': 'application/json'};
    if (authToken != null && authToken.isNotEmpty) {
      headers['authorization'] = 'Bearer $authToken';
    } else if (isEmulator) {
      headers['authorization'] = 'Bearer owner';
    }
    return headers;
  }

  Uri _docUri(String path) => Uri.parse('$_baseOrigin/v1/$_documentsPrefix/$path');

  Future<http.Response> _send(Future<http.Response> Function() request) async {
    try {
      return await request().timeout(timeout);
    } on TimeoutException {
      throw const StoreException(
        'Database request timed out. Please try again.',
        statusCode: 503,
      );
    } on SocketException {
      throw const StoreException(
        'Unable to reach the database right now. Please try again.',
        statusCode: 503,
      );
    } on http.ClientException {
      throw const StoreException(
        'Unable to reach the database right now. Please try again.',
        statusCode: 503,
      );
    }
  }

  Future<Map<String, dynamic>?> _getDoc(
    String path, {
    String? authToken,
  }) async {
    final response = await _send(
      () => _client.get(
        _docUri(path),
        headers: _headers(authToken),
      ),
    );
    if (response.statusCode == 404) {
      return null;
    }
    if (response.statusCode == 403 || response.statusCode == 401) {
      throw StoreException(
        'Firestore denied access to $path.',
        statusCode: response.statusCode,
      );
    }
    if (response.statusCode >= 400) {
      throw StoreException(
        'Firestore request failed (${response.statusCode}) for $path.',
        statusCode: response.statusCode,
      );
    }
    return jsonDecode(response.body) as Map<String, dynamic>;
  }

  Future<List<Map<String, dynamic>>> _listCollection(
    String collectionPath, {
    String? authToken,
  }) async {
    final documents = <Map<String, dynamic>>[];
    String? pageToken;

    do {
      final query = <String, String>{'pageSize': '200'};
      if (pageToken != null) {
        query['pageToken'] = pageToken;
      }
      final uri = Uri.parse(
        '$_baseOrigin/v1/$_documentsPrefix/$collectionPath',
      ).replace(queryParameters: query);

      final response = await _send(
        () => _client.get(uri, headers: _headers(authToken)),
      );
      if (response.statusCode == 404) {
        return documents;
      }
      if (response.statusCode == 403 || response.statusCode == 401) {
        throw StoreException(
          'Firestore denied access to $collectionPath.',
          statusCode: response.statusCode,
        );
      }
      if (response.statusCode >= 400) {
        throw StoreException(
          'Firestore list failed (${response.statusCode}) for $collectionPath.',
          statusCode: response.statusCode,
        );
      }

      final body = jsonDecode(response.body) as Map<String, dynamic>;
      final pageDocs = body['documents'] as List<dynamic>? ?? const [];
      for (final raw in pageDocs) {
        documents.add(raw as Map<String, dynamic>);
      }
      pageToken = body['nextPageToken'] as String?;
    } while (pageToken != null && pageToken.isNotEmpty);

    return documents;
  }

  @override
  Future<ServerEqub?> getEqub(String equbId, {String? authToken}) async {
    final doc = await _getDoc('equbs/$equbId', authToken: authToken);
    if (doc == null) {
      return null;
    }
    final fields = _decodeFields(doc);
    return ServerEqub(
      id: _docId(doc),
      title: fields['title'] as String? ?? '',
      organizerId: fields['organizerId'] as String? ?? '',
      contributionAmount: (fields['contributionAmount'] as num?)?.toInt() ?? 0,
      memberLimit: (fields['memberLimit'] as num?)?.toInt() ?? 0,
    );
  }

  @override
  Future<List<ServerMembership>> getMemberships(
    String equbId, {
    String? authToken,
  }) async {
    final docs = await _listCollection(
      'equbs/$equbId/memberships',
      authToken: authToken,
    );
    return docs.map((doc) {
      final fields = _decodeFields(doc);
      final userId = fields['userId'] as String? ?? _docId(doc);
      final displayName = fields['displayName'] as String?;
      return ServerMembership(
        id: _docId(doc),
        equbId: fields['equbId'] as String? ?? equbId,
        userId: userId,
        displayName: (displayName != null && displayName.trim().isNotEmpty)
            ? displayName.trim()
            : userId,
        role: fields['role'] as String? ?? 'member',
        status: fields['status'] as String? ?? 'pending',
        joinedAt: fields['joinedAt'] as DateTime?,
      );
    }).toList(growable: false);
  }

  @override
  Future<List<ServerRound>> getRounds(
    String equbId, {
    String? authToken,
  }) async {
    final docs = await _listCollection(
      'equbs/$equbId/rounds',
      authToken: authToken,
    );
    return docs.map((doc) {
      final fields = _decodeFields(doc);
      return ServerRound(
        id: _docId(doc),
        equbId: fields['equbId'] as String? ?? equbId,
        periodNumber: (fields['periodNumber'] as num?)?.toInt() ?? 0,
        deadline:
            fields['deadline'] as DateTime? ?? DateTime.fromMillisecondsSinceEpoch(0, isUtc: true),
        status: fields['status'] as String? ?? 'open',
        winnerMemberId: fields['winnerMemberId'] as String?,
      );
    }).toList(growable: false);
  }

  @override
  Future<List<ServerContributionStatus>> getContributionStatuses(
    String equbId,
    String roundId, {
    String? authToken,
  }) async {
    final docs = await _listCollection(
      'equbs/$equbId/contribution_statuses',
      authToken: authToken,
    );
    final result = <ServerContributionStatus>[];
    for (final doc in docs) {
      final fields = _decodeFields(doc);
      final cyclePeriodId = fields['cyclePeriodId'] as String? ?? '';
      if (cyclePeriodId != roundId) {
        continue;
      }
      result.add(
        ServerContributionStatus(
          id: _docId(doc),
          equbId: fields['equbId'] as String? ?? equbId,
          cyclePeriodId: cyclePeriodId,
          memberId: fields['memberId'] as String? ?? '',
          status: fields['status'] as String? ?? 'pending',
        ),
      );
    }
    return result;
  }

  @override
  Future<List<ServerPayoutDraw>> getDraws(
    String equbId, {
    String? authToken,
  }) async {
    final docs = await _listCollection(
      'equbs/$equbId/draws',
      authToken: authToken,
    );
    return docs.map((doc) {
      final fields = _decodeFields(doc);
      final rawEligible = fields['eligibleMemberIds'] as List<dynamic>? ?? const [];
      return ServerPayoutDraw(
        id: _docId(doc),
        equbId: fields['equbId'] as String? ?? equbId,
        cyclePeriodId: fields['cyclePeriodId'] as String? ?? _docId(doc),
        periodNumber: (fields['periodNumber'] as num?)?.toInt() ?? 0,
        eligibleMemberIds: rawEligible.map((e) => e.toString()).toList(growable: false),
        selectedWinnerMemberId: fields['selectedWinnerMemberId'] as String? ?? '',
        drawnAt:
            fields['drawnAt'] as DateTime? ?? DateTime.fromMillisecondsSinceEpoch(0, isUtc: true),
      );
    }).toList(growable: false);
  }

  @override
  Future<void> saveDrawAndCompleteRound(
    String equbId,
    ServerPayoutDraw draw, {
    String? authToken,
  }) async {
    final drawDocName = '$_documentsPrefix/equbs/$equbId/draws/${draw.id}';
    final roundDocName =
        '$_documentsPrefix/equbs/$equbId/rounds/${draw.cyclePeriodId}';

    final commitUri = Uri.parse(
      '$_baseOrigin/v1/$_documentsPrefix:commit',
    );
    final payload = {
      'writes': [
        {
          'update': {
            'name': drawDocName,
            'fields': _encodeFields({
              'equbId': draw.equbId,
              'cyclePeriodId': draw.cyclePeriodId,
              'periodNumber': draw.periodNumber,
              'eligibleMemberIds': draw.eligibleMemberIds,
              'selectedWinnerMemberId': draw.selectedWinnerMemberId,
              'drawnAt': draw.drawnAt.toUtc(),
            }),
          },
          'currentDocument': {'exists': false},
        },
        {
          'update': {
            'name': roundDocName,
            'fields': _encodeFields({
              'status': 'completed',
              'winnerMemberId': draw.selectedWinnerMemberId,
            }),
          },
          'updateMask': {
            'fieldPaths': ['status', 'winnerMemberId'],
          },
        },
      ],
    };

    final response = await _send(
      () => _client.post(
        commitUri,
        headers: _headers(authToken),
        body: jsonEncode(payload),
      ),
    );
    if (response.statusCode == 409 ||
        response.statusCode == 400 &&
            response.body.contains('ALREADY_EXISTS')) {
      throw const StoreException(
        'A payout draw has already been completed for this round.',
        statusCode: 409,
      );
    }
    if (response.statusCode == 403 || response.statusCode == 401) {
      throw StoreException(
        'Firestore denied writing the payout draw.',
        statusCode: response.statusCode,
      );
    }
    if (response.statusCode >= 400) {
      throw StoreException(
        'Firestore commit failed (${response.statusCode}): ${response.body}',
        statusCode: response.statusCode,
      );
    }
  }

  static String _docId(Map<String, dynamic> doc) {
    final name = doc['name'] as String? ?? '';
    final idx = name.lastIndexOf('/');
    return idx >= 0 ? name.substring(idx + 1) : name;
  }

  static Map<String, dynamic> _decodeFields(Map<String, dynamic> doc) {
    final raw = doc['fields'] as Map<String, dynamic>? ?? const {};
    return {
      for (final entry in raw.entries)
        entry.key: _decodeValue(entry.value as Map<String, dynamic>),
    };
  }

  static dynamic _decodeValue(Map<String, dynamic> value) {
    if (value.containsKey('stringValue')) {
      return value['stringValue'] as String;
    }
    if (value.containsKey('integerValue')) {
      return int.parse(value['integerValue'].toString());
    }
    if (value.containsKey('doubleValue')) {
      return (value['doubleValue'] as num).toDouble();
    }
    if (value.containsKey('booleanValue')) {
      return value['booleanValue'] as bool;
    }
    if (value.containsKey('nullValue')) {
      return null;
    }
    if (value.containsKey('timestampValue')) {
      return DateTime.parse(value['timestampValue'] as String).toUtc();
    }
    if (value.containsKey('arrayValue')) {
      final map = value['arrayValue'] as Map<String, dynamic>;
      final values = map['values'] as List<dynamic>? ?? const [];
      return [
        for (final item in values) _decodeValue(item as Map<String, dynamic>),
      ];
    }
    if (value.containsKey('mapValue')) {
      final map = value['mapValue'] as Map<String, dynamic>;
      final fields = map['fields'] as Map<String, dynamic>? ?? const {};
      return {
        for (final entry in fields.entries)
          entry.key: _decodeValue(entry.value as Map<String, dynamic>),
      };
    }
    return null;
  }

  static Map<String, dynamic> _encodeFields(Map<String, dynamic> fields) {
    return {
      for (final entry in fields.entries) entry.key: _encodeValue(entry.value),
    };
  }

  static Map<String, dynamic> _encodeValue(dynamic value) {
    if (value == null) {
      return const {'nullValue': null};
    }
    if (value is bool) {
      return {'booleanValue': value};
    }
    if (value is int) {
      return {'integerValue': value.toString()};
    }
    if (value is double) {
      return {'doubleValue': value};
    }
    if (value is String) {
      return {'stringValue': value};
    }
    if (value is DateTime) {
      return {'timestampValue': value.toUtc().toIso8601String()};
    }
    if (value is List) {
      return {
        'arrayValue': {
          'values': [for (final item in value) _encodeValue(item)],
        },
      };
    }
    if (value is Map<String, dynamic>) {
      return {'mapValue': {'fields': _encodeFields(value)}};
    }
    return {'stringValue': value.toString()};
  }
}
