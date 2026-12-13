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

  /// Legacy copy of the "expiring" threshold, **not read by the app**.
  ///
  /// The threshold that classifies the inventory, and that Settings edits, is
  /// `status_rules.threshold_days` of the `expiring` rule (read by
  /// `ExpiryStatusService` through `StatusRulesRepository.watchAll`). It stays
  /// per device although `status_rules` is synced: that column is excluded
  /// from the shared file and from the merge (ADR-11, task C3, see
  /// `StatusRulesDao.updateExpiringThreshold`). Kept only because dropping a
  /// column needs a table rebuild that buys nothing.
  IntColumn get expiringThresholdDays =>
      integer().withDefault(const Constant(3))();

  /// Persisted Storage Access Framework URI of the folder the user picked as
  /// the backup destination, or `null` when no folder has been granted yet.
  ///
  /// This URI — not a filesystem path — is the only durable handle to the
  /// folder: the app has no ambient permission to it, only the persisted grant
  /// taken when the user chose it. Set only while [backupDestination] is
  /// [destinationSaf]; since schema v4 [backupDestination], not this column,
  /// says whether backup is configured.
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

  /// Identifier of this **incarnation** of the database.
  ///
  /// Written into `sourceDeviceId` on every local mutation, and compared with
  /// it by the sync capture triggers (`sync_capture.dart`) to tell local
  /// changes from rows applied by the sync.
  ///
  /// Generated on first database creation and never changed while the
  /// database lives — except by a restore, which starts a new incarnation and
  /// gets a **new** id (ADR-11, D7; see `reinstateDeviceState`): the snapshot
  /// may come from another device still in use, and two devices sharing an id
  /// would produce identical last-writer-wins keys for different contents and
  /// count each other's changes as their own. A new id is always safe (rows
  /// keep the id that wrote them); only reusing one is not. The rest of the
  /// settings row survives the restore unchanged (D7).
  TextColumn get deviceId => text().withLength(min: 1, max: 64)();

  /// Value of [backupDestination] for the Storage Access Framework folder
  /// described by [backupFolderUri]/[backupFolderName].
  static const String destinationSaf = 'saf';

  /// Value of [backupDestination] for the Google Drive folder [driveBackupFolderId].
  static const String destinationDrive = 'drive';

  /// Which backup destination is active: [destinationSaf], [destinationDrive],
  /// or `null` when none is configured (ADR-11, D1).
  ///
  /// The single source of truth for "is backup configured", replacing
  /// [backupFolderUri] in that role since schema v4: one destination at a
  /// time, and the columns of the inactive one are always `NULL`. Every
  /// destination column — this one, [backupFolderUri], [backupFolderName],
  /// [driveBackupFolderId] and [googleAccountEmail] — is written by **one**
  /// setter (`AppSettingsDao.setBackupDestination`), for the same reason
  /// `setBackupFolder` wrote URI and name together: the app must never back up
  /// to one place while showing the user another.
  ///
  /// Declared after [deviceId] on purpose, like the other v4 columns: the v3→v4
  /// migration appends them with `ADD COLUMN`, so declaring them last keeps the
  /// column order of a fresh install identical to that of an upgraded one.
  ///
  /// No `CHECK` constraint: the migration is `addColumn` only (ADR-11), and the
  /// DAO setter is the only writer and validates the value.
  TextColumn get backupDestination => text().nullable()();

  /// Drive file id of the `Open Fridge Manager/Backup` folder, when
  /// [backupDestination] is [destinationDrive].
  ///
  /// An id, not a path or a name: Drive names are not unique, and the folder is
  /// found again through private `appProperties`, never by name (ADR-11, D1).
  TextColumn get driveBackupFolderId => text().nullable()();

  /// Email of the Google account the Drive destination belongs to.
  ///
  /// Display only (ADR-11, D1): authorization lives in the platform, not here,
  /// and nothing decides anything on this value except which folder id is
  /// worth re-validating after a reconnect.
  TextColumn get googleAccountEmail => text().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}
