import 'equb_details_snapshot.dart';

abstract interface class LocalEqubCacheRepository {
  Future<EqubDetailsSnapshot?> getEqubSnapshot({
    required String accountId,
    required String equbId,
  });

  Future<void> saveEqubSnapshot(EqubDetailsSnapshot snapshot);

  Future<void> clearAccountCache(String accountId);

  Future<void> close();
}

