import 'off_credentials_store.dart';

/// Developer-provided fallback account, injected at build time with
/// `--dart-define=OFF_FALLBACK_USERNAME=... --dart-define=OFF_FALLBACK_PASSWORD=...`.
///
/// [String.fromEnvironment] is a `const` constructor evaluated at compile
/// time, so these must be top-level constants: they cannot be read from a
/// method or overridden in a test. It returns `''` — never `null` — when the
/// define is absent, which is why "configured" is defined as "both values are
/// non-empty after trimming" rather than "both values are non-null".
const String _fallbackUsername = String.fromEnvironment('OFF_FALLBACK_USERNAME');
const String _fallbackPassword = String.fromEnvironment('OFF_FALLBACK_PASSWORD');

/// Which Open Food Facts account a contribution would be sent with.
///
/// Exposed so the settings UI can tell the user whether their contributions
/// are attributed to them or to the app's shared fallback account, and so
/// tests can assert which branch was taken without inspecting credentials.
enum OffAccountKind {
  /// The user configured their own OFF account; contributions are attributed
  /// to them.
  user,

  /// No user account is configured, so contributions go through the
  /// developer's fallback account baked into this build.
  fallback,

  /// No account at all: no user credentials and no fallback compiled in.
  /// Contributions cannot be sent.
  none,
}

/// [OffCredentialsStore] decorator that falls back to a build-time developer
/// account when the user has not configured their own.
///
/// # Why a decorator and not a change to [SecureOffCredentialsStore]
///
/// Everything that consumes credentials (today [OffContributionQueue]) already
/// depends on the [OffCredentialsStore] interface and only needs a
/// possibly-null pair; making the fallback a decorator keeps those callers
/// unchanged, keeps the secure-storage implementation free of any notion of a
/// fallback, and keeps writes unambiguous: [save] and [clear] always target
/// the user's store, never the fallback, which is immutable at runtime by
/// construction.
///
/// # Degradation
///
/// When the build carries no fallback (the normal case for a build from
/// source, and for any contributor who does not have the developer account),
/// [read] behaves exactly like the wrapped store: the app degrades to the
/// previous user-only behaviour with no error and no crash.
///
/// # Empty-field guard
///
/// The settings form does not validate its fields, so saving with an empty
/// username or password persists an `OffCredentials('', '')`, which is
/// non-null and would otherwise shadow the fallback with credentials that can
/// only ever be rejected by OFF. Credentials whose username or password is
/// empty or whitespace-only are therefore treated as "no user account". Note
/// that this only affects the *decision*: a user password is never trimmed
/// before being returned, since leading or trailing spaces may be part of a
/// legitimate password.
class OffCredentialsResolver implements OffCredentialsStore {
  /// Creates a resolver decorating [_userStore].
  ///
  /// [fallback] defaults to the account compiled into this build (`null` when
  /// the `--dart-define`s are absent or blank). It is a parameter purely for
  /// testability: [String.fromEnvironment] is fixed at compile time and cannot
  /// be varied from a test, so tests inject the fallback explicitly.
  OffCredentialsResolver(this._userStore, {OffCredentials? fallback})
    : _fallback = fallback ?? buildTimeFallback();

  /// The fallback account compiled into this build, or `null` if either
  /// `--dart-define` is missing or blank.
  ///
  /// Both values are trimmed: unlike a user-typed password, these come from a
  /// build command line where stray whitespace is an accident, never intent.
  static OffCredentials? buildTimeFallback() {
    final username = _fallbackUsername.trim();
    final password = _fallbackPassword.trim();
    if (username.isEmpty || password.isEmpty) {
      return null;
    }
    return OffCredentials(username: username, password: password);
  }

  final OffCredentialsStore _userStore;
  final OffCredentials? _fallback;

  /// Whether this build carries a usable fallback account.
  bool get hasFallback => _fallback != null;

  /// Returns the user's credentials when usable, otherwise the fallback
  /// account, otherwise `null` when neither is available.
  @override
  Future<OffCredentials?> read() async =>
      await _readUserCredentials() ?? _fallback;

  /// Saves [credentials] in the user's store.
  ///
  /// Always delegates: the fallback is a build-time constant and is never
  /// written to.
  @override
  Future<void> save(OffCredentials credentials) => _userStore.save(credentials);

  /// Clears the user's stored credentials.
  ///
  /// Always delegates. Clearing does not disable the fallback: after this
  /// call [read] resolves to the fallback account again, if the build has one.
  @override
  Future<void> clear() => _userStore.clear();

  /// Which account [read] would currently resolve to.
  Future<OffAccountKind> currentAccountKind() async {
    if (await _readUserCredentials() != null) {
      return OffAccountKind.user;
    }
    return _fallback != null ? OffAccountKind.fallback : OffAccountKind.none;
  }

  /// Reads the user's credentials, mapping an unusable pair (absent, or with
  /// a blank username or password) to `null`.
  Future<OffCredentials?> _readUserCredentials() async {
    final credentials = await _userStore.read();
    if (credentials == null ||
        credentials.username.trim().isEmpty ||
        credentials.password.trim().isEmpty) {
      return null;
    }
    return credentials;
  }

  @override
  String toString() =>
      'OffCredentialsResolver(userStore: ${_userStore.runtimeType}, '
      'hasFallback: $hasFallback)';
}
