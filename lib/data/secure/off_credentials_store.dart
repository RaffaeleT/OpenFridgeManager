import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'off_credentials_store.g.dart';

/// Open Food Facts credentials, kept together so a caller cannot read the
/// username without the password (or vice versa) and end up with a
/// half-updated pair.
class OffCredentials {
  /// Creates an immutable credentials pair.
  const OffCredentials({required this.username, required this.password});

  /// The OFF account username.
  final String username;

  /// The OFF account password.
  ///
  /// Never log this value; never render it un-obscured in the UI.
  final String password;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is OffCredentials &&
          other.username == username &&
          other.password == password);

  @override
  int get hashCode => Object.hash(username, password);

  @override
  String toString() =>
      'OffCredentials(username: $username, password: <redacted>)';
}

/// Persists the Open Food Facts account credentials outside of the app
/// database, so they never end up in a SQLite file, a Drive backup, or a log.
///
/// This is the abstraction T12 (Open Food Facts contribution) is expected to
/// read from when it submits data on the user's behalf; it does not perform
/// any network call itself. Implementations must never log [OffCredentials].
abstract interface class OffCredentialsStore {
  /// Returns the stored credentials, or `null` if none have been saved.
  Future<OffCredentials?> read();

  /// Saves [credentials], replacing any previously stored value.
  Future<void> save(OffCredentials credentials);

  /// Removes any stored credentials.
  Future<void> clear();
}

/// [OffCredentialsStore] backed by `flutter_secure_storage` (Android Keystore
/// / iOS Keychain).
class SecureOffCredentialsStore implements OffCredentialsStore {
  /// Creates a store backed by [_storage], or the default
  /// [FlutterSecureStorage] instance when omitted.
  SecureOffCredentialsStore({FlutterSecureStorage? storage})
    : _storage = storage ?? const FlutterSecureStorage();

  static const _usernameKey = 'off_credentials_username';
  static const _passwordKey = 'off_credentials_password';

  final FlutterSecureStorage _storage;

  @override
  Future<OffCredentials?> read() async {
    final username = await _storage.read(key: _usernameKey);
    final password = await _storage.read(key: _passwordKey);
    if (username == null || password == null) {
      return null;
    }
    return OffCredentials(username: username, password: password);
  }

  @override
  Future<void> save(OffCredentials credentials) async {
    await _storage.write(key: _usernameKey, value: credentials.username);
    await _storage.write(key: _passwordKey, value: credentials.password);
  }

  @override
  Future<void> clear() async {
    await _storage.delete(key: _usernameKey);
    await _storage.delete(key: _passwordKey);
  }
}

/// The [OffCredentialsStore] used by the app.
///
/// Overridden in widget/unit tests with a fake so that no test touches the
/// real keystore.
@Riverpod(keepAlive: true)
OffCredentialsStore offCredentialsStore(Ref ref) => SecureOffCredentialsStore();
