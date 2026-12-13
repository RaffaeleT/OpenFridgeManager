import 'package:flutter_test/flutter_test.dart';
import 'package:open_fridge_manager/data/db/app_database.dart';
import 'package:open_fridge_manager/data/db/device_state.dart';
import 'package:open_fridge_manager/data/db/seed/builtin_ids.dart';

import 'test_database.dart';

/// The restore keeps what belongs to the device (ADR-11, D7), including the
/// per-device "expiring" threshold of decision 5, which lives in the
/// device-local column `status_rules.threshold_days` (C6).
void main() {
  late AppDatabase live;
  late AppDatabase restored;

  setUp(() async {
    live = openTestDatabase();
    restored = openTestDatabase();
    // Open both (migration and seed run on first use).
    await live.appSettingsDao.ensureSettings();
    await restored.appSettingsDao.ensureSettings();
  });

  tearDown(() async {
    await live.close();
    await restored.close();
  });

  Future<StatusRule> expiringRule(AppDatabase db) async =>
      (await db.statusRulesDao.findById(BuiltInStatusRuleIds.expiring))!;

  Future<int> localChangeSeq(AppDatabase db) async =>
      (await db.syncStateDao.read()).localChangeSeq;

  test(
    'the expiring threshold of this device survives the restore of a '
    'snapshot with another threshold, without stamping the shared row',
    () async {
      await live.statusRulesDao.updateExpiringThreshold(9);
      await restored.statusRulesDao.updateExpiringThreshold(2);
      final snapshotRule = await expiringRule(restored);
      final seqBefore = await localChangeSeq(restored);

      final preserved = await captureDeviceState(live);
      await reinstateDeviceState(restored, preserved, deviceId: newDeviceId());

      final rule = await expiringRule(restored);
      expect(rule.thresholdDays, 9);
      // Not a change of the shared row: same metadata, nothing to publish.
      expect(rule.updatedAt, snapshotRule.updatedAt);
      expect(rule.syncVersion, snapshotRule.syncVersion);
      expect(rule.sourceDeviceId, snapshotRule.sourceDeviceId);
      expect(await localChangeSeq(restored), seqBefore);
    },
  );
}
