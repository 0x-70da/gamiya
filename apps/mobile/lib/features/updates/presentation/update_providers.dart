import 'package:gamiya/core/config/app_config.dart';
import 'package:gamiya/features/updates/data/app_update_checker.dart';
import 'package:gamiya/features/updates/domain/app_update_info.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:shared_preferences/shared_preferences.dart';

part 'update_providers.g.dart';

/// Checks the public release manifest for a newer build (null when current
/// or when the check cannot complete).
@riverpod
Future<AppUpdateInfo?> appUpdate(Ref ref) async {
  final config = AppConfig.fromEnvironment();
  final packageInfo = await PackageInfo.fromPlatform();
  final currentBuild = int.tryParse(packageInfo.buildNumber) ?? 0;
  final checker = AppUpdateChecker(
    manifestUrl:
        '${config.supabaseUrl}/storage/v1/object/public/app-releases/version.json',
    currentBuild: currentBuild,
  );
  final info = await checker.checkForUpdate();
  if (info == null) return null;
  final prefs = await SharedPreferences.getInstance();
  if (prefs.getInt('update-declined-build') == info.latestBuild) {
    return null;
  }
  return info;
}
