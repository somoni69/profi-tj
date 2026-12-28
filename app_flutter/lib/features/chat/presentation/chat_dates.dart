import 'package:intl/intl.dart';

import '../../../core/l10n/l10n.dart';

String chatTime(DateTime date) => DateFormat('HH:mm').format(date.toLocal());

bool sameChatDay(DateTime a, DateTime b) {
  final x = a.toLocal();
  final y = b.toLocal();
  return x.year == y.year && x.month == y.month && x.day == y.day;
}

/// День переписки коротко: «Сегодня», «Вчера», «5 дек.», прошлый год — с годом.
String chatDay(DateTime date, AppL10n l10n, String locale) {
  final now = DateTime.now();
  if (sameChatDay(date, now)) return l10n.dateToday;
  if (sameChatDay(date, DateTime(now.year, now.month, now.day - 1))) {
    return l10n.dateYesterday;
  }
  final local = date.toLocal();
  final thisYear = local.year == now.year;
  // intl не знает таджикскую локаль — числовой формат без локали.
  if (locale == 'tg') {
    return DateFormat(thisYear ? 'dd.MM' : 'dd.MM.yyyy').format(local);
  }
  return (thisYear ? DateFormat.MMMd(locale) : DateFormat.yMMMd(locale)).format(
    local,
  );
}
