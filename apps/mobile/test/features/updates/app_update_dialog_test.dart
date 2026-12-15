import 'package:flutter_test/flutter_test.dart';
import 'package:gamiya/features/updates/domain/app_update_info.dart';
import 'package:gamiya/features/updates/presentation/app_update_dialog.dart';
import 'package:gamiya/l10n/generated/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('shows the update dialog and dismisses on Later', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('en'),
        localizationsDelegates: const [
          AppLocalizations.delegate,
          ...GlobalMaterialLocalizations.delegates,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
        home: Builder(
          builder: (context) => Center(
            child: ElevatedButton(
              onPressed: () => showAppUpdateDialog(
                context,
                const AppUpdateInfo(
                  latestBuild: 99,
                  apkUrl: 'https://example.com/app.apk',
                  versionName: '0.7.0',
                ),
              ),
              child: const Text('open'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('update-now')), findsOneWidget);
    expect(find.textContaining('0.7.0'), findsOneWidget);

    await tester.tap(find.byKey(const Key('update-later')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('update-now')), findsNothing);
  });

  test('isNewer compares build numbers', () {
    const info = AppUpdateInfo(latestBuild: 10, apkUrl: 'https://x/y.apk');
    expect(AppUpdateInfo.isNewer(info, 9), isTrue);
    expect(AppUpdateInfo.isNewer(info, 10), isFalse);
    expect(AppUpdateInfo.isNewer(info, 11), isFalse);
  });

  test('isAllowedApkUrl trusts only the manifest-host releases path', () {
    const manifest =
        'https://proj.supabase.co/storage/v1/object/public/app-releases/version.json';
    expect(
      AppUpdateInfo.isAllowedApkUrl(
        'https://proj.supabase.co/storage/v1/object/public/app-releases/gamiya.apk',
        manifest,
      ),
      isTrue,
    );
    // Arbitrary external APK host.
    expect(
      AppUpdateInfo.isAllowedApkUrl(
        'https://evil.example/gamiya.apk',
        manifest,
      ),
      isFalse,
    );
    // Same host but outside the public releases path.
    expect(
      AppUpdateInfo.isAllowedApkUrl(
        'https://proj.supabase.co/storage/v1/object/public/other/gamiya.apk',
        manifest,
      ),
      isFalse,
    );
    // Same host but a non-standard port.
    expect(
      AppUpdateInfo.isAllowedApkUrl(
        'https://proj.supabase.co:8443/storage/v1/object/public/app-releases/gamiya.apk',
        manifest,
      ),
      isFalse,
    );
    // Plain HTTP to a remote host.
    expect(
      AppUpdateInfo.isAllowedApkUrl(
        'http://proj.supabase.co/storage/v1/object/public/app-releases/gamiya.apk',
        manifest,
      ),
      isFalse,
    );
    // Loopback HTTP stays allowed for dev manifests.
    expect(
      AppUpdateInfo.isAllowedApkUrl(
        'http://127.0.0.1:54321/storage/v1/object/public/app-releases/gamiya.apk',
        'http://127.0.0.1:54321/storage/v1/object/public/app-releases/version.json',
      ),
      isTrue,
    );
  });
}
