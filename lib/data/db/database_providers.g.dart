// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'database_providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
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

@ProviderFor(database)
final databaseProvider = DatabaseProvider._();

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

final class DatabaseProvider
    extends $FunctionalProvider<AppDatabase, AppDatabase, AppDatabase>
    with $Provider<AppDatabase> {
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
  DatabaseProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'databaseProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$databaseHash();

  @$internal
  @override
  $ProviderElement<AppDatabase> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  AppDatabase create(Ref ref) {
    return database(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(AppDatabase value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<AppDatabase>(value),
    );
  }
}

String _$databaseHash() => r'0fe56aaf5bde72ce9021e425b918c495557124c1';
