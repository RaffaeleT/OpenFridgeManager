// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'sync_scheduler_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The app's [SyncScheduler].
///
/// It does not depend on the database: it survives a restore, and reads the
/// engine of the moment on every cycle.

@ProviderFor(syncScheduler)
final syncSchedulerProvider = SyncSchedulerProvider._();

/// The app's [SyncScheduler].
///
/// It does not depend on the database: it survives a restore, and reads the
/// engine of the moment on every cycle.

final class SyncSchedulerProvider
    extends $FunctionalProvider<SyncScheduler, SyncScheduler, SyncScheduler>
    with $Provider<SyncScheduler> {
  /// The app's [SyncScheduler].
  ///
  /// It does not depend on the database: it survives a restore, and reads the
  /// engine of the moment on every cycle.
  SyncSchedulerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'syncSchedulerProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$syncSchedulerHash();

  @$internal
  @override
  $ProviderElement<SyncScheduler> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  SyncScheduler create(Ref ref) {
    return syncScheduler(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(SyncScheduler value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<SyncScheduler>(value),
    );
  }
}

String _$syncSchedulerHash() => r'054c0dffde6856f677fa778cb7685603b538cb95';

/// Tells the [syncScheduler] about inventory changes.
///
/// Watched once from the app shell, like `autoBackupTrigger`, and listening to
/// the same four tables. A remote apply notifies them too: the cycle it
/// schedules stops at the change counter, with no network (ADR-11, D4).
/// `sync_state` and `app_settings` are excluded, so neither a cycle nor a
/// backup schedules another cycle.

@ProviderFor(syncChangeListener)
final syncChangeListenerProvider = SyncChangeListenerProvider._();

/// Tells the [syncScheduler] about inventory changes.
///
/// Watched once from the app shell, like `autoBackupTrigger`, and listening to
/// the same four tables. A remote apply notifies them too: the cycle it
/// schedules stops at the change counter, with no network (ADR-11, D4).
/// `sync_state` and `app_settings` are excluded, so neither a cycle nor a
/// backup schedules another cycle.

final class SyncChangeListenerProvider
    extends $FunctionalProvider<void, void, void>
    with $Provider<void> {
  /// Tells the [syncScheduler] about inventory changes.
  ///
  /// Watched once from the app shell, like `autoBackupTrigger`, and listening to
  /// the same four tables. A remote apply notifies them too: the cycle it
  /// schedules stops at the change counter, with no network (ADR-11, D4).
  /// `sync_state` and `app_settings` are excluded, so neither a cycle nor a
  /// backup schedules another cycle.
  SyncChangeListenerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'syncChangeListenerProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$syncChangeListenerHash();

  @$internal
  @override
  $ProviderElement<void> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  void create(Ref ref) {
    return syncChangeListener(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(void value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<void>(value),
    );
  }
}

String _$syncChangeListenerHash() =>
    r'ca4435ba0365cbd105f262fc087761d486ec32e8';
