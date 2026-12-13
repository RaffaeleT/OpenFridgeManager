// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'sharing_providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// This device's pantry membership, from the database only (no Google call).

@ProviderFor(syncMembership)
final syncMembershipProvider = SyncMembershipProvider._();

/// This device's pantry membership, from the database only (no Google call).

final class SyncMembershipProvider
    extends
        $FunctionalProvider<
          AsyncValue<SyncMembership?>,
          SyncMembership?,
          Stream<SyncMembership?>
        >
    with $FutureModifier<SyncMembership?>, $StreamProvider<SyncMembership?> {
  /// This device's pantry membership, from the database only (no Google call).
  SyncMembershipProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'syncMembershipProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$syncMembershipHash();

  @$internal
  @override
  $StreamProviderElement<SyncMembership?> $createElement(
    $ProviderPointer pointer,
  ) => $StreamProviderElement(pointer);

  @override
  Stream<SyncMembership?> create(Ref ref) {
    return syncMembership(ref);
  }
}

String _$syncMembershipHash() => r'07ecce235a1db95222d663f5d0098cc890488b2d';

/// The [SyncStatus] of the current engine.

@ProviderFor(SharingSyncStatus)
final sharingSyncStatusProvider = SharingSyncStatusProvider._();

/// The [SyncStatus] of the current engine.
final class SharingSyncStatusProvider
    extends $NotifierProvider<SharingSyncStatus, SyncStatus> {
  /// The [SyncStatus] of the current engine.
  SharingSyncStatusProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'sharingSyncStatusProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$sharingSyncStatusHash();

  @$internal
  @override
  SharingSyncStatus create() => SharingSyncStatus();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(SyncStatus value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<SyncStatus>(value),
    );
  }
}

String _$sharingSyncStatusHash() => r'ebdf87339d5ae532e176d5144d1dd82bced69a9c';

/// The [SyncStatus] of the current engine.

abstract class _$SharingSyncStatus extends $Notifier<SyncStatus> {
  SyncStatus build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<SyncStatus, SyncStatus>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<SyncStatus, SyncStatus>,
              SyncStatus,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// The pantry file as Drive describes it, to tell the owner from a member.
/// Watched only for a member.

@ProviderFor(pantryFile)
final pantryFileProvider = PantryFileFamily._();

/// The pantry file as Drive describes it, to tell the owner from a member.
/// Watched only for a member.

final class PantryFileProvider
    extends
        $FunctionalProvider<
          AsyncValue<DrivePantryFile>,
          DrivePantryFile,
          FutureOr<DrivePantryFile>
        >
    with $FutureModifier<DrivePantryFile>, $FutureProvider<DrivePantryFile> {
  /// The pantry file as Drive describes it, to tell the owner from a member.
  /// Watched only for a member.
  PantryFileProvider._({
    required PantryFileFamily super.from,
    required String super.argument,
  }) : super(
         retry: _noRetry,
         name: r'pantryFileProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$pantryFileHash();

  @override
  String toString() {
    return r'pantryFileProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $FutureProviderElement<DrivePantryFile> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<DrivePantryFile> create(Ref ref) {
    final argument = this.argument as String;
    return pantryFile(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is PantryFileProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$pantryFileHash() => r'1929b676ec670c962cd99550462076ad251a531a';

/// The pantry file as Drive describes it, to tell the owner from a member.
/// Watched only for a member.

final class PantryFileFamily extends $Family
    with $FunctionalFamilyOverride<FutureOr<DrivePantryFile>, String> {
  PantryFileFamily._()
    : super(
        retry: _noRetry,
        name: r'pantryFileProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// The pantry file as Drive describes it, to tell the owner from a member.
  /// Watched only for a member.

  PantryFileProvider call(String fileId) =>
      PantryFileProvider._(argument: fileId, from: this);

  @override
  String toString() => r'pantryFileProvider';
}

/// Who has access to the pantry. Watched only for the owner.

@ProviderFor(pantryMembers)
final pantryMembersProvider = PantryMembersFamily._();

/// Who has access to the pantry. Watched only for the owner.

final class PantryMembersProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<DrivePantryMember>>,
          List<DrivePantryMember>,
          FutureOr<List<DrivePantryMember>>
        >
    with
        $FutureModifier<List<DrivePantryMember>>,
        $FutureProvider<List<DrivePantryMember>> {
  /// Who has access to the pantry. Watched only for the owner.
  PantryMembersProvider._({
    required PantryMembersFamily super.from,
    required String super.argument,
  }) : super(
         retry: _noRetry,
         name: r'pantryMembersProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$pantryMembersHash();

  @override
  String toString() {
    return r'pantryMembersProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $FutureProviderElement<List<DrivePantryMember>> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<List<DrivePantryMember>> create(Ref ref) {
    final argument = this.argument as String;
    return pantryMembers(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is PantryMembersProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$pantryMembersHash() => r'ee4a9d50f2cdd7915cc146985842e8a44d20b045';

/// Who has access to the pantry. Watched only for the owner.

final class PantryMembersFamily extends $Family
    with $FunctionalFamilyOverride<FutureOr<List<DrivePantryMember>>, String> {
  PantryMembersFamily._()
    : super(
        retry: _noRetry,
        name: r'pantryMembersProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// Who has access to the pantry. Watched only for the owner.

  PantryMembersProvider call(String fileId) =>
      PantryMembersProvider._(argument: fileId, from: this);

  @override
  String toString() => r'pantryMembersProvider';
}
