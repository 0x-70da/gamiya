import 'package:gamiya/features/updates/domain/app_update_info.dart';
import 'package:gamiya/l10n/generated/app_localizations.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

/// Shows the one-tap update prompt for [info] when a newer build exists.
Future<void> showAppUpdateDialog(
  BuildContext context,
  AppUpdateInfo info, {
  Future<void> Function()? onDeclined,
}) async {
  final l10n = AppLocalizations.of(context);
  final versionLabel = info.versionName ?? '${info.latestBuild}';
  await showDialog<void>(
    context: context,
    // Force an explicit choice so "Later" (which snoozes this build)
    // is the only dismissal path besides updating.
    barrierDismissible: false,
    builder: (context) => AlertDialog(
      title: Text(l10n.updateAvailableTitle),
      content: Text(l10n.updateAvailableBody(versionLabel)),
      actions: [
        TextButton(
          key: const Key('update-later'),
          onPressed: () async {
            Navigator.pop(context);
            await onDeclined?.call();
          },
          child: Text(l10n.updateLaterAction),
        ),
        FilledButton(
          key: const Key('update-now'),
          onPressed: () async {
            Navigator.pop(context);
            await launchUrl(
              Uri.parse(info.apkUrl),
              mode: LaunchMode.externalApplication,
            );
          },
          child: Text(l10n.updateNowAction),
        ),
      ],
    ),
  );
}
