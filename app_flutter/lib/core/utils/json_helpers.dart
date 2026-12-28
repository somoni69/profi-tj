import '../errors/failures.dart';

/// Ответ пришёл, но не той формы, что ждёт приложение.
const Failure _malformed = ServerFailure(statusCode: 502);

/// Объект ответа. Неверная форма — [Failure]: ошибку типа экраны не ловят, и
/// загрузка крутилась бы вечно.
T jsonItem<T>(dynamic data, T Function(Map<String, dynamic> json) decode) {
  if (data is! Map<String, dynamic>) throw _malformed;
  try {
    return decode(data);
  } catch (_) {
    throw _malformed;
  }
}

/// Список ответа. Один испорченный элемент не прячет остальные.
List<T> jsonItems<T>(
  dynamic data,
  T Function(Map<String, dynamic> json) decode,
) {
  final source = jsonList(data);
  final items = <T>[];
  for (final json in source) {
    try {
      items.add(decode(json));
    } catch (_) {
      // Ниже: если не прочитался ни один, это сбой, а не пустой список.
    }
  }
  if (items.isEmpty && source.isNotEmpty) throw _malformed;
  return items;
}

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