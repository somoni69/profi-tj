import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'gen/app_localizations.dart';

export 'gen/app_localizations.dart';

extension L10nX on BuildContext {
  AppL10n get l10n => AppL10n.of(this);
}

/// Строки самого Flutter: их читает TalkBack и показывает календарь.
///
/// Для ru поправлена «Маска» — так называлась область вокруг шторки. Для tg
/// своих строк у Flutter нет: основа русская, а то, что видно и слышно в
/// приложении, переведено.
class TgFallbackMaterialDelegate extends LocalizationsDelegate<MaterialLocalizations> {
  const TgFallbackMaterialDelegate();

  @override
  bool isSupported(Locale locale) =>
      const ['ru', 'tg'].contains(locale.languageCode);

  @override
  Future<MaterialLocalizations> load(Locale locale) =>
      // Сначала штатная загрузка: она готовит форматы дат.
      GlobalMaterialLocalizations.delegate
          .load(const Locale('ru'))
          .then(
            (_) => locale.languageCode == 'tg'
                ? _TgMaterialLocalizations()
                : _RuMaterialLocalizations(),
          );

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

class _RuMaterialLocalizations extends MaterialLocalizationRu {
  _RuMaterialLocalizations()
    : super(
        fullYearFormat: intl.DateFormat.y('ru'),
        compactDateFormat: intl.DateFormat.yMd('ru'),
        shortDateFormat: intl.DateFormat.yMMMd('ru'),
        mediumDateFormat: intl.DateFormat.MMMEd('ru'),
        longDateFormat: intl.DateFormat.yMMMMEEEEd('ru'),
        yearMonthFormat: intl.DateFormat.yMMMM('ru'),
        shortMonthDayFormat: intl.DateFormat.MMMd('ru'),
        decimalFormat: intl.NumberFormat.decimalPattern('ru'),
        twoDigitZeroPaddedFormat: intl.NumberFormat('00', 'ru'),
      );

  @override
  String get scrimLabel => modalBarrierDismissLabel;

  @override
  String scrimOnTapHint(String modalRouteContentName) =>
      modalBarrierDismissLabel;
}

class _TgMaterialLocalizations extends _RuMaterialLocalizations {
  static const _months = [
    'январ', 'феврал', 'март', 'апрел', 'май', 'июн', //
    'июл', 'август', 'сентябр', 'октябр', 'ноябр', 'декабр',
  ];

  /// С понедельника, как [DateTime.weekday].
  static const _weekdays = [
    'душанбе', 'сешанбе', 'чоршанбе', 'панҷшанбе', //
    'ҷумъа', 'шанбе', 'якшанбе',
  ];

  @override
  String formatMonthYear(DateTime date) =>
      '${_months[date.month - 1]} ${date.year}';

  @override
  String formatFullDate(DateTime date) =>
      '${_weekdays[date.weekday - 1]}, ${date.day} '
      '${_months[date.month - 1]}и ${date.year}';

  @override
  List<String> get narrowWeekdays => const ['Я', 'Д', 'С', 'Ч', 'П', 'Ҷ', 'Ш'];

  @override
  String get backButtonTooltip => 'Бозгашт';

  @override
  String get closeButtonTooltip => 'Пӯшидан';

  @override
  String get closeButtonLabel => 'Пӯшидан';

  @override
  String get modalBarrierDismissLabel => 'Пӯшидан';

  @override
  String get menuDismissLabel => 'Пӯшидан';

  @override
  String get cancelButtonLabel => 'Бекор кардан';

  @override
  String get copyButtonLabel => 'Нусха бардоштан';

  @override
  String get cutButtonLabel => 'Буридан';

  @override
  String get pasteButtonLabel => 'Гузоштан';

  @override
  String get selectAllButtonLabel => 'Ҳамаро интихоб кардан';

  @override
  String get expandedHint => 'Пӯшида';

  @override
  String get collapsedHint => 'Кушода';

  @override
  String get expandedIconTapHint => 'Пӯшидан';

  @override
  String get collapsedIconTapHint => 'Кушодан';

  @override
  String get expansionTileExpandedTapHint => 'Пӯшидан';

  @override
  String get expansionTileCollapsedTapHint => 'Кушодан';

  @override
  String get nextMonthTooltip => 'Моҳи оянда';

  @override
  String get previousMonthTooltip => 'Моҳи гузашта';

  @override
  String get selectYearSemanticsLabel => 'Интихоби сол';

  @override
  String get currentDateLabel => 'Имрӯз';

  @override
  String get selectedDateLabel => 'Интихобшуда';

  @override
  String get dialogLabel => 'Равзана';

  @override
  String get alertDialogLabel => 'Огоҳӣ';

  @override
  String get bottomSheetLabel => 'Равзана';

  @override
  String get refreshIndicatorSemanticLabel => 'Навсозӣ';

  @override
  String remainingTextFieldCharacterCount(int remaining) =>
      'Боз $remaining аломат мумкин аст';
}

const appLocalizationsDelegates = <LocalizationsDelegate<dynamic>>[
  AppL10n.delegate,
  // Раньше штатного: для ru и tg берётся первый подходящий.
  TgFallbackMaterialDelegate(),
  GlobalMaterialLocalizations.delegate,
  GlobalWidgetsLocalizations.delegate,
  GlobalCupertinoLocalizations.delegate,
  TgFallbackWidgetsDelegate(),
  TgFallbackCupertinoDelegate(),
];