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
    expect(find.text('Анкета не сохранена'), findsOneWidget);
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
    expect(find.text('Фото не отправлено'), findsOneWidget);
    expect(server.messages, hasLength(1));
    await app.tap('chat_photo_retry');
    await app.settleIo();
    expect(server.messages, hasLength(2));
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(minutes: 1));
  });

  testWidgets('паспорт: оба снимка в форме, копий на диске нет', (
    tester,
  ) async {
    final passport = photo('scaled_passport.jpg');
    final original = photo('original.jpg');
    final gallery = Directory(
      '${cache.path}/0f8fad5b-d9cb-469f-a165-70867728950e',
    )..createSync();
    final copy = File('${gallery.path}/selfie.jpg')..writeAsBytesSync([1]);
    final selfie = photo('scaled_selfie.jpg');
    final app = await launch(
      tester,
      role: 'specialist',
      prefs: {
        'photo_request': _request('selfie', data: {'passport': passport.path}),
        'kyc_files': [passport.path],
      },
      found: selfie.path,
    );

    expect(app.location, '/verification');
    expect(find.text('Прикрепите оба фото'), findsNothing);
    expect(original.existsSync(), isFalse);
    expect(copy.existsSync(), isFalse);
    expect(passport.existsSync(), isTrue);

    // Ушли с формы — документов на телефоне не осталось.
    app.router.pop();
    await app.settle();
    await app.settleIo();
    await app.settleIo();
    expect(passport.existsSync(), isFalse);
    expect(selfie.existsSync(), isFalse);
    expect(getIt<SharedPreferences>().getStringList('kyc_files'), isEmpty);
  });

  testWidgets('выбор паспорта из галереи: исходника на диске не остаётся', (
    tester,
  ) async {
    final order = photo('draft.jpg')
      ..setLastModifiedSync(DateTime.now().subtract(const Duration(hours: 1)));
    final app = await launch(tester, role: 'specialist', prefs: const {});
    final copy = photo('original.jpg');
    final path = FakePicker.install();
    await app.open('/verification');
    await app.tap('passport_gallery_button');
    for (var i = 0; i < 3; i++) {
      await app.settleIo();
    }
    expect(copy.existsSync(), isFalse);
    expect(File(path).existsSync(), isTrue);
    // Снимки черновика заказа лежат там же, их уборка не касается.
    expect(order.existsSync(), isTrue);
  });

  for (final (name, owner, age) in [
    ('чужой', 'u-2', const Duration(minutes: 1)),
    ('старый', 'u-1', const Duration(hours: 2)),
  ]) {
    testWidgets('$name снимок паспорта стирается и никуда не попадает', (
      tester,
    ) async {
      final passport = photo('scaled_passport.jpg');
      final selfie = photo('scaled_selfie.jpg');
      final app = await launch(
        tester,
        role: 'specialist',
        prefs: {
          'photo_request': _request(
            'selfie',
            owner: owner,
            age: age,
            data: {'passport': passport.path},
          ),
          'kyc_files': [passport.path],
        },
        found: selfie.path,
      );
      expect(app.location, '/home/main');
      expect(passport.existsSync(), isFalse);
      expect(selfie.existsSync(), isFalse);
    });
  }

  testWidgets('снимка паспорта система не вернула: форма и объяснение', (
    tester,
  ) async {
    final app = await launch(
      tester,
      role: 'specialist',
      prefs: {'photo_request': _request('passport')},
    );
    expect(app.location, '/verification');
    expect(
      find.text('Фото больше нет в памяти телефона. Прикрепите их заново.'),
      findsOneWidget,
    );
  });

  testWidgets('приложение закрыли с открытой формой: снимки стёрты', (
    tester,
  ) async {
    final passport = photo('scaled_passport.jpg');
    final app = await launch(
      tester,
      role: 'specialist',
      prefs: {
        'kyc_files': [passport.path],
      },
    );
    expect(app.location, '/home/main');
    expect(passport.existsSync(), isFalse);
  });

  testWidgets('запись о съёмке делается до открытия камеры', (tester) async {
    server = FakeServer(role: 'specialist');
    await setupServerDependencies(server);
    getIt
      ..unregister<ImagePickerService>()
      ..registerSingleton<ImagePickerService>(_Killed());
    final app = await AppDriver.start(tester);
    await app.open('/verification');
    await app.tap('passport_camera_button');
    final saved = getIt<SharedPreferences>().getString('photo_request')!;
    expect(saved, contains('"target":"passport"'));
    expect(saved, contains('"owner":"u-1"'));
  });

  testWidgets('вернулись из камеры как обычно: записи не остаётся', (
    tester,
  ) async {
    server = FakeServer(role: 'specialist');
    await setupServerDependencies(server);
    FakePicker.install();
    final app = await AppDriver.start(tester);
    await app.open('/verification');
    await app.tap('passport_camera_button');
    await app.settleIo();
    expect(
      getIt<SharedPreferences>().getString('photo_request'),
      isNull,
    );
    expect(
      getIt<SharedPreferences>().getStringList('kyc_files'),
      hasLength(1),
    );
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
