/// Why an Open Food Facts contribution attempt failed.
///
/// Carried as [Failure.cause] (see `lib/core/result.dart`), separate from
/// [OffFailureReason] (lookup failures, T6) because the two failure spaces do
/// not overlap cleanly: contribution failures need a `transient` vs
/// `permanent` split so [OffContributionQueue] knows whether a retry can ever
/// succeed, which lookup failures never needed.
enum OffContributionFailureReason {
  /// No network connectivity. Transient: retry later.
  offline,

  /// The request exceeded the client timeout. Transient: retry later.
  timeout,

  /// The server responded with a 5xx / otherwise unexpected server-side
  /// error. Transient: retry later.
  serverError,

  /// The account credentials were rejected by Open Food Facts (wrong
  /// username/password). Permanent from the queue's point of view: retrying
  /// the same credentials will not help; the user must fix them in Settings.
  unauthorized,

  /// Open Food Facts rejected the payload itself (e.g. malformed data).
  /// Permanent: retrying the same payload will not help.
  rejected;

  /// Whether retrying the same contribution later has a chance of
  /// succeeding.
  bool get isTransient => switch (this) {
    OffContributionFailureReason.offline => true,
    OffContributionFailureReason.timeout => true,
    OffContributionFailureReason.serverError => true,
    OffContributionFailureReason.unauthorized => false,
    OffContributionFailureReason.rejected => false,
  };
}
