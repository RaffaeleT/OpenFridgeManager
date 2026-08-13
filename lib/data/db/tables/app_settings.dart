import 'package:drift/drift.dart';

/// Typed application settings, stored as a **single row**.
///
/// A single typed row is preferred over a generic key/value table: the settings
/// are a small, known, heterogeneous set, and a key/value store would force
/// every read to parse a string and would lose compile-time type safety.
///
/// The single-row invariant is enforced by the database itself: [id] is
/// constrained to the constant [singletonId], so a second insert fails the
/// check constraint instead of silently creating a shadow settings row that
/// half the app would read from.
class AppSettings extends Table {
  /// The only allowed value of [id].
  static const int singletonId = 1;

  /// Primary key, pinned to [singletonId] by a check constraint.
  ///
  /// The constraint is declared as raw SQL rather than via `.check()` because
  /// the Dart DSL cannot reference a column from inside its own definition.
  /// The `DEFAULT` is part of the same custom constraint on purpose: a
  /// `customConstraint()` replaces every drift-generated constraint on the
  /// column, so a separate `withDefault()` would be silently dropped from the
  /// emitted SQL.
  IntColumn get id =>
      integer().customConstraint('NOT NULL DEFAULT 1 CHECK (id = 1)')();

  /// Number of days before the expiry date at which an item starts being shown
  /// as "expiring".
  ///
  /// Mirrors the `expiring` status rule threshold and is the value Settings
  /// actually edits; the status rule row keeps it for taxonomy completeness.
  IntColumn get expiringThresholdDays =>
      integer().withDefault(const Constant(3))();

  /// Email of the connected Google Drive account, when signed in.
  TextColumn get driveAccountEmail => text().withLength(max: 320).nullable()();

  /// Whether automatic backup to Drive is enabled.
  BoolColumn get autoBackup => boolean().withDefault(const Constant(false))();

  /// Timestamp of the last successful backup.
  DateTimeColumn get lastBackupAt => dateTime().nullable()();

  /// Whether newly added products may be contributed back to Open Food Facts.
  ///
  /// Defaults to `false`: contributing user data to a public database is
  /// opt-in, never opt-out.
  BoolColumn get contributeToOff =>
      boolean().withDefault(const Constant(false))();

  /// Stable identifier of this installation.
  ///
  /// Generated once, on first database creation, and never changed afterwards:
  /// it is written into `sourceDeviceId` on every mutation, so regenerating it
  /// would make this device look like a brand new peer to the sync merge and
  /// break last-writer-wins tiebreaking for all previously written rows.
  TextColumn get deviceId => text().withLength(min: 1, max: 64)();

  @override
  Set<Column<Object>> get primaryKey => {id};
}
