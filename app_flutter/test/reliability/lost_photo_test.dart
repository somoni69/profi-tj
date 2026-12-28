import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:profi_tj/app.dart';
import 'package:profi_tj/core/di/injection.dart';
import 'package:profi_tj/core/router/photo_recovery.dart';
import 'package:profi_tj/core/utils/image_picker_service.dart';
import 'package:profi_tj/core/utils/lost_photos.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../support/server/app_driver.dart';
import '../support/server/fake_server.dart';

/// Android закрыл приложение, пока открыта камера или галерея.
class _System implements LostPhotoSource {
  _System(this.path);

  String? path;
  int empty = 0;

  @override
  Future<String?> retrieve() async {
    if (empty > 0) {
      empty--;
      return null;
    }
    final lost = path;
    path = null;
    return lost;
  }
}

/// Камера, из которой приложение не вернулось.
class _Killed implements ImagePickerService {
  @override
  Future<String?> pick(ImageSource source) => Completer<String?>().future;
}

String _request(
  String target, {
  String? owner = 'u-1',
  Map<String, Object?> data = const {},
  Duration age = const Duration(minutes: 1),
}) => jsonEncode({
  'target': target,
  'owner': owner,
  'at': DateTime.now().subtract(age).millisecondsSinceEpoch,
  'data': data,
});

void main() {
  late Directory cache;
  late FakeServer server;

  File photo(String name) =>
      File('${cache.path}/$name')..writeAsBytesSync([1, 2, 3]);

  Future<AppDriver> launch(
    WidgetTester tester, {
    String role = 'client',
    bool loggedIn = true,
    required Map<String, Object> prefs,
    String? found,
    int emptyReplies = 0,
  }) async {
    server = FakeServer(role: role);
    await setupServerDependencies(
      server,
      loggedIn: loggedIn,
      prefs: {'onboarding_done': true, ...prefs},
    );
    getIt<LostPhotos>().source = _System(found)..empty = emptyReplies;
    final app = await AppDriver.start(tester);
    unawaited(restoreLostPhoto(app.router));
    for (var i = 0; i < 4; i++) {
      await app.settleIo();
    }
    await app.settle();
    return app;
  }

  setUp(() => cache = mockPathProvider());

  testWidgets('черновик заказа: снимок в форме, набранное на месте', (
    tester,
  ) async {
    final path = photo('scaled_1.jpg').path;
    final app = await launch(
      tester,
      loggedIn: false,
      prefs: {
        'photo_request': _request('order', owner: null),
        'order_draft': '{"step":1,"title":"Течёт кран","description":"Капает"}',
      },
      found: path,
      // Система отдаёт снимок не сразу.
      emptyReplies: 1,
    );

    expect(app.location, '/order/create');
    expect(find.byKey(const Key('draft_photo_0')), findsOneWidget);
    expect(find.text('Течёт кран'), findsOneWidget);
    // Следующий запуск ничего не повторяет.
    expect(
      getIt<SharedPreferences>().getString('photo_request'),
      isNull,
    );
  });

  testWidgets('портфолио: снимок загружен один раз, анкета не потеряна', (
    tester,
  ) async {
    final app = await launch(
      tester,
      role: 'specialist',
      prefs: {
        'photo_request': _request(
          'portfolio',
          data: {
            'bio': 'Новый текст',
            'experience': '12',
            'radius': '20',
            'available': false,
          },
        ),
      },
      found: photo('scaled_1.jpg').path,
    );
    await app.settleIo();

    expect(app.location, '/profile/edit');
    expect(find.text('Новый текст'), findsOneWidget);
    expect(server.portfolio, hasLength(2));
    expect(server.count('POST /specialist/portfolio'), 1);
    // Набранное ещё не сохранено, и экран об этом помнит.
    await tester.binding.handlePopRoute();
    await app.settle();
    expect(find.text(ru.profileUnsavedTitle), findsOneWidget);
  });

  testWidgets('чат: снимок ждёт отправки, сам не уходит', (tester) async {
    final app = await launch(
      tester,
      prefs: {
        'photo_request': _request(
          'chat',
          data: {'id': 'chat-1', 'title': 'Рустам'},
        ),
      },
      found: photo('scaled_1.jpg').path,
    );

    expect(app.location, '/chat/chat-1');
    expect(find.text('Рустам'), findsOneWidget);
    expect(find.text(ru.photoNotSent), findsOneWidget);
    expect(server.messages, hasLength(1));
    await app.tap('chat_photo_retry');
    await app.settleIo();
    expect(server.messages, hasLength(2));
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(minutes: 1));
  });

  for (final (name, owner, age) in [
    ('чужой', 'u-2', const Duration(minutes: 1)),
    ('старый', 'u-1', const Duration(hours: 2)),
  ]) {
    testWidgets('$name снимок стирается и никуда не попадает', (tester) async {
      final lost = photo('scaled_1.jpg');
      final app = await launch(
        tester,
        role: 'specialist',
        prefs: {
          'photo_request': _request('portfolio', owner: owner, age: age),
        },
        found: lost.path,
      );
      expect(app.location, '/home/main');
      expect(lost.existsSync(), isFalse);
      expect(server.portfolio, hasLength(1));
    });
  }

  testWidgets('запись о съёмке прежней версии приложения запуску не мешает', (
    tester,
  ) async {
    final app = await launch(
      tester,
      role: 'specialist',
      prefs: {'photo_request': _request('passport')},
    );
    expect(app.location, '/home/main');
    expect(tester.takeException(), isNull);
  });

  testWidgets('запись о съёмке делается до открытия галереи', (tester) async {
    server = FakeServer();
    await setupServerDependencies(
      server,
      prefs: {'onboarding_done': true, 'order_draft': '{"step":1}'},
    );
    getIt
      ..unregister<ImagePickerService>()
      ..registerSingleton<ImagePickerService>(_Killed());
    final app = await AppDriver.start(tester);
    await app.open('/order/create');
    await app.tap('add_photo_button');
    final saved = getIt<SharedPreferences>().getString('photo_request')!;
    expect(saved, contains('"target":"order"'));
    expect(saved, contains('"owner":"u-1"'));
  });

  testWidgets('вернулись из галереи как обычно: записи не остаётся', (
    tester,
  ) async {
    server = FakeServer();
    await setupServerDependencies(
      server,
      prefs: {'onboarding_done': true, 'order_draft': '{"step":1}'},
    );
    FakePicker.install();
    final app = await AppDriver.start(tester);
    await app.open('/order/create');
    await app.tap('add_photo_button');
    await app.settleIo();
    expect(find.byKey(const Key('draft_photo_0')), findsOneWidget);
    expect(getIt<SharedPreferences>().getString('photo_request'), isNull);
  });

  testWidgets('настоящий запуск приложения разбирает прерванную съёмку', (
    tester,
  ) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    server = FakeServer();
    await setupServerDependencies(
      server,
      prefs: {'onboarding_done': true, 'photo_request': _request('order')},
    );
    getIt<LostPhotos>().source = _System(photo('scaled_1.jpg').path);
    await tester.pumpWidget(const ProfiApp());
    for (var i = 0; i < 30; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 5)),
      );
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.byKey(const Key('draft_photo_0')), findsOneWidget);
  });
}
