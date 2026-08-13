import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../db/database_providers.dart';

part 'device_id_provider.g.dart';

/// The stable identifier of this installation, creating the settings row if
/// necessary.
///
/// Every mutating repository stamps its writes with this id (see
/// `sync_write.dart`), so it is resolved once here and shared by every
/// repository provider rather than each of them querying
/// `AppSettingsDao.deviceId()` independently.
@Riverpod(keepAlive: true)
Future<String> deviceId(Ref ref) async {
  final db = ref.watch(databaseProvider);
  return db.appSettingsDao.deviceId();
}
