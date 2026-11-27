import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

/// FLAG_SECURE на чувствительных экранах (KYC-фото, чат) — аудит L29:
/// без флага паспорт и переписка попадают в обзор недавних приложений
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

/// Оборачивает чувствительный экран: FLAG_SECURE на время жизни виджета.
class SecureScreenScope extends StatefulWidget {
  const SecureScreenScope({super.key, required this.child});

  final Widget child;

  @override
  State<SecureScreenScope> createState() => _SecureScreenScopeState();
}

class _SecureScreenScopeState extends State<SecureScreenScope> {
  @override
  void initState() {
    super.initState();
    SecureScreen.set(true);
  }

  @override
  void dispose() {
    SecureScreen.set(false);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
