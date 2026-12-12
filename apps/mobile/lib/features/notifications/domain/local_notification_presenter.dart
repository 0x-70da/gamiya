/// Presents a foreground push message as a local notification.
abstract interface class LocalNotificationPresenter {
  Future<void> present({
    required int id,
    required String title,
    required String body,
    String? payload,
  });
}
