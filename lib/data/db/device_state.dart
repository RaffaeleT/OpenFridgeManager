/// What a restore must not take from the snapshot (ADR-11, D7).
///
/// The restore brings back **the inventory, not the identity or the
/// configuration of the device**. Before the swap the restore reads this
/// device's state with [captureDeviceState]; after reopening, inside
/// `afterSwap`, it writes it back with [reinstateDeviceState] — so a failure
/// there makes `BackupService.restore` roll back, as for an unopenable
/// database.
library;

import 'package:uuid/uuid.dart';

import 'app_database.dart';

/// The device state read before a restore.
class PreservedDeviceState {
  /// Creates the preserved state.
  const PreservedDeviceState({
    required this.settings,
    required this.pantryFileId,
    required this.pantryId,
    required this.lastSyncAt,
  });

  /// The whole `app_settings` row: destination, retention, automatic backup,
  /// OFF opt-in, … Its `device_id` is **not** reused: see
  /// [reinstateDeviceState].
  final AppSetting settings;

  /// The pantry membership (`sync_state`), or `null` when not a member.
  final String? pantryFileId;

  /// See [pantryFileId].
  final String? pantryId;

  /// When the device last synced, for the UI.
  final DateTime? lastSyncAt;
}

/// Reads the state of the device from the live database [db].
Future<PreservedDeviceState> captureDeviceState(AppDatabase db) async {
  final settings = await db.appSettingsDao.ensureSettings();
  final sync = await db.syncStateDao.read();
  return PreservedDeviceState(
    settings: settings,
    pantryFileId: sync.pantryFileId,
    pantryId: sync.pantryId,
    lastSyncAt: sync.lastSyncAt,
  );
}

/// Generates a new device id, the same way the first creation does.
String newDeviceId() => const Uuid().v4();

/// Writes [state] back on the reopened database [db], under the **new**
/// device id [deviceId], with the sync cursors reset — in one transaction.
///
/// # Why a new device id
///
/// The snapshot may come from another device that is still active, and two
/// devices with the same id produce the same last-writer-wins key for
/// different contents and count each other's changes as their own. The
/// contract on `app_settings.device_id` is therefore "never changes for the
/// same incarnation of the database", and a restore starts a new one. The
/// cost is cosmetic: the suffix in the names of the next snapshots.
///
/// # Why reset cursors
///
/// They describe what the *previous* database had read and published. Reset
/// (`last_seen_version = NULL`, `last_synced_seq = -1`), the first cycle
/// after the restore is complete: restored rows lose to newer versions in the
/// file and win only where they are really newer — changes never published —
/// which are then uploaded **with their original metadata**. Nothing old is
/// presented as new: the restore brings the device back, not the pantry.
///
/// # On the rollback paths
///
/// `BackupService.restore` also calls `afterSwap` on the original database
/// after a rollback; it then gets a fresh id and reset cursors too. Harmless
/// by construction — an id is never reused, and a complete first cycle only
/// costs a download — and it spares `afterSwap` from guessing which file it
/// opened.
Future<void> reinstateDeviceState(
  AppDatabase db,
  PreservedDeviceState state, {
  required String deviceId,
}) {
  return db.transaction(() async {
    await db.appSettingsDao.ensureSettings();
    await db.appSettingsDao.replaceDeviceSettings(
      state.settings.copyWith(deviceId: deviceId),
    );
    await db.syncStateDao.reinstateAfterRestore(
      fileId: state.pantryFileId,
      pantryId: state.pantryId,
      lastSyncAt: state.lastSyncAt,
    );
  });
}
