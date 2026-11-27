/// Коллекция Laravel-пагинации уже развёрнута ApiClient (`data`).
/// Eager-проверка типов (аудит L31): ленивый .cast ронял экран TypeError'ом
/// на неверном payload; здесь невалидные элементы отбрасываются на границе.
List<Map<String, dynamic>> jsonList(dynamic data) {
  final list = data is List
      ? data
      : (data is Map && data['data'] is List ? data['data'] as List : null);
  if (list == null) return const [];
  return list.whereType<Map<String, dynamic>>().toList();
}

Map<String, dynamic> jsonMap(dynamic data) =>
    data is Map<String, dynamic> ? data : <String, dynamic>{};