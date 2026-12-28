import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

import '../../../core/push/push_message.dart';
import '../../../core/settings/settings_cubit.dart';
import '../../auth/presentation/cubit/auth_cubit.dart';
import '../domain/notification_target.dart';
import 'cubit/unread_cubit.dart';
import 'open_target.dart';

/// Push внутри приложения: нажатие открывает нужный экран, сообщение при
/// открытом приложении обновляет счётчики. Содержимое никуда не пишется.
///
/// Без конфига Firebase источник пуст, и здесь ничего не происходит.
class PushNavigator {
  PushNavigator({
    required this._source,
    required this._router,
    required this._auth,
    required this._settings,
    required this._unread,
  });

  final PushMessageSource _source;
  final GoRouter _router;
  final AuthCubit _auth;
  final SettingsCubit _settings;
  final UnreadCubit _unread;

  final List<StreamSubscription<dynamic>> _subscriptions = [];

  /// Нажатое уведомление ждёт, пока прочитается сессия и пройдёт онбординг.
  PushMessage? _pending;
  bool _scheduled = false;
  bool _disposed = false;

  void start() {
    _subscriptions
      ..add(_source.onForeground.listen(_onForeground, onError: (_) {}))
      ..add(_source.onOpened.listen(_onOpened, onError: (_) {}))
      ..add(_auth.stream.listen((_) => _tryOpen()))
      ..add(_settings.stream.listen((_) => _tryOpen()));
    unawaited(_openInitial());
  }

  Future<void> _openInitial() async {
    try {
      final message = await _source.initialMessage();
      if (message != null && !_disposed) _onOpened(message);
    } catch (_) {
      // Firebase не ответил: приложение просто открылось на главной.
    }
  }

  void _onForeground(PushMessage message) {
    if (!_auth.state.isAuthenticated) return;
    switch (message.type) {
      case 'chat_message':
        final chatId = message.data['chat_id'];
        // Открытый чат сам покажет сообщение и отметит его прочитанным.
        if (chatId != null && currentLocation(_router) != '/chat/$chatId') {
          _unread.chatMessageArrived(chatId);
        }
      // Новый заказ в ленту уведомлений не пишется.
      case 'order_published':
        break;
      default:
        _unread.notificationArrived();
    }
  }

  void _onOpened(PushMessage message) {
    _pending = message;
    _tryOpen();
  }

  void _tryOpen() {
    if (_pending == null || _scheduled || _disposed) return;
    final status = _auth.state.status;
    if (status == AuthStatus.initializing) return;
    if (status == AuthStatus.guest) {
      // Уведомление прошлой сессии: гостю показывать нечего.
      _pending = null;
      return;
    }
    if (!_settings.state.onboardingDone) return;
    // После кадра: по этому же событию роутер уходит с заставки на главную.
    _scheduled = true;
    WidgetsBinding.instance
      ..addPostFrameCallback((_) {
        _scheduled = false;
        _open();
      })
      ..ensureVisualUpdate();
  }

  void _open() {
    final message = _pending;
    _pending = null;
    if (message == null || _disposed || !_auth.state.isAuthenticated) return;
    final context = _router.routerDelegate.navigatorKey.currentContext;
    if (context == null) return;
    // Лента читается отдельно: какую из записей открыли, push не сообщает.
    if (message.type != 'chat_message' && message.type != 'order_published') {
      _unread.notificationArrived();
    }
    final target = NotificationTarget.of(message.type, message.data);
    if (target == null) return;
    // «Назад» с открытого экрана ведёт на главную, а не из приложения.
    if (currentLocation(_router) == '/splash') _router.go('/home/main');
    if (message.data['chat_id'] case final chatId?
        when message.type == 'chat_message') {
      _unread.ensureChatTitle(chatId);
    }
    unawaited(openNotificationTarget(context, _router, target));
  }

  void dispose() {
    _disposed = true;
    for (final subscription in _subscriptions) {
      unawaited(subscription.cancel());
    }
  }
}
