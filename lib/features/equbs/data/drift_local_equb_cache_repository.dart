import 'package:drift/drift.dart';

import '../domain/cycle_period.dart';
import '../domain/equb_details_snapshot.dart';
import '../domain/equb_group.dart';
import '../domain/equb_roster_entry.dart';
import '../domain/local_equb_cache_repository.dart';
import '../domain/membership.dart';
import 'local_equb_database.dart';

/// Drift-backed implementation of [LocalEqubCacheRepository].
///
/// All cached rows are partitioned by `accountId` and `equbId` so offline
/// snapshots never leak across signed-in accounts.
class DriftLocalEqubCacheRepository implements LocalEqubCacheRepository {
  DriftLocalEqubCacheRepository(this._db);

  final LocalEqubDatabase _db;

  @override
  Future<EqubDetailsSnapshot?> getEqubSnapshot({
    required String accountId,
    required String equbId,
  }) async {
    final summary =
        await (_db.select(_db.cachedEqubSummaries)..where(
              (row) =>
                  row.accountId.equals(accountId) & row.equbId.equals(equbId),
            ))
            .getSingleOrNull();

    if (summary == null) {
      return null;
    }

    final roundRow =
        await (_db.select(_db.cachedEqubRounds)..where(
              (row) =>
                  row.accountId.equals(accountId) & row.equbId.equals(equbId),
            ))
            .getSingleOrNull();

    final rosterRows =
        await (_db.select(_db.cachedEqubRosterEntries)
              ..where(
                (row) =>
                    row.accountId.equals(accountId) &
                    row.equbId.equals(equbId),
              )
              ..orderBy([(row) => OrderingTerm.asc(row.sortOrder)]))
            .get();

    return EqubDetailsSnapshot(
      accountId: accountId,
      equb: _mapGroup(summary),
      round: roundRow == null ? null : _mapRound(roundRow),
      roster: rosterRows.map(_mapRosterEntry).toList(growable: false),
      cachedAt: summary.cachedAt.toUtc(),
    );
  }

  @override
  Future<void> saveEqubSnapshot(EqubDetailsSnapshot snapshot) async {
    final accountId = snapshot.accountId;
    final equb = snapshot.equb;
    final round = snapshot.round;

    await _db.transaction(() async {
      await _db
          .into(_db.cachedEqubSummaries)
          .insertOnConflictUpdate(
            CachedEqubSummariesCompanion.insert(
              accountId: accountId,
              equbId: equb.id,
              title: equb.title,
              description: equb.description,
              contributionAmount: equb.contributionAmount,
              frequency: equb.frequency.name,
              memberLimit: equb.memberLimit,
              organizerId: equb.organizerId,
              createdAt: equb.createdAt.toUtc(),
              cachedAt: snapshot.cachedAt.toUtc(),
            ),
          );

      await (_db.delete(_db.cachedEqubRounds)..where(
            (row) =>
                row.accountId.equals(accountId) & row.equbId.equals(equb.id),
          ))
          .go();

      if (round != null) {
        await _db
            .into(_db.cachedEqubRounds)
            .insert(
              CachedEqubRoundsCompanion.insert(
                accountId: accountId,
                equbId: equb.id,
                roundId: round.id,
                periodNumber: round.periodNumber,
                deadline: round.deadline.toUtc(),
                status: round.status.name,
                winnerMemberId: Value(round.winnerMemberId),
              ),
            );
      }

      await (_db.delete(_db.cachedEqubRosterEntries)..where(
            (row) =>
                row.accountId.equals(accountId) & row.equbId.equals(equb.id),
          ))
          .go();

      if (snapshot.roster.isNotEmpty) {
        await _db.batch((batch) {
          batch.insertAll(_db.cachedEqubRosterEntries, [
            for (var index = 0; index < snapshot.roster.length; index++)
              CachedEqubRosterEntriesCompanion.insert(
                accountId: accountId,
                equbId: equb.id,
                membershipId: snapshot.roster[index].membershipId,
                userId: snapshot.roster[index].userId,
                displayName: snapshot.roster[index].displayName,
                role: snapshot.roster[index].role.name,
                contributionStatus:
                    snapshot.roster[index].contributionStatus.name,
                sortOrder: index,
              ),
          ]);
        });
      }
    });
  }

  @override
  Future<void> clearAccountCache(String accountId) async {
    await _db.transaction(() async {
      await (_db.delete(_db.cachedEqubRosterEntries)
            ..where((row) => row.accountId.equals(accountId)))
          .go();
      await (_db.delete(_db.cachedEqubRounds)
            ..where((row) => row.accountId.equals(accountId)))
          .go();
      await (_db.delete(_db.cachedEqubSummaries)
            ..where((row) => row.accountId.equals(accountId)))
          .go();
    });
  }

  @override
  Future<void> close() => _db.close();

  EqubGroup _mapGroup(CachedEqubSummary row) {
    return EqubGroup(
      id: row.equbId,
      title: row.title,
      description: row.description,
      contributionAmount: row.contributionAmount,
      frequency: _parseEnum(
        EqubFrequency.values,
        row.frequency,
        EqubFrequency.weekly,
      ),
      memberLimit: row.memberLimit,
      organizerId: row.organizerId,
      createdAt: row.createdAt.toUtc(),
    );
  }

  CyclePeriod _mapRound(CachedEqubRound row) {
    return CyclePeriod(
      id: row.roundId,
      equbId: row.equbId,
      periodNumber: row.periodNumber,
      deadline: row.deadline.toUtc(),
      status: _parseEnum(
        CyclePeriodStatus.values,
        row.status,
        CyclePeriodStatus.open,
      ),
      winnerMemberId: row.winnerMemberId,
    );
  }

  EqubRosterEntry _mapRosterEntry(CachedEqubRosterEntry row) {
    return EqubRosterEntry(
      membershipId: row.membershipId,
      userId: row.userId,
      displayName: row.displayName,
      role: _parseEnum(
        MembershipRole.values,
        row.role,
        MembershipRole.member,
      ),
      contributionStatus: _parseEnum(
        ContributionStatus.values,
        row.contributionStatus,
        ContributionStatus.pending,
      ),
    );
  }

  T _parseEnum<T extends Enum>(List<T> values, String raw, T fallback) {
    return values.firstWhere(
      (item) => item.name == raw,
      orElse: () => fallback,
    );
  }
}
