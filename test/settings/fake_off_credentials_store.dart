import 'package:open_fridge_manager/data/secure/off_credentials_store.dart';

/// In-memory [OffCredentialsStore] for tests.
///
/// Never touches the platform keystore, so widget/unit tests can override
/// [offCredentialsStoreProvider] with this instead of the real
/// `flutter_secure_storage`-backed implementation.
class FakeOffCredentialsStore implements OffCredentialsStore {
  OffCredentials? _stored;

  @override
  Future<OffCredentials?> read() async => _stored;

  @override
  Future<void> save(OffCredentials credentials) async {
    _stored = credentials;
  }

  @override
  Future<void> clear() async {
    _stored = null;
  }
}
