import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';

class SettingsState {
  final ThemeMode themeMode;
  final bool pushNotifications;
  final bool emailNotifications;
  final String language;

  const SettingsState({
    this.themeMode = ThemeMode.system,
    this.pushNotifications = true,
    this.emailNotifications = false,
    this.language = 'th',
  });

  SettingsState copyWith({
    ThemeMode? themeMode,
    bool? pushNotifications,
    bool? emailNotifications,
    String? language,
  }) {
    return SettingsState(
      themeMode: themeMode ?? this.themeMode,
      pushNotifications: pushNotifications ?? this.pushNotifications,
      emailNotifications: emailNotifications ?? this.emailNotifications,
      language: language ?? this.language,
    );
  }
}

class SettingsNotifier extends Notifier<SettingsState> {
  late Box _settingsBox;

  @override
  SettingsState build() {
    _settingsBox = Hive.box('user_settings_box');
    
    final themeStr = _settingsBox.get('themeMode', defaultValue: 'system') as String;
    final push = _settingsBox.get('pushNotifications', defaultValue: true) as bool;
    final email = _settingsBox.get('emailNotifications', defaultValue: false) as bool;
    final lang = _settingsBox.get('language', defaultValue: 'th') as String;

    ThemeMode mode;
    switch (themeStr) {
      case 'light':
        mode = ThemeMode.light;
        break;
      case 'dark':
        mode = ThemeMode.dark;
        break;
      default:
        mode = ThemeMode.system;
        break;
    }

    return SettingsState(
      themeMode: mode,
      pushNotifications: push,
      emailNotifications: email,
      language: lang,
    );
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    state = state.copyWith(themeMode: mode);
    String val = 'system';
    if (mode == ThemeMode.light) val = 'light';
    if (mode == ThemeMode.dark) val = 'dark';
    await _settingsBox.put('themeMode', val);
  }

  Future<void> setPushNotifications(bool val) async {
    state = state.copyWith(pushNotifications: val);
    await _settingsBox.put('pushNotifications', val);
  }

  Future<void> setEmailNotifications(bool val) async {
    state = state.copyWith(emailNotifications: val);
    await _settingsBox.put('emailNotifications', val);
  }

  Future<void> setLanguage(String lang) async {
    state = state.copyWith(language: lang);
    await _settingsBox.put('language', lang);
  }
}

final settingsProvider = NotifierProvider<SettingsNotifier, SettingsState>(() {
  return SettingsNotifier();
});
