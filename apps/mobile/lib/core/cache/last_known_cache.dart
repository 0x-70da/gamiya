import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

/// Tiny JSON cache over SharedPreferences used to keep last-known read
/// state available when the network fails (offline resilience).
class LastKnownCache {
  const new();

  Future<void> put(String key, Object? value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(key, jsonEncode(value));
  }

  Future<Object?> get(String key) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(key);
    if (raw == null) return null;
    try {
      return jsonDecode(raw);
    } on Object {
      return null;
    }
  }

  /// Removes every entry written through this cache (used on sign-out so a
  /// different account on the same device never sees cached rows).
  Future<void> clear() async {
    final prefs = await SharedPreferences.getInstance();
    for (final key in prefs.getKeys()) {
      if (key.startsWith('gamiya-cache:')) {
        await prefs.remove(key);
      }
    }
  }
}
