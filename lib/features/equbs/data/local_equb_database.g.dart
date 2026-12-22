// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'local_equb_database.dart';

// ignore_for_file: type=lint
class $CachedEqubSummariesTable extends CachedEqubSummaries
    with TableInfo<$CachedEqubSummariesTable, CachedEqubSummary> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CachedEqubSummariesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _accountIdMeta = const VerificationMeta(
    'accountId',
  );
  @override
  late final GeneratedColumn<String> accountId = GeneratedColumn<String>(
    'account_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _equbIdMeta = const VerificationMeta('equbId');
  @override
  late final GeneratedColumn<String> equbId = GeneratedColumn<String>(
    'equb_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _titleMeta = const VerificationMeta('title');
  @override
  late final GeneratedColumn<String> title = GeneratedColumn<String>(
    'title',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _descriptionMeta = const VerificationMeta(
    'description',
  );
  @override
  late final GeneratedColumn<String> description = GeneratedColumn<String>(
    'description',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _contributionAmountMeta =
      const VerificationMeta('contributionAmount');
  @override
  late final GeneratedColumn<int> contributionAmount = GeneratedColumn<int>(
    'contribution_amount',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _frequencyMeta = const VerificationMeta(
    'frequency',
  );
  @override
  late final GeneratedColumn<String> frequency = GeneratedColumn<String>(
    'frequency',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _memberLimitMeta = const VerificationMeta(
    'memberLimit',
  );
  @override
  late final GeneratedColumn<int> memberLimit = GeneratedColumn<int>(
    'member_limit',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _organizerIdMeta = const VerificationMeta(
    'organizerId',
  );
  @override
  late final GeneratedColumn<String> organizerId = GeneratedColumn<String>(
    'organizer_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _cachedAtMeta = const VerificationMeta(
    'cachedAt',
  );
  @override
  late final GeneratedColumn<DateTime> cachedAt = GeneratedColumn<DateTime>(
    'cached_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    accountId,
    equbId,
    title,
    description,
    contributionAmount,
    frequency,
    memberLimit,
    organizerId,
    createdAt,
    cachedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'cached_equb_summaries';
  @override
  VerificationContext validateIntegrity(
    Insertable<CachedEqubSummary> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('account_id')) {
      context.handle(
        _accountIdMeta,
        accountId.isAcceptableOrUnknown(data['account_id']!, _accountIdMeta),
      );
    } else if (isInserting) {
      context.missing(_accountIdMeta);
    }
    if (data.containsKey('equb_id')) {
      context.handle(
        _equbIdMeta,
        equbId.isAcceptableOrUnknown(data['equb_id']!, _equbIdMeta),
      );
    } else if (isInserting) {
      context.missing(_equbIdMeta);
    }
    if (data.containsKey('title')) {
      context.handle(
        _titleMeta,
        title.isAcceptableOrUnknown(data['title']!, _titleMeta),
      );
    } else if (isInserting) {
      context.missing(_titleMeta);
    }
    if (data.containsKey('description')) {
      context.handle(
        _descriptionMeta,
        description.isAcceptableOrUnknown(
          data['description']!,
          _descriptionMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_descriptionMeta);
    }
    if (data.containsKey('contribution_amount')) {
      context.handle(
        _contributionAmountMeta,
        contributionAmount.isAcceptableOrUnknown(
          data['contribution_amount']!,
          _contributionAmountMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_contributionAmountMeta);
    }
    if (data.containsKey('frequency')) {
      context.handle(
        _frequencyMeta,
        frequency.isAcceptableOrUnknown(data['frequency']!, _frequencyMeta),
      );
    } else if (isInserting) {
      context.missing(_frequencyMeta);
    }
    if (data.containsKey('member_limit')) {
      context.handle(
        _memberLimitMeta,
        memberLimit.isAcceptableOrUnknown(
          data['member_limit']!,
          _memberLimitMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_memberLimitMeta);
    }
    if (data.containsKey('organizer_id')) {
      context.handle(
        _organizerIdMeta,
        organizerId.isAcceptableOrUnknown(
          data['organizer_id']!,
          _organizerIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_organizerIdMeta);
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    if (data.containsKey('cached_at')) {
      context.handle(
        _cachedAtMeta,
        cachedAt.isAcceptableOrUnknown(data['cached_at']!, _cachedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_cachedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {accountId, equbId};
  @override
  CachedEqubSummary map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return CachedEqubSummary(
      accountId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}account_id'],
      )!,
      equbId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}equb_id'],
      )!,
      title: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}title'],
      )!,
      description: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}description'],
      )!,
      contributionAmount: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}contribution_amount'],
      )!,
      frequency: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}frequency'],
      )!,
      memberLimit: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}member_limit'],
      )!,
      organizerId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}organizer_id'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
      cachedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}cached_at'],
      )!,
    );
  }

  @override
  $CachedEqubSummariesTable createAlias(String alias) {
    return $CachedEqubSummariesTable(attachedDatabase, alias);
  }
}

class CachedEqubSummary extends DataClass
    implements Insertable<CachedEqubSummary> {
  final String accountId;
  final String equbId;
  final String title;
  final String description;
  final int contributionAmount;
  final String frequency;
  final int memberLimit;
  final String organizerId;
  final DateTime createdAt;
  final DateTime cachedAt;
  const CachedEqubSummary({
    required this.accountId,
    required this.equbId,
    required this.title,
    required this.description,
    required this.contributionAmount,
    required this.frequency,
    required this.memberLimit,
    required this.organizerId,
    required this.createdAt,
    required this.cachedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['account_id'] = Variable<String>(accountId);
    map['equb_id'] = Variable<String>(equbId);
    map['title'] = Variable<String>(title);
    map['description'] = Variable<String>(description);
    map['contribution_amount'] = Variable<int>(contributionAmount);
    map['frequency'] = Variable<String>(frequency);
    map['member_limit'] = Variable<int>(memberLimit);
    map['organizer_id'] = Variable<String>(organizerId);
    map['created_at'] = Variable<DateTime>(createdAt);
    map['cached_at'] = Variable<DateTime>(cachedAt);
    return map;
  }

  CachedEqubSummariesCompanion toCompanion(bool nullToAbsent) {
    return CachedEqubSummariesCompanion(
      accountId: Value(accountId),
      equbId: Value(equbId),
      title: Value(title),
      description: Value(description),
      contributionAmount: Value(contributionAmount),
      frequency: Value(frequency),
      memberLimit: Value(memberLimit),
      organizerId: Value(organizerId),
      createdAt: Value(createdAt),
      cachedAt: Value(cachedAt),
    );
  }

  factory CachedEqubSummary.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return CachedEqubSummary(
      accountId: serializer.fromJson<String>(json['accountId']),
      equbId: serializer.fromJson<String>(json['equbId']),
      title: serializer.fromJson<String>(json['title']),
      description: serializer.fromJson<String>(json['description']),
      contributionAmount: serializer.fromJson<int>(json['contributionAmount']),
      frequency: serializer.fromJson<String>(json['frequency']),
      memberLimit: serializer.fromJson<int>(json['memberLimit']),
      organizerId: serializer.fromJson<String>(json['organizerId']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      cachedAt: serializer.fromJson<DateTime>(json['cachedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'accountId': serializer.toJson<String>(accountId),
      'equbId': serializer.toJson<String>(equbId),
      'title': serializer.toJson<String>(title),
      'description': serializer.toJson<String>(description),
      'contributionAmount': serializer.toJson<int>(contributionAmount),
      'frequency': serializer.toJson<String>(frequency),
      'memberLimit': serializer.toJson<int>(memberLimit),
      'organizerId': serializer.toJson<String>(organizerId),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'cachedAt': serializer.toJson<DateTime>(cachedAt),
    };
  }

  CachedEqubSummary copyWith({
    String? accountId,
    String? equbId,
    String? title,
    String? description,
    int? contributionAmount,
    String? frequency,
    int? memberLimit,
    String? organizerId,
    DateTime? createdAt,
    DateTime? cachedAt,
  }) => CachedEqubSummary(
    accountId: accountId ?? this.accountId,
    equbId: equbId ?? this.equbId,
    title: title ?? this.title,
    description: description ?? this.description,
    contributionAmount: contributionAmount ?? this.contributionAmount,
    frequency: frequency ?? this.frequency,
    memberLimit: memberLimit ?? this.memberLimit,
    organizerId: organizerId ?? this.organizerId,
    createdAt: createdAt ?? this.createdAt,
    cachedAt: cachedAt ?? this.cachedAt,
  );
  CachedEqubSummary copyWithCompanion(CachedEqubSummariesCompanion data) {
    return CachedEqubSummary(
      accountId: data.accountId.present ? data.accountId.value : this.accountId,
      equbId: data.equbId.present ? data.equbId.value : this.equbId,
      title: data.title.present ? data.title.value : this.title,
      description: data.description.present
          ? data.description.value
          : this.description,
      contributionAmount: data.contributionAmount.present
          ? data.contributionAmount.value
          : this.contributionAmount,
      frequency: data.frequency.present ? data.frequency.value : this.frequency,
      memberLimit: data.memberLimit.present
          ? data.memberLimit.value
          : this.memberLimit,
      organizerId: data.organizerId.present
          ? data.organizerId.value
          : this.organizerId,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      cachedAt: data.cachedAt.present ? data.cachedAt.value : this.cachedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('CachedEqubSummary(')
          ..write('accountId: $accountId, ')
          ..write('equbId: $equbId, ')
          ..write('title: $title, ')
          ..write('description: $description, ')
          ..write('contributionAmount: $contributionAmount, ')
          ..write('frequency: $frequency, ')
          ..write('memberLimit: $memberLimit, ')
          ..write('organizerId: $organizerId, ')
          ..write('createdAt: $createdAt, ')
          ..write('cachedAt: $cachedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    accountId,
    equbId,
    title,
    description,
    contributionAmount,
    frequency,
    memberLimit,
    organizerId,
    createdAt,
    cachedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is CachedEqubSummary &&
          other.accountId == this.accountId &&
          other.equbId == this.equbId &&
          other.title == this.title &&
          other.description == this.description &&
          other.contributionAmount == this.contributionAmount &&
          other.frequency == this.frequency &&
          other.memberLimit == this.memberLimit &&
          other.organizerId == this.organizerId &&
          other.createdAt == this.createdAt &&
          other.cachedAt == this.cachedAt);
}

class CachedEqubSummariesCompanion extends UpdateCompanion<CachedEqubSummary> {
  final Value<String> accountId;
  final Value<String> equbId;
  final Value<String> title;
  final Value<String> description;
  final Value<int> contributionAmount;
  final Value<String> frequency;
  final Value<int> memberLimit;
  final Value<String> organizerId;
  final Value<DateTime> createdAt;
  final Value<DateTime> cachedAt;
  final Value<int> rowid;
  const CachedEqubSummariesCompanion({
    this.accountId = const Value.absent(),
    this.equbId = const Value.absent(),
    this.title = const Value.absent(),
    this.description = const Value.absent(),
    this.contributionAmount = const Value.absent(),
    this.frequency = const Value.absent(),
    this.memberLimit = const Value.absent(),
    this.organizerId = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.cachedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  CachedEqubSummariesCompanion.insert({
    required String accountId,
    required String equbId,
    required String title,
    required String description,
    required int contributionAmount,
    required String frequency,
    required int memberLimit,
    required String organizerId,
    required DateTime createdAt,
    required DateTime cachedAt,
    this.rowid = const Value.absent(),
  }) : accountId = Value(accountId),
       equbId = Value(equbId),
       title = Value(title),
       description = Value(description),
       contributionAmount = Value(contributionAmount),
       frequency = Value(frequency),
       memberLimit = Value(memberLimit),
       organizerId = Value(organizerId),
       createdAt = Value(createdAt),
       cachedAt = Value(cachedAt);
  static Insertable<CachedEqubSummary> custom({
    Expression<String>? accountId,
    Expression<String>? equbId,
    Expression<String>? title,
    Expression<String>? description,
    Expression<int>? contributionAmount,
    Expression<String>? frequency,
    Expression<int>? memberLimit,
    Expression<String>? organizerId,
    Expression<DateTime>? createdAt,
    Expression<DateTime>? cachedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (accountId != null) 'account_id': accountId,
      if (equbId != null) 'equb_id': equbId,
      if (title != null) 'title': title,
      if (description != null) 'description': description,
      if (contributionAmount != null) 'contribution_amount': contributionAmount,
      if (frequency != null) 'frequency': frequency,
      if (memberLimit != null) 'member_limit': memberLimit,
      if (organizerId != null) 'organizer_id': organizerId,
      if (createdAt != null) 'created_at': createdAt,
      if (cachedAt != null) 'cached_at': cachedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  CachedEqubSummariesCompanion copyWith({
    Value<String>? accountId,
    Value<String>? equbId,
    Value<String>? title,
    Value<String>? description,
    Value<int>? contributionAmount,
    Value<String>? frequency,
    Value<int>? memberLimit,
    Value<String>? organizerId,
    Value<DateTime>? createdAt,
    Value<DateTime>? cachedAt,
    Value<int>? rowid,
  }) {
    return CachedEqubSummariesCompanion(
      accountId: accountId ?? this.accountId,
      equbId: equbId ?? this.equbId,
      title: title ?? this.title,
      description: description ?? this.description,
      contributionAmount: contributionAmount ?? this.contributionAmount,
      frequency: frequency ?? this.frequency,
      memberLimit: memberLimit ?? this.memberLimit,
      organizerId: organizerId ?? this.organizerId,
      createdAt: createdAt ?? this.createdAt,
      cachedAt: cachedAt ?? this.cachedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (accountId.present) {
      map['account_id'] = Variable<String>(accountId.value);
    }
    if (equbId.present) {
      map['equb_id'] = Variable<String>(equbId.value);
    }
    if (title.present) {
      map['title'] = Variable<String>(title.value);
    }
    if (description.present) {
      map['description'] = Variable<String>(description.value);
    }
    if (contributionAmount.present) {
      map['contribution_amount'] = Variable<int>(contributionAmount.value);
    }
    if (frequency.present) {
      map['frequency'] = Variable<String>(frequency.value);
    }
    if (memberLimit.present) {
      map['member_limit'] = Variable<int>(memberLimit.value);
    }
    if (organizerId.present) {
      map['organizer_id'] = Variable<String>(organizerId.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (cachedAt.present) {
      map['cached_at'] = Variable<DateTime>(cachedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CachedEqubSummariesCompanion(')
          ..write('accountId: $accountId, ')
          ..write('equbId: $equbId, ')
          ..write('title: $title, ')
          ..write('description: $description, ')
          ..write('contributionAmount: $contributionAmount, ')
          ..write('frequency: $frequency, ')
          ..write('memberLimit: $memberLimit, ')
          ..write('organizerId: $organizerId, ')
          ..write('createdAt: $createdAt, ')
          ..write('cachedAt: $cachedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $CachedEqubRoundsTable extends CachedEqubRounds
    with TableInfo<$CachedEqubRoundsTable, CachedEqubRound> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CachedEqubRoundsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _accountIdMeta = const VerificationMeta(
    'accountId',
  );
  @override
  late final GeneratedColumn<String> accountId = GeneratedColumn<String>(
    'account_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _equbIdMeta = const VerificationMeta('equbId');
  @override
  late final GeneratedColumn<String> equbId = GeneratedColumn<String>(
    'equb_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _roundIdMeta = const VerificationMeta(
    'roundId',
  );
  @override
  late final GeneratedColumn<String> roundId = GeneratedColumn<String>(
    'round_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _periodNumberMeta = const VerificationMeta(
    'periodNumber',
  );
  @override
  late final GeneratedColumn<int> periodNumber = GeneratedColumn<int>(
    'period_number',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _deadlineMeta = const VerificationMeta(
    'deadline',
  );
  @override
  late final GeneratedColumn<DateTime> deadline = GeneratedColumn<DateTime>(
    'deadline',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _statusMeta = const VerificationMeta('status');
  @override
  late final GeneratedColumn<String> status = GeneratedColumn<String>(
    'status',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _winnerMemberIdMeta = const VerificationMeta(
    'winnerMemberId',
  );
  @override
  late final GeneratedColumn<String> winnerMemberId = GeneratedColumn<String>(
    'winner_member_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    accountId,
    equbId,
    roundId,
    periodNumber,
    deadline,
    status,
    winnerMemberId,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'cached_equb_rounds';
  @override
  VerificationContext validateIntegrity(
    Insertable<CachedEqubRound> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('account_id')) {
      context.handle(
        _accountIdMeta,
        accountId.isAcceptableOrUnknown(data['account_id']!, _accountIdMeta),
      );
    } else if (isInserting) {
      context.missing(_accountIdMeta);
    }
    if (data.containsKey('equb_id')) {
      context.handle(
        _equbIdMeta,
        equbId.isAcceptableOrUnknown(data['equb_id']!, _equbIdMeta),
      );
    } else if (isInserting) {
      context.missing(_equbIdMeta);
    }
    if (data.containsKey('round_id')) {
      context.handle(
        _roundIdMeta,
        roundId.isAcceptableOrUnknown(data['round_id']!, _roundIdMeta),
      );
    } else if (isInserting) {
      context.missing(_roundIdMeta);
    }
    if (data.containsKey('period_number')) {
      context.handle(
        _periodNumberMeta,
        periodNumber.isAcceptableOrUnknown(
          data['period_number']!,
          _periodNumberMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_periodNumberMeta);
    }
    if (data.containsKey('deadline')) {
      context.handle(
        _deadlineMeta,
        deadline.isAcceptableOrUnknown(data['deadline']!, _deadlineMeta),
      );
    } else if (isInserting) {
      context.missing(_deadlineMeta);
    }
    if (data.containsKey('status')) {
      context.handle(
        _statusMeta,
        status.isAcceptableOrUnknown(data['status']!, _statusMeta),
      );
    } else if (isInserting) {
      context.missing(_statusMeta);
    }
    if (data.containsKey('winner_member_id')) {
      context.handle(
        _winnerMemberIdMeta,
        winnerMemberId.isAcceptableOrUnknown(
          data['winner_member_id']!,
          _winnerMemberIdMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {accountId, equbId};
  @override
  CachedEqubRound map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return CachedEqubRound(
      accountId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}account_id'],
      )!,
      equbId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}equb_id'],
      )!,
      roundId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}round_id'],
      )!,
      periodNumber: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}period_number'],
      )!,
      deadline: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}deadline'],
      )!,
      status: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}status'],
      )!,
      winnerMemberId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}winner_member_id'],
      ),
    );
  }

  @override
  $CachedEqubRoundsTable createAlias(String alias) {
    return $CachedEqubRoundsTable(attachedDatabase, alias);
  }
}

class CachedEqubRound extends DataClass implements Insertable<CachedEqubRound> {
  final String accountId;
  final String equbId;
  final String roundId;
  final int periodNumber;
  final DateTime deadline;
  final String status;
  final String? winnerMemberId;
  const CachedEqubRound({
    required this.accountId,
    required this.equbId,
    required this.roundId,
    required this.periodNumber,
    required this.deadline,
    required this.status,
    this.winnerMemberId,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['account_id'] = Variable<String>(accountId);
    map['equb_id'] = Variable<String>(equbId);
    map['round_id'] = Variable<String>(roundId);
    map['period_number'] = Variable<int>(periodNumber);
    map['deadline'] = Variable<DateTime>(deadline);
    map['status'] = Variable<String>(status);
    if (!nullToAbsent || winnerMemberId != null) {
      map['winner_member_id'] = Variable<String>(winnerMemberId);
    }
    return map;
  }

  CachedEqubRoundsCompanion toCompanion(bool nullToAbsent) {
    return CachedEqubRoundsCompanion(
      accountId: Value(accountId),
      equbId: Value(equbId),
      roundId: Value(roundId),
      periodNumber: Value(periodNumber),
      deadline: Value(deadline),
      status: Value(status),
      winnerMemberId: winnerMemberId == null && nullToAbsent
          ? const Value.absent()
          : Value(winnerMemberId),
    );
  }

  factory CachedEqubRound.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return CachedEqubRound(
      accountId: serializer.fromJson<String>(json['accountId']),
      equbId: serializer.fromJson<String>(json['equbId']),
      roundId: serializer.fromJson<String>(json['roundId']),
      periodNumber: serializer.fromJson<int>(json['periodNumber']),
      deadline: serializer.fromJson<DateTime>(json['deadline']),
      status: serializer.fromJson<String>(json['status']),
      winnerMemberId: serializer.fromJson<String?>(json['winnerMemberId']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'accountId': serializer.toJson<String>(accountId),
      'equbId': serializer.toJson<String>(equbId),
      'roundId': serializer.toJson<String>(roundId),
      'periodNumber': serializer.toJson<int>(periodNumber),
      'deadline': serializer.toJson<DateTime>(deadline),
      'status': serializer.toJson<String>(status),
      'winnerMemberId': serializer.toJson<String?>(winnerMemberId),
    };
  }

  CachedEqubRound copyWith({
    String? accountId,
    String? equbId,
    String? roundId,
    int? periodNumber,
    DateTime? deadline,
    String? status,
    Value<String?> winnerMemberId = const Value.absent(),
  }) => CachedEqubRound(
    accountId: accountId ?? this.accountId,
    equbId: equbId ?? this.equbId,
    roundId: roundId ?? this.roundId,
    periodNumber: periodNumber ?? this.periodNumber,
    deadline: deadline ?? this.deadline,
    status: status ?? this.status,
    winnerMemberId: winnerMemberId.present
        ? winnerMemberId.value
        : this.winnerMemberId,
  );
  CachedEqubRound copyWithCompanion(CachedEqubRoundsCompanion data) {
    return CachedEqubRound(
      accountId: data.accountId.present ? data.accountId.value : this.accountId,
      equbId: data.equbId.present ? data.equbId.value : this.equbId,
      roundId: data.roundId.present ? data.roundId.value : this.roundId,
      periodNumber: data.periodNumber.present
          ? data.periodNumber.value
          : this.periodNumber,
      deadline: data.deadline.present ? data.deadline.value : this.deadline,
      status: data.status.present ? data.status.value : this.status,
      winnerMemberId: data.winnerMemberId.present
          ? data.winnerMemberId.value
          : this.winnerMemberId,
    );
  }

  @override
  String toString() {
    return (StringBuffer('CachedEqubRound(')
          ..write('accountId: $accountId, ')
          ..write('equbId: $equbId, ')
          ..write('roundId: $roundId, ')
          ..write('periodNumber: $periodNumber, ')
          ..write('deadline: $deadline, ')
          ..write('status: $status, ')
          ..write('winnerMemberId: $winnerMemberId')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    accountId,
    equbId,
    roundId,
    periodNumber,
    deadline,
    status,
    winnerMemberId,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is CachedEqubRound &&
          other.accountId == this.accountId &&
          other.equbId == this.equbId &&
          other.roundId == this.roundId &&
          other.periodNumber == this.periodNumber &&
          other.deadline == this.deadline &&
          other.status == this.status &&
          other.winnerMemberId == this.winnerMemberId);
}

class CachedEqubRoundsCompanion extends UpdateCompanion<CachedEqubRound> {
  final Value<String> accountId;
  final Value<String> equbId;
  final Value<String> roundId;
  final Value<int> periodNumber;
  final Value<DateTime> deadline;
  final Value<String> status;
  final Value<String?> winnerMemberId;
  final Value<int> rowid;
  const CachedEqubRoundsCompanion({
    this.accountId = const Value.absent(),
    this.equbId = const Value.absent(),
    this.roundId = const Value.absent(),
    this.periodNumber = const Value.absent(),
    this.deadline = const Value.absent(),
    this.status = const Value.absent(),
    this.winnerMemberId = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  CachedEqubRoundsCompanion.insert({
    required String accountId,
    required String equbId,
    required String roundId,
    required int periodNumber,
    required DateTime deadline,
    required String status,
    this.winnerMemberId = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : accountId = Value(accountId),
       equbId = Value(equbId),
       roundId = Value(roundId),
       periodNumber = Value(periodNumber),
       deadline = Value(deadline),
       status = Value(status);
  static Insertable<CachedEqubRound> custom({
    Expression<String>? accountId,
    Expression<String>? equbId,
    Expression<String>? roundId,
    Expression<int>? periodNumber,
    Expression<DateTime>? deadline,
    Expression<String>? status,
    Expression<String>? winnerMemberId,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (accountId != null) 'account_id': accountId,
      if (equbId != null) 'equb_id': equbId,
      if (roundId != null) 'round_id': roundId,
      if (periodNumber != null) 'period_number': periodNumber,
      if (deadline != null) 'deadline': deadline,
      if (status != null) 'status': status,
      if (winnerMemberId != null) 'winner_member_id': winnerMemberId,
      if (rowid != null) 'rowid': rowid,
    });
  }

  CachedEqubRoundsCompanion copyWith({
    Value<String>? accountId,
    Value<String>? equbId,
    Value<String>? roundId,
    Value<int>? periodNumber,
    Value<DateTime>? deadline,
    Value<String>? status,
    Value<String?>? winnerMemberId,
    Value<int>? rowid,
  }) {
    return CachedEqubRoundsCompanion(
      accountId: accountId ?? this.accountId,
      equbId: equbId ?? this.equbId,
      roundId: roundId ?? this.roundId,
      periodNumber: periodNumber ?? this.periodNumber,
      deadline: deadline ?? this.deadline,
      status: status ?? this.status,
      winnerMemberId: winnerMemberId ?? this.winnerMemberId,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (accountId.present) {
      map['account_id'] = Variable<String>(accountId.value);
    }
    if (equbId.present) {
      map['equb_id'] = Variable<String>(equbId.value);
    }
    if (roundId.present) {
      map['round_id'] = Variable<String>(roundId.value);
    }
    if (periodNumber.present) {
      map['period_number'] = Variable<int>(periodNumber.value);
    }
    if (deadline.present) {
      map['deadline'] = Variable<DateTime>(deadline.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(status.value);
    }
    if (winnerMemberId.present) {
      map['winner_member_id'] = Variable<String>(winnerMemberId.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CachedEqubRoundsCompanion(')
          ..write('accountId: $accountId, ')
          ..write('equbId: $equbId, ')
          ..write('roundId: $roundId, ')
          ..write('periodNumber: $periodNumber, ')
          ..write('deadline: $deadline, ')
          ..write('status: $status, ')
          ..write('winnerMemberId: $winnerMemberId, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $CachedEqubRosterEntriesTable extends CachedEqubRosterEntries
    with TableInfo<$CachedEqubRosterEntriesTable, CachedEqubRosterEntry> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CachedEqubRosterEntriesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _accountIdMeta = const VerificationMeta(
    'accountId',
  );
  @override
  late final GeneratedColumn<String> accountId = GeneratedColumn<String>(
    'account_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _equbIdMeta = const VerificationMeta('equbId');
  @override
  late final GeneratedColumn<String> equbId = GeneratedColumn<String>(
    'equb_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _membershipIdMeta = const VerificationMeta(
    'membershipId',
  );
  @override
  late final GeneratedColumn<String> membershipId = GeneratedColumn<String>(
    'membership_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _userIdMeta = const VerificationMeta('userId');
  @override
  late final GeneratedColumn<String> userId = GeneratedColumn<String>(
    'user_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _displayNameMeta = const VerificationMeta(
    'displayName',
  );
  @override
  late final GeneratedColumn<String> displayName = GeneratedColumn<String>(
    'display_name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _roleMeta = const VerificationMeta('role');
  @override
  late final GeneratedColumn<String> role = GeneratedColumn<String>(
    'role',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _contributionStatusMeta =
      const VerificationMeta('contributionStatus');
  @override
  late final GeneratedColumn<String> contributionStatus =
      GeneratedColumn<String>(
        'contribution_status',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      );
  static const VerificationMeta _sortOrderMeta = const VerificationMeta(
    'sortOrder',
  );
  @override
  late final GeneratedColumn<int> sortOrder = GeneratedColumn<int>(
    'sort_order',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    accountId,
    equbId,
    membershipId,
    userId,
    displayName,
    role,
    contributionStatus,
    sortOrder,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'cached_equb_roster_entries';
  @override
  VerificationContext validateIntegrity(
    Insertable<CachedEqubRosterEntry> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('account_id')) {
      context.handle(
        _accountIdMeta,
        accountId.isAcceptableOrUnknown(data['account_id']!, _accountIdMeta),
      );
    } else if (isInserting) {
      context.missing(_accountIdMeta);
    }
    if (data.containsKey('equb_id')) {
      context.handle(
        _equbIdMeta,
        equbId.isAcceptableOrUnknown(data['equb_id']!, _equbIdMeta),
      );
    } else if (isInserting) {
      context.missing(_equbIdMeta);
    }
    if (data.containsKey('membership_id')) {
      context.handle(
        _membershipIdMeta,
        membershipId.isAcceptableOrUnknown(
          data['membership_id']!,
          _membershipIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_membershipIdMeta);
    }
    if (data.containsKey('user_id')) {
      context.handle(
        _userIdMeta,
        userId.isAcceptableOrUnknown(data['user_id']!, _userIdMeta),
      );
    } else if (isInserting) {
      context.missing(_userIdMeta);
    }
    if (data.containsKey('display_name')) {
      context.handle(
        _displayNameMeta,
        displayName.isAcceptableOrUnknown(
          data['display_name']!,
          _displayNameMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_displayNameMeta);
    }
    if (data.containsKey('role')) {
      context.handle(
        _roleMeta,
        role.isAcceptableOrUnknown(data['role']!, _roleMeta),
      );
    } else if (isInserting) {
      context.missing(_roleMeta);
    }
    if (data.containsKey('contribution_status')) {
      context.handle(
        _contributionStatusMeta,
        contributionStatus.isAcceptableOrUnknown(
          data['contribution_status']!,
          _contributionStatusMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_contributionStatusMeta);
    }
    if (data.containsKey('sort_order')) {
      context.handle(
        _sortOrderMeta,
        sortOrder.isAcceptableOrUnknown(data['sort_order']!, _sortOrderMeta),
      );
    } else if (isInserting) {
      context.missing(_sortOrderMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {accountId, equbId, membershipId};
  @override
  CachedEqubRosterEntry map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return CachedEqubRosterEntry(
      accountId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}account_id'],
      )!,
      equbId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}equb_id'],
      )!,
      membershipId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}membership_id'],
      )!,
      userId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}user_id'],
      )!,
      displayName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}display_name'],
      )!,
      role: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}role'],
      )!,
      contributionStatus: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}contribution_status'],
      )!,
      sortOrder: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}sort_order'],
      )!,
    );
  }

  @override
  $CachedEqubRosterEntriesTable createAlias(String alias) {
    return $CachedEqubRosterEntriesTable(attachedDatabase, alias);
  }
}

class CachedEqubRosterEntry extends DataClass
    implements Insertable<CachedEqubRosterEntry> {
  final String accountId;
  final String equbId;
  final String membershipId;
  final String userId;
  final String displayName;
  final String role;
  final String contributionStatus;
  final int sortOrder;
  const CachedEqubRosterEntry({
    required this.accountId,
    required this.equbId,
    required this.membershipId,
    required this.userId,
    required this.displayName,
    required this.role,
    required this.contributionStatus,
    required this.sortOrder,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['account_id'] = Variable<String>(accountId);
    map['equb_id'] = Variable<String>(equbId);
    map['membership_id'] = Variable<String>(membershipId);
    map['user_id'] = Variable<String>(userId);
    map['display_name'] = Variable<String>(displayName);
    map['role'] = Variable<String>(role);
    map['contribution_status'] = Variable<String>(contributionStatus);
    map['sort_order'] = Variable<int>(sortOrder);
    return map;
  }

  CachedEqubRosterEntriesCompanion toCompanion(bool nullToAbsent) {
    return CachedEqubRosterEntriesCompanion(
      accountId: Value(accountId),
      equbId: Value(equbId),
      membershipId: Value(membershipId),
      userId: Value(userId),
      displayName: Value(displayName),
      role: Value(role),
      contributionStatus: Value(contributionStatus),
      sortOrder: Value(sortOrder),
    );
  }

  factory CachedEqubRosterEntry.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return CachedEqubRosterEntry(
      accountId: serializer.fromJson<String>(json['accountId']),
      equbId: serializer.fromJson<String>(json['equbId']),
      membershipId: serializer.fromJson<String>(json['membershipId']),
      userId: serializer.fromJson<String>(json['userId']),
      displayName: serializer.fromJson<String>(json['displayName']),
      role: serializer.fromJson<String>(json['role']),
      contributionStatus: serializer.fromJson<String>(
        json['contributionStatus'],
      ),
      sortOrder: serializer.fromJson<int>(json['sortOrder']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'accountId': serializer.toJson<String>(accountId),
      'equbId': serializer.toJson<String>(equbId),
      'membershipId': serializer.toJson<String>(membershipId),
      'userId': serializer.toJson<String>(userId),
      'displayName': serializer.toJson<String>(displayName),
      'role': serializer.toJson<String>(role),
      'contributionStatus': serializer.toJson<String>(contributionStatus),
      'sortOrder': serializer.toJson<int>(sortOrder),
    };
  }

  CachedEqubRosterEntry copyWith({
    String? accountId,
    String? equbId,
    String? membershipId,
    String? userId,
    String? displayName,
    String? role,
    String? contributionStatus,
    int? sortOrder,
  }) => CachedEqubRosterEntry(
    accountId: accountId ?? this.accountId,
    equbId: equbId ?? this.equbId,
    membershipId: membershipId ?? this.membershipId,
    userId: userId ?? this.userId,
    displayName: displayName ?? this.displayName,
    role: role ?? this.role,
    contributionStatus: contributionStatus ?? this.contributionStatus,
    sortOrder: sortOrder ?? this.sortOrder,
  );
  CachedEqubRosterEntry copyWithCompanion(
    CachedEqubRosterEntriesCompanion data,
  ) {
    return CachedEqubRosterEntry(
      accountId: data.accountId.present ? data.accountId.value : this.accountId,
      equbId: data.equbId.present ? data.equbId.value : this.equbId,
      membershipId: data.membershipId.present
          ? data.membershipId.value
          : this.membershipId,
      userId: data.userId.present ? data.userId.value : this.userId,
      displayName: data.displayName.present
          ? data.displayName.value
          : this.displayName,
      role: data.role.present ? data.role.value : this.role,
      contributionStatus: data.contributionStatus.present
          ? data.contributionStatus.value
          : this.contributionStatus,
      sortOrder: data.sortOrder.present ? data.sortOrder.value : this.sortOrder,
    );
  }

  @override
  String toString() {
    return (StringBuffer('CachedEqubRosterEntry(')
          ..write('accountId: $accountId, ')
          ..write('equbId: $equbId, ')
          ..write('membershipId: $membershipId, ')
          ..write('userId: $userId, ')
          ..write('displayName: $displayName, ')
          ..write('role: $role, ')
          ..write('contributionStatus: $contributionStatus, ')
          ..write('sortOrder: $sortOrder')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    accountId,
    equbId,
    membershipId,
    userId,
    displayName,
    role,
    contributionStatus,
    sortOrder,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is CachedEqubRosterEntry &&
          other.accountId == this.accountId &&
          other.equbId == this.equbId &&
          other.membershipId == this.membershipId &&
          other.userId == this.userId &&
          other.displayName == this.displayName &&
          other.role == this.role &&
          other.contributionStatus == this.contributionStatus &&
          other.sortOrder == this.sortOrder);
}

class CachedEqubRosterEntriesCompanion
    extends UpdateCompanion<CachedEqubRosterEntry> {
  final Value<String> accountId;
  final Value<String> equbId;
  final Value<String> membershipId;
  final Value<String> userId;
  final Value<String> displayName;
  final Value<String> role;
  final Value<String> contributionStatus;
  final Value<int> sortOrder;
  final Value<int> rowid;
  const CachedEqubRosterEntriesCompanion({
    this.accountId = const Value.absent(),
    this.equbId = const Value.absent(),
    this.membershipId = const Value.absent(),
    this.userId = const Value.absent(),
    this.displayName = const Value.absent(),
    this.role = const Value.absent(),
    this.contributionStatus = const Value.absent(),
    this.sortOrder = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  CachedEqubRosterEntriesCompanion.insert({
    required String accountId,
    required String equbId,
    required String membershipId,
    required String userId,
    required String displayName,
    required String role,
    required String contributionStatus,
    required int sortOrder,
    this.rowid = const Value.absent(),
  }) : accountId = Value(accountId),
       equbId = Value(equbId),
       membershipId = Value(membershipId),
       userId = Value(userId),
       displayName = Value(displayName),
       role = Value(role),
       contributionStatus = Value(contributionStatus),
       sortOrder = Value(sortOrder);
  static Insertable<CachedEqubRosterEntry> custom({
    Expression<String>? accountId,
    Expression<String>? equbId,
    Expression<String>? membershipId,
    Expression<String>? userId,
    Expression<String>? displayName,
    Expression<String>? role,
    Expression<String>? contributionStatus,
    Expression<int>? sortOrder,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (accountId != null) 'account_id': accountId,
      if (equbId != null) 'equb_id': equbId,
      if (membershipId != null) 'membership_id': membershipId,
      if (userId != null) 'user_id': userId,
      if (displayName != null) 'display_name': displayName,
      if (role != null) 'role': role,
      if (contributionStatus != null) 'contribution_status': contributionStatus,
      if (sortOrder != null) 'sort_order': sortOrder,
      if (rowid != null) 'rowid': rowid,
    });
  }

  CachedEqubRosterEntriesCompanion copyWith({
    Value<String>? accountId,
    Value<String>? equbId,
    Value<String>? membershipId,
    Value<String>? userId,
    Value<String>? displayName,
    Value<String>? role,
    Value<String>? contributionStatus,
    Value<int>? sortOrder,
    Value<int>? rowid,
  }) {
    return CachedEqubRosterEntriesCompanion(
      accountId: accountId ?? this.accountId,
      equbId: equbId ?? this.equbId,
      membershipId: membershipId ?? this.membershipId,
      userId: userId ?? this.userId,
      displayName: displayName ?? this.displayName,
      role: role ?? this.role,
      contributionStatus: contributionStatus ?? this.contributionStatus,
      sortOrder: sortOrder ?? this.sortOrder,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (accountId.present) {
      map['account_id'] = Variable<String>(accountId.value);
    }
    if (equbId.present) {
      map['equb_id'] = Variable<String>(equbId.value);
    }
    if (membershipId.present) {
      map['membership_id'] = Variable<String>(membershipId.value);
    }
    if (userId.present) {
      map['user_id'] = Variable<String>(userId.value);
    }
    if (displayName.present) {
      map['display_name'] = Variable<String>(displayName.value);
    }
    if (role.present) {
      map['role'] = Variable<String>(role.value);
    }
    if (contributionStatus.present) {
      map['contribution_status'] = Variable<String>(contributionStatus.value);
    }
    if (sortOrder.present) {
      map['sort_order'] = Variable<int>(sortOrder.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CachedEqubRosterEntriesCompanion(')
          ..write('accountId: $accountId, ')
          ..write('equbId: $equbId, ')
          ..write('membershipId: $membershipId, ')
          ..write('userId: $userId, ')
          ..write('displayName: $displayName, ')
          ..write('role: $role, ')
          ..write('contributionStatus: $contributionStatus, ')
          ..write('sortOrder: $sortOrder, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

abstract class _$LocalEqubDatabase extends GeneratedDatabase {
  _$LocalEqubDatabase(QueryExecutor e) : super(e);
  $LocalEqubDatabaseManager get managers => $LocalEqubDatabaseManager(this);
  late final $CachedEqubSummariesTable cachedEqubSummaries =
      $CachedEqubSummariesTable(this);
  late final $CachedEqubRoundsTable cachedEqubRounds = $CachedEqubRoundsTable(
    this,
  );
  late final $CachedEqubRosterEntriesTable cachedEqubRosterEntries =
      $CachedEqubRosterEntriesTable(this);
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    cachedEqubSummaries,
    cachedEqubRounds,
    cachedEqubRosterEntries,
  ];
}

typedef $$CachedEqubSummariesTableCreateCompanionBuilder =
    CachedEqubSummariesCompanion Function({
      required String accountId,
      required String equbId,
      required String title,
      required String description,
      required int contributionAmount,
      required String frequency,
      required int memberLimit,
      required String organizerId,
      required DateTime createdAt,
      required DateTime cachedAt,
      Value<int> rowid,
    });
typedef $$CachedEqubSummariesTableUpdateCompanionBuilder =
    CachedEqubSummariesCompanion Function({
      Value<String> accountId,
      Value<String> equbId,
      Value<String> title,
      Value<String> description,
      Value<int> contributionAmount,
      Value<String> frequency,
      Value<int> memberLimit,
      Value<String> organizerId,
      Value<DateTime> createdAt,
      Value<DateTime> cachedAt,
      Value<int> rowid,
    });

class $$CachedEqubSummariesTableFilterComposer
    extends Composer<_$LocalEqubDatabase, $CachedEqubSummariesTable> {
  $$CachedEqubSummariesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get accountId => $composableBuilder(
    column: $table.accountId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get equbId => $composableBuilder(
    column: $table.equbId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get description => $composableBuilder(
    column: $table.description,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get contributionAmount => $composableBuilder(
    column: $table.contributionAmount,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get frequency => $composableBuilder(
    column: $table.frequency,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get memberLimit => $composableBuilder(
    column: $table.memberLimit,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get organizerId => $composableBuilder(
    column: $table.organizerId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get cachedAt => $composableBuilder(
    column: $table.cachedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$CachedEqubSummariesTableOrderingComposer
    extends Composer<_$LocalEqubDatabase, $CachedEqubSummariesTable> {
  $$CachedEqubSummariesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get accountId => $composableBuilder(
    column: $table.accountId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get equbId => $composableBuilder(
    column: $table.equbId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get description => $composableBuilder(
    column: $table.description,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get contributionAmount => $composableBuilder(
    column: $table.contributionAmount,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get frequency => $composableBuilder(
    column: $table.frequency,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get memberLimit => $composableBuilder(
    column: $table.memberLimit,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get organizerId => $composableBuilder(
    column: $table.organizerId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get cachedAt => $composableBuilder(
    column: $table.cachedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$CachedEqubSummariesTableAnnotationComposer
    extends Composer<_$LocalEqubDatabase, $CachedEqubSummariesTable> {
  $$CachedEqubSummariesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get accountId =>
      $composableBuilder(column: $table.accountId, builder: (column) => column);

  GeneratedColumn<String> get equbId =>
      $composableBuilder(column: $table.equbId, builder: (column) => column);

  GeneratedColumn<String> get title =>
      $composableBuilder(column: $table.title, builder: (column) => column);

  GeneratedColumn<String> get description => $composableBuilder(
    column: $table.description,
    builder: (column) => column,
  );

  GeneratedColumn<int> get contributionAmount => $composableBuilder(
    column: $table.contributionAmount,
    builder: (column) => column,
  );

  GeneratedColumn<String> get frequency =>
      $composableBuilder(column: $table.frequency, builder: (column) => column);

  GeneratedColumn<int> get memberLimit => $composableBuilder(
    column: $table.memberLimit,
    builder: (column) => column,
  );

  GeneratedColumn<String> get organizerId => $composableBuilder(
    column: $table.organizerId,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<DateTime> get cachedAt =>
      $composableBuilder(column: $table.cachedAt, builder: (column) => column);
}

class $$CachedEqubSummariesTableTableManager
    extends
        RootTableManager<
          _$LocalEqubDatabase,
          $CachedEqubSummariesTable,
          CachedEqubSummary,
          $$CachedEqubSummariesTableFilterComposer,
          $$CachedEqubSummariesTableOrderingComposer,
          $$CachedEqubSummariesTableAnnotationComposer,
          $$CachedEqubSummariesTableCreateCompanionBuilder,
          $$CachedEqubSummariesTableUpdateCompanionBuilder,
          (
            CachedEqubSummary,
            BaseReferences<
              _$LocalEqubDatabase,
              $CachedEqubSummariesTable,
              CachedEqubSummary
            >,
          ),
          CachedEqubSummary,
          PrefetchHooks Function()
        > {
  $$CachedEqubSummariesTableTableManager(
    _$LocalEqubDatabase db,
    $CachedEqubSummariesTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$CachedEqubSummariesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$CachedEqubSummariesTableOrderingComposer(
                $db: db,
                $table: table,
              ),
          createComputedFieldComposer: () =>
              $$CachedEqubSummariesTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> accountId = const Value.absent(),
                Value<String> equbId = const Value.absent(),
                Value<String> title = const Value.absent(),
                Value<String> description = const Value.absent(),
                Value<int> contributionAmount = const Value.absent(),
                Value<String> frequency = const Value.absent(),
                Value<int> memberLimit = const Value.absent(),
                Value<String> organizerId = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<DateTime> cachedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => CachedEqubSummariesCompanion(
                accountId: accountId,
                equbId: equbId,
                title: title,
                description: description,
                contributionAmount: contributionAmount,
                frequency: frequency,
                memberLimit: memberLimit,
                organizerId: organizerId,
                createdAt: createdAt,
                cachedAt: cachedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String accountId,
                required String equbId,
                required String title,
                required String description,
                required int contributionAmount,
                required String frequency,
                required int memberLimit,
                required String organizerId,
                required DateTime createdAt,
                required DateTime cachedAt,
                Value<int> rowid = const Value.absent(),
              }) => CachedEqubSummariesCompanion.insert(
                accountId: accountId,
                equbId: equbId,
                title: title,
                description: description,
                contributionAmount: contributionAmount,
                frequency: frequency,
                memberLimit: memberLimit,
                organizerId: organizerId,
                createdAt: createdAt,
                cachedAt: cachedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$CachedEqubSummariesTable, CachedEqubSummary>(
                    table,
                  ),
                  BaseReferences<
                    _$LocalEqubDatabase,
                    $CachedEqubSummariesTable,
                    CachedEqubSummary
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$CachedEqubSummariesTableProcessedTableManager =
    ProcessedTableManager<
      _$LocalEqubDatabase,
      $CachedEqubSummariesTable,
      CachedEqubSummary,
      $$CachedEqubSummariesTableFilterComposer,
      $$CachedEqubSummariesTableOrderingComposer,
      $$CachedEqubSummariesTableAnnotationComposer,
      $$CachedEqubSummariesTableCreateCompanionBuilder,
      $$CachedEqubSummariesTableUpdateCompanionBuilder,
      (
        CachedEqubSummary,
        BaseReferences<
          _$LocalEqubDatabase,
          $CachedEqubSummariesTable,
          CachedEqubSummary
        >,
      ),
      CachedEqubSummary,
      PrefetchHooks Function()
    >;
typedef $$CachedEqubRoundsTableCreateCompanionBuilder =
    CachedEqubRoundsCompanion Function({
      required String accountId,
      required String equbId,
      required String roundId,
      required int periodNumber,
      required DateTime deadline,
      required String status,
      Value<String?> winnerMemberId,
      Value<int> rowid,
    });
typedef $$CachedEqubRoundsTableUpdateCompanionBuilder =
    CachedEqubRoundsCompanion Function({
      Value<String> accountId,
      Value<String> equbId,
      Value<String> roundId,
      Value<int> periodNumber,
      Value<DateTime> deadline,
      Value<String> status,
      Value<String?> winnerMemberId,
      Value<int> rowid,
    });

class $$CachedEqubRoundsTableFilterComposer
    extends Composer<_$LocalEqubDatabase, $CachedEqubRoundsTable> {
  $$CachedEqubRoundsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get accountId => $composableBuilder(
    column: $table.accountId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get equbId => $composableBuilder(
    column: $table.equbId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get roundId => $composableBuilder(
    column: $table.roundId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get periodNumber => $composableBuilder(
    column: $table.periodNumber,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get deadline => $composableBuilder(
    column: $table.deadline,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get winnerMemberId => $composableBuilder(
    column: $table.winnerMemberId,
    builder: (column) => ColumnFilters(column),
  );
}

class $$CachedEqubRoundsTableOrderingComposer
    extends Composer<_$LocalEqubDatabase, $CachedEqubRoundsTable> {
  $$CachedEqubRoundsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get accountId => $composableBuilder(
    column: $table.accountId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get equbId => $composableBuilder(
    column: $table.equbId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get roundId => $composableBuilder(
    column: $table.roundId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get periodNumber => $composableBuilder(
    column: $table.periodNumber,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get deadline => $composableBuilder(
    column: $table.deadline,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get winnerMemberId => $composableBuilder(
    column: $table.winnerMemberId,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$CachedEqubRoundsTableAnnotationComposer
    extends Composer<_$LocalEqubDatabase, $CachedEqubRoundsTable> {
  $$CachedEqubRoundsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get accountId =>
      $composableBuilder(column: $table.accountId, builder: (column) => column);

  GeneratedColumn<String> get equbId =>
      $composableBuilder(column: $table.equbId, builder: (column) => column);

  GeneratedColumn<String> get roundId =>
      $composableBuilder(column: $table.roundId, builder: (column) => column);

  GeneratedColumn<int> get periodNumber => $composableBuilder(
    column: $table.periodNumber,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get deadline =>
      $composableBuilder(column: $table.deadline, builder: (column) => column);

  GeneratedColumn<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumn<String> get winnerMemberId => $composableBuilder(
    column: $table.winnerMemberId,
    builder: (column) => column,
  );
}

class $$CachedEqubRoundsTableTableManager
    extends
        RootTableManager<
          _$LocalEqubDatabase,
          $CachedEqubRoundsTable,
          CachedEqubRound,
          $$CachedEqubRoundsTableFilterComposer,
          $$CachedEqubRoundsTableOrderingComposer,
          $$CachedEqubRoundsTableAnnotationComposer,
          $$CachedEqubRoundsTableCreateCompanionBuilder,
          $$CachedEqubRoundsTableUpdateCompanionBuilder,
          (
            CachedEqubRound,
            BaseReferences<
              _$LocalEqubDatabase,
              $CachedEqubRoundsTable,
              CachedEqubRound
            >,
          ),
          CachedEqubRound,
          PrefetchHooks Function()
        > {
  $$CachedEqubRoundsTableTableManager(
    _$LocalEqubDatabase db,
    $CachedEqubRoundsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$CachedEqubRoundsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$CachedEqubRoundsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$CachedEqubRoundsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> accountId = const Value.absent(),
                Value<String> equbId = const Value.absent(),
                Value<String> roundId = const Value.absent(),
                Value<int> periodNumber = const Value.absent(),
                Value<DateTime> deadline = const Value.absent(),
                Value<String> status = const Value.absent(),
                Value<String?> winnerMemberId = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => CachedEqubRoundsCompanion(
                accountId: accountId,
                equbId: equbId,
                roundId: roundId,
                periodNumber: periodNumber,
                deadline: deadline,
                status: status,
                winnerMemberId: winnerMemberId,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String accountId,
                required String equbId,
                required String roundId,
                required int periodNumber,
                required DateTime deadline,
                required String status,
                Value<String?> winnerMemberId = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => CachedEqubRoundsCompanion.insert(
                accountId: accountId,
                equbId: equbId,
                roundId: roundId,
                periodNumber: periodNumber,
                deadline: deadline,
                status: status,
                winnerMemberId: winnerMemberId,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$CachedEqubRoundsTable, CachedEqubRound>(table),
                  BaseReferences<
                    _$LocalEqubDatabase,
                    $CachedEqubRoundsTable,
                    CachedEqubRound
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$CachedEqubRoundsTableProcessedTableManager =
    ProcessedTableManager<
      _$LocalEqubDatabase,
      $CachedEqubRoundsTable,
      CachedEqubRound,
      $$CachedEqubRoundsTableFilterComposer,
      $$CachedEqubRoundsTableOrderingComposer,
      $$CachedEqubRoundsTableAnnotationComposer,
      $$CachedEqubRoundsTableCreateCompanionBuilder,
      $$CachedEqubRoundsTableUpdateCompanionBuilder,
      (
        CachedEqubRound,
        BaseReferences<
          _$LocalEqubDatabase,
          $CachedEqubRoundsTable,
          CachedEqubRound
        >,
      ),
      CachedEqubRound,
      PrefetchHooks Function()
    >;
typedef $$CachedEqubRosterEntriesTableCreateCompanionBuilder =
    CachedEqubRosterEntriesCompanion Function({
      required String accountId,
      required String equbId,
      required String membershipId,
      required String userId,
      required String displayName,
      required String role,
      required String contributionStatus,
      required int sortOrder,
      Value<int> rowid,
    });
typedef $$CachedEqubRosterEntriesTableUpdateCompanionBuilder =
    CachedEqubRosterEntriesCompanion Function({
      Value<String> accountId,
      Value<String> equbId,
      Value<String> membershipId,
      Value<String> userId,
      Value<String> displayName,
      Value<String> role,
      Value<String> contributionStatus,
      Value<int> sortOrder,
      Value<int> rowid,
    });

class $$CachedEqubRosterEntriesTableFilterComposer
    extends Composer<_$LocalEqubDatabase, $CachedEqubRosterEntriesTable> {
  $$CachedEqubRosterEntriesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get accountId => $composableBuilder(
    column: $table.accountId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get equbId => $composableBuilder(
    column: $table.equbId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get membershipId => $composableBuilder(
    column: $table.membershipId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get userId => $composableBuilder(
    column: $table.userId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get displayName => $composableBuilder(
    column: $table.displayName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get role => $composableBuilder(
    column: $table.role,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get contributionStatus => $composableBuilder(
    column: $table.contributionStatus,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get sortOrder => $composableBuilder(
    column: $table.sortOrder,
    builder: (column) => ColumnFilters(column),
  );
}

class $$CachedEqubRosterEntriesTableOrderingComposer
    extends Composer<_$LocalEqubDatabase, $CachedEqubRosterEntriesTable> {
  $$CachedEqubRosterEntriesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get accountId => $composableBuilder(
    column: $table.accountId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get equbId => $composableBuilder(
    column: $table.equbId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get membershipId => $composableBuilder(
    column: $table.membershipId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get userId => $composableBuilder(
    column: $table.userId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get displayName => $composableBuilder(
    column: $table.displayName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get role => $composableBuilder(
    column: $table.role,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get contributionStatus => $composableBuilder(
    column: $table.contributionStatus,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get sortOrder => $composableBuilder(
    column: $table.sortOrder,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$CachedEqubRosterEntriesTableAnnotationComposer
    extends Composer<_$LocalEqubDatabase, $CachedEqubRosterEntriesTable> {
  $$CachedEqubRosterEntriesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get accountId =>
      $composableBuilder(column: $table.accountId, builder: (column) => column);

  GeneratedColumn<String> get equbId =>
      $composableBuilder(column: $table.equbId, builder: (column) => column);

  GeneratedColumn<String> get membershipId => $composableBuilder(
    column: $table.membershipId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get userId =>
      $composableBuilder(column: $table.userId, builder: (column) => column);

  GeneratedColumn<String> get displayName => $composableBuilder(
    column: $table.displayName,
    builder: (column) => column,
  );

  GeneratedColumn<String> get role =>
      $composableBuilder(column: $table.role, builder: (column) => column);

  GeneratedColumn<String> get contributionStatus => $composableBuilder(
    column: $table.contributionStatus,
    builder: (column) => column,
  );

  GeneratedColumn<int> get sortOrder =>
      $composableBuilder(column: $table.sortOrder, builder: (column) => column);
}

class $$CachedEqubRosterEntriesTableTableManager
    extends
        RootTableManager<
          _$LocalEqubDatabase,
          $CachedEqubRosterEntriesTable,
          CachedEqubRosterEntry,
          $$CachedEqubRosterEntriesTableFilterComposer,
          $$CachedEqubRosterEntriesTableOrderingComposer,
          $$CachedEqubRosterEntriesTableAnnotationComposer,
          $$CachedEqubRosterEntriesTableCreateCompanionBuilder,
          $$CachedEqubRosterEntriesTableUpdateCompanionBuilder,
          (
            CachedEqubRosterEntry,
            BaseReferences<
              _$LocalEqubDatabase,
              $CachedEqubRosterEntriesTable,
              CachedEqubRosterEntry
            >,
          ),
          CachedEqubRosterEntry,
          PrefetchHooks Function()
        > {
  $$CachedEqubRosterEntriesTableTableManager(
    _$LocalEqubDatabase db,
    $CachedEqubRosterEntriesTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$CachedEqubRosterEntriesTableFilterComposer(
                $db: db,
                $table: table,
              ),
          createOrderingComposer: () =>
              $$CachedEqubRosterEntriesTableOrderingComposer(
                $db: db,
                $table: table,
              ),
          createComputedFieldComposer: () =>
              $$CachedEqubRosterEntriesTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> accountId = const Value.absent(),
                Value<String> equbId = const Value.absent(),
                Value<String> membershipId = const Value.absent(),
                Value<String> userId = const Value.absent(),
                Value<String> displayName = const Value.absent(),
                Value<String> role = const Value.absent(),
                Value<String> contributionStatus = const Value.absent(),
                Value<int> sortOrder = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => CachedEqubRosterEntriesCompanion(
                accountId: accountId,
                equbId: equbId,
                membershipId: membershipId,
                userId: userId,
                displayName: displayName,
                role: role,
                contributionStatus: contributionStatus,
                sortOrder: sortOrder,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String accountId,
                required String equbId,
                required String membershipId,
                required String userId,
                required String displayName,
                required String role,
                required String contributionStatus,
                required int sortOrder,
                Value<int> rowid = const Value.absent(),
              }) => CachedEqubRosterEntriesCompanion.insert(
                accountId: accountId,
                equbId: equbId,
                membershipId: membershipId,
                userId: userId,
                displayName: displayName,
                role: role,
                contributionStatus: contributionStatus,
                sortOrder: sortOrder,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<
                    $CachedEqubRosterEntriesTable,
                    CachedEqubRosterEntry
                  >(table),
                  BaseReferences<
                    _$LocalEqubDatabase,
                    $CachedEqubRosterEntriesTable,
                    CachedEqubRosterEntry
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$CachedEqubRosterEntriesTableProcessedTableManager =
    ProcessedTableManager<
      _$LocalEqubDatabase,
      $CachedEqubRosterEntriesTable,
      CachedEqubRosterEntry,
      $$CachedEqubRosterEntriesTableFilterComposer,
      $$CachedEqubRosterEntriesTableOrderingComposer,
      $$CachedEqubRosterEntriesTableAnnotationComposer,
      $$CachedEqubRosterEntriesTableCreateCompanionBuilder,
      $$CachedEqubRosterEntriesTableUpdateCompanionBuilder,
      (
        CachedEqubRosterEntry,
        BaseReferences<
          _$LocalEqubDatabase,
          $CachedEqubRosterEntriesTable,
          CachedEqubRosterEntry
        >,
      ),
      CachedEqubRosterEntry,
      PrefetchHooks Function()
    >;

class $LocalEqubDatabaseManager {
  final _$LocalEqubDatabase _db;
  $LocalEqubDatabaseManager(this._db);
  $$CachedEqubSummariesTableTableManager get cachedEqubSummaries =>
      $$CachedEqubSummariesTableTableManager(_db, _db.cachedEqubSummaries);
  $$CachedEqubRoundsTableTableManager get cachedEqubRounds =>
      $$CachedEqubRoundsTableTableManager(_db, _db.cachedEqubRounds);
  $$CachedEqubRosterEntriesTableTableManager get cachedEqubRosterEntries =>
      $$CachedEqubRosterEntriesTableTableManager(
        _db,
        _db.cachedEqubRosterEntries,
      );
}
