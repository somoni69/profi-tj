/// Коллекция Laravel-пагинации уже развёрнута ApiClient (`data`).
List<Map<String, dynamic>> jsonList(dynamic data) {
  if (data is List) return data.cast<Map<String, dynamic>>();
  if (data is Map && data['data'] is List) {
    return (data['data'] as List).cast<Map<String, dynamic>>();
  }
  return const [];
}

Map<String, dynamic> jsonMap(dynamic data) =>
    data is Map<String, dynamic> ? data : <String, dynamic>{};