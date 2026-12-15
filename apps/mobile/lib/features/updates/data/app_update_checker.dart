import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:gamiya/features/updates/domain/app_update_info.dart';

/// Checks the public release manifest for a newer build.
///
/// The manifest lives in the public `app-releases` Supabase Storage bucket
/// (`version.json`), uploaded by the release workflow. Any failure (offline,
/// missing manifest) simply means "no update info" — never an error state.
class AppUpdateChecker {
  const new({required this.manifestUrl, required this.currentBuild});

  final String manifestUrl;
  final int currentBuild;

  Future<AppUpdateInfo?> checkForUpdate() async {
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 5);
    try {
      final request = await client.getUrl(Uri.parse(manifestUrl));
      final response = await request.close();
      if (response.statusCode != 200) {
        unawaited(response.drain<void>());
        return null;
      }
      final body = await response
          .transform(utf8.decoder)
          .timeout(const Duration(seconds: 10))
          .join();
      final decoded = jsonDecode(body);
      if (decoded is! Map<String, dynamic>) return null;
      final info = AppUpdateInfo.fromJson(decoded);
      if (!AppUpdateInfo.isAllowedApkUrl(info.apkUrl, manifestUrl)) {
        return null;
      }
      return AppUpdateInfo.isNewer(info, currentBuild) ? info : null;
    } on Object {
      return null;
    } finally {
      client.close(force: true);
    }
  }
}
