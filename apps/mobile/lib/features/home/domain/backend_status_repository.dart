/// Reads the backend healthcheck used by the placeholder home screen.
abstract interface class BackendStatusRepository {
  /// Calls the `ping` RPC and completes when the backend is reachable.
  ///
  /// Throws an `AppError` subtype when the call fails.
  Future<void> ping();
}
