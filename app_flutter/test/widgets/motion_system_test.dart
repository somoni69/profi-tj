import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:profi_tj/core/di/injection.dart';
import 'package:profi_tj/core/glass/liquid_glass.dart';
import 'package:profi_tj/core/motion/app_motion.dart';
import 'package:profi_tj/core/motion/tab_switcher.dart';
import 'package:profi_tj/core/network/paged.dart' as paged;
import 'package:profi_tj/core/splash/service_splash.dart';
import 'package:profi_tj/core/widgets/common_widgets.dart';
import 'package:profi_tj/features/chat/domain/chat_repository.dart';
import 'package:profi_tj/features/chat/domain/entities.dart';
import 'package:profi_tj/features/chat/presentation/pages/chat_page.dart';
import 'package:profi_tj/features/orders/domain/orders_repository.dart';
import 'package:profi_tj/features/orders/presentation/cubit/order_details_cubit.dart';
import 'package:profi_tj/features/orders/presentation/pages/create_order_page.dart';
import 'package:profi_tj/features/orders/presentation/pages/order_details_page.dart';

import '../helpers/harness.dart';

const _frame = Duration(milliseconds: 16);

void _reduceMotion(WidgetTester tester) {
  tester.platformDispatcher.accessibilityFeaturesTestValue =
      const FakeAccessibilityFeatures(disableAnimations: true);
  addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
}

void _phone(WidgetTester tester, [Size size = const Size(360, 760)]) {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  addTearDown(tester.view.reset);
}

double _scaleOf(WidgetTester tester, Finder pressable) => tester
    .widget<ScaleTransition>(
      find
          .descendant(of: pressable, matching: find.byType(ScaleTransition))
          .first,
    )
    .scale
    .value;

double _opacityAbove(WidgetTester tester, Finder finder) => tester
    .widget<Opacity>(
      find.ancestor(of: finder, matching: find.byType(Opacity)).first,
    )
    .opacity;

const _titles = ['Поиск', 'Мои заказы', 'Чаты', 'Профиль'];

class _BarHost extends StatefulWidget {
  const _BarHost();

  @override
  State<_BarHost> createState() => _BarHostState();
}

class _BarHostState extends State<_BarHost> {
  int selected = 0;

  @override
  Widget build(BuildContext context) => LiquidGlassQuality(
    reduced: true,
    child: Scaffold(
      body: const SizedBox.expand(),
      bottomNavigationBar: LiquidGlassSplitBottomBar(
        selectedIndex: selected,
        onTabSelected: (i) => setState(() => selected = i),
        onActionPressed: () {},
        items: [
          for (final title in _titles)
            LiquidTabItem(icon: Icons.circle_outlined, title: title),
        ],
      ),
    ),
  );
}

void main() {
  group('Нижняя панель', () {
    // Первый ребёнок Flow — пилюля.
    Rect pill(WidgetTester tester) => tester.getRect(
      find
          .descendant(
            of: find.byType(Flow),
            matching: find.byType(DecoratedBox),
          )
          .first,
    );
    Rect tab(WidgetTester tester, int i) =>
        tester.getRect(find.byKey(Key('nav_tab_$i')));

    testWidgets('пилюля переезжает к вкладке, не меняя размера', (
      tester,
    ) async {
      _phone(tester);
      await tester.pumpWidget(wrapWithGlass(const _BarHost()));
      final start = pill(tester);

      await tester.tap(find.byKey(const Key('nav_tab_3')));
      await tester.pump();
      var previous = start.left;
      var between = 0;
      for (var i = 0; i < 40; i++) {
        await tester.pump(_frame);
        final now = pill(tester);
        expect(now.width, moreOrLessEquals(start.width, epsilon: 0.01));
        expect(now.height, moreOrLessEquals(start.height, epsilon: 0.01));
        expect(now.left, greaterThanOrEqualTo(previous));
        if (now.left > start.left + 1 && now.left < tab(tester, 3).left - 1) {
          between++;
        }
        previous = now.left;
      }
      expect(between, greaterThan(5));

      await tester.pumpAndSettle();
      // Зоны нажатия шире нарисованного: до края капсулы (6) и по 48 соседям.
      expect(
        pill(tester).right,
        moreOrLessEquals(tab(tester, 3).right - 8, epsilon: 0.01),
      );
      expect(pill(tester).width, moreOrLessEquals(start.width, epsilon: 0.01));
      expect(tab(tester, 0).width, 48);
      expect(tab(tester, 0).height, greaterThanOrEqualTo(48));
      expect(find.text('Профиль'), findsOneWidget);
      expect(find.text('Поиск'), findsNothing);
    });

    testWidgets('быстрые нажатия: без скачка и точно к последней', (
      tester,
    ) async {
      _phone(tester);
      await tester.pumpWidget(wrapWithGlass(const _BarHost()));
      await tester.pump();

      var previous = pill(tester).left;
      for (final target in [3, 1, 2, 0, 3, 0]) {
        await tester.tap(find.byKey(Key('nav_tab_$target')));
        for (var i = 0; i < 5; i++) {
          await tester.pump(_frame);
          final now = pill(tester).left;
          // Весь путь — 132 px; за кадр пилюля проходит малую его часть.
          expect((now - previous).abs(), lessThan(32));
          previous = now;
        }
      }
      await tester.pumpAndSettle();
      expect(pill(tester).left, tab(tester, 0).left + 8);
      expect(find.text('Поиск'), findsOneWidget);
      expect(tester.hasRunningAnimations, isFalse);
    });

    testWidgets('при «уменьшении движения» пилюля сразу на месте', (
      tester,
    ) async {
      _reduceMotion(tester);
      _phone(tester);
      await tester.pumpWidget(wrapWithGlass(const _BarHost()));
      await tester.tap(find.byKey(const Key('nav_tab_2')));
      await tester.pump();
      expect(
        pill(tester).left,
        moreOrLessEquals(tab(tester, 2).left, epsilon: 0.01),
      );
      expect(find.text('Поиск'), findsNothing);
      expect(tester.hasRunningAnimations, isFalse);
    });

    for (final (width, scale) in [(360.0, 1.5), (360.0, 2.0), (320.0, 1.0)]) {
      testWidgets('подпись помещается: ширина $width, шрифт $scale', (
        tester,
      ) async {
        _phone(tester, Size(width, 640));
        tester.platformDispatcher.textScaleFactorTestValue = scale;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        await tester.pumpWidget(wrapWithGlass(const _BarHost()));
        for (var i = 0; i < _titles.length; i++) {
          await tester.tap(find.byKey(Key('nav_tab_$i')));
          await tester.pumpAndSettle();
          final label = tester.getRect(find.text(_titles[i]));
          expect(label.left, greaterThan(pill(tester).left + 22));
          expect(label.right, lessThanOrEqualTo(pill(tester).right));
          // Не обрезана, а ужата целиком: строка получила всю свою ширину.
          expect(
            tester
                .renderObject<RenderBox>(find.text(_titles[i]))
                .getMaxIntrinsicWidth(double.infinity),
            lessThanOrEqualTo(
              tester.renderObject<RenderBox>(find.text(_titles[i])).size.width,
            ),
          );
        }
      });
    }
  });

  group('Смена вкладок', () {
    Widget host(int index) => MaterialApp(
      home: TabSwitcher(
        index: index,
        children: [
          for (var i = 0; i < 3; i++)
            Center(child: Text('вкладка $i', key: ValueKey('t$i'))),
        ],
      ),
    );

    testWidgets('новая подъезжает, прежняя гаснет и прячется', (tester) async {
      await tester.pumpWidget(host(0));
      final rest = tester.getTopLeft(find.byKey(const ValueKey('t0'))).dx;
      await tester.pumpWidget(host(1));
      await tester.pump(const Duration(milliseconds: 40));

      final incoming = find.byKey(const ValueKey('t1'));
      expect(_opacityAbove(tester, incoming), inExclusiveRange(0, 1));
      expect(tester.getTopLeft(incoming).dx, greaterThan(rest));
      expect(
        _opacityAbove(tester, find.byKey(const ValueKey('t0'))),
        lessThan(0.5),
      );

      await tester.pumpAndSettle();
      expect(_opacityAbove(tester, incoming), 1);
      expect(tester.getTopLeft(incoming).dx, rest);
      expect(find.byKey(const ValueKey('t0')), findsNothing);
    });

    testWidgets('возврат на полпути продолжает с того же кадра', (
      tester,
    ) async {
      await tester.pumpWidget(host(0));
      await tester.pumpWidget(host(1));
      await tester.pump(const Duration(milliseconds: 30));
      final first = find.byKey(const ValueKey('t0'));
      final before = _opacityAbove(tester, first);
      expect(before, inExclusiveRange(0, 1));

      await tester.pumpWidget(host(0));
      expect(_opacityAbove(tester, first), moreOrLessEquals(before));
      await tester.pumpWidget(host(2));
      await tester.pumpWidget(host(0));
      await tester.pumpAndSettle();
      expect(_opacityAbove(tester, first), 1);
      expect(find.byKey(const ValueKey('t1')), findsNothing);
      expect(find.byKey(const ValueKey('t2')), findsNothing);
    });

    testWidgets('при «уменьшении движения» меняется сразу', (tester) async {
      _reduceMotion(tester);
      await tester.pumpWidget(host(0));
      await tester.pumpWidget(host(2));
      expect(_opacityAbove(tester, find.byKey(const ValueKey('t2'))), 1);
      expect(find.byKey(const ValueKey('t0')), findsNothing);
      expect(tester.hasRunningAnimations, isFalse);
    });
  });

  group('PressableScale', () {
    Widget card({VoidCallback? onButton}) => wrapWithGlass(
      Scaffold(
        body: ListView(
          children: [
            PressableScale(
              key: const Key('card'),
              child: Card(
                child: Column(
                  children: [
                    const SizedBox(height: 80, child: Text('карточка')),
                    FilledButton(
                      onPressed: onButton ?? () {},
                      child: const Text('кнопка'),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 2000),
          ],
        ),
      ),
    );
    final pressable = find.byKey(const Key('card'));

    testWidgets('короткий тап дожимается и отпускает', (tester) async {
      await tester.pumpWidget(card());
      await tester.tap(find.text('карточка'));
      var min = 1.0;
      for (var i = 0; i < 30; i++) {
        await tester.pump(_frame);
        final scale = _scaleOf(tester, pressable);
        if (scale < min) min = scale;
      }
      expect(min, moreOrLessEquals(PressableScale.pressedScale, epsilon: 1e-3));
      await tester.pumpAndSettle();
      expect(_scaleOf(tester, pressable), 1);
    });

    testWidgets('прокрутка отпускает карточку', (tester) async {
      await tester.pumpWidget(card());
      final gesture = await tester.startGesture(
        tester.getCenter(find.text('карточка')),
      );
      await tester.pump();
      await tester.pump(AppMotion.fast);
      expect(_scaleOf(tester, pressable), lessThan(1));
      await gesture.moveBy(const Offset(0, -40));
      await tester.pumpAndSettle();
      expect(_scaleOf(tester, pressable), 1);
      await gesture.up();
      await tester.pumpAndSettle();
    });

    testWidgets('кнопка внутри не поджимает всю карточку', (tester) async {
      var pressed = 0;
      await tester.pumpWidget(card(onButton: () => pressed++));
      final gesture = await tester.startGesture(
        tester.getCenter(find.text('кнопка')) + const Offset(60, 0),
      );
      await tester.pump();
      await tester.pump(AppMotion.fast);
      expect(_scaleOf(tester, pressable), 1);
      await gesture.up();
      await tester.pumpAndSettle();
      expect(pressed, 1);
    });
  });

  group('Загрузка → данные', () {
    Widget host({required bool loading, SkeletonShape? shape}) => wrapWithGlass(
      Scaffold(
        body: AppStateSwitcher(
          child: loading
              ? LoadingView(
                  key: const ValueKey('l'),
                  shape: shape ?? SkeletonShape.people,
                )
              : RevealList(
                  key: const ValueKey('d'),
                  itemCount: 20,
                  itemBuilder: (_, i) =>
                      SizedBox(height: 60, child: Text('строка $i')),
                ),
        ),
      ),
    );

    testWidgets('скелетон не съезжает и перестаёт пульсировать', (
      tester,
    ) async {
      _phone(tester);
      await tester.pumpWidget(host(loading: true));
      final top = tester.getTopLeft(find.byType(Card).first);
      await tester.pumpWidget(host(loading: false));
      await tester.pump(const Duration(milliseconds: 32));
      expect(tester.getTopLeft(find.byType(Card).first), top);

      await tester.pumpAndSettle();
      expect(find.byType(LoadingView), findsNothing);
      expect(tester.hasRunningAnimations, isFalse);
    });

    testWidgets('нижние строки не появляются раньше верхних', (tester) async {
      _phone(tester);
      await tester.pumpWidget(host(loading: false));
      for (var i = 0; i < 25; i++) {
        await tester.pump(_frame);
        final values = [
          for (var row = 0; row < 11; row++)
            _opacityAbove(tester, find.text('строка $row')),
        ];
        for (var row = 1; row < values.length; row++) {
          expect(values[row], lessThanOrEqualTo(values[row - 1]));
        }
      }
      await tester.pumpAndSettle();
    });

    testWidgets('обновление списка не повторяет каскад', (tester) async {
      await tester.pumpWidget(host(loading: false));
      await tester.pumpAndSettle();
      await tester.pumpWidget(host(loading: false));
      await tester.pump(_frame);
      expect(_opacityAbove(tester, find.text('строка 0')), 1);
    });

    for (final shape in SkeletonShape.values) {
      testWidgets('скелетон ${shape.name}: 320 dp и крупный шрифт', (
        tester,
      ) async {
        _phone(tester, const Size(320, 480));
        tester.platformDispatcher.textScaleFactorTestValue = 2;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        await tester.pumpWidget(host(loading: true, shape: shape));
        await tester.pump(_frame);
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('скелетон стоит на месте при «уменьшении движения»', (
      tester,
    ) async {
      _reduceMotion(tester);
      await tester.pumpWidget(host(loading: true));
      await tester.pump();
      expect(tester.hasRunningAnimations, isFalse);
      await tester.pumpWidget(host(loading: false));
      await tester.pump();
      expect(find.byType(LoadingView), findsNothing);
      expect(find.text('строка 0'), findsOneWidget);
    });
  });

  group('Появление', () {
    testWidgets('ждёт, пока экран станет виден', (tester) async {
      Widget host({required bool visible}) => MaterialApp(
        home: TickerMode(
          enabled: visible,
          child: const FadeSlideIn(child: Text('блок')),
        ),
      );
      await tester.pumpWidget(host(visible: false));
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpWidget(host(visible: true));
      await tester.pump(const Duration(milliseconds: 60));
      expect(_opacityAbove(tester, find.text('блок')), inExclusiveRange(0, 1));
      await tester.pumpAndSettle();
      expect(_opacityAbove(tester, find.text('блок')), 1);
    });

    testWidgets('onceId: уже показанное не повторяется, новое появляется', (
      tester,
    ) async {
      Widget host(List<String> ids) => MaterialApp(
        home: Column(
          children: [
            for (final id in ids)
              FadeSlideIn(
                key: ValueKey(id),
                onceId: id,
                child: Text(id),
              ),
          ],
        ),
      );
      await tester.pumpWidget(host(['а']));
      await tester.pumpAndSettle();
      await tester.pumpWidget(host([]));
      await tester.pumpWidget(host(['а', 'б']));
      await tester.pump(const Duration(milliseconds: 32));
      expect(_opacityAbove(tester, find.text('а')), 1);
      expect(_opacityAbove(tester, find.text('б')), inExclusiveRange(0, 1));
      await tester.pumpAndSettle();
    });

    testWidgets('под заставкой экран не анимируется, при открытии оживает', (
      tester,
    ) async {
      late BuildContext inner;
      await tester.pumpWidget(
        wrapWithL10n(
          ServiceSplash(
            ready: true,
            child: Builder(
              builder: (context) {
                inner = context;
                return const SizedBox.expand();
              },
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 500));
      expect(TickerMode.valuesOf(inner).enabled, isFalse);
      await tester.tap(find.byKey(const Key('service_splash')));
      await tester.pump();
      expect(TickerMode.valuesOf(inner).enabled, isTrue);
      await tester.pumpAndSettle();
      expect(TickerMode.valuesOf(inner).enabled, isTrue);
    });
  });

  group('Открытие экрана', () {
    const backing = ValueKey('page-backing');

    Future<void> open(WidgetTester tester) async {
      await tester.pumpWidget(
        wrapWithGlass(
          Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const Scaffold(body: Text('второй')),
                  ),
                ),
                child: const Text('первый'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('первый'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
    }

    Future<void> gesture(WidgetTester tester, String method) async {
      await tester.binding.defaultBinaryMessenger.handlePlatformMessage(
        'flutter/backgesture',
        const StandardMethodCodec().encodeMethodCall(
          MethodCall(
            method,
            method == 'cancelBackGesture' || method == 'commitBackGesture'
                ? null
                : <String, Object?>{
                    'touchOffset': <double>[5, 300],
                    'progress': method == 'startBackGesture' ? 0.0 : 0.4,
                    'swipeEdge': 0,
                  },
          ),
        ),
        (_) {},
      );
      await tester.pump();
    }

    testWidgets('Android: фон приложения не перекрывается заливкой', (
      tester,
    ) async {
      await open(tester);
      final surface = Theme.of(
        tester.element(find.text('второй')),
      ).colorScheme.surface;
      final fills = tester
          .widgetList<ColoredBox>(find.byType(ColoredBox))
          .where((box) => box.color == surface);
      expect(fills, isEmpty);
      expect(find.byKey(backing), findsNothing);
      await tester.pumpAndSettle();
      expect(find.text('первый'), findsNothing);
    });

    testWidgets('Android: при жесте «назад» у экрана свой фон', (tester) async {
      await open(tester);
      await tester.pumpAndSettle();
      await gesture(tester, 'startBackGesture');
      await gesture(tester, 'updateBackGestureProgress');
      expect(find.byKey(backing), findsOneWidget);
      expect(find.text('первый'), findsOneWidget);

      await gesture(tester, 'commitBackGesture');
      await tester.pumpAndSettle();
      expect(find.text('второй'), findsNothing);
      expect(find.text('первый'), findsOneWidget);
    });

    testWidgets(
      'iOS: фон есть только пока экран едет',
      (tester) async {
        await open(tester);
        expect(find.byKey(backing), findsOneWidget);
        await tester.pumpAndSettle();
        expect(find.byKey(backing), findsNothing);
      },
      variant: TargetPlatformVariant.only(TargetPlatform.iOS),
    );
  });

  group('Диалог и шторка', () {
    Widget host({void Function(BuildContext context)? onTap}) => wrapWithGlass(
      LiquidGlassQuality(
        reduced: true,
        child: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => onTap!(context),
              child: const Text('открыть'),
            ),
          ),
        ),
      ),
    );
    void dialog(BuildContext context) => showGlassDialog<void>(
      context: context,
      builder: (_) => const AlertDialog(
        insetPadding: EdgeInsets.zero,
        title: Text('Заголовок'),
        content: TextField(),
      ),
    );
    final panel = find.byType(LiquidGlassSurface);

    testWidgets('диалог ростом с содержимое и поднимается над клавиатурой', (
      tester,
    ) async {
      _phone(tester);
      await tester.pumpWidget(host(onTap: dialog));
      await tester.tap(find.text('открыть'));
      await tester.pumpAndSettle();
      expect(tester.getSize(panel).height, lessThan(300));
      expect(tester.getCenter(panel).dy, moreOrLessEquals(380, epsilon: 1));

      tester.view.viewInsets = const FakeViewPadding(bottom: 300);
      await tester.pumpAndSettle();
      expect(tester.getSize(panel).height, lessThan(300));
      expect(tester.getRect(panel).bottom, lessThanOrEqualTo(460));
    });

    testWidgets('длинный диалог остаётся в пределах экрана', (tester) async {
      _phone(tester, const Size(320, 480));
      await tester.pumpWidget(
        host(
          onTap: (context) => showGlassDialog<void>(
            context: context,
            builder: (_) => AlertDialog(
              insetPadding: EdgeInsets.zero,
              scrollable: true,
              content: Text('строка\n' * 80),
            ),
          ),
        ),
      );
      await tester.tap(find.text('открыть'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(tester.getSize(panel).height, lessThanOrEqualTo(480 - 48));
    });

    testWidgets('диалог подрастает; при «уменьшении движения» — сразу', (
      tester,
    ) async {
      await tester.pumpWidget(host(onTap: dialog));
      await tester.tap(find.text('открыть'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 32));
      final scale = find.ancestor(
        of: panel,
        matching: find.byType(ScaleTransition),
      );
      expect(
        tester.widget<ScaleTransition>(scale.first).scale.value,
        inExclusiveRange(0.94, 1),
      );
      await tester.pumpAndSettle();
      expect(tester.widget<ScaleTransition>(scale.first).scale.value, 1);
    });

    testWidgets('слабый GPU: стекло без blur и непрозрачное', (tester) async {
      await tester.pumpWidget(
        wrapWithGlass(
          const LiquidGlassQuality(
            reduced: true,
            child: LiquidGlassSurface(child: SizedBox(height: 40)),
          ),
        ),
      );
      expect(find.byType(BackdropFilter), findsNothing);
      final fill = tester.widget<ColoredBox>(
        find.descendant(of: panel, matching: find.byType(ColoredBox)).first,
      );
      expect(fill.color.a, 1);
    });

    testWidgets('шторка выбора открывается поверх нижней панели', (
      tester,
    ) async {
      _phone(tester);
      String? picked;
      await tester.pumpWidget(
        wrapWithGlass(
          Scaffold(
            extendBody: true,
            // Как вкладка: у содержимого свой навигатор.
            body: Navigator(
              onGenerateRoute: (_) => MaterialPageRoute<void>(
                builder: (_) => Scaffold(
                  body: Center(
                    child: GlassPickerField<String>(
                      label: 'Город',
                      options: [
                        for (var i = 0; i < 6; i++)
                          GlassOption(value: '$i', label: 'город $i'),
                      ],
                      onChanged: (value) => picked = value,
                    ),
                  ),
                ),
              ),
            ),
            bottomNavigationBar: Container(height: 90, color: Colors.white),
          ),
        ),
      );
      await tester.tap(find.byType(GlassPickerField<String>));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('glass_option_5')));
      await tester.pumpAndSettle();
      expect(picked, '5');
    });
  });

  testWidgets('успех отмечен галочкой, обычное сообщение — нет', (
    tester,
  ) async {
    late BuildContext context;
    await tester.pumpWidget(
      wrapWithGlass(
        Scaffold(
          body: Builder(
            builder: (c) {
              context = c;
              return const SizedBox.expand();
            },
          ),
        ),
      ),
    );
    showAppSnackBar(context, 'Готово', success: true);
    await tester.pumpAndSettle();
    expect(find.text('Готово'), findsOneWidget);
    expect(find.byIcon(Icons.check_circle), findsOneWidget);

    showAppSnackBar(context, 'Ошибка');
    await tester.pumpAndSettle();
    expect(find.text('Ошибка'), findsOneWidget);
    expect(find.byIcon(Icons.check_circle), findsNothing);
  });

  testWidgets('сегменты: пилюля едет сдвигом и встаёт на место', (
    tester,
  ) async {
    Widget host(int selected) => wrapWithGlass(
      Center(
        child: SizedBox(
          width: 306,
          child: LiquidGlassSegmentedControl<int>(
            segments: [
              for (var i = 0; i < 3; i++)
                LiquidGlassSegment(value: i, title: 'с$i'),
            ],
            selected: selected,
            onChanged: (_) {},
          ),
        ),
      ),
    );
    double left() => tester
        .getTopLeft(
          find.descendant(
            of: find.byType(AnimatedSlide),
            matching: find.byType(DecoratedBox),
          ),
        )
        .dx;
    await tester.pumpWidget(host(0));
    final start = left();
    await tester.pumpWidget(host(2));
    await tester.pump(const Duration(milliseconds: 30));
    final middle = left();
    expect(middle, greaterThan(start));
    await tester.pumpAndSettle();
    expect(left(), greaterThan(middle));
    final segment = tester.getCenter(find.text('с2')).dx;
    final pill = tester.getCenter(
      find.descendant(
        of: find.byType(AnimatedSlide),
        matching: find.byType(DecoratedBox),
      ),
    );
    expect(pill.dx, moreOrLessEquals(segment, epsilon: 1));
  });

  testWidgets('шаги заказа: форма не перестраивается на каждом кадре', (
    tester,
  ) async {
    await setupDemoDependencies();
    addTearDown(tearDownDependencies);
    await tester.pumpWidget(wrapWithL10n(const CreateOrderPage()));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(ExpansionTile).first);
    await tester.pumpAndSettle();
    await tester.tap(
      find
          .byWidgetPredicate(
            (w) =>
                w.key is ValueKey<String> &&
                (w.key! as ValueKey<String>).value.startsWith(
                  'draft_subcategory_',
                ),
          )
          .first,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('next_step_button')));
    await tester.pump();

    final field = find.byKey(const Key('order_title_field'));
    final before = tester.widget(field);
    await tester.pump(const Duration(milliseconds: 48));
    await tester.pump(const Duration(milliseconds: 48));
    expect(tester.widget(field), same(before));
    await tester.pumpAndSettle();
  });

  testWidgets('заказ: обновление не мигает скелетоном', (tester) async {
    await setupDemoDependencies();
    addTearDown(tearDownDependencies);
    await loginDemo();
    final orders = await getIt<OrdersRepository>().myOrders();
    await tester.pumpWidget(
      wrapWithL10n(
        RepositoryProvider<ChatRepository>.value(
          value: getIt<ChatRepository>(),
          child: OrderDetailsPage(orderId: orders.items.first.id),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final content = find.byKey(const ValueKey('order-content'));
    expect(content, findsOneWidget);

    final reload = tester.element(content).read<OrderDetailsCubit>().load();
    for (var i = 0; i < 20; i++) {
      await tester.pump(_frame);
      expect(content, findsOneWidget);
      expect(find.byType(LoadingView), findsNothing);
    }
    await tester.pumpAndSettle();
    await reload;
  });

  testWidgets('чат: ответ собеседника появляется с движением, история — нет', (
    tester,
  ) async {
    await setupDemoDependencies();
    addTearDown(tearDownDependencies);
    await loginDemo();
    final chat = _LiveChatRepository(getIt<ChatRepository>());
    await getIt.unregister<ChatRepository>();
    getIt.registerSingleton<ChatRepository>(chat);
    await tester.pumpWidget(
      wrapWithL10n(const ChatPage(chatId: 'chat-1', title: 'Фирдавс')),
    );
    await tester.pumpAndSettle();
    const enter = ValueKey('enter_live');
    expect(
      find.byWidgetPredicate(
        (w) =>
            w.key is ValueKey<String> &&
            (w.key! as ValueKey<String>).value.startsWith('enter_'),
      ),
      findsNothing,
    );

    chat.incoming = true;
    await tester.pump(const Duration(seconds: 10));
    for (var i = 0; i < 10 && find.byKey(enter).evaluate().isEmpty; i++) {
      await tester.pump(_frame);
    }
    expect(find.byKey(enter), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 32));
    expect(
      _opacityAbove(tester, find.text('Уже выезжаю')),
      inExclusiveRange(0, 1),
    );
    await tester.pumpAndSettle();
    expect(find.text('Уже выезжаю'), findsOneWidget);
    expect(find.byKey(enter), findsNothing);
  });
}

/// Demo-чат, в который по команде приходит ответ собеседника.
class _LiveChatRepository implements ChatRepository {
  _LiveChatRepository(this._inner);

  final ChatRepository _inner;
  bool incoming = false;

  @override
  Future<paged.Page<ChatMessage>> messages(String chatId, {int page = 1}) async {
    final result = await _inner.messages(chatId, page: page);
    if (!incoming) return result;
    return paged.Page(
      items: [
        ...result.items,
        ChatMessage(
          id: 'live',
          senderId: 'собеседник',
          body: 'Уже выезжаю',
          createdAt: DateTime(2030),
        ),
      ],
      currentPage: result.currentPage,
      hasMore: result.hasMore,
    );
  }

  @override
  Future<ChatMessage> send(
    String chatId,
    String body, {
    String? attachmentPath,
  }) => _inner.send(chatId, body, attachmentPath: attachmentPath);

  @override
  Future<ChatThread> openWithSpecialist(String specialistId) =>
      _inner.openWithSpecialist(specialistId);

  @override
  Future<ChatThread?> threadForOrder(String orderId, {String? specialistId}) =>
      _inner.threadForOrder(orderId, specialistId: specialistId);

  @override
  Future<paged.Page<ChatThread>> threads({int page = 1}) =>
      _inner.threads(page: page);
}
