import '../../domain/entities.dart';

/// Элемент `GET /notifications`. `null` — запись без id или даты: одна битая
/// строка не должна прятать всю ленту.
AppNotification? notificationFromJson(Map<String, dynamic> json) {
  final id = json['id'];
  final createdAt = _date(json['created_at']);
  if (id is! String || id.isEmpty || createdAt == null) return null;
  final data = json['data'];
  return AppNotification(
    id: id,
    type: _text(json['type']),
    title: _text(json['title']),
    body: _text(json['body']),
    data: {
      if (data is Map)
        for (final MapEntry(:key, :value) in data.entries)
          if (value != null) '$key': '$value',
    },
    readAt: _date(json['read_at']),
    createdAt: createdAt,
  );
}

String _text(Object? value) => value is String ? value : '';

DateTime? _date(Object? value) =>
    value is String ? DateTime.tryParse(value) : null;
