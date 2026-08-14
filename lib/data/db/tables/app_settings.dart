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

  /// Persisted Storage Access Framework URI of the folder the user picked as
  /// the backup destination, or `null` when no folder has been granted yet.
  ///
  /// This URI — not a filesystem path — is the only durable handle to the
  /// folder: the app has no ambient permission to it, only the persisted grant
  /// taken when the user chose it. It is therefore the single source of truth
  /// for "is backup configured", replacing the Drive account email that used to
  /// play that role.
  TextColumn get backupFolderUri => text().nullable()();

  /// Human-readable name of the backup folder, shown in Settings.
  ///
  /// Stored denormalized alongside [backupFolderUri] because resolving a SAF
  /// URI back to a display name requires a platform call that can fail (the
  /// grant may have been revoked, the volume unmounted). Settings must still be
  /// able to tell the user *which* folder they chose, so the name is captured
  /// once, when the folder is picked, and always written together with the URI:
  /// a name without a URI, or a stale name for a new URI, would misinform the
  /// user about where their data is going.
  TextColumn get backupFolderName => text().nullable()();

  /// How many backup snapshots to keep in the backup folder.
  ///
  /// **`0` means "keep everything, never delete", not "keep zero".** This
  /// sentinel exists so the column can stay `NOT NULL` with a plain integer
  /// default instead of being nullable with "null means unlimited" semantics —
  /// one fewer nullable field on the pruning path, where a misread `null` would
  /// mean deleting the wrong number of the user's backups. Any pruning code
  /// MUST short-circuit on `0` *before* computing how many snapshots to delete;
  /// reading it as a literal count would erase every snapshot the user has.
  IntColumn get retainedSnapshots => integer().withDefault(const Constant(5))();

  /// Whether automatic backup is enabled.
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
