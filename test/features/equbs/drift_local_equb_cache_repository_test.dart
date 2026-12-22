import 'dart:io';

import 'package:drift/native.dart';
import 'package:ekub_hub/features/equbs/data/drift_local_equb_cache_repository.dart';
import 'package:ekub_hub/features/equbs/data/local_equb_database.dart';
import 'package:ekub_hub/features/equbs/domain/cycle_period.dart';
import 'package:ekub_hub/features/equbs/domain/equb_details_snapshot.dart';
import 'package:ekub_hub/features/equbs/domain/equb_group.dart';
import 'package:ekub_hub/features/equbs/domain/equb_roster_entry.dart';
import 'package:ekub_hub/features/equbs/domain/membership.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late Directory tempDir;
  late File dbFile;

  setUp(() {
    tempDir = Directory.systemTemp.createTempSync('ekub_drift_test_');
    dbFile = File('${tempDir.path}/ekub_cache.sqlite');
  });

  tearDown(() {
    if (tempDir.existsSync()) {
      tempDir.deleteSync(recursive: true);
    }
  });

  EqubDetailsSnapshot buildSnapshot({
    required String accountId,
    String equbId = 'equb-merchant',
    String title = 'Merchant Equb',
    CyclePeriodStatus roundStatus = CyclePeriodStatus.open,
    String? winnerMemberId,
    List<EqubRosterEntry>? roster,
  }) {
    return EqubDetailsSnapshot(
      accountId: accountId,
      equb: EqubGroup(
        id: equbId,
        title: title,
        description: 'Weekly neighborhood Equb.',
        contributionAmount: 2000,
        frequency: EqubFrequency.weekly,
        memberLimit: 10,
        organizerId: 'uid-org',
        createdAt: DateTime.utc(2026, 12, 1),
      ),
      round: CyclePeriod(
        id: 'round-03',
        equbId: equbId,
        periodNumber: 3,
        deadline: DateTime.utc(2026, 12, 25),
        status: roundStatus,
        winnerMemberId: winnerMemberId,
      ),
      roster:
          roster ??
          const [
            EqubRosterEntry(
              membershipId: 'm-org',
              userId: 'uid-org',
              displayName: 'Abebe Organizer',
              role: MembershipRole.organizer,
              contributionStatus: ContributionStatus.paid,
            ),
            EqubRosterEntry(
              membershipId: 'm-mem',
              userId: 'uid-mem',
              displayName: 'Kebede Member',
              role: MembershipRole.member,
              contributionStatus: ContributionStatus.pending,
            ),
          ],
      cachedAt: DateTime.utc(2026, 12, 21, 14, 30),
    );
  }

  test('persists Equb summary, round, and roster across close and reopen', () async {
    final db1 = LocalEqubDatabase(NativeDatabase(dbFile));
    final repo1 = DriftLocalEqubCacheRepository(db1);

    final original = buildSnapshot(accountId: 'uid-mem');
    await repo1.saveEqubSnapshot(original);
    await repo1.close();

    // Reopen a brand-new database instance against the same SQLite file.
    final db2 = LocalEqubDatabase(NativeDatabase(dbFile));
    final repo2 = DriftLocalEqubCacheRepository(db2);
    addTearDown(repo2.close);

    final loaded = await repo2.getEqubSnapshot(
      accountId: 'uid-mem',
      equbId: 'equb-merchant',
    );
    expect(loaded, isNotNull);
    expect(loaded!.accountId, 'uid-mem');
    expect(loaded.equb, original.equb);
    expect(loaded.round, original.round);
    expect(loaded.roster, original.roster);
    expect(loaded.cachedAt, original.cachedAt);
  });

  test('scopes cached snapshots strictly to the signed-in account', () async {
    final db = LocalEqubDatabase(NativeDatabase(dbFile));
    final repo = DriftLocalEqubCacheRepository(db);
    addTearDown(repo.close);

    await repo.saveEqubSnapshot(
      buildSnapshot(accountId: 'uid-a', title: 'Account A Equb'),
    );
    await repo.saveEqubSnapshot(
      buildSnapshot(accountId: 'uid-b', title: 'Account B Equb'),
    );

    final fromA = await repo.getEqubSnapshot(
      accountId: 'uid-a',
      equbId: 'equb-merchant',
    );
    final fromB = await repo.getEqubSnapshot(
      accountId: 'uid-b',
      equbId: 'equb-merchant',
    );
    final fromC = await repo.getEqubSnapshot(
      accountId: 'uid-c',
      equbId: 'equb-merchant',
    );

    expect(fromA?.equb.title, 'Account A Equb');
    expect(fromB?.equb.title, 'Account B Equb');
    expect(fromC, isNull);
  });

  test('replaces stale round and roster entries on snapshot update', () async {
    final db = LocalEqubDatabase(NativeDatabase(dbFile));
    final repo = DriftLocalEqubCacheRepository(db);
    addTearDown(repo.close);

    await repo.saveEqubSnapshot(buildSnapshot(accountId: 'uid-mem'));

    await repo.saveEqubSnapshot(
      buildSnapshot(
        accountId: 'uid-mem',
        roundStatus: CyclePeriodStatus.completed,
        winnerMemberId: 'm-org',
        roster: const [
          EqubRosterEntry(
            membershipId: 'm-org',
            userId: 'uid-org',
            displayName: 'Abebe Organizer',
            role: MembershipRole.organizer,
            contributionStatus: ContributionStatus.paid,
          ),
        ],
      ),
    );

    final updated = await repo.getEqubSnapshot(
      accountId: 'uid-mem',
      equbId: 'equb-merchant',
    );
    expect(updated?.round?.status, CyclePeriodStatus.completed);
    expect(updated?.round?.winnerMemberId, 'm-org');
    expect(updated?.roster.length, 1);
    expect(updated?.roster.single.membershipId, 'm-org');
  });

  test('clearAccountCache removes only that account cache', () async {
    final db = LocalEqubDatabase(NativeDatabase(dbFile));
    final repo = DriftLocalEqubCacheRepository(db);
    addTearDown(repo.close);

    await repo.saveEqubSnapshot(buildSnapshot(accountId: 'uid-a'));
    await repo.saveEqubSnapshot(buildSnapshot(accountId: 'uid-b'));

    await repo.clearAccountCache('uid-a');

    expect(
      await repo.getEqubSnapshot(accountId: 'uid-a', equbId: 'equb-merchant'),
      isNull,
    );
    expect(
      await repo.getEqubSnapshot(accountId: 'uid-b', equbId: 'equb-merchant'),
      isNotNull,
    );
  });

  test('saving snapshot with null round deletes previously cached round', () async {
    final db = LocalEqubDatabase(NativeDatabase(dbFile));
    final repo = DriftLocalEqubCacheRepository(db);
    addTearDown(repo.close);

    await repo.saveEqubSnapshot(buildSnapshot(accountId: 'uid-mem'));
    final initial = await repo.getEqubSnapshot(
      accountId: 'uid-mem',
      equbId: 'equb-merchant',
    );
    expect(initial?.round, isNotNull);

    await repo.saveEqubSnapshot(
      initial!.copyWith(round: null),
    );
    final updated = await repo.getEqubSnapshot(
      accountId: 'uid-mem',
      equbId: 'equb-merchant',
    );
    expect(updated?.round, isNull);
  });
}

