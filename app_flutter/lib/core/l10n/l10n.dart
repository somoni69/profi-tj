import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'gen/app_localizations.dart';

export 'gen/app_localizations.dart';

extension L10nX on BuildContext {
  AppL10n get l10n => AppL10n.of(this);
}

/// MaterialLocalizations не поддерживает 'tg' — fallback на ru.
class TgFallbackMaterialDelegate extends LocalizationsDelegate<MaterialLocalizations> {
  const TgFallbackMaterialDelegate();

  @override
  bool isSupported(Locale locale) => locale.languageCode == 'tg';

  @override
  Future<MaterialLocalizations> load(Locale locale) =>
      GlobalMaterialLocalizations.delegate.load(const Locale('ru'));

  @override
  bool shouldReload(TgFallbackMaterialDelegate old) => false;
}

class TgFallbackWidgetsDelegate extends LocalizationsDelegate<WidgetsLocalizations> {
  const TgFallbackWidgetsDelegate();

  @override
  bool isSupported(Locale locale) => locale.languageCode == 'tg';

  @override
  Future<WidgetsLocalizations> load(Locale locale) =>
      GlobalWidgetsLocalizations.delegate.load(const Locale('ru'));

  @override
  bool shouldReload(TgFallbackWidgetsDelegate old) => false;
}

class TgFallbackCupertinoDelegate extends LocalizationsDelegate<CupertinoLocalizations> {
  const TgFallbackCupertinoDelegate();

  @override
  bool isSupported(Locale locale) => locale.languageCode == 'tg';

  @override
  Future<CupertinoLocalizations> load(Locale locale) =>
      GlobalCupertinoLocalizations.delegate.load(const Locale('ru'));

  @override
  bool shouldReload(TgFallbackCupertinoDelegate old) => false;
}

const appLocalizationsDelegates = <LocalizationsDelegate<dynamic>>[
  AppL10n.delegate,
  GlobalMaterialLocalizations.delegate,
  GlobalWidgetsLocalizations.delegate,
  GlobalCupertinoLocalizations.delegate,
  TgFallbackMaterialDelegate(),
  TgFallbackWidgetsDelegate(),
  TgFallbackCupertinoDelegate(),
];