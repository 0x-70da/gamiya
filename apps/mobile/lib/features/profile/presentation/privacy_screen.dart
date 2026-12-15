import 'package:gamiya/core/config/app_config.dart';
import 'package:gamiya/l10n/generated/app_localizations.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

/// Bundled privacy summary with an optional link to the hosted policy.
class PrivacyScreen extends StatelessWidget {
  const new({super.key, this.policyUrl});

  /// Overrides the compile-time `PRIVACY_POLICY_URL` when provided.
  final String? policyUrl;

  String get _effectiveUrl {
    if (policyUrl != null) return policyUrl!;
    try {
      return AppConfig.fromEnvironment().privacyPolicyUrl;
    } on Object {
      return '';
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final url = _effectiveUrl;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.privacyTitle)),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Icon(
                Icons.shield_outlined,
                size: 56,
                color: theme.colorScheme.primary,
              ),
              const SizedBox(height: 16),
              Text(
                l10n.privacySummaryTitle,
                style: theme.textTheme.titleLarge,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 12),
              Text(l10n.privacySummaryBody, textAlign: TextAlign.start),
              if (url.isNotEmpty) ...[
                const SizedBox(height: 24),
                OutlinedButton.icon(
                  key: const Key('privacy-open-url'),
                  onPressed: () => launchUrl(
                    Uri.parse(url),
                    mode: LaunchMode.externalApplication,
                  ),
                  icon: const Icon(Icons.open_in_new),
                  label: Text(l10n.privacyTitle),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
