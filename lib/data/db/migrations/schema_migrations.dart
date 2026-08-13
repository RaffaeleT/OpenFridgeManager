import 'package:drift/drift.dart';

/// The current schema version of the application database.
///
/// Bump this by exactly one whenever the schema changes, and add the
/// corresponding step to [SchemaMigrations.steps].
const int kSchemaVersion = 1;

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
/// At [kSchemaVersion] 1 there is nothing to upgrade from, so [steps] is empty.
/// The machinery is in place from day one so that adding version 2 is a matter
/// of appending one [MigrationStep] and bumping [kSchemaVersion], with no
/// change to the strategy itself.
abstract final class SchemaMigrations {
  /// The ordered upgrade steps, one per version transition.
  static const List<MigrationStep> steps = <MigrationStep>[
    // Example for a future version 2:
    //
    // MigrationStep(
    //   from: 1,
    //   apply: (m) async {
    //     await m.addColumn(m.database.productItems, ...);
    //   },
    // ),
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
