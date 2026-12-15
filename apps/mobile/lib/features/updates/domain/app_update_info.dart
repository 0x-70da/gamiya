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

  /// Whether [apkUrl] is a trustworthy download URL for [manifestUrl]:
  /// same host as the manifest, under the public releases path, over HTTPS
  /// (plain HTTP only for loopback dev manifests).
  static bool isAllowedApkUrl(String apkUrl, String manifestUrl) {
    final apk = Uri.tryParse(apkUrl);
    final manifest = Uri.tryParse(manifestUrl);
    if (apk == null || manifest == null) return false;
    if (apk.host != manifest.host || apk.port != manifest.port) return false;
    if (!apk.path.startsWith('/storage/v1/object/public/app-releases/')) {
      return false;
    }
    if (apk.scheme == 'https') return true;
    const loopback = {'localhost', '127.0.0.1'};
    return apk.scheme == 'http' && loopback.contains(apk.host);
  }
}
