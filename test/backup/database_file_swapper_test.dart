import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:open_fridge_manager/data/backup/database_file_swapper.dart';
import 'package:path/path.dart' as p;

import 'backup_test_support.dart';

void main() {
  late Directory dir;
  late String dbPath;
  late DatabaseFileSwapper swapper;

  setUp(() {
    dir = createTempDir('swapper');
    dbPath = databasePathIn(dir);
    swapper = DatabaseFileSwapper(databasePath: dbPath);
  });
  tearDown(() => dir.deleteSync(recursive: true));

  Future<File> incoming(String marker) async {
    final path = p.join(dir.path, 'incoming.sqlite');
    await buildDatabaseFile(path, marker);
    return File(path);
  }

  test('swaps the incoming database into place', () async {
    await buildDatabaseFile(dbPath, 'Original');

    await swapper.swapIn(await incoming('Restored'));

    final db = openFileDatabase(dbPath);
    expect(await productNames(db), <String>['Restored']);
    await db.close();
  });

  test(
    'keeps the previous database as a safety copy until discarded',
    () async {
      await buildDatabaseFile(dbPath, 'Original');

      await swapper.swapIn(await incoming('Restored'));

      expect(
        swapper.safetyFile.existsSync(),
        isTrue,
        reason:
            'the safety copy is the only way back until the reopen succeeds',
      );

      final saved = openFileDatabase(swapper.safetyFile.path);
      expect(await productNames(saved), <String>['Original']);
      await saved.close();

      await swapper.discardSafetyCopy();
      expect(swapper.safetyFile.existsSync(), isFalse);
    },
  );

  test('rollback restores the original database', () async {
    await buildDatabaseFile(dbPath, 'Original');
    await swapper.swapIn(await incoming('Restored'));

    await swapper.rollback();

    final db = openFileDatabase(dbPath);
    expect(
      await productNames(db),
      <String>['Original'],
      reason:
          'a restore that could not be opened must give the user back '
          'exactly what they had',
    );
    await db.close();
    expect(swapper.safetyFile.existsSync(), isFalse);
  });

  test('deletes stale WAL and SHM sidecars of the replaced database', () async {
    await buildDatabaseFile(dbPath, 'Original');
    // Simulate a database that had been running in WAL mode. Left in place,
    // these would be replayed against the *restored* file and corrupt it.
    await File('$dbPath-wal').writeAsBytes(List<int>.filled(64, 7));
    await File('$dbPath-shm').writeAsBytes(List<int>.filled(32, 7));

    await swapper.swapIn(await incoming('Restored'));

    expect(File('$dbPath-wal').existsSync(), isFalse);
    expect(File('$dbPath-shm').existsSync(), isFalse);

    final db = openFileDatabase(dbPath);
    expect(await productNames(db), <String>['Restored']);
    await db.close();
  });

  test(
    'a rollback puts the original sidecars back with the database',
    () async {
      await buildDatabaseFile(dbPath, 'Original');
      await File('$dbPath-wal').writeAsBytes(<int>[1, 2, 3]);

      await swapper.swapIn(await incoming('Restored'));
      // The outgoing sidecar travelled with the outgoing database.
      expect(File('${swapper.safetyFile.path}-wal').existsSync(), isTrue);

      await swapper.rollback();

      expect(File('$dbPath-wal').readAsBytesSync(), <int>[1, 2, 3]);
    },
  );

  test(
    'a missing incoming file aborts without touching the database',
    () async {
      await buildDatabaseFile(dbPath, 'Original');

      await expectLater(
        swapper.swapIn(File(p.join(dir.path, 'does-not-exist.sqlite'))),
        throwsA(isA<FileSystemException>()),
      );

      final db = openFileDatabase(dbPath);
      expect(await productNames(db), <String>['Original']);
      await db.close();
    },
  );

  group('interrupted restore recovery', () {
    test('restores the database when the process died mid-swap', () async {
      // The dangerous window: the original has been moved aside (step 1) but
      // the replacement never landed (step 2). On disk this is a safety copy
      // with no database next to it — the state in which a naive
      // implementation leaves the user with nothing.
      await buildDatabaseFile(swapper.safetyFile.path, 'Original');
      expect(File(dbPath).existsSync(), isFalse);

      final recovered = await swapper.recoverIfInterrupted();

      expect(recovered, isTrue);
      expect(File(dbPath).existsSync(), isTrue);
      final db = openFileDatabase(dbPath);
      expect(await productNames(db), <String>['Original']);
      await db.close();
    });

    test('keeps the restored database when the swap had completed', () async {
      // Died after step 2: both files exist. The one in place is the restored
      // database and must win — rolling back here would silently undo a
      // restore the user may already have seen succeed.
      await buildDatabaseFile(dbPath, 'Restored');
      await buildDatabaseFile(swapper.safetyFile.path, 'Original');

      final recovered = await swapper.recoverIfInterrupted();

      expect(recovered, isFalse);
      expect(swapper.safetyFile.existsSync(), isFalse);
      final db = openFileDatabase(dbPath);
      expect(await productNames(db), <String>['Restored']);
      await db.close();
    });

    test('does nothing when no restore was in progress', () async {
      await buildDatabaseFile(dbPath, 'Original');

      expect(await swapper.recoverIfInterrupted(), isFalse);

      final db = openFileDatabase(dbPath);
      expect(await productNames(db), <String>['Original']);
      await db.close();
    });
  });
}
