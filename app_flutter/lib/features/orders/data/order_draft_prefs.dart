import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

/// Ключ SharedPreferences для черновика заказа.
///
/// Его читает кубит черновика, а выход из аккаунта обязан его стереть.
/// Константа живёт отдельно, чтобы кубит входа не импортировал кубит заказов.
const String orderDraftPrefsKey = 'order_draft';

/// Больше сервер не примет.
const int maxOrderPhotos = 5;

/// Добавить снимок в сохранённый черновик, когда сама форма не открыта.
Future<void> appendDraftPhoto(SharedPreferences prefs, String path) async {
  var draft = <String, dynamic>{'step': 1};
  try {
    final saved = jsonDecode(prefs.getString(orderDraftPrefsKey) ?? '');
    if (saved is Map<String, dynamic>) draft = saved;
  } on FormatException {
    // Черновика нет или запись оборвалась: начинаем с одного снимка.
  }
  final photos = [...?draft['photos'] as List?];
  if (photos.length >= maxOrderPhotos || photos.contains(path)) return;
  await prefs.setString(
    orderDraftPrefsKey,
    jsonEncode({
      ...draft,
      'photos': [...photos, path],
    }),
  );
}
