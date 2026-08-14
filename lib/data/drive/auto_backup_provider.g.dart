// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'auto_backup_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Schedules a debounced Drive backup whenever the inventory changes and
/// automatic backup is enabled.
///
/// # Why the trigger is a table stream and not the write paths
///
/// The alternative is to call `schedule()` from every mutating repository
/// method. That spreads a cross-cutting concern over a dozen call sites and,
/// more importantly, silently misses any write added later — a backup feature
/// that quietly stops covering new kinds of change is worse than one that
/// visibly does not work. Watching drift's `product_items` update stream means
/// *every* write is covered by construction, including ones written after this
/// code.
///
/// The stream is a `tableUpdates` notification, not a query: it costs nothing
/// per event and carries no rows, so listening to it does not add a query to
/// the app's hot path.

@ProviderFor(autoBackupScheduler)
final autoBackupSchedulerProvider = AutoBackupSchedulerProvider._();

/// Schedules a debounced Drive backup whenever the inventory changes and
/// automatic backup is enabled.
///
/// # Why the trigger is a table stream and not the write paths
///
/// The alternative is to call `schedule()` from every mutating repository
/// method. That spreads a cross-cutting concern over a dozen call sites and,
/// more importantly, silently misses any write added later — a backup feature
/// that quietly stops covering new kinds of change is worse than one that
/// visibly does not work. Watching drift's `product_items` update stream means
/// *every* write is covered by construction, including ones written after this
/// code.
///
/// The stream is a `tableUpdates` notification, not a query: it costs nothing
/// per event and carries no rows, so listening to it does not add a query to
/// the app's hot path.

final class AutoBackupSchedulerProvider
    extends
        $FunctionalProvider<BackupScheduler, BackupScheduler, BackupScheduler>
    with $Provider<BackupScheduler> {
  /// Schedules a debounced Drive backup whenever the inventory changes and
  /// automatic backup is enabled.
  ///
  /// # Why the trigger is a table stream and not the write paths
  ///
  /// The alternative is to call `schedule()` from every mutating repository
  /// method. That spreads a cross-cutting concern over a dozen call sites and,
  /// more importantly, silently misses any write added later — a backup feature
  /// that quietly stops covering new kinds of change is worse than one that
  /// visibly does not work. Watching drift's `product_items` update stream means
  /// *every* write is covered by construction, including ones written after this
  /// code.
  ///
  /// The stream is a `tableUpdates` notification, not a query: it costs nothing
  /// per event and carries no rows, so listening to it does not add a query to
  /// the app's hot path.
  AutoBackupSchedulerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'autoBackupSchedulerProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$autoBackupSchedulerHash();

  @$internal
  @override
  $ProviderElement<BackupScheduler> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  BackupScheduler create(Ref ref) {
    return autoBackupScheduler(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(BackupScheduler value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<BackupScheduler>(value),
    );
  }
}

String _$autoBackupSchedulerHash() =>
    r'795d8a246f44935e6eab4f42abb8d35873219005';

/// Subscribes the [autoBackupScheduler] to inventory changes.
///
/// Watched once from the app shell. Kept separate from the scheduler provider
/// so that owning the timer and owning the subscription are disposed
/// independently — a rebuild of the subscription must not drop a backup that
/// is already pending.

@ProviderFor(autoBackupTrigger)
final autoBackupTriggerProvider = AutoBackupTriggerProvider._();

/// Subscribes the [autoBackupScheduler] to inventory changes.
///
/// Watched once from the app shell. Kept separate from the scheduler provider
/// so that owning the timer and owning the subscription are disposed
/// independently — a rebuild of the subscription must not drop a backup that
/// is already pending.

final class AutoBackupTriggerProvider
    extends $FunctionalProvider<AsyncValue<void>, void, FutureOr<void>>
    with $FutureModifier<void>, $FutureProvider<void> {
  /// Subscribes the [autoBackupScheduler] to inventory changes.
  ///
  /// Watched once from the app shell. Kept separate from the scheduler provider
  /// so that owning the timer and owning the subscription are disposed
  /// independently — a rebuild of the subscription must not drop a backup that
  /// is already pending.
  AutoBackupTriggerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'autoBackupTriggerProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$autoBackupTriggerHash();

  @$internal
  @override
  $FutureProviderElement<void> $createElement($ProviderPointer pointer) =>
      $FutureProviderElement(pointer);

  @override
  FutureOr<void> create(Ref ref) {
    return autoBackupTrigger(ref);
  }
}

String _$autoBackupTriggerHash() => r'07f5fc5e6a36039579b9f812784900a87c3bf838';
