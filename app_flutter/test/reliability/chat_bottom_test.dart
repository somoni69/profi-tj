import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/server/app_driver.dart';
import '../support/server/fake_server.dart';

/// Переписка открывается на последнем сообщении, целиком над полем ввода.
///
/// Список ленивый: высоту непостроенных сообщений он только прикидывает, и
/// прыжок «в самый низ» по этой оценке не доезжал.
void main() {
  late FakeServer server;

  Future<AppDriver> open(
    WidgetTester tester,
    int count, {
    bool photos = false,
    double textScale = 1,
  }) async {
    server = FakeServer();
    server.messages.clear();
    for (var i = 1; i <= count; i++) {
      server.messages.add({
        'id': 'm-$i',
        'sender_id': i.isEven ? 'u-1' : 'u-other',
        // В начале короткие, дальше длиннее: по первым сообщениям список
        // занижает свою высоту.
        'body': i == count ? 'последнее' : 'слово ' * (1 + i),
        if (photos && i % 3 == 0) 'attachment_url': 'https://x.test/$i.jpg',
        'created_at': '2026-12-20T12:${'$i'.padLeft(2, '0')}:00Z',
      });
    }
    await setupServerDependencies(server);
    mockPathProvider();
    final app = await AppDriver.start(tester);
    tester.platformDispatcher.textScaleFactorTestValue = textScale;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await app.settle();
    // Ответ приходит не в первом кадре, как в жизни: иначе высоту поля ввода
    // меряют вместе со списком, и второй прыжок прячет ошибку первого.
    server.delays['GET /chats/:id/messages'] = const Duration(seconds: 1);
    await app.open('/chat/chat-1');
    await app.settle(const Duration(seconds: 2));
    server.delays.clear();
    return app;
  }

  ScrollPosition position(WidgetTester tester) => tester
      .state<ScrollableState>(
        find
            .descendant(
              of: find.byKey(const ValueKey('chat-content')),
              matching: find.byType(Scrollable),
            )
            .first,
      )
      .position;

  void expectAtBottom(WidgetTester tester, {String above = 'chat_input_field'}) {
    final list = position(tester);
    expect(list.maxScrollExtent - list.pixels, lessThan(1));
    expect(
      tester.getRect(find.text('последнее')).bottom,
      lessThan(tester.getRect(find.byKey(Key(above))).top),
    );
  }

  Future<void> finish(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(minutes: 1));
  }

  for (final count in [2, 20, 25, 50]) {
    for (final (name, photos, scale) in [
      ('', false, 1.0),
      (', с фото', true, 1.0),
      (', шрифт 1,5', false, 1.5),
      (', с фото, шрифт 1,5', true, 1.5),
    ]) {
      testWidgets('$count сообщений$name', (tester) async {
        await open(tester, count, photos: photos, textScale: scale);
        expectAtBottom(tester);
        await finish(tester);
      });
    }
  }

  testWidgets('низ догоняется, пока скелетон ещё гаснет', (tester) async {
    final app = await open(tester, 50);
    app.router.pop();
    await app.settle();
    app.router.push('/chat/chat-1');
    await tester.pump();
    var frames = 0;
    while (find.byKey(const ValueKey('chat-content')).evaluate().isEmpty) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    while (position(tester).extentAfter >= 1 || position(tester).pixels == 0) {
      await tester.pump(const Duration(milliseconds: 16));
      frames++;
      if (frames > 60) break;
    }
    expect(frames, lessThanOrEqualTo(10));
    await finish(tester);
  });

  testWidgets('полоса неотправленного фото не закрывает последнее', (
    tester,
  ) async {
    final app = await open(tester, 25);
    FakePicker.install();
    server.fail('POST /chats/:id/messages', Fault.e500);
    await app.tap('chat_attach_button');
    await app.settleIo();
    await app.settle();
    expectAtBottom(tester, above: 'chat_photo_retry');
    await finish(tester);
  });

  testWidgets('сообщения подросли после открытия — низ на месте', (
    tester,
  ) async {
    // Так же растёт переписка, когда загружаются фото.
    final app = await open(tester, 25);
    tester.platformDispatcher.textScaleFactorTestValue = 1.5;
    await app.settle();
    expectAtBottom(tester);
    await finish(tester);
  });

  testWidgets('читают старое — вниз не утягивает', (tester) async {
    final app = await open(tester, 25);
    await tester.drag(
      find.byKey(const ValueKey('chat-content')),
      const Offset(0, 60),
    );
    await app.settle();
    final list = position(tester);
    final gap = list.maxScrollExtent - list.pixels;
    expect(gap, greaterThan(20));
    await app.settle(const Duration(seconds: 12));
    expect(list.maxScrollExtent - list.pixels, closeTo(gap, 1));
    await finish(tester);
  });
}
