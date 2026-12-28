import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:profi_tj/core/glass/liquid_glass.dart';
import 'package:profi_tj/core/widgets/common_widgets.dart';

import '../helpers/harness.dart';

void main() {
  testWidgets('стеклянный диалог: blur, мягкий скрим, key и результат', (
    tester,
  ) async {
    bool? result;
    await tester.pumpWidget(
      wrapWithGlass(
        Scaffold(
          body: Builder(
            builder: (context) => Center(
              child: FilledButton(
                key: const Key('open_dialog'),
                onPressed: () async {
                  result = await showGlassDialog<bool>(
                    context: context,
                    builder: (dialogContext) => AlertDialog(
                      key: const Key('test_dialog'),
                      insetPadding: EdgeInsets.zero,
                      title: const Text('Диалог'),
                      actions: [
                        FilledButton(
                          key: const Key('dialog_ok'),
                          onPressed: () =>
                              Navigator.of(dialogContext).pop(true),
                          child: const Text('OK'),
                        ),
                      ],
                    ),
                  );
                },
                child: const Text('Открыть'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.byKey(const Key('open_dialog')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('test_dialog')), findsOneWidget);
    expect(find.byType(BackdropFilter), findsWidgets);
    final barriers = tester.widgetList<ModalBarrier>(
      find.byType(ModalBarrier),
    );
    // Мягче стандартного black54 (alpha 0x8A).
    expect(
      barriers.any((b) => b.color != null && b.color!.a < 0.54),
      isTrue,
    );

    await tester.tap(find.byKey(const Key('dialog_ok')));
    await tester.pumpAndSettle();
    expect(result, isTrue);
  });

  testWidgets('снекбар — стеклянная плашка с читаемым текстом', (tester) async {
    await tester.pumpWidget(
      wrapWithGlass(
        Scaffold(
          body: Builder(
            builder: (context) => Center(
              child: FilledButton(
                key: const Key('show_snack'),
                onPressed: () => showAppSnackBar(context, 'Сообщение'),
                child: const Text('Тост'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.byKey(const Key('show_snack')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('Сообщение'), findsOneWidget);
    expect(find.byType(LiquidGlassSurface), findsOneWidget);
    expect(find.byType(BackdropFilter), findsWidgets);
  });

  testWidgets('option picker: значение и null-опция отличаются от закрытия', (
    tester,
  ) async {
    String? picked = 'unset';
    await tester.pumpWidget(
      wrapWithGlass(
        Scaffold(
          body: Center(
            child: GlassPickerField<String?>(
              key: const Key('picker_field'),
              label: 'Город',
              options: const [
                GlassOption(value: null, label: 'Все'),
                GlassOption(value: 'dushanbe', label: 'Душанбе'),
              ],
              onChanged: (value) => picked = value,
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.byKey(const Key('picker_field')));
    await tester.pumpAndSettle();
    expect(find.byType(BackdropFilter), findsWidgets);
    await tester.tap(find.byKey(const Key('glass_option_1')));
    await tester.pumpAndSettle();
    expect(picked, 'dushanbe');

    // Null-опция «Все» должна применяться, а не считаться закрытием шита.
    await tester.tap(find.byKey(const Key('picker_field')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('glass_option_0')));
    await tester.pumpAndSettle();
    expect(picked, isNull);
  });

  testWidgets('date picker: подтверждение возвращает дату, отмена — null', (
    tester,
  ) async {
    DateTime? result;
    final initial = DateTime(2026, 12, 1);
    await tester.pumpWidget(
      wrapWithGlass(
        Scaffold(
          body: Builder(
            builder: (context) => Center(
              child: FilledButton(
                key: const Key('open_date'),
                onPressed: () async {
                  result = await GlassDatePicker.show(
                    context: context,
                    initialDate: initial,
                    firstDate: DateTime(2026, 11, 1),
                    lastDate: DateTime(2027, 3, 1),
                  );
                },
                child: const Text('Дата'),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.byKey(const Key('open_date')));
    await tester.pumpAndSettle();
    expect(find.byType(CalendarDatePicker), findsOneWidget);
    await tester.tap(find.byKey(const Key('date_picker_confirm')));
    await tester.pumpAndSettle();
    expect(result, initial);

    await tester.tap(find.byKey(const Key('open_date')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Отмена'));
    await tester.pumpAndSettle();
    expect(result, isNull);
  });

  testWidgets('стеклянный FAB нажимается', (tester) async {
    var pressed = 0;
    await tester.pumpWidget(
      wrapWithGlass(
        Scaffold(
          body: Center(
            child: LiquidGlassFab(
              key: const Key('fab'),
              onPressed: () => pressed++,
              icon: Icons.add,
              label: const Text('Создать'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.byKey(const Key('fab')));
    await tester.pump();
    expect(pressed, 1);
    expect(find.byType(BackdropFilter), findsOneWidget);
  });

  testWidgets('сегмент-контрол: трек размыт в обычном режиме', (tester) async {
    await tester.pumpWidget(
      wrapWithGlass(
        Scaffold(
          body: Center(
            child: LiquidGlassSegmentedControl<String>(
              segments: const [
                LiquidGlassSegment(value: 'a', label: Text('A')),
                LiquidGlassSegment(value: 'b', label: Text('B')),
              ],
              selected: 'a',
              onChanged: (_) {},
            ),
          ),
        ),
      ),
    );
    expect(find.byType(BackdropFilter), findsOneWidget);
  });

  testWidgets('reduce transparency: всё стекло сплошное, без blur', (
    tester,
  ) async {
    await tester.pumpWidget(
      wrapWithGlass(
        accessibleNavigation: true,
        Scaffold(
          body: Column(
            children: [
              const LiquidGlassSurface(child: SizedBox(height: 40)),
              LiquidGlassSegmentedControl<String>(
                segments: const [
                  LiquidGlassSegment(value: 'a', label: Text('A')),
                  LiquidGlassSegment(value: 'b', label: Text('B')),
                ],
                selected: 'a',
                onChanged: (_) {},
              ),
              LiquidGlassFab(onPressed: () {}, icon: Icons.add),
            ],
          ),
        ),
      ),
    );
    expect(find.byType(BackdropFilter), findsNothing);
  });

  testWidgets('extendBodyBehindAppBar возвращает высоту панели в padding тела', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1.0;
    tester.view.padding = const FakeViewPadding(top: 24);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPadding);
    double? bodyTop;
    await tester.pumpWidget(
      wrapWithGlass(
        Scaffold(
          extendBodyBehindAppBar: true,
          appBar: LiquidGlassAppBar(title: const Text('Заголовок')),
          body: Builder(
            builder: (context) {
              bodyTop = MediaQuery.paddingOf(context).top;
              return const SizedBox.expand();
            },
          ),
        ),
      ),
    );
    expect(bodyTop, kToolbarHeight + 24);
  });

  testWidgets('нижняя навигация: expanding label — подпись только у активной', (
    tester,
  ) async {
    var selected = 0;
    await tester.pumpWidget(
      wrapWithGlass(
        StatefulBuilder(
          builder: (context, setState) => Scaffold(
            body: const SizedBox.expand(),
            bottomNavigationBar: LiquidGlassSplitBottomBar(
              key: const Key('bottom_nav'),
              selectedIndex: selected,
              onTabSelected: (i) => setState(() => selected = i),
              items: const [
                LiquidTabItem(icon: Icons.search, title: 'Поиск'),
                LiquidTabItem(
                  icon: Icons.receipt_long_outlined,
                  title: 'Мои заказы',
                ),
                LiquidTabItem(icon: Icons.person_outline, title: 'Профиль'),
              ],
            ),
          ),
        ),
      ),
    );
    expect(find.text('Поиск'), findsOneWidget);
    expect(find.text('Мои заказы'), findsNothing);

    await tester.tap(find.byKey(const Key('nav_tab_1')));
    await tester.pumpAndSettle();
    expect(selected, 1);
    expect(find.text('Мои заказы'), findsOneWidget);
    expect(find.text('Поиск'), findsNothing);
  });

  testWidgets('reduced quality: AppBar и сегменты без blur', (tester) async {
    await tester.pumpWidget(
      wrapWithGlass(
        LiquidGlassQuality(
          reduced: true,
          child: Scaffold(
            extendBodyBehindAppBar: true,
            appBar: LiquidGlassAppBar(title: const Text('Т')),
            body: Center(
              child: LiquidGlassSegmentedControl<String>(
                segments: const [
                  LiquidGlassSegment(value: 'a', label: Text('A')),
                  LiquidGlassSegment(value: 'b', label: Text('B')),
                ],
                selected: 'a',
                onChanged: (_) {},
              ),
            ),
          ),
        ),
      ),
    );
    expect(find.byType(BackdropFilter), findsNothing);
  });

  testWidgets('reduced quality: нижняя панель скруглена и непрозрачна', (
    tester,
  ) async {
    var pressed = 0;
    await tester.pumpWidget(
      wrapWithGlass(
        LiquidGlassQuality(
          reduced: true,
          child: Scaffold(
            extendBody: true,
            body: const SizedBox.expand(),
            bottomNavigationBar: LiquidGlassSplitBottomBar(
              selectedIndex: 0,
              onTabSelected: (_) {},
              onActionPressed: () => pressed++,
              actionLabel: 'Создать заказ',
              items: const [
                LiquidTabItem(icon: Icons.search, title: 'Поиск'),
                LiquidTabItem(icon: Icons.person_outline, title: 'Профиль'),
              ],
            ),
          ),
        ),
      ),
    );

    expect(find.byType(BackdropFilter), findsNothing);
    // Без blur заливка раньше рисовалась прямоугольником поверх скругления.
    final clip = find.descendant(
      of: find.byType(LiquidGlassSurface),
      matching: find.byType(ClipRRect),
    );
    expect(clip, findsOneWidget);
    expect(
      tester.widget<ClipRRect>(clip).borderRadius,
      isNot(BorderRadius.zero),
    );
    final fill = tester.widget<ColoredBox>(
      find.descendant(of: clip, matching: find.byType(ColoredBox)).first,
    );
    expect(fill.color.a, 1);

    // У вкладок без видимой подписи и у «+» есть имя для скринридера.
    expect(find.bySemanticsLabel('Профиль'), findsOneWidget);
    expect(find.bySemanticsLabel('Создать заказ'), findsOneWidget);
    await tester.tap(find.byKey(const Key('nav_action')));
    await tester.pumpAndSettle();
    expect(pressed, 1);
  });
}
