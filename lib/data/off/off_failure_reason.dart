/// Why an Open Food Facts lookup failed.
///
/// Carried as [Failure.cause] (see `lib/core/result.dart`) rather than as a
/// `Failure` subclass, because [Failure] is declared `final` and cannot be
/// extended. This lets `OffLookupService` callers (T7's scan UI) branch on
/// `failure.cause` without parsing [Failure.message].
enum OffFailureReason {
  /// The barcode is not present in the Open Food Facts catalog.
  notFound,

  /// No network connectivity was available and no cached copy exists.
  offline,

  /// The request exceeded [OffClient.timeout] before completing.
  timeout,

  /// The server responded but with an error status or unexpected payload.
  serverError,

  /// The response body could not be parsed into the expected shape.
  parsing,
}
