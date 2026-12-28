import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:profi_tj/app.dart';
import 'package:profi_tj/core/di/injection.dart';
import 'package:profi_tj/core/glass/liquid_glass.dart';
import 'package:profi_tj/core/motion/app_motion.dart';
import 'package:profi_tj/core/motion/tab_switcher.dart';
import 'package:profi_tj/core/network/paged.dart' as paged;
import 'package:profi_tj/core/settings/settings_cubit.dart';
import 'package:profi_tj/core/splash/service_splash.dart';
import 'package:profi_tj/core/theme/app_theme.dart';
import 'package:profi_tj/features/catalog/presentation/pages/categories_page.dart';
import 'package:profi_tj/features/chat/domain/chat_repository.dart';
import 'package:profi_tj/features/chat/domain/entities.dart';
import 'package:profi_tj/features/chat/presentation/pages/chat_page.dart';
import 'package:profi_tj/features/orders/presentation/pages/create_order_page.dart';

import '../helpers/harness.dart';

/// Цена кадра на дешёвом телефоне: считаем перестройки, раскладки и рисование.
/// Время не меряем — оно зависит от машины.
const _frame = Duration(milliseconds: 16);

/// Сколько раз перестроился каждый вид виджета, пока шёл [body].
Future<Map<String, int>> _rebuilds(Future<void> Function() body) async {
  final counts = <String, int>{};
  debugOnRebuildDirtyWidget = (element, _) => counts.update(
    '${element.widget.runtimeType}',
    (n) => n + 1,
    ifAbsent: () => 1,
  );
  try {
    await body();
  } finally {
    debugOnRebuildDirtyWidget = null;
  }
  return counts;
}

class _Work {
  int paints = 0;
  int layouts = 0;
  int builds = 0;
}

/// Содержимое, которое считает работу над собой.
class _Probe extends StatelessWidget {
  const _Probe(this.work);

  final _Work work;

  @override
  Widget build(BuildContext context) {
    MediaQuery.viewInsetsOf(context);
    work.builds++;
    return LayoutBuilder(
      builder: (context, constraints) {
        work.layouts++;
        return CustomPaint(
          painter: _CountingPainter(work),
          size: constraints.biggest,
        );
      },
    );
  }
}

class _CountingPainter extends CustomPainter {
  _CountingPainter(this.work);

  final _Work work;

  @override
  void paint(Canvas canvas, Size size) => work.paints++;

  @override
  bool shouldRepaint(_CountingPainter oldDelegate) => false;
}

void main() {
  group('Заставка', () {
    testWidgets('стоящая сцена не перестраивается на каждом кадре', (
      tester,
    ) async {
      await tester.pumpWidget(
        wrapWithL10n(const ServiceSplash(ready: true, child: SizedBox())),
      );
      await tester.pump();
      // Услуги на орбите, подписи видны.
      await tester.pump(const Duration(milliseconds: 1050));
      final counts = await _rebuilds(() async {
        for (var i = 0; i < 15; i++) {
          await tester.pump(_frame);
        }
      });
      expect(counts, isEmpty);
      await tester.pumpAndSettle();
    });

    testWidgets('экран под ней рисуется только к открытию', (tester) async {
      final work = _Work();
      await tester.pumpWidget(
        wrapWithL10n(ServiceSplash(ready: true, child: _Probe(work))),
      );
      await tester.pump();
      for (var ms = 0; ms < 2200; ms += 100) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(work.builds, greaterThan(0));
      expect(work.paints, 0);

      // Последние кадры до открытия: картинка уже готова.
      await tester.pump(const Duration(milliseconds: 100));
      expect(work.paints, 1);
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('service_splash')), findsNothing);
    });

    testWidgets('пропущенная тапом заставка показывает экран', (tester) async {
      final work = _Work();
      await tester.pumpWidget(
        wrapWithL10n(ServiceSplash(ready: true, child: _Probe(work))),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      await tester.tap(find.byKey(const Key('service_splash')));
      await tester.pump();
      expect(work.paints, greaterThan(0));
      await tester.pumpAndSettle();
    });
  });

  group('Настройки', () {
    tearDown(tearDownDependencies);

    testWidgets('запись настройки не запускает переход темы', (tester) async {
      await setupDemoDependencies(initialPrefs: {'onboarding_done': true});
      await tester.pumpWidget(const ProfiApp());
      await tester.pumpAndSettle();
      await getIt<SettingsCubit>().setLocale('tg');
      await tester.pump();
      await tester.pump(_frame);
      // Экран уже на новом языке; дальше кадрам делать нечего.
      final counts = await _rebuilds(() async {
        for (var i = 0; i < 5; i++) {
          await tester.pump(_frame);
        }
      });
      expect(counts, isEmpty);
    });

    testWidgets('тёмная тема включается', (tester) async {
      await setupDemoDependencies(initialPrefs: {'onboarding_done': true});
      await tester.pumpWidget(const ProfiApp());
      await tester.pumpAndSettle();
      await getIt<SettingsCubit>().setThemeMode(ThemeMode.dark);
      await tester.pumpAndSettle();
      expect(
        Theme.of(tester.element(find.byType(Scaffold).first)).brightness,
        Brightness.dark,
      );
    });

    testWidgets('память под картинки ограничена', (tester) async {
      await setupDemoDependencies(initialPrefs: {'onboarding_done': true});
      await tester.pumpWidget(const ProfiApp());
      expect(
        PaintingBinding.instance.imageCache.maximumSizeBytes,
        ProfiApp.imageCacheBytes,
      );
      await tester.pumpAndSettle();
    });
  });

  group('Движение не перерисовывает содержимое', () {
    testWidgets('смена вкладки', (tester) async {
      final works = [_Work(), _Work()];
      Widget host(int index) => MaterialApp(
        home: TabSwitcher(
          index: index,
          children: [for (final work in works) _Probe(work)],
        ),
      );
      await tester.pumpWidget(host(0));
      await tester.pumpAndSettle();
      final before = works[0].paints;
      await tester.pumpWidget(host(1));
      for (var i = 0; i < 20; i++) {
        await tester.pump(_frame);
      }
      expect(works[0].paints - before, lessThanOrEqualTo(1));
      expect(works[1].paints, 1);
    });

    testWidgets('появление списка и блока', (tester) async {
      final row = _Work();
      final block = _Work();
      await tester.pumpWidget(
        MaterialApp(
          home: Column(
            children: [
              SizedBox(
                height: 200,
                child: RevealList(
                  itemCount: 1,
                  itemBuilder: (_, _) =>
                      SizedBox(height: 60, child: _Probe(row)),
                ),
              ),
              FadeSlideIn(child: SizedBox(height: 60, child: _Probe(block))),
            ],
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(row.paints, 1);
      expect(block.paints, 1);
    });

    testWidgets('части нижней панели лежат на своих слоях', (tester) async {
      await tester.pumpWidget(
        wrapWithGlass(
          LiquidGlassSplitBottomBar(
            selectedIndex: 0,
            onTabSelected: (_) {},
            items: const [
              LiquidTabItem(icon: Icons.search, title: 'Поиск'),
              LiquidTabItem(icon: Icons.person, title: 'Профиль'),
            ],
          ),
        ),
      );
      final flow = tester.renderObject<RenderBox>(find.byType(Flow));
      var parts = 0;
      flow.visitChildren((child) {
        parts++;
        expect(child.isRepaintBoundary, isTrue);
      });
      expect(parts, greaterThan(0));
    });
  });

  group('Клавиатура не трогает то, чего не видно', () {
    void keyboard(WidgetTester tester, double height) {
      tester.view.viewInsets = FakeViewPadding(bottom: height);
      addTearDown(tester.view.resetViewInsets);
    }

    testWidgets('спрятанную вкладку', (tester) async {
      final works = [_Work(), _Work()];
      Widget host(int index) => MaterialApp(
        home: Scaffold(
          body: TabSwitcher(
            index: index,
            children: [for (final work in works) _Probe(work)],
          ),
        ),
      );
      await tester.pumpWidget(host(1));
      await tester.pumpWidget(host(0));
      await tester.pumpAndSettle();
      final builds = works[1].builds;
      final layouts = works[1].layouts;
      final shown = works[0].layouts;

      for (var i = 1; i <= 5; i++) {
        keyboard(tester, 100.0 * i);
        await tester.pump(_frame);
      }
      expect(works[0].layouts, shown + 5);
      expect(works[1].builds, builds);
      expect(works[1].layouts, layouts);

      // Вернулись — вкладка сразу в текущем размере.
      await tester.pumpWidget(host(1));
      expect(works[1].layouts, greaterThan(layouts));
      expect(
        tester.getSize(find.byType(TabSwitcher)),
        tester.getSize(find.byType(CustomPaint).last),
      );
      await tester.pumpAndSettle();
    });

    testWidgets('экран под открытым', (tester) async {
      final below = _Work();
      final navigator = GlobalKey<NavigatorState>();
      await tester.pumpWidget(
        MaterialApp(
          navigatorKey: navigator,
          theme: AppTheme.light(),
          home: _Probe(below),
        ),
      );
      navigator.currentState!.push(
        MaterialPageRoute<void>(builder: (_) => const Scaffold()),
      );
      await tester.pumpAndSettle();
      final builds = below.builds;
      for (var i = 1; i <= 5; i++) {
        keyboard(tester, 100.0 * i);
        await tester.pump(_frame);
      }
      expect(below.builds, builds);

      navigator.currentState!.pop();
      await tester.pumpAndSettle();
      expect(below.builds, greaterThan(builds));
    });
  });

  group('Ввод текста', () {
    tearDown(tearDownDependencies);

    testWidgets('буква в поиске меняет только результаты', (tester) async {
      await setupDemoDependencies();
      await tester.pumpWidget(wrapWithL10n(const CategoriesPage()));
      await tester.pumpAndSettle();
      final field = find.byKey(const Key('catalog_search_field'));
      await tester.enterText(field, 'ре');
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('catalog_search_clear')), findsOneWidget);

      final counts = await _rebuilds(() async {
        await tester.enterText(field, 'рем');
        await tester.pump();
      });
      expect(counts['TextField'] ?? 0, lessThanOrEqualTo(1));
      expect(counts['Card'], isNull);
      // «Рем» — часть выдачи по «ре»: оставшиеся строки прежние.
      expect(find.byType(ListTile), findsWidgets);
      expect(counts['ListTile'], isNull);

      await tester.tap(find.byKey(const Key('catalog_search_clear')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('catalog_search_clear')), findsNothing);
      expect(find.byType(ExpansionTile), findsWidgets);
    });

    testWidgets('буква в заказе не перестраивает форму', (tester) async {
      await setupDemoDependencies(
        initialPrefs: {'order_draft': '{"step":1,"category_id":"x"}'},
      );
      await tester.pumpWidget(wrapWithL10n(const CreateOrderPage()));
      await tester.pumpAndSettle();
      final field = find.byKey(const Key('order_title_field'));

      // Ошибка поля уходит с первой буквой, как и раньше.
      await tester.tap(find.byKey(const Key('next_step_button')));
      await tester.pumpAndSettle();
      InputDecoration decoration() =>
          tester.widget<TextField>(field).decoration!;
      expect(decoration().errorText, isNotNull);
      await tester.enterText(field, 'К');
      await tester.pump();
      expect(decoration().errorText, isNull);

      final counts = await _rebuilds(() async {
        await tester.enterText(field, 'Кр');
        await tester.pump();
      });
      expect(counts['LiquidGlassAppBar'], isNull);
      expect(counts['FilledButton'], isNull);
      await tester.pumpAndSettle(const Duration(seconds: 1));
    });
  });

  group('Фото в чате', () {
    tearDown(tearDownDependencies);

    for (final (ratio, width) in [(2.0, 400), (3.0, 480)]) {
      testWidgets('декодируется под показ: экран ${ratio}x', (tester) async {
        tester.view.devicePixelRatio = ratio;
        tester.view.physicalSize = Size(360 * ratio, 740 * ratio);
        addTearDown(tester.view.reset);
        await setupDemoDependencies();
        await loginDemo();
        getIt.unregister<ChatRepository>();
        getIt.registerSingleton<ChatRepository>(_PhotoChat());
        await tester.pumpWidget(wrapWithL10n(const ChatPage(chatId: 'c')));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));
        final image = tester.widget<CachedNetworkImage>(
          find.byType(CachedNetworkImage),
        );
        expect(image.memCacheWidth, width);
        await tester.pumpWidget(const SizedBox());
      });
    }
  });
}

class _PhotoChat implements ChatRepository {
  @override
  Future<paged.Page<ChatMessage>> messages(String chatId, {int page = 1}) async =>
      paged.Page(
        items: [
          ChatMessage(
            id: 'm',
            senderId: 'x',
            body: '',
            attachmentUrl: 'https://example.com/p.jpg',
            createdAt: DateTime.utc(2026),
          ),
        ],
      );

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
