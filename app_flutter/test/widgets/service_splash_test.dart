import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:profi_tj/core/splash/service_splash.dart';

import '../helpers/harness.dart';

const _splash = Key('service_splash');

Widget _app({bool ready = true, Locale locale = const Locale('ru')}) =>
    wrapWithL10n(
      ServiceSplash(
        ready: ready,
        child: const Scaffold(body: Center(child: Text('ПРИЛОЖЕНИЕ'))),
      ),
      locale: locale,
    );

void main() {
  testWidgets('показывает услуги и сама открывает приложение', (tester) async {
    await tester.pumpWidget(_app());
    await tester.pump();
    expect(find.byKey(_splash), findsOneWidget);

    await tester.pump(const Duration(milliseconds: 1200));
    for (final service in [
      'Сантехники',
      'Электрики',
      'Уборка',
      'Репетиторы',
      'Бытовая техника',
      'Мелкий ремонт',
    ]) {
      expect(find.text(service), findsOneWidget);
    }

    await tester.pumpAndSettle();
    expect(find.byKey(_splash), findsNothing);
    expect(find.text('ПРИЛОЖЕНИЕ'), findsOneWidget);
  });

  testWidgets('услуги на таджикском', (tester) async {
    await tester.pumpWidget(_app(locale: const Locale('tg')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 1200));
    expect(find.text('Сантехникҳо'), findsOneWidget);
    await tester.pumpAndSettle();
  });

  testWidgets('ждёт, пока прочитается сессия', (tester) async {
    await tester.pumpWidget(_app(ready: false));
    await tester.pump();
    await tester.pump(ServiceSplash.introDuration);
    await tester.pump(const Duration(seconds: 2));
    expect(find.byKey(_splash), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);

    await tester.pumpWidget(_app());
    await tester.pump();
    await tester.pumpAndSettle();
    expect(find.byKey(_splash), findsNothing);
  });

  testWidgets('тап пропускает заставку', (tester) async {
    await tester.pumpWidget(_app());
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    await tester.tap(find.byKey(_splash));
    await tester.pump();
    await tester.pump(ServiceSplash.exitDuration);
    await tester.pump(const Duration(milliseconds: 50));
    expect(find.byKey(_splash), findsNothing);
  });

  testWidgets('при «уменьшении движения» заставки нет', (tester) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(
      tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
    );
    await tester.pumpWidget(_app());
    await tester.pump();
    expect(find.byKey(_splash), findsNothing);
    expect(find.text('ПРИЛОЖЕНИЕ'), findsOneWidget);
  });

  for (final size in const [Size(320, 480), Size(800, 360), Size(1024, 1366)]) {
    testWidgets('помещается на экране ${size.width}×${size.height}', (
      tester,
    ) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = size;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(_app());
      await tester.pump();

      for (var frame = 0; frame < 24; frame++) {
        await tester.pump(const Duration(milliseconds: 50));
        expect(tester.takeException(), isNull);
      }

      final screen = Offset.zero & size;
      for (final service in ['Сантехники', 'Электрики', 'Репетиторы']) {
        final rect = tester.getRect(find.text(service));
        expect(screen.contains(rect.topLeft), isTrue, reason: service);
        expect(screen.contains(rect.bottomRight), isTrue, reason: service);
      }
      await tester.pumpAndSettle();
    });
  }
}
