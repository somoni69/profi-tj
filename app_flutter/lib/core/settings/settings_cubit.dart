import 'package:equatable/equatable.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../network/session_events.dart';

class SettingsState extends Equatable {
  const SettingsState({
    this.locale = const Locale('ru'),
    this.themeMode = ThemeMode.light,
    this.onboardingDone = false,
  });

  final Locale locale;
  final ThemeMode themeMode;
  final bool onboardingDone;

  SettingsState copyWith({Locale? locale, ThemeMode? themeMode, bool? onboardingDone}) =>
      SettingsState(
        locale: locale ?? this.locale,
        themeMode: themeMode ?? this.themeMode,
        onboardingDone: onboardingDone ?? this.onboardingDone,
      );

  @override
  List<Object?> get props => [locale, themeMode, onboardingDone];
}

/// Язык (ru|tg), тема и флаг онбординга. Сохраняются в shared_preferences.
class SettingsCubit extends Cubit<SettingsState> {
  SettingsCubit(this._prefs, this._localeProvider) : super(const SettingsState());

  static const _localeKey = 'settings_locale';
  static const _themeKey = 'settings_theme';
  static const _onboardingKey = 'onboarding_done';

  final SharedPreferences _prefs;
  final LocaleProvider _localeProvider;

  void load() {
    final localeCode = _prefs.getString(_localeKey) ?? 'ru';
    final themeName = _prefs.getString(_themeKey) ?? 'light';
    _localeProvider.locale = localeCode;
    emit(SettingsState(
      locale: Locale(localeCode),
      themeMode: ThemeMode.values.firstWhere(
        (m) => m.name == themeName,
        orElse: () => ThemeMode.light,
      ),
      onboardingDone: _prefs.getBool(_onboardingKey) ?? false,
    ));
  }

  Future<void> setLocale(String code) async {
    await _prefs.setString(_localeKey, code);
    if (isClosed) return;
    _localeProvider.locale = code;
    emit(state.copyWith(locale: Locale(code)));
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    await _prefs.setString(_themeKey, mode.name);
    if (isClosed) return;
    emit(state.copyWith(themeMode: mode));
  }

  Future<void> completeOnboarding() async {
    await _prefs.setBool(_onboardingKey, true);
    if (isClosed) return;
    emit(state.copyWith(onboardingDone: true));
  }
}