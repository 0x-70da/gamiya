import 'package:gamiya/core/router/app_router.dart';
import 'package:gamiya/core/theme/app_theme.dart';
import 'package:gamiya/l10n/generated/app_localizations.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// Root widget of the Gamiya app.
///
/// Arabic is the product default in MVP 0. [locale] exists so widget tests can
/// render the English (LTR) variant as well; a persisted user preference is
/// added in MVP 1.
class GamiyaApp extends StatefulWidget {
  const new({super.key, this.locale});

  /// Overrides the default Arabic locale (used by tests).
  final Locale? locale;

  @override
  State<GamiyaApp> createState() => _GamiyaAppState();
}

class _GamiyaAppState extends State<GamiyaApp> {
  late final GoRouter _router = createAppRouter();

  @override
  void dispose() {
    _router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      onGenerateTitle: (context) => AppLocalizations.of(context).appName,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      locale: widget.locale ?? const Locale('ar'),
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        // Material/Cupertino/Widgets delegates matching `package:material_ui`.
        ...GlobalMaterialLocalizations.delegates,
      ],
      routerConfig: _router,
      debugShowCheckedModeBanner: false,
    );
  }
}
