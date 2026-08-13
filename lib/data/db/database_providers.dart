import 'package:riverpod_annotation/riverpod_annotation.dart';

import 'app_database.dart';

part 'database_providers.g.dart';

/// The application database.
///
/// # Lifecycle and the T11 restore flow
///
/// The provider closes the database (`ref.onDispose(db.close)`) whenever it
/// is disposed, which happens either when the app shuts down or when a caller
/// invalidates it. Every repository and service provider in this app is built
/// by reading this provider, directly or transitively (see
/// `repository_providers.dart`), so invalidating [databaseProvider] tears down
/// the whole dependent provider graph: Riverpod disposes the repositories
/// first (since they depend on this provider) and only then this provider
/// itself, closing the connection.
///
/// This is the seam the Google Drive restore flow (T11) is expected to use:
/// after overwriting the local database file with the restored one, the
/// restore flow calls `ref.invalidate(databaseProvider)`. The next read
/// creates a brand new [AppDatabase] instance backed by the restored file, and
/// every widget watching a repository/service provider rebuilds against it.
/// No repository or DAO holds a `AppDatabase` reference outside of what this
/// provider hands out, so nothing can be left pointing at the closed
/// connection.
@Riverpod(keepAlive: true)
AppDatabase database(Ref ref) {
  final db = AppDatabase();
  ref.onDispose(db.close);
  return db;
}
