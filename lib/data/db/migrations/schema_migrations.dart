import 'package:drift/drift.dart';

import '../seed/builtin_ids.dart';

/// The current schema version of the application database.
///
/// Bump this by exactly one whenever the schema changes, and add the
/// corresponding step to [SchemaMigrations.steps].
const int kSchemaVersion = 3;

/// A single, self-contained upgrade from [from] to `from + 1`.
///
/// Migrations are expressed as one step per version transition rather than as a
/// single `if (from < n)` cascade: a device that skipped several releases then
/// replays exactly the same sequence of steps as a device that upgraded one
/// release at a time, which makes the outcome reproducible and testable.
class MigrationStep {
  /// Creates a migration step upgrading the schema from [from] to `from + 1`.
  const MigrationStep({required this.from, required this.apply});

  /// The schema version this step upgrades *from*.
  final int from;

  /// The schema version this step upgrades *to*.
  int get to => from + 1;

  /// Performs the upgrade.
  final Future<void> Function(Migrator m) apply;
}

/// Registry of the ordered schema upgrade steps.
///
/// One entry per version transition; see [MigrationStep] for why the steps are
/// not collapsed into an `if (from < n)` cascade.
abstract final class SchemaMigrations {
  /// The ordered upgrade steps, one per version transition.
  static const List<MigrationStep> steps = <MigrationStep>[
    MigrationStep(from: 1, apply: _v1ToV2),
    MigrationStep(from: 2, apply: _v2ToV3),
  ];

  /// Runs every registered step needed to go from [from] to [to].
  ///
  /// Throws a [StateError] when a step is missing, instead of silently leaving
  /// the database at an intermediate version: a half-migrated schema that the
  /// app keeps using is far more damaging than a loud failure at startup.
  static Future<void> runUpgrade(Migrator m, int from, int to) async {
    if (to < from) {
      throw StateError(
        'Downgrade from schema $from to $to is not supported. '
        'Restore a backup taken with the older app version.',
      );
    }

    for (var version = from; version < to; version++) {
      final step = steps.where((s) => s.from == version).firstOrNull;
      if (step == null) {
        throw StateError(
          'Missing migration step from schema version $version to '
          '${version + 1}.',
        );
      }
      await step.apply(m);
    }
  }
}

/// Schema 1 → 2: replaces the Google Drive account with a Storage Access
/// Framework backup folder in `app_settings`.
///
/// Column-level changes:
/// * dropped: `drive_account_email`
/// * added:   `backup_folder_uri` (nullable text), `backup_folder_name`
///   (nullable text), `retained_snapshots` (`NOT NULL DEFAULT 5`)
///
/// # Why a full table rebuild instead of `addColumn` + `dropColumn`
///
/// The three additions alone would be three `m.addColumn` calls. The *removal*
/// is what forces the rebuild:
///
/// 1. `Migrator.dropColumn` emits `ALTER TABLE … DROP COLUMN`, which needs
///    sqlite 3.35.0 or later. The bundled `sqlite3_flutter_libs` is new enough,
///    but the version is a property of the shipped native library on each
///    device, not of this code — betting the first migration of the project on
///    it buys nothing, since the rebuild works on every version.
/// 2. `app_settings.id` carries a raw `CHECK (id = 1)` constraint that enforces
///    the single-row invariant. A rebuild re-creates the table from the *current*
///    drift definition, so the post-migration table is byte-for-byte the table a
///    fresh install gets from `onCreate`. Incremental `ALTER`s instead leave the
///    v1 table with v1 constraint text plus patches; any later divergence
///    between "upgraded" and "freshly created" databases would be invisible
///    until a constraint fired on one kind of device and not the other.
///
/// `Migrator.alterTable` runs sqlite's documented 12-step procedure: create a
/// temporary table in the new (v2) shape, `INSERT … SELECT` the retained
/// columns into it, drop the original, rename. Columns present in both shapes —
/// `id`, `expiring_threshold_days`, `auto_backup`, `last_backup_at`,
/// `contribute_to_off`, `device_id` — are copied verbatim by name, and
/// `drive_account_email` is simply not copied because it no longer exists in the
/// v2 definition. That is the drop.
///
/// The three additions **must** be listed in [TableMigration.newColumns]. That
/// list is not documentation: it is how `alterTable` learns which columns are
/// absent from the *old* table and must therefore be left out of the
/// `INSERT … SELECT` column list. Omitting it makes drift emit
/// `SELECT backup_folder_uri … FROM app_settings` against the v1 table and the
/// migration dies with `no such column`. Left out of the insert, the new columns
/// take the SQL defaults baked into the v2 `CREATE TABLE`: `NULL` for the two
/// folder columns and `5` for `retained_snapshots` — deliberately not the `0`
/// sentinel, which would mean "never prune".
///
/// No `columnTransformer` is supplied: no retained value needs rewriting, and
/// the account email is intentionally **not** carried over into any new column.
/// A Drive address is not a folder URI, and preserving it somewhere would only
/// create a value that later code could mistake for a configured destination.
/// Losing it is correct — the user has to pick a folder before backup works
/// again, which is exactly the state the app should be in after this upgrade.
///
/// Foreign keys are already disabled by the caller (`AppDatabase.migration`'s
/// `onUpgrade`) before the enclosing transaction is opened, which is required:
/// `PRAGMA foreign_keys` is a no-op inside a transaction, and `alterTable`
/// transiently drops the table it is rebuilding. No other table references
/// `app_settings`, so the rebuild cannot orphan a row, and `onUpgrade` verifies
/// that with `PRAGMA foreign_key_check` afterwards regardless.
Future<void> _v1ToV2(Migrator m) async {
  final table = _appSettingsTable(m);
  await m.alterTable(
    TableMigration(
      table,
      newColumns: <GeneratedColumn<Object>>[
        _column(table, 'backup_folder_uri'),
        _column(table, 'backup_folder_name'),
        _column(table, 'retained_snapshots'),
      ],
    ),
  );
}

/// Schema 2 → 3: adds `categories.default_location_id`, the location
/// suggested by default when a category is picked in the scan Add flow.
///
/// # Why a plain `addColumn` instead of the v1→v2 rebuild
///
/// Unlike `_v1ToV2`, this step only *adds* a nullable column — no column is
/// dropped and no `CHECK` constraint needs to be reproduced byte-for-byte.
/// `Migrator.addColumn` emits a single `ALTER TABLE … ADD COLUMN`, which every
/// sqlite version bundled with this app supports, so the full
/// create-copy-drop-rename rebuild `_v1ToV2` needs would only add risk here
/// for no benefit.
///
/// # Backfilling existing built-in categories
///
/// A device already on schema 2 has its built-in categories seeded (via
/// `insertOrIgnore`, see `seed_data.dart`), so the seed running again after
/// this upgrade will never touch their now-existing but still-`NULL`
/// `default_location_id`. Built-in rows are user-editable, so an
/// `insertOnConflictUpdate` re-seed is not an option (it would also stomp a
/// renamed category or a user-picked default). Instead, this step runs
/// targeted `UPDATE`s keyed by the same deterministic built-in ids the seed
/// uses, mirroring `builtInCategories`' `defaultLocationId` values
/// (`lib/data/db/seed/builtin_taxonomies.dart`) so upgraded and fresh installs
/// end up in the same state. `other` is deliberately absent: it has no
/// default location on a fresh install either.
Future<void> _v2ToV3(Migrator m) async {
  final table = _categoriesTable(m);
  await m.addColumn(table, _column(table, 'default_location_id'));

  for (final entry in _builtInDefaultLocations.entries) {
    await m.database.customStatement(
      'UPDATE categories SET default_location_id = ? WHERE id = ? AND '
      'default_location_id IS NULL',
      <Object?>[entry.value, entry.key],
    );
  }
}

/// Built-in category → built-in location defaults applied by [_v2ToV3] to
/// categories seeded before the column existed. Kept in sync with
/// `builtInCategories` by hand: the two cannot share a single source without
/// either this migration importing the seed's data file (harmless, since
/// `builtin_taxonomies.dart` does not import `AppDatabase`) or the seed
/// importing a migration step, which would read backwards.
const Map<String, String> _builtInDefaultLocations = {
  BuiltInCategoryIds.dairy: BuiltInLocationIds.fridge,
  BuiltInCategoryIds.meatFish: BuiltInLocationIds.fridge,
  BuiltInCategoryIds.produce: BuiltInLocationIds.fridge,
  BuiltInCategoryIds.baked: BuiltInLocationIds.pantry,
  BuiltInCategoryIds.beverages: BuiltInLocationIds.fridge,
  BuiltInCategoryIds.frozen: BuiltInLocationIds.freezer,
  BuiltInCategoryIds.pantryStaples: BuiltInLocationIds.pantry,
  BuiltInCategoryIds.snacks: BuiltInLocationIds.pantry,
  BuiltInCategoryIds.condiments: BuiltInLocationIds.fridge,
};

/// Resolves the live `app_settings` [TableInfo] from the migrator's database.
///
/// Looked up by SQL name rather than by importing `AppDatabase` and casting
/// `m.database`: `app_database.dart` imports this file, so reaching back for the
/// generated `appSettings` getter would make the dependency circular. Throws a
/// [StateError] rather than falling back to raw SQL if the table is missing —
/// at this point in the upgrade that would mean the v1 database is not the
/// database we think it is, and rebuilding a table we cannot find is not
/// something to attempt quietly.
TableInfo<Table, dynamic> _appSettingsTable(Migrator m) {
  final table = m.database.allTables
      .where((t) => t.actualTableName == 'app_settings')
      .firstOrNull;
  if (table == null) {
    throw StateError(
      'Cannot migrate schema 1 to 2: the app_settings table is not part of '
      'the database schema.',
    );
  }
  return table;
}

/// Resolves the live `categories` [TableInfo] from the migrator's database.
///
/// See [_appSettingsTable]'s doc comment for why this is looked up by SQL name
/// instead of importing `AppDatabase`.
TableInfo<Table, dynamic> _categoriesTable(Migrator m) {
  final table = m.database.allTables
      .where((t) => t.actualTableName == 'categories')
      .firstOrNull;
  if (table == null) {
    throw StateError(
      'Cannot migrate schema 2 to 3: the categories table is not part of '
      'the database schema.',
    );
  }
  return table;
}

/// Returns the column of [table] whose SQL name is [sqlName].
///
/// Throws instead of returning `null` so that renaming a column in the table
/// definition without updating this migration fails immediately and loudly. The
/// alternative — silently skipping an unknown name — would drop the column from
/// `newColumns`, which is precisely the mistake that makes `alterTable` try to
/// copy a column the old table does not have.
GeneratedColumn<Object> _column(
  TableInfo<Table, dynamic> table,
  String sqlName,
) {
  final column = table.$columns.where((c) => c.name == sqlName).firstOrNull;
  if (column == null) {
    throw StateError(
      'Expected column "$sqlName" is not part of the '
      '${table.actualTableName} definition.',
    );
  }
  return column;
}
