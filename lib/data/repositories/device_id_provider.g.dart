// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'device_id_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The stable identifier of this installation, creating the settings row if
/// necessary.
///
/// Every mutating repository stamps its writes with this id (see
/// `sync_write.dart`), so it is resolved once here and shared by every
/// repository provider rather than each of them querying
/// `AppSettingsDao.deviceId()` independently.

@ProviderFor(deviceId)
final deviceIdProvider = DeviceIdProvider._();

/// The stable identifier of this installation, creating the settings row if
/// necessary.
///
/// Every mutating repository stamps its writes with this id (see
/// `sync_write.dart`), so it is resolved once here and shared by every
/// repository provider rather than each of them querying
/// `AppSettingsDao.deviceId()` independently.

final class DeviceIdProvider
    extends $FunctionalProvider<AsyncValue<String>, String, FutureOr<String>>
    with $FutureModifier<String>, $FutureProvider<String> {
  /// The stable identifier of this installation, creating the settings row if
  /// necessary.
  ///
  /// Every mutating repository stamps its writes with this id (see
  /// `sync_write.dart`), so it is resolved once here and shared by every
  /// repository provider rather than each of them querying
  /// `AppSettingsDao.deviceId()` independently.
  DeviceIdProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'deviceIdProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$deviceIdHash();

  @$internal
  @override
  $FutureProviderElement<String> $createElement($ProviderPointer pointer) =>
      $FutureProviderElement(pointer);

  @override
  FutureOr<String> create(Ref ref) {
    return deviceId(ref);
  }
}

String _$deviceIdHash() => r'a1e91964e5a314726237f31cd3a6b00f46a6c4b2';
