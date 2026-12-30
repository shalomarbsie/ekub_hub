import 'cycle_period.dart';
import 'equb_group.dart';
import 'equb_roster_entry.dart';
import 'membership.dart';

class MembershipRequestException implements Exception {
  const MembershipRequestException(this.code, this.message);

  final String code;
  final String message;

  @override
  String toString() => message;
}

abstract interface class EqubRepository {
  List<EqubGroup> allEqubs();
  EqubGroup? findEqub(String equbId);
  List<Membership> membershipsForEqub(String equbId);
  void addMembership(Membership membership);
  List<CyclePeriod> roundsForEqub(String equbId);
  Map<String, ContributionStatus> contributionStatusesForEqub(String equbId);
  String? memberDisplayName(String equbId, String userId);

  Stream<List<EqubGroup>> watchUserEqubs(String userId);
  Stream<EqubGroup?> watchEqub(String equbId);
  Stream<List<Membership>> watchMemberships(String equbId);
  Stream<List<CyclePeriod>> watchRounds(String equbId);

  EqubGroup createEqub({
    required String title,
    required int contributionAmount,
    required EqubFrequency frequency,
    required int memberLimit,
    required String organizerId,
    required DateTime startDate,
    String? description,
  });

  Future<EqubGroup> createEqubAsync({
    required String title,
    required int contributionAmount,
    required EqubFrequency frequency,
    required int memberLimit,
    required String organizerId,
    required DateTime startDate,
    String? description,
    String? organizerDisplayName,
    String? inviteCode,
  });

  Future<Membership> requestMembershipAsync({
    required String equbId,
    required String userId,
    required String inviteCode,
    String? displayName,
  });
}
