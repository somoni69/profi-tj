/// Push от сервера. Заголовок и текст показывает система, приложению нужны
/// только служебные поля: `type` и идентификаторы (docs/api-contract.md, §Push).
class PushMessage {
  PushMessage(Map<String, dynamic> raw)
    : data = {
        for (final MapEntry(:key, :value) in raw.entries)
          if (value != null) key: '$value',
      };

  final Map<String, String> data;

  String? get type => data['type'];
}

/// Источник push-сообщений. Реализует его тот же провайдер, что отдаёт токен.
abstract interface class PushMessageSource {
  /// Пришло, пока приложение открыто. Система его не показывает.
  Stream<PushMessage> get onForeground;

  /// Нажали на уведомление, приложение было свёрнуто.
  Stream<PushMessage> get onOpened;

  /// Уведомление, нажатием на которое приложение запустили.
  Future<PushMessage?> initialMessage();
}
