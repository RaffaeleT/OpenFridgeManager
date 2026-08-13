import 'dart:io';

/// Replaces the live database file with a restored one, and puts it back if
/// anything goes wrong.
///
/// # The problem this class exists to solve
///
/// Restoring a backup is the only operation in Open Fridge Manager that
/// destroys data the user cannot get back. Between "the old database is still
/// there" and "the new database is in place" there is a window in which the
/// process can die — the OS kills the app, the battery runs out, the disk
/// fills up mid-copy. If the implementation is careless, the user is left with
/// *no* database at all, having lost an inventory they had been maintaining
/// for months in exchange for a restore they asked for once.
///
/// The design goal is therefore not "the restore succeeds" but: **at every
/// instant, at least one complete, openable database exists on disk, and the
/// app can find it.**
///
/// # The sequence
///
/// Given the live database `db.sqlite` and a validated candidate at
/// `incoming`:
///
/// 1. **Move the current database aside** to `db.sqlite.pre-restore`, with
///    [File.rename]. A rename inside one directory is atomic on every
///    filesystem Android uses: the old file is either fully at its original
///    path or fully at the backup path, never half at both. Nothing has been
///    destroyed yet — this is a move, not a copy, so it cannot fail for lack
///    of space and cannot leave a truncated duplicate.
/// 2. **Move the candidate into place**, again with [File.rename]. If this
///    throws, step 1 is undone by renaming the backup back, and the user is
///    exactly where they started.
/// 3. **Delete the stale sidecars.** See below — this is the subtle one.
/// 4. Hand control back. The caller reopens the database and, only once that
///    has succeeded, calls [discardSafetyCopy].
///
/// If the process dies at any point, the next launch finds either the original
/// database (died before/during step 2, backup still present) or the restored
/// one plus an orphaned `.pre-restore` file. [recoverIfInterrupted] resolves
/// the first case on startup; the second is inert and merely wastes space
/// until the next successful restore.
///
/// # WAL and SHM
///
/// SQLite keeps a write-ahead log in `db.sqlite-wal` and a shared-memory index
/// in `db.sqlite-shm` next to the database. Those files belong to *one specific
/// database file*: they are matched to it by a salt stored in both. Dropping a
/// different `.sqlite` into place while the old `-wal` survives is not a
/// harmless leftover — on the next open SQLite may replay log frames belonging
/// to the old database over the new one, and the result is a corrupted
/// database that passed every check this app made.
///
/// This app does not enable WAL (drift's `NativeDatabase` leaves SQLite in its
/// default rollback-journal mode), so in practice the sidecars are usually
/// absent. They are handled unconditionally anyway, because "usually absent"
/// is not a safety property: a future `setup:` enabling WAL for a read pool, a
/// snapshot taken from a WAL-mode database, or a user's file manager could all
/// produce them, and the failure would be silent data corruption discovered
/// long after the fact.
///
/// The sidecars of the *outgoing* database are moved next to the safety copy
/// rather than deleted, so that a rollback restores a matched set. The
/// candidate never has sidecars of its own: it is produced by `VACUUM INTO`,
/// which writes a single self-contained file.
class DatabaseFileSwapper {
  /// Creates a swapper operating on [databasePath].
  const DatabaseFileSwapper({required this.databasePath});

  /// Absolute path of the live database file.
  final String databasePath;

  /// Suffix of the safety copy taken before the swap.
  static const String safetySuffix = '.pre-restore';

  /// Sidecar suffixes SQLite may keep next to a database file.
  ///
  /// `-journal` is included alongside the WAL pair because it is what this
  /// app's default journal mode actually produces; a stale rollback journal
  /// left next to a replaced database triggers a rollback of transactions that
  /// belong to a database that no longer exists.
  static const List<String> sidecarSuffixes = <String>[
    '-wal',
    '-shm',
    '-journal',
  ];

  /// The live database file.
  File get databaseFile => File(databasePath);

  /// The safety copy of the database taken before a swap.
  File get safetyFile => File('$databasePath$safetySuffix');

  /// Replaces the live database with [incoming].
  ///
  /// [incoming] must already have been validated ([SnapshotValidator]) and the
  /// database connection must already be closed: this class moves files and
  /// cannot tell whether something still holds the old one open.
  ///
  /// Throws a [FileSystemException] if the swap could not be completed, after
  /// having restored the previous state. On success the safety copy is left in
  /// place; the caller must call [discardSafetyCopy] once the restored
  /// database has been opened successfully, or [rollback] if it could not be.
  Future<void> swapIn(File incoming) async {
    if (!incoming.existsSync()) {
      throw FileSystemException(
        'The restored database is missing.',
        incoming.path,
      );
    }

    // A safety copy left over from an earlier interrupted restore would be
    // overwritten by step 1 and would then no longer describe a state worth
    // rolling back to. Clearing it here — before anything is moved — keeps the
    // invariant "the safety copy always pairs with the current swap".
    await _deleteIfExists(safetyFile);
    await _deleteSidecarsOf(safetyFile.path);

    final hadDatabase = databaseFile.existsSync();
    if (hadDatabase) {
      // Step 1: move the current database aside. Atomic; nothing is destroyed.
      await databaseFile.rename(safetyFile.path);
      // Keep the outgoing sidecars matched with the outgoing database, so a
      // rollback puts back a consistent set rather than a database whose log
      // was thrown away.
      await _moveSidecars(from: databasePath, to: safetyFile.path);
    }

    try {
      // Step 2: move the candidate into place. Atomic when `incoming` is on
      // the same filesystem, which the caller guarantees by staging it in the
      // database's own directory; `rename` falls back to copy+delete across
      // devices, which is why the safety copy is still untouched at this
      // point.
      await incoming.rename(databasePath);
    } on FileSystemException {
      // Step 2 failed: put the original back exactly as it was.
      if (hadDatabase) {
        await _restoreFromSafety();
      }
      rethrow;
    }

    // Step 3: the restored database must not inherit the previous database's
    // journal. Anything still matching those names now belongs to a file that
    // is no longer here.
    await _deleteSidecarsOf(databasePath);
  }

  /// Puts the pre-restore database back, discarding the restored one.
  ///
  /// Used when the restored database turned out not to be openable after the
  /// swap — the last line of defence, after validation has already passed.
  Future<void> rollback() async {
    if (!safetyFile.existsSync()) {
      return;
    }
    await _deleteIfExists(databaseFile);
    await _deleteSidecarsOf(databasePath);
    await _restoreFromSafety();
  }

  /// Deletes the safety copy, committing the restore.
  ///
  /// Called only after the restored database has been opened and read
  /// successfully: until that point the copy is the only way back.
  Future<void> discardSafetyCopy() async {
    await _deleteIfExists(safetyFile);
    await _deleteSidecarsOf(safetyFile.path);
  }

  /// Repairs an interrupted restore, and reports whether it did.
  ///
  /// Call at startup, before the database is opened. A safety copy that still
  /// exists means a previous restore did not reach [discardSafetyCopy]. Two
  /// cases, distinguished by whether the database itself is present:
  ///
  /// - **No database, safety copy present**: the process died between steps 1
  ///   and 2. The safety copy is the user's data and is moved back.
  /// - **Both present**: the process died after step 2 but before the restore
  ///   was confirmed. The database in place is the restored one and is kept —
  ///   rolling back here would silently undo a restore the user may already
  ///   have seen succeed — and the stale copy is dropped.
  Future<bool> recoverIfInterrupted() async {
    if (!safetyFile.existsSync()) {
      return false;
    }
    if (databaseFile.existsSync()) {
      await discardSafetyCopy();
      return false;
    }
    await _restoreFromSafety();
    return true;
  }

  Future<void> _restoreFromSafety() async {
    await safetyFile.rename(databasePath);
    await _moveSidecars(from: safetyFile.path, to: databasePath);
  }

  Future<void> _moveSidecars({required String from, required String to}) async {
    for (final suffix in sidecarSuffixes) {
      final source = File('$from$suffix');
      if (source.existsSync()) {
        try {
          await source.rename('$to$suffix');
        } on FileSystemException {
          // A sidecar that cannot be moved must not abort the swap: it is
          // regenerable state, and the database file itself is what matters.
          // Deleting it is the safe fallback — a missing journal costs at most
          // the last uncommitted transaction, a mismatched one corrupts.
          await _deleteIfExists(source);
        }
      }
    }
  }

  Future<void> _deleteSidecarsOf(String path) async {
    for (final suffix in sidecarSuffixes) {
      await _deleteIfExists(File('$path$suffix'));
    }
  }

  Future<void> _deleteIfExists(File file) async {
    if (file.existsSync()) {
      try {
        await file.delete();
      } on FileSystemException {
        // Best effort: a sidecar we could not remove is reported by the
        // integrity check on the next open rather than aborting the restore.
      }
    }
  }
}
