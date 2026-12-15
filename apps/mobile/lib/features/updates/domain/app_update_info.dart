/// Latest-release info published to the public update manifest.
class AppUpdateInfo {
  const new({
    required this.latestBuild,
    required this.apkUrl,
    this.versionName,
  });

  factory fromJson(Map<String, dynamic> json) => AppUpdateInfo(
    latestBuild: (json['latest_build'] as num).toInt(),
    apkUrl: json['apk_url'] as String,
    versionName: json['version_name'] as String?,
  );

  final int latestBuild;
  final String apkUrl;
  final String? versionName;

  /// Whether this update is newer than the installed build.
  static bool isNewer(AppUpdateInfo info, int currentBuild) =>
      info.latestBuild > currentBuild;
}
