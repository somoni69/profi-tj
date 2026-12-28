import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/server/app_driver.dart';
import '../support/server/fake_server.dart';

/// Человек впервые включает роль мастера: ему предлагают указать соцсети.
void main() {
  late FakeServer server;
  final skip = find.byKey(const Key('verification_skip_button'));

  Future<AppDriver> openProfile(
    WidgetTester tester, {
    required bool activated,
  }) async {
    server = FakeServer()..activated = activated;
    await setupServerDependencies(server);
    final app = await AppDriver.start(tester);
    await app.open('/home/profile');
    return app;
  }

  testWidgets('первый раз: экран соцсетей, пропуск ведёт в профиль мастера', (
    tester,
  ) async {
    final app = await openProfile(tester, activated: false);
    await app.tap(find.text(ru.roleSpecialist));

    expect(app.location, '/verification');
    expect(find.text(ru.verificationOff), findsOneWidget);
    expect(find.text(ru.skip), findsOneWidget);
    await app.tap(skip);

    expect(app.location, '/home/profile');
    expect(find.text(ru.roleSpecialistOn), findsOneWidget);
    expect(server.count('PUT /specialist/socials'), 0);

    // Повторное переключение роли экран не открывает, вход есть в профиле.
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    await app.tap(find.text(ru.roleClient));
    await app.tap(find.text(ru.roleSpecialist));
    expect(app.location, '/home/profile');
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    await app.tap('verification_tile');
    expect(app.location, '/verification');
    expect(skip, findsNothing);
  });

  testWidgets('указал Telegram: знак появился, «Продолжить» закрывает экран', (
    tester,
  ) async {
    final app = await openProfile(tester, activated: false);
    await app.tap(find.text(ru.roleSpecialist));

    await app.tap('socials_save_button');
    expect(find.text(ru.socialsRequired), findsOneWidget);
    expect(server.count('PUT /specialist/socials'), 0);

    await app.enter('telegram_field', 'https://t.me/usto_karim');
    expect(find.text(ru.socialsRequired), findsNothing);
    await app.tap('socials_save_button');
    expect(server.telegram, 'usto_karim');
    expect(find.text(ru.passportVerified), findsOneWidget);
    expect(find.text('usto_karim'), findsOneWidget);
    expect(find.text(ru.continueAction), findsOneWidget);

    await app.tap(skip);
    expect(app.location, '/home/profile');
  });

  testWidgets('роль уже включали раньше: экран не открывается', (tester) async {
    final app = await openProfile(tester, activated: true);
    await app.tap(find.text(ru.roleSpecialist));
    expect(app.location, '/home/profile');
    expect(find.text(ru.roleSpecialistOn), findsOneWidget);
  });
}
