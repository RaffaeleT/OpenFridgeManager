import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:open_fridge_manager/data/db/migrations/schema_migrations.dart';
import 'package:open_fridge_manager/data/backup/backup_failure_reason.dart';
import 'package:open_fridge_manager/data/backup/snapshot_validator.dart';
import 'package:path/path.dart' as p;
import 'package:sqlite3/sqlite3.dart';

import 'backup_test_support.dart';

void main() {
  late Directory dir;

  setUp(() => dir = createTempDir('validator'));
  tearDown(() => dir.deleteSync(recursive: true));

  const validator = SnapshotValidator(supportedSchemaVersion: kSchemaVersion);

  test('accepts a database written by this app', () async {
    final path = p.join(dir.path, 'good.sqlite');
    await buildDatabaseFile(path, 'Milk');

    final result = await validator.validate(File(path));

    expect(result.isValid, isTrue, reason: result.message);
    expect(result.schemaVersion, kSchemaVersion);
  });

  test('rejects a file that is not SQLite at all', () async {
    final path = p.join(dir.path, 'not-a-db.sqlite');
    // The realistic shape of this failure: an HTML error page saved by a
    // download that got a 401 instead of the file.
    await File(path).writeAsString('<html><body>Sign in</body></html>');

    final result = await validator.validate(File(path));

    expect(result.isValid, isFalse);
    expect(result.reason, BackupFailureReason.corruptedSnapshot);
  });

  test('rejects an empty file', () async {
    final path = p.join(dir.path, 'empty.sqlite');
    await File(path).writeAsBytes(Uint8List(0));

    final result = await validator.validate(File(path));

    expect(result.isValid, isFalse);
    expect(result.reason, BackupFailureReason.corruptedSnapshot);
  });

  test('rejects a missing file', () async {
    final result = await validator.validate(
      File(p.join(dir.path, 'nope.sqlite')),
    );

    expect(result.isValid, isFalse);
    expect(result.reason, BackupFailureReason.corruptedSnapshot);
  });

  test('rejects a snapshot from a newer schema version', () async {
    final path = p.join(dir.path, 'future.sqlite');
    await buildDatabaseFile(path, 'Milk');
    // Stamp the file as if a future release had written it.
    final db = sqlite3.open(path);
    db.execute('PRAGMA user_version = ${kSchemaVersion + 1}');
    db.close();

    final result = await validator.validate(File(path));

    expect(result.isValid, isFalse);
    expect(
      result.reason,
      BackupFailureReason.incompatibleSchema,
      reason: 'restoring a future schema would leave an unreadable database',
    );
  });

  test('accepts a snapshot from an older schema version', () async {
    // Older snapshots are migrated forward by drift on open, so they must not
    // be refused. Simulated by stamping version 1 explicitly, which is the
    // oldest this app has.
    final path = p.join(dir.path, 'old.sqlite');
    await buildDatabaseFile(path, 'Milk');
    final db = sqlite3.open(path);
    db.execute('PRAGMA user_version = 1');
    db.close();

    final result = await validator.validate(File(path));

    expect(result.isValid, isTrue, reason: result.message);
  });

  test('rejects a valid SQLite file that is not this app database', () async {
    final path = p.join(dir.path, 'other-app.sqlite');
    final db = sqlite3.open(path);
    db
      ..execute('CREATE TABLE notes (id INTEGER PRIMARY KEY, body TEXT)')
      ..execute('PRAGMA user_version = 1')
      ..close();

    final result = await validator.validate(File(path));

    expect(result.isValid, isFalse);
    expect(result.reason, BackupFailureReason.corruptedSnapshot);
    expect(result.message, contains('product_items'));
  });

  test('rejects a database whose pages have been corrupted', () async {
    final path = p.join(dir.path, 'corrupt.sqlite');
    await buildDatabaseFile(path, 'Milk');

    // Overwrite the middle of the file while leaving the header intact: this
    // is what a truncated or garbled upload looks like, and it is exactly the
    // case the header check alone cannot catch.
    final handle = await File(path).open(mode: FileMode.append);
    await handle.close();
    final bytes = await File(path).readAsBytes();
    for (var i = 2048; i < bytes.length && i < 6000; i++) {
      bytes[i] = 0xFF;
    }
    await File(path).writeAsBytes(bytes);

    final result = await validator.validate(File(path));

    expect(result.isValid, isFalse);
    expect(result.reason, BackupFailureReason.corruptedSnapshot);
  });

  test('does not leave journal files next to the candidate', () async {
    final path = p.join(dir.path, 'probe.sqlite');
    await buildDatabaseFile(path, 'Milk');

    await validator.validate(File(path));

    // Validation opens the file read-only precisely so that probing a
    // candidate cannot modify it or litter the staging directory.
    expect(File('$path-journal').existsSync(), isFalse);
    expect(File('$path-wal').existsSync(), isFalse);
  });
}
