import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

part 'local_equb_database.g.dart';

class CachedEqubSummaries extends Table {
  TextColumn get accountId => text()();
  TextColumn get equbId => text()();
  TextColumn get title => text()();
  TextColumn get description => text()();
  IntColumn get contributionAmount => integer()();
  TextColumn get frequency => text()();
  IntColumn get memberLimit => integer()();
  TextColumn get organizerId => text()();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get cachedAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {accountId, equbId};
}

class CachedEqubRounds extends Table {
  TextColumn get accountId => text()();
  TextColumn get equbId => text()();
  TextColumn get roundId => text()();
  IntColumn get periodNumber => integer()();
  DateTimeColumn get deadline => dateTime()();
  TextColumn get status => text()();
  TextColumn get winnerMemberId => text().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {accountId, equbId};
}

class CachedEqubRosterEntries extends Table {
  TextColumn get accountId => text()();
  TextColumn get equbId => text()();
  TextColumn get membershipId => text()();
  TextColumn get userId => text()();
  TextColumn get displayName => text()();
  TextColumn get role => text()();
  TextColumn get contributionStatus => text()();
  IntColumn get sortOrder => integer()();

  @override
  Set<Column<Object>> get primaryKey => {accountId, equbId, membershipId};
}

@DriftDatabase(
  tables: [
    CachedEqubSummaries,
    CachedEqubRounds,
    CachedEqubRosterEntries,
  ],
)
class LocalEqubDatabase extends _$LocalEqubDatabase {
  LocalEqubDatabase([QueryExecutor? executor])
    : super(executor ?? driftDatabase(name: 'ekub_hub_cache'));

  @override
  int get schemaVersion => 1;
}

