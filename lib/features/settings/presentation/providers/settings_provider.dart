import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../../core/l10n/app_localizations.dart';

class SettingsState {
  final ThemeMode themeMode;
  final AppLanguage language;

  const SettingsState({
    this.themeMode = ThemeMode.system,
    this.language = AppLanguage.en,
  });

  SettingsState copyWith({
    ThemeMode? themeMode,
    AppLanguage? language,
  }) {
    return SettingsState(
      themeMode: themeMode ?? this.themeMode,
      language: language ?? this.language,
    );
  }
}

class SettingsNotifier extends Notifier<SettingsState> {
  static const _themeKey = 'app_theme_mode';
  static const _langKey = 'app_language';

  @override
  SettingsState build() {
    _loadFromPrefs();
    return const SettingsState();
  }

  Future<void> _loadFromPrefs() async {
    final prefs = await SharedPreferences.getInstance();
    final themeName = prefs.getString(_themeKey);
    final langCode = prefs.getString(_langKey);

    final themeMode = ThemeMode.values.firstWhere(
      (m) => m.name == themeName,
      orElse: () => ThemeMode.system,
    );
    final language = AppLanguage.fromCode(langCode);

    state = SettingsState(themeMode: themeMode, language: language);
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    state = state.copyWith(themeMode: mode);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_themeKey, mode.name);
  }

  Future<void> setLanguage(AppLanguage language) async {
    state = state.copyWith(language: language);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_langKey, language.code);
  }
}

final settingsProvider = NotifierProvider<SettingsNotifier, SettingsState>(
  SettingsNotifier.new,
);

final stringsProvider = Provider<AppStrings>((ref) {
  final language = ref.watch(settingsProvider.select((s) => s.language));
  return AppStrings(language);
});
