/// Presents a foreground push message as a local notification.
abstract interface class LocalNotificationPresenter {
  /// Initializes the plugin, creates the Android channel eagerly, and
  /// registers the tap handler receiving the payload passed to [present].
  Future<void> initialize(void Function(String? payload) onTap);

  Future<void> present({
    required int id,
    required String title,
    required String body,
    String? payload,
  });
}
