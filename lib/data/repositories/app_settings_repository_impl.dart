import '../../domain/entities/entities.dart'
    as domain
    show
        AppSettings,
        BackupDestination,
        DriveBackupDestination,
        SafBackupDestination;
import '../../domain/repositories/app_settings_repository.dart';
import '../db/daos/app_settings_dao.dart';
import '../db/tables/app_settings.dart' show AppSettings;
import 'mappers.dart';

/// [AppSettingsRepository] backed by [AppSettingsDao].
class AppSettingsRepositoryImpl implements AppSettingsRepository {
  /// Creates a repository backed by [_dao].
  AppSettingsRepositoryImpl(this._dao);

  final AppSettingsDao _dao;

  @override
  Future<domain.AppSettings> ensureSettings() async =>
      appSettingsFromRow(await _dao.ensureSettings());

  @override
  Stream<domain.AppSettings?> watchSettings() => _dao.watchSettings().map(
    (row) => row == null ? null : appSettingsFromRow(row),
  );

  @override
  Future<bool> setExpiringThresholdDays(int days) =>
      _dao.setExpiringThresholdDays(days);

  @override
  Future<bool> setBackupDestination(domain.BackupDestination? destination) =>
      switch (destination) {
        null => _dao.setBackupDestination(destination: null),
        domain.SafBackupDestination(:final folderUri, :final folderName) =>
          _dao.setBackupDestination(
            destination: AppSettings.destinationSaf,
            folderUri: folderUri,
            folderName: folderName,
          ),
        domain.DriveBackupDestination(:final folderId, :final accountEmail) =>
          _dao.setBackupDestination(
            destination: AppSettings.destinationDrive,
            driveFolderId: folderId,
            googleAccountEmail: accountEmail,
          ),
      };

  @override
  Future<bool> setRetainedSnapshots(int count) =>
      _dao.setRetainedSnapshots(count);

  @override
  Future<bool> setAutoBackup({required bool enabled}) =>
      _dao.setAutoBackup(enabled: enabled);

  @override
  Future<bool> setLastBackupAt(DateTime timestamp) =>
      _dao.setLastBackupAt(timestamp);

  @override
  Future<bool> setContributeToOff({required bool enabled}) =>
      _dao.setContributeToOff(enabled: enabled);
}
