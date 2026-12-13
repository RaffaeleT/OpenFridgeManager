/// The seam between the sync engine and the place the shared pantry file
/// lives (ADR-11, D3).
///
/// The engine needs four operations on **one file with a stable id** and
/// nothing else: the design deliberately does not assume a conditional
/// (compare-and-swap) update, so an upload simply overwrites whatever is
/// there, and concurrent writers are reconciled by the state-based merge
/// itself (D3, "Scritture concorrenti"). `DriveSyncTransport` implements this
/// over the Drive API; tests of the engine use an in-memory fake with the
/// same overwrite semantics.
///
/// # Versions
///
/// A version is an opaque string that changes on every write and is only
/// ever compared for equality (Drive's `File.version`, an int64 serialized as
/// a string). It must reflect *every* modification of the file, including
/// those made by other accounts.
///
/// # Errors
///
/// Every operation reports failures as [SyncTransportException] with a
/// [SyncTransportFailure] kind; the engine never sees transport-specific
/// errors. A transport must never open an interactive prompt: like the
/// automatic backup, a sync cycle runs without the user's attention and
/// reports [SyncTransportFailure.authorizationRequired] instead (ADR-11, D1).
abstract interface class SyncTransport {
  /// Returns the current version of the file [fileId].
  Future<String> fetchVersion(String fileId);

  /// Returns the content of the file [fileId], UTF-8 decoded.
  ///
  /// The engine brackets this call between two [fetchVersion] calls to tell
  /// which version it read (ADR-11, D3 step 3); a transport may therefore
  /// read the media without asking for metadata.
  Future<String> download(String fileId);

  /// Replaces the content of the file [fileId] with [content] and returns the
  /// version the file has *after* this write.
  ///
  /// Unconditional: whatever was written since the caller last read the file
  /// is overwritten.
  Future<String> upload(String fileId, String content);

  /// Creates a new pantry file holding [content] and returns its id and
  /// version (ADR-11, D6 "Creare").
  Future<({String fileId, String version})> create(String content);
}

/// Why a [SyncTransport] operation failed.
enum SyncTransportFailure {
  /// The file does not exist for this account anymore: deleted (trashed) by
  /// its owner, or never shared with it. Sync pauses; local data are kept
  /// (ADR-11, D6).
  notFound,

  /// The account can no longer read or write the file: membership revoked
  /// (ADR-11, D6 "Rimuovere un membro"). Sync pauses; local data are kept.
  accessDenied,

  /// No valid authorization can be obtained without user interaction. The
  /// UI asks the user to reconnect; nothing is retried with a prompt.
  authorizationRequired,

  /// Transient: no connectivity, timeout, server error, rate limit. The next
  /// cycle retries.
  network,

  /// Anything else.
  unexpected,
}

/// The HTTP answer behind a failure, reduced to what may be shown to the user
/// as a technical detail: never a token, a header or a body.
class SyncHttpError {
  /// Creates a description.
  const SyncHttpError(this.statusCode, [this.reasons = const <String>{}]);

  /// HTTP status.
  final int statusCode;

  /// The server's `reason`s.
  final Set<String> reasons;
}

/// A failed [SyncTransport] operation.
class SyncTransportException implements Exception {
  /// Creates a failure of [kind].
  const SyncTransportException(this.kind, [this.message = '', this.http]);

  /// What went wrong, as far as the engine is concerned.
  final SyncTransportFailure kind;

  /// Diagnostic detail, never shown to the user as is.
  final String message;

  /// The HTTP answer, when there was one.
  final SyncHttpError? http;

  @override
  String toString() => 'SyncTransportException(${kind.name}): $message';
}
