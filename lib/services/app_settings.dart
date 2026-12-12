import 'dart:convert';

import 'package:flutter/material.dart';

import 'kv_store.dart';

/// Non-secret preferences: language, theme, and the time of the last security
/// pass. Kept outside the encrypted envelope so the app can style itself before
/// the vault is unlocked.
class AppSettings {
  AppSettings({
    this.lang = 'ar',
    this.themeMode = ThemeMode.dark,
    this.lastCheck,
  });

  String lang;
  ThemeMode themeMode;
  DateTime? lastCheck;

  Map<String, dynamic> toJson() => {
    'lang': lang,
    'theme': themeMode.name,
    'lastCheck': lastCheck?.toUtc().toIso8601String(),
  };

  factory AppSettings.fromJson(Map<String, dynamic> json) => AppSettings(
    lang: (json['lang'] as String?) == 'en' ? 'en' : 'ar',
    themeMode: switch (json['theme']) {
      'light' => ThemeMode.light,
      'system' => ThemeMode.system,
      _ => ThemeMode.dark,
    },
    lastCheck: DateTime.tryParse((json['lastCheck'] as String?) ?? ''),
  );

  static Future<AppSettings> load(KeyValueStore store) async {
    final raw = await store.read(kSettingsKey);
    if (raw == null || raw.isEmpty) return AppSettings();
    try {
      return AppSettings.fromJson((jsonDecode(raw) as Map).cast<String, dynamic>());
    } catch (_) {
      return AppSettings();
    }
  }

  Future<void> save(KeyValueStore store) async {
    await store.write(kSettingsKey, jsonEncode(toJson()));
  }
}
