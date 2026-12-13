/// A lightweight, dependency-free result type for operations that can fail.
///
/// Use [Result.success] to wrap a successful value and [Result.failure] to
/// wrap a [Failure]. Consumers should exhaustively switch over the sealed
/// hierarchy ([Success] / [FailureResult]) to handle both cases.
sealed class Result<T> {
  const Result();

  /// Creates a successful [Result] wrapping [value].
  const factory Result.success(T value) = Success<T>;

  /// Creates a failed [Result] wrapping [failure].
  const factory Result.failure(Failure failure) = FailureResult<T>;

  /// Whether this result represents a success.
  bool get isSuccess => this is Success<T>;

  /// Whether this result represents a failure.
  bool get isFailure => this is FailureResult<T>;

  /// Returns the success value, or `null` if this is a failure.
  T? get valueOrNull => switch (this) {
    Success<T>(:final value) => value,
    FailureResult<T>() => null,
  };

  /// Returns the [Failure], or `null` if this is a success.
  Failure? get failureOrNull => switch (this) {
    Success<T>() => null,
    FailureResult<T>(:final failure) => failure,
  };

  /// Transforms the success value using [transform], leaving a failure
  /// untouched.
  Result<R> map<R>(R Function(T value) transform) => switch (this) {
    Success<T>(:final value) => Result<R>.success(transform(value)),
    FailureResult<T>(:final failure) => Result<R>.failure(failure),
  };
}

/// A successful [Result] wrapping [value].
final class Success<T> extends Result<T> {
  const Success(this.value);

  /// The wrapped success value.
  final T value;

  @override
  bool operator ==(Object other) =>
      identical(this, other) || (other is Success<T> && other.value == value);

  @override
  int get hashCode => Object.hash(runtimeType, value);

  @override
  String toString() => 'Success<$T>($value)';
}

/// A failed [Result] wrapping a [Failure].
final class FailureResult<T> extends Result<T> {
  const FailureResult(this.failure);

  /// The wrapped failure details.
  final Failure failure;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is FailureResult<T> && other.failure == failure);

  @override
  int get hashCode => Object.hash(runtimeType, failure);

  @override
  String toString() => 'FailureResult<$T>($failure)';
}

/// Describes why an operation failed.
final class Failure {
  const Failure(this.message, {this.cause, this.details});

  /// A human-readable (or loggable) description of what went wrong.
  final String message;

  /// The underlying exception/error that caused this failure, if any.
  final Object? cause;

  /// Structured diagnostic data that goes with [cause], if any.
  final Object? details;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Failure &&
          other.message == message &&
          other.cause == cause &&
          other.details == details);

  @override
  int get hashCode => Object.hash(message, cause, details);

  @override
  String toString() =>
      cause == null ? 'Failure($message)' : 'Failure($message, cause: $cause)';
}
