import 'package:flutter_test/flutter_test.dart';
import 'package:profi_tj/core/di/injection.dart';
import 'package:profi_tj/core/utils/image_picker_service.dart';
import 'package:profi_tj/features/notifications/domain/entities.dart';
import 'package:profi_tj/features/notifications/domain/notifications_repository.dart';

import '../../test/a11y/walk.dart';
import '../../test/support/demo/demo_notifications_repository.dart';
import 'camera.dart';

/// Обход из проверки доступности, но с камерой: маршруты те же, а неудачный
/// шаг записывается и не останавливает остальные экраны.
class Tour extends Walk {
  Tour(WidgetTester tester, WalkMode mode, this.camera, this.picker)
    : super(tester, mode, camera.onScreen);

  static const double _pixelRatio = 2;

  final Camera camera;
  final ImagePickerService picker;

  @override
  Future<void> start(Visitor visitor) async {
    await super.start(visitor);
    // Walk ставит плотность 1. Логический размер тот же, но с плотностью
    // телефона: волосяные линии и размер картинок как на устройстве.
    // Отступы — строка состояния и полоса жестов Android, по 24 dp.
    const inset = FakeViewPadding(
      top: 24 * _pixelRatio,
      bottom: 24 * _pixelRatio,
    );
    tester.view
      ..devicePixelRatio = _pixelRatio
      ..physicalSize = mode.size * _pixelRatio
      ..padding = inset
      ..viewPadding = inset;
    // Замену зависимостей Walk уже разрешил.
    getIt.registerSingleton<ImagePickerService>(picker);
    await settle();
  }

  @override
  Future<void> open(String path) {
    camera.trust();
    return super.open(path);
  }

  @override
  Future<void> tab(int index) {
    camera.trust();
    return super.tab(index);
  }

  @override
  Future<void> tap(String key) => _step('нажать $key', () => super.tap(key));

  @override
  Future<void> type(String key, String text) =>
      _step('ввести в $key', () => super.type(key, text));

  @override
  Future<void> look(String screen, {bool whole = true}) async {
    camera.whole = whole;
    await super.look(screen, whole: whole);
    await camera.endOfScreen();
  }

  /// Экраны, которых в общем обходе нет, снимаем перед самым концом.
  @override
  Future<void> finish() async {
    if (camera.visitor == Visitor.client) {
      await _step('уведомления', _notifications);
    }
    await super.finish();
  }

  Future<void> _step(String name, Future<void> Function() action) async {
    try {
      await action();
    } on Object catch (error) {
      await camera.failed(name, error);
    }
  }

  Future<void> _notifications() async {
    final now = DateTime.now();
    getIt.registerSingleton<NotificationsRepository>(
      DemoNotificationsRepository(store, [
        AppNotification(
          id: 'shot-1',
          type: 'bid_received',
          title: 'Новый отклик',
          body: 'На заказ «Течёт кран на кухне» откликнулся мастер.',
          data: const {'order_id': 'order-201'},
          createdAt: now.subtract(const Duration(minutes: 12)),
        ),
        AppNotification(
          id: 'shot-2',
          type: 'chat_message',
          title: 'Новое сообщение',
          body: 'Договорились, буду завтра в 10:00.',
          data: const {'chat_id': 'chat-2'},
          createdAt: now.subtract(const Duration(hours: 3)),
        ),
        AppNotification(
          id: 'shot-3',
          type: 'order_expired',
          title: 'Срок заказа истёк',
          body: 'Заказ «Повесить люстру и карнизы» больше не виден мастерам.',
          data: const {'order_id': 'order-202'},
          readAt: now.subtract(const Duration(days: 1)),
          createdAt: now.subtract(const Duration(days: 2)),
        ),
      ]),
    );
    await open('/notifications');
    await look('уведомления, список');
  }
}
