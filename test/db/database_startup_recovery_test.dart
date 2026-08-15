import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:open_fridge_manager/data/db/database_startup_recovery.dart';
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';
import 'package:plugin_platform_interface/plugin_platform_interface.dart';

import '../backup/backup_test_support.dart';

/// A [PathProviderPlatform] that always resolves to a fixed directory,
/// standing in for the platform channel `path_provider` would otherwise use.
class _FakePathProviderPlatform extends PathProviderPlatform
    with MockPlatformInterfaceMixin {
  _FakePathProviderPlatform(this.directoryPath);

  final String directoryPath;

  @override
  Future<String?> getApplicationDocumentsPath() async => directoryPath;
}

/// A [PathProviderPlatform] whose documents directory cannot be resolved,
/// simulating the (unexpected, but possible) case the recovery code has to
/// survive without crashing app startup.
class _UnresolvablePathProviderPlatform extends PathProviderPlatform
    with MockPlatformInterfaceMixin {
  @override
  Future<String?> getApplicationDocumentsPath() async {
    throw const FileSystemException('no documents directory available');
  }
}

void main() {
  late Directory dir;
  late String dbPath;
  late String safetyPath;
  late PathProviderPlatform originalPlatform;

  setUp(() {
    dir = createTempDir('startup-recovery');
    dbPath = databasePathIn(dir);
    safetyPath = '$dbPath.pre-restore';
    originalPlatform = PathProviderPlatform.instance;
    PathProviderPlatform.instance = _FakePathProviderPlatform(dir.path);
  });

  tearDown(() {
    PathProviderPlatform.instance = originalPlatform;
    dir.deleteSync(recursive: true);
  });

  test('repairs an interrupted restore by restoring the safety copy', () async {
    // The dangerous window this whole mechanism exists for: the process
    // died between moving the old database aside and putting the new one
    // in its place, so only the safety copy exists on disk.
    await buildDatabaseFile(safetyPath, 'Original');
    expect(File(dbPath).existsSync(), isFalse);

    final recovered = await runDatabaseStartupRecovery();

    expect(recovered, isTrue);
    expect(File(dbPath).existsSync(), isTrue);
    expect(File(safetyPath).existsSync(), isFalse);
    final db = openFileDatabase(dbPath);
    expect(await productNames(db), <String>['Original']);
    await db.close();
  });

  test('does nothing when no restore was interrupted', () async {
    await buildDatabaseFile(dbPath, 'Original');

    final recovered = await runDatabaseStartupRecovery();

    expect(recovered, isFalse);
    final db = openFileDatabase(dbPath);
    expect(await productNames(db), <String>['Original']);
    await db.close();
  });

  test('does not throw and returns false when the documents directory cannot '
      'be resolved', () async {
    PathProviderPlatform.instance = _UnresolvablePathProviderPlatform();

    await expectLater(runDatabaseStartupRecovery(), completion(isFalse));
  });
}
