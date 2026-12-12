/// A foreground FCM message with its display copy and data payload.
class ForegroundMessage {
  const new({required this.data, this.title, this.body});

  final Map<String, dynamic> data;
  final String? title;
  final String? body;
}
