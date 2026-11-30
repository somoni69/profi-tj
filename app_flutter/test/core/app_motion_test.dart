import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:profi_tj/core/motion/app_motion.dart';

/// Оборачивает виджет в приложение. MediaQuery ставится ВНУТРИ MaterialApp:
/// MaterialApp сам подставляет MediaQuery.fromView и перекрыл бы внешний.
Widget _app(Widget child, {bool disableAnimations = false}) {
  return MaterialApp(
    home: Scaffold(
      body: MediaQuery(
        data: MediaQueryData(disableAnimations: disableAnimations),
        child: child,
      ),
    ),
  );
}

double _opacityOf(WidgetTester tester, String text) {
  final finder = find.descendant(
    of: find.byType(FadeSlideIn),
    matching: find.byType(Opacity),
  );
  expect(find.text(text), findsOneWidget);
  return tester.widget<Opacity>(finder.first).opacity;
}

void main() {
  group('AppMotion', () {
    testWidgets('disabled == true, когда в системе отключены анимации',
        (tester) async {
      late bool disabled;
      await tester.pumpWidget(_app(
        Builder(builder: (context) {
          disabled = AppMotion.disabled(context);
          return const SizedBox.shrink();
        }),
        disableAnimations: true,
      ));

      expect(disabled, isTrue);
    });

    testWidgets('disabled == false по умолчанию', (tester) async {
      late bool disabled;
      await tester.pumpWidget(_app(
        Builder(builder: (context) {
          disabled = AppMotion.disabled(context);
          return const SizedBox.shrink();
        }),
      ));

      expect(disabled, isFalse);
    });

    testWidgets('duration обнуляется при отключённых анимациях',
        (tester) async {
      late Duration resolved;
      await tester.pumpWidget(_app(
        Builder(builder: (context) {
          resolved = AppMotion.duration(context, AppMotion.standard);
          return const SizedBox.shrink();
        }),
        disableAnimations: true,
      ));

      expect(resolved, Duration.zero);
    });

    testWidgets('duration сохраняет токен при включённых анимациях',
        (tester) async {
      late Duration resolved;
      await tester.pumpWidget(_app(
        Builder(builder: (context) {
          resolved = AppMotion.duration(context, AppMotion.standard);
          return const SizedBox.shrink();
        }),
      ));

      expect(resolved, AppMotion.standard);
    });

    test('кривые входа и выхода различаются, вход — ease-out', () {
      expect(AppMotion.enter, isNot(AppMotion.exit));
      // ease-out: значение быстро растёт в начале.
      expect(AppMotion.enter.transform(0.2), greaterThan(0.2));
      // ease-in: значение медленно растёт в начале.
      expect(AppMotion.exit.transform(0.2), lessThan(0.2));
    });

    test('длительности анимаций не превышают 300 мс', () {
      expect(AppMotion.fast.inMilliseconds, lessThanOrEqualTo(300));
      expect(AppMotion.standard.inMilliseconds, lessThanOrEqualTo(300));
      expect(AppMotion.emphasized.inMilliseconds, lessThanOrEqualTo(300));
      expect(AppMotion.revealItem.inMilliseconds, lessThanOrEqualTo(300));
    });
  });

  group('FadeSlideIn', () {
    testWidgets('при отключённых анимациях блок виден сразу и без слоя анимации',
        (tester) async {
      await tester.pumpWidget(_app(
        const FadeSlideIn(child: Text('Блок')),
        disableAnimations: true,
      ));

      expect(find.text('Блок'), findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(FadeSlideIn),
          matching: find.byType(Opacity),
        ),
        findsNothing,
      );
    });

    testWidgets('при включённых анимациях блок проявляется постепенно',
        (tester) async {
      await tester.pumpWidget(_app(const FadeSlideIn(child: Text('Блок'))));

      await tester.pump(const Duration(milliseconds: 60));
      final mid = _opacityOf(tester, 'Блок');
      expect(mid, greaterThan(0.0));
      expect(mid, lessThan(1.0));

      await tester.pumpAndSettle();
      expect(_opacityOf(tester, 'Блок'), 1.0);
    });
  });

  group('RevealList', () {
    testWidgets('рендерит все элементы и проявляет их', (tester) async {
      await tester.pumpWidget(_app(RevealList(
        itemCount: 3,
        itemBuilder: (context, index) => Text('Элемент $index'),
      )));

      await tester.pumpAndSettle();

      expect(find.text('Элемент 0'), findsOneWidget);
      expect(find.text('Элемент 1'), findsOneWidget);
      expect(find.text('Элемент 2'), findsOneWidget);
    });

    testWidgets('при отключённых анимациях элементы видны сразу',
        (tester) async {
      await tester.pumpWidget(_app(
        RevealList(
          itemCount: 3,
          itemBuilder: (context, index) => Text('Элемент $index'),
        ),
        disableAnimations: true,
      ));

      await tester.pump();

      final finder = find.descendant(
        of: find.byType(RevealList),
        matching: find.byType(Opacity),
      );
      expect(finder, findsNothing);
      expect(find.text('Элемент 0'), findsOneWidget);
    });

    testWidgets('элементы после maxStaggeredItems не анимируются',
        (tester) async {
      const count = AppMotion.maxStaggeredItems + 2;
      await tester.pumpWidget(_app(RevealList(
        itemCount: count,
        itemBuilder: (context, index) => Text('Элемент $index'),
      )));

      await tester.pump();

      // Последний элемент не получает анимационного слоя вовсе.
      final animated = find.descendant(
        of: find.byType(RevealList),
        matching: find.byType(Opacity),
      );
      expect(animated, findsExactly(AppMotion.maxStaggeredItems));
    });

    testWidgets('с разделителем рисует элементы и разделители между ними',
        (tester) async {
      await tester.pumpWidget(_app(RevealList(
        itemCount: 3,
        separatorBuilder: (context, index) => const Divider(),
        itemBuilder: (context, index) => Text('Элемент $index'),
      )));

      await tester.pumpAndSettle();

      expect(find.text('Элемент 0'), findsOneWidget);
      expect(find.text('Элемент 1'), findsOneWidget);
      expect(find.text('Элемент 2'), findsOneWidget);
      // Разделитель — между элементами, значит на один меньше.
      expect(find.byType(Divider), findsExactly(2));
    });
  });

  group('AppStateSwitcher', () {
    testWidgets('переключает содержимое и убирает старое', (tester) async {
      Widget build(String childKey, String text) => AppStateSwitcher(
            child: SizedBox(key: ValueKey(childKey), child: Text(text)),
          );

      await tester.pumpWidget(_app(build('a', 'Первый')));
      expect(find.text('Первый'), findsOneWidget);

      await tester.pumpWidget(_app(build('b', 'Второй')));
      await tester.pumpAndSettle();

      expect(find.text('Второй'), findsOneWidget);
      expect(find.text('Первый'), findsNothing);
    });
  });
}
