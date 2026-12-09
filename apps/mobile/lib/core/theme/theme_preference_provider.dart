import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

final themePreferenceRepositoryProvider = Provider<ThemePreferenceRepository>(
  (ref) => SharedPreferencesThemePreferenceRepository(),
);

final themePreferenceProvider =
    AsyncNotifierProvider<ThemePreferenceController, ThemeMode>(
      ThemePreferenceController.new,
    );

abstract interface class ThemePreferenceRepository {
  Future<ThemeMode> load();

  Future<void> save(ThemeMode mode);
}

class SharedPreferencesThemePreferenceRepository
    implements ThemePreferenceRepository {
  static const _key = 'theme_mode';

  @override
  Future<ThemeMode> load() async {
    final preferences = await SharedPreferences.getInstance();
    return switch (preferences.getString(_key)) {
      'light' => ThemeMode.light,
      'dark' => ThemeMode.dark,
      _ => ThemeMode.system,
    };
  }

  @override
  Future<void> save(ThemeMode mode) async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.setString(_key, mode.name);
  }
}

class ThemePreferenceController extends AsyncNotifier<ThemeMode> {
  @override
  Future<ThemeMode> build() =>
      ref.watch(themePreferenceRepositoryProvider).load();

  Future<void> setMode(ThemeMode mode) async {
    await ref.read(themePreferenceRepositoryProvider).save(mode);
    state = AsyncData(mode);
  }
}
