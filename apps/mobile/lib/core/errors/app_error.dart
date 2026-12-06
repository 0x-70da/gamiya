/// Broad categories used by the UI to choose a localized message.
enum AppErrorKind { network, auth, validation, notFound, server, unknown }

/// Base type for every failure surfaced by repositories.
///
/// Repositories convert SDK-specific exceptions (Postgrest, Auth, Edge
/// Functions, sockets) into one of the sealed subtypes with `mapException`.
/// The UI never renders [cause]; it renders the localized
/// message for [kind] and, when present, can map [code] to a specific backend
/// error code.
sealed class AppError implements Exception {
  const new({this.code, this.cause});

  /// Stable backend error code (for example a SNAKE_CASE RPC code), if known.
  final String? code;

  /// Original exception, kept for debug logging. Never shown to users.
  final Object? cause;

  /// UI category of this error.
  AppErrorKind get kind;

  @override
  String toString() => 'AppError($kind, code: $code, cause: $cause)';
}

/// A network, socket or timeout failure.
final class NetworkError extends AppError {
  const new({super.cause});

  @override
  AppErrorKind get kind => AppErrorKind.network;
}

/// The caller is not authenticated or not allowed to perform the action.
final class AuthError extends AppError {
  const new({super.code, super.cause});

  @override
  AppErrorKind get kind => AppErrorKind.auth;
}

/// Input rejected by the backend or unparsable on the client.
final class ValidationError extends AppError {
  const new({super.code, super.cause});

  @override
  AppErrorKind get kind => AppErrorKind.validation;
}

/// The requested row or route does not exist.
final class NotFoundError extends AppError {
  const new({super.code, super.cause});

  @override
  AppErrorKind get kind => AppErrorKind.notFound;
}

/// The backend failed unexpectedly.
final class ServerError extends AppError {
  const new({super.code, super.cause});

  @override
  AppErrorKind get kind => AppErrorKind.server;
}

/// Anything the client cannot classify.
final class UnexpectedError extends AppError {
  const new({super.cause});

  @override
  AppErrorKind get kind => AppErrorKind.unknown;
}
