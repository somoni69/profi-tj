import 'package:flutter/services.dart';

/// FLAG_SECURE на экране чата — аудит L29:
/// без флага переписка попадает в обзор недавних приложений
/// и скриншоты. На iOS и в тестах канал отсутствует — no-op.
class SecureScreen {
  static const MethodChannel _channel = MethodChannel('profi/secure');

  static Future<void> set(bool on) async {
    try {
      await _channel.invokeMethod<void>('setSecure', on);
    } on PlatformException {
      // Нативная ошибка — не роняем UI.
    } on MissingPluginException {
      // iOS / тесты.
    }
  }
}
