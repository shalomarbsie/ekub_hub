import 'package:freezed_annotation/freezed_annotation.dart';

import 'cycle_period.dart';
import 'equb_group.dart';
import 'equb_roster_entry.dart';

part 'equb_details_snapshot.freezed.dart';

@freezed
abstract class EqubDetailsSnapshot with _$EqubDetailsSnapshot {
  const factory EqubDetailsSnapshot({
    required String accountId,
    required EqubGroup equb,
    CyclePeriod? round,
    required List<EqubRosterEntry> roster,
    required DateTime cachedAt,
  }) = _EqubDetailsSnapshot;
}

