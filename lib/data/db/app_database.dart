import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';
import 'package:uuid/uuid.dart';

import 'daos/app_settings_dao.dart';
import 'daos/categories_dao.dart';
import 'daos/locations_dao.dart';
import 'daos/off_product_cache_dao.dart';
import 'daos/product_items_dao.dart';
import 'daos/status_rules_dao.dart';
import 'daos/sync_state_dao.dart';
import 'migrations/schema_migrations.dart';
import 'seed/seed_data.dart';
import 'sync_capture.dart';
import 'tables/app_settings.dart';
import 'tables/categories.dart';
import 'tables/locations.dart';
import 'tables/off_product_cache.dart';
import 'tables/product_items.dart';
import 'tables/status_rules.dart';
import 'tables/sync_state.dart';

part 'app_database.g.dart';

/// The application database.
///
/// Dates are stored as SQLite `INTEGER` unix timestamps (drift's default
/// `DateTime` mapping) rather than as ISO-8601 text: integers compare and sort
/// correctly with plain `<`/`>` operators, which is what the expiry queries and
/// the `expiry_date` index rely on, and they use less space. The trade-off —
/// timestamps are UTC instants with no timezone attached — is acceptable
/// because expiry dates are local calendar days normalized on write.
@DriftDatabase(
  tables: [
    ProductItems,
    Locations,
    Categories,
    StatusRules,
    OffProductCache,
    AppSettings,
    SyncState,
  ],
  daos: [
    ProductItemsDao,
    LocationsDao,
    CategoriesDao,
    StatusRulesDao,
    OffProductCacheDao,
    AppSettingsDao,
    SyncStateDao,
  ],
)
class AppDatabase extends _$AppDatabase {
  /// Opens the application database backed by a file in the app's documents
  /// directory.
  AppDatabase() : super(_openConnection());

  /// Creates a database on top of an arbitrary [executor], used by tests to
  /// run against an in-memory SQLite instance.
  AppDatabase.forTesting(super.executor);

  @override
  int get schemaVersion => kSchemaVersion;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) async {
      await m.createAll();
      // The sync capture triggers (ADR-11, D4.2) are raw SQL, not drift
      // entities: created right after the tables and before any row exists,
      // from the same statements `_v4ToV5` uses on upgraded databases.
      await createSyncCaptureTriggers(this);
      // Seeding happens here rather than in `beforeOpen` so it runs exactly
      // once, in the same transaction that creates the schema. A fresh install
      // therefore either gets a fully created *and* seeded database, or none
      // at all.
      await seedBuiltInData(this, deviceId: _generateDeviceId());
    },
    onUpgrade: (m, from, to) async {
      // Foreign keys must be disabled while migrating: several table-rewrite
      // patterns (create new table, copy, drop old, rename) transiently violate
      // referential integrity. This pragma is a no-op inside a transaction, so
      // it has to be issued before the transaction below is opened.
      await customStatement('PRAGMA foreign_keys = OFF');

      await transaction(() => SchemaMigrations.runUpgrade(m, from, to));

      // Surface any referential damage caused by a migration step immediately,
      // rather than letting a dangling row corrupt queries much later.
      final violations = await customSelect('PRAGMA foreign_key_check').get();
      if (violations.isNotEmpty) {
        throw StateError(
          'Migration from schema $from to $to left ${violations.length} '
          'foreign key violation(s).',
        );
      }

      await customStatement('PRAGMA foreign_keys = ON');
    },
    beforeOpen: (details) async {
      // SQLite disables foreign key enforcement by default, and the setting is
      // per-connection: it must be re-issued every time the database is
      // opened, not just at creation time. Without this, `onDelete: restrict`
      // and every other FK constraint would be silently inert.
      await customStatement('PRAGMA foreign_keys = ON');

      // Defensive: a database created before the settings row existed, or one
      // restored from a partial backup, still needs its taxonomies. The seed is
      // idempotent, so this is free on a healthy database.
      if (!details.wasCreated) {
        final settings = await appSettingsDao.findSettings();
        await seedBuiltInData(
          this,
          deviceId: settings?.deviceId ?? _generateDeviceId(),
        );
      }
    },
  );

  /// The database name `drift_flutter` derives the file name from.
  ///
  /// Exposed (rather than inlined in [_openConnection]) because the backup
  /// restore has to move the underlying file — drift resolves it to
  /// `<applicationDocuments>/$databaseName.sqlite` but does not expose the
  /// path it chose. Having the restore hardcode a second copy of the literal
  /// would mean renaming the database here silently pointed the restore at a
  /// file that no longer exists, and the failure would surface as data loss.
  /// See `lib/data/backup/backup_providers.dart`.
  static const String databaseName = 'open_fridge_manager';

  static String _generateDeviceId() => const Uuid().v4();

  static QueryExecutor _openConnection() => driftDatabase(name: databaseName);
}
