import 'dart:async';
import 'dart:io';

import 'package:gamiya/core/errors/app_error.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Converts SDK-specific exceptions into the app's sealed [AppError] types.
///
/// This is the single place that knows about Supabase/Postgres error codes, so
/// repositories only have to call it from their `catch` blocks.
AppError mapException(Object error) {
  if (error is AppError) {
    return error;
  }
  if (error is PostgrestException) {
    return _fromPostgrest(error);
  }
  if (error is FunctionException) {
    return _fromFunction(error);
  }
  if (error is AuthException) {
    return AuthError(code: error.code, cause: error);
  }
  if (error is SocketException || error is TimeoutException) {
    return NetworkError(cause: error);
  }
  if (error is FormatException) {
    return ValidationError(cause: error);
  }
  return UnexpectedError(cause: error);
}

AppError _fromPostgrest(PostgrestException error) {
  final code = error.code;
  // Postgres SQLSTATE values surfaced by PostgREST.
  return switch (code) {
    '42501' ||
    '28000' ||
    '28P01' ||
    'PGRST301' => AuthError(code: code, cause: error),
    'PGRST116' => NotFoundError(code: code, cause: error),
    // 23505 unique, 23503 FK, 23514 check, 22P02 invalid text, 22003 range.
    // P0001 is a `raise exception` from an RPC; its message is the SNAKE_CASE
    // business error code that a later MVP maps to a specific message.
    '23505' ||
    '23503' ||
    '23514' ||
    '22P02' ||
    '22003' ||
    'P0001' => ValidationError(code: error.message, cause: error),
    _ => ServerError(code: code, cause: error),
  };
}

AppError _fromFunction(FunctionException error) {
  final status = error.status;
  if (status == 0) {
    return NetworkError(cause: error);
  }
  if (status == 401 || status == 403) {
    return AuthError(cause: error);
  }
  if (status == 404) {
    return NotFoundError(cause: error);
  }
  if (status == 400 || status == 409 || status == 422) {
    // Edge Functions return {error: 'SNAKE_CASE'}; preserve it as the code.
    final details = error.details;
    final code = details is Map ? details['error'] as String? : null;
    return ValidationError(code: code, cause: error);
  }
  return ServerError(cause: error);
}
