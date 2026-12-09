import 'package:flutter_test/flutter_test.dart';
import 'package:gamiya/core/theme/theme_preference_provider.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('persists theme mode across repository instances', () async {
    SharedPreferences.setMockInitialValues({});
    final repository = SharedPreferencesThemePreferenceRepository();

    expect(await repository.load(), ThemeMode.system);
    await repository.save(ThemeMode.dark);

    expect(
      await SharedPreferencesThemePreferenceRepository().load(),
      ThemeMode.dark,
    );
  });
}
