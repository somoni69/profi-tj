import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:profi_tj/core/a11y/large_text.dart';
import 'package:profi_tj/core/errors/failures.dart';
import 'package:profi_tj/core/glass/liquid_glass.dart';
import 'package:profi_tj/core/l10n/l10n.dart';
import 'package:profi_tj/core/theme/app_theme.dart';
import 'package:profi_tj/core/utils/money.dart';
import 'package:profi_tj/core/utils/validators.dart';
import 'package:profi_tj/core/widgets/common_widgets.dart';
import 'package:profi_tj/features/orders/domain/entities.dart';
import 'package:profi_tj/features/orders/presentation/widgets/bid_card.dart';
import 'package:profi_tj/features/specialist/domain/entities.dart';

import '../helpers/harness.dart';
import 'audit.dart';
import 'walk.dart';

/// Что именно слышит человек с TalkBack и как выглядит крупный шрифт там, где
/// одного обхода экранов мало.
void main() {
  final ru = lookupAppL10n(const Locale('ru'));
  final tg = lookupAppL10n(const Locale('tg'));

  group('TalkBack', () {
    const mode = (
      size: Size(360, 740),
      scale: 1.0,
      theme: Brightness.light,
      locale: 'ru',
    );

    testWidgets('вход: поле называется «Номер телефона», ошибка звучит сама', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      final walk = Walk(tester, mode, (_) async {});
      await walk.start(Visitor.guest);
      walk.router.push('/auth');
      await walk.settle();

      expect(A11yAudit.dump(tester), contains('поле «Номер телефона» = «+992 » [tap]'));

      await walk.type('phone_field', '+992901234567');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await walk.settle();
      await walk.type('code_field', '2222');
      await walk.settle();
      expect(A11yAudit.dump(tester), contains('объявляется «Неверный код»'));

      await walk.finish();
      semantics.dispose();
    });

    testWidgets('новый заказ: шаг назван одной фразой, выбор услуги слышен', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      final walk = Walk(tester, mode, (_) async {});
      await walk.start(Visitor.guest);
      await walk.open('/order/create');
      expect(
        A11yAudit.dump(tester).take(3),
        [
          'кнопка «» tip «Назад» [tap]',
          'заголовок «Новый заказ»',
          'объявляется «Шаг 1 из 3: Услуга»',
        ],
      );

      await walk.tap('draft_category_cat-appliances');
      await walk.tap('draft_subcategory_sub-washing');
      expect(
        A11yAudit.dump(tester),
        contains('кнопка выбрано «Стиральные машины» [tap]'),
      );
      await walk.finish();
      semantics.dispose();
    });

    testWidgets('отклик: сначала кто, потом цена и текст', (tester) async {
      final semantics = tester.ensureSemantics();
      await tester.pumpWidget(
        wrapWithGlass(
          Scaffold(
            body: BidCardWidget(
              bid: Bid(
                id: 'b',
                orderId: 'o',
                specialist: const SpecialistCard(
                  id: 's',
                  name: 'Фирдавс',
                  ratingAvg: 4.9,
                  reviewsCount: 1,
                ),
                proposedPrice: 80,
                message: 'Приеду сегодня',
                paidAmount: 5,
                createdAt: DateTime(2026, 12, 20),
              ),
              onOpenProfile: () {},
              onChoose: () {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final stops = A11yAudit.dump(tester);
      expect(
        stops.first,
        'кнопка «Фирдавс ⏎ Рейтинг 4.9 из 5 ⏎ 1 отзыв ⏎ Открыть анкету» [tap]',
      );
      expect(stops[1], '«Цена: 80 сомони ⏎ Приеду сегодня»');
      semantics.dispose();
    });

    testWidgets('ожидание и ошибка слышны, а не пустая кнопка', (tester) async {
      final semantics = tester.ensureSemantics();
      await tester.pumpWidget(
        wrapWithGlass(
          const Scaffold(
            body: FilledButton(onPressed: null, child: BusyIndicator()),
          ),
        ),
      );
      expect(A11yAudit.dump(tester), ['кнопка выкл «Загрузка…»']);

      await tester.pumpWidget(
        wrapWithGlass(const Scaffold(body: ErrorView(failure: NetworkFailure()))),
      );
      await tester.pumpAndSettle();
      expect(A11yAudit.dump(tester), [
        'объявляется «Что-то пошло не так ⏎ Нет связи. Проверьте интернет»',
      ]);
      semantics.dispose();
    });

    testWidgets('таджикский: календарь и «Закрыть» не по-русски', (
      tester,
    ) async {
      late MaterialLocalizations strings;
      await tester.pumpWidget(
        wrapWithL10n(
          Builder(
            builder: (context) {
              strings = MaterialLocalizations.of(context);
              return const SizedBox();
            },
          ),
          locale: const Locale('tg'),
        ),
      );
      await tester.pumpAndSettle();
      final day = DateTime(2026, 12, 29);
      expect(strings.formatMonthYear(day), 'декабр 2026');
      expect(strings.formatFullDate(day), 'сешанбе, 29 декабри 2026');
      expect(strings.narrowWeekdays[strings.firstDayOfWeekIndex], 'Д');
      expect(strings.scrimLabel, tg.close);
    });
  });

  group('Крупный шрифт', () {
    setUpAll(loadAppFonts);

    test('обычный размер не меняется, заголовки растут ровно, а не вдвое', () {
      const normal = EvenTextScaler(TextScaler.noScaling);
      for (final size in [11.0, 14.0, 20.0, 28.0]) {
        expect(normal.scale(size), size);
      }
      const large = EvenTextScaler(TextScaler.linear(2));
      expect(large.scale(12), 24);
      expect(large.scale(14), 28);
      expect(large.scale(20), 34);
      var previous = 0.0;
      for (var size = 8.0; size < 40; size++) {
        expect(large.scale(size), greaterThan(previous));
        previous = large.scale(size);
      }
    });

    for (final (scale, stacked) in [(1.0, false), (1.5, true), (2.0, true)]) {
      testWidgets('переключатель при ×$scale: подписи в полный размер', (
        tester,
      ) async {
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = const Size(320, 640);
        tester.platformDispatcher.textScaleFactorTestValue = scale;
        addTearDown(tester.view.reset);
        addTearDown(tester.platformDispatcher.clearAllTestValues);
        String? chosen;
        await tester.pumpWidget(
          wrapWithGlass(
            Scaffold(
              body: Center(
                child: LiquidGlassSegmentedControl<String>(
                  segments: [
                    LiquidGlassSegment(value: 'a', title: tg.urgencyUrgent),
                    LiquidGlassSegment(value: 'b', title: tg.urgencyToday),
                    LiquidGlassSegment(value: 'c', title: tg.urgencyFlexible),
                  ],
                  selected: 'a',
                  onChanged: (value) => chosen = value,
                ),
              ),
            ),
          ),
        );
        Rect rect(String text) => tester.getRect(find.text(text));
        final first = rect(tg.urgencyUrgent);
        final last = rect(tg.urgencyFlexible);
        expect(last.top > first.bottom, stacked);
        // getRect учитывает ужатие: подпись не ниже строки 13 × масштаб.
        for (final segment in [first, last]) {
          expect(segment.height, greaterThanOrEqualTo(13 * scale));
        }
        final control = tester.getSize(
          find.byType(LiquidGlassSegmentedControl<String>),
        );
        expect(control.height, stacked ? greaterThanOrEqualTo(144) : 48);
        // Нажатие в любом месте строки, а не только по буквам.
        await tester.tapAt(Offset(last.center.dx, last.center.dy + 18));
        expect(chosen, 'c');
        await tester.pumpAndSettle();
      });
    }
  });

  test('контраст темы: рамки полей, ошибки, серые кнопки, переключатель', () {
    for (final theme in [AppTheme.light(), AppTheme.dark()]) {
      final scheme = theme.colorScheme;
      final border =
          theme.inputDecorationTheme.enabledBorder! as OutlineInputBorder;
      final fill = theme.inputDecorationTheme.fillColor!;
      // Фон экрана — переход между этими двумя.
      for (final page in [scheme.surface, scheme.surfaceContainerHigh]) {
        // Рамку видно хотя бы с одной стороны: заливка поля и фон разные.
        expect(
          math.max(
            A11yAudit.ratio(border.borderSide.color, page),
            A11yAudit.ratio(border.borderSide.color, fill),
          ),
          greaterThanOrEqualTo(3),
        );
        expect(A11yAudit.ratio(scheme.error, page), greaterThanOrEqualTo(4.5));
        for (final style in [
          theme.filledButtonTheme.style!,
          theme.outlinedButtonTheme.style!,
          theme.textButtonTheme.style!,
        ]) {
          final text = style.foregroundColor!.resolve({WidgetState.disabled})!;
          final gray = Color.alphaBlend(
            scheme.onSurface.withValues(alpha: 0.12),
            page,
          );
          expect(A11yAudit.ratio(text, gray), greaterThanOrEqualTo(4.3));
        }
        final thumb = theme.switchTheme.thumbColor!.resolve({})!;
        final track = theme.switchTheme.trackColor!.resolve({})!;
        expect(A11yAudit.ratio(thumb, track), greaterThanOrEqualTo(3));
      }
    }
  });

  group('Тексты', () {
    test('числительные: 0, 1, 2, 5, 11, 21', () {
      const counts = [0, 1, 2, 5, 11, 21];
      expect(counts.map(ru.reviewsCount), [
        'Нет отзывов', '1 отзыв', '2 отзыва', '5 отзывов', //
        '11 отзывов', '21 отзыв',
      ]);
      expect(counts.map(ru.bidsCount), [
        '0 откликов', '1 отклик', '2 отклика', '5 откликов', //
        '11 откликов', '21 отклик',
      ]);
      expect(counts.map(ru.experienceYears), [
        'Опыт не указан', 'Опыт 1 год', 'Опыт 2 года', 'Опыт 5 лет', //
        'Опыт 11 лет', 'Опыт 21 год',
      ]);
      expect(counts.map(ru.completedOrders), [
        'Выполненных заказов пока нет', 'Выполнен 1 заказ', //
        'Выполнено 2 заказа', 'Выполнено 5 заказов', //
        'Выполнено 11 заказов', 'Выполнен 21 заказ',
      ]);
      expect(counts.skip(1).map(ru.unreadCount), [
        '1 новое сообщение', '2 новых сообщения', '5 новых сообщений', //
        '11 новых сообщений', '21 новое сообщение',
      ]);
      expect(tg.reviewsCount(0), 'Шарҳ нест');
      expect(tg.reviewsCount(21), '21 шарҳ');
      expect(tg.experienceYears(5), 'Таҷриба 5 сол');
      expect(tg.unreadCount(2), '2 паёми нав');
    });

    test('суммы и телефон — как пишет человек', () {
      expect(formatSomoni(7), '7');
      expect(formatSomoni(12.5), '12,50');
      expect(formatSomoni(1500), '1\u00A0500');
      expect(formatSomoni(1234567.89), '1\u00A0234\u00A0567,89');
      expect(formatSomoni(-7), '-7');
      expect(ru.priceFrom(formatSomoni(80)), 'от 80 сомони');
      expect(PhoneValidator.pretty('+992901234567'), '+992 90 123 45 67');
      expect(PhoneValidator.pretty('112'), '112');
    });

    test('ничего не обещаем сверх сервиса', () {
      for (final l10n in [ru, tg]) {
        // Анкета без проверенного паспорта в каталоге бывает: знак — у проверенных.
        expect(l10n.onboardingSubtitle, contains(l10n.passportVerified));
        // Приветственного бонуса нет (AGENTS.md п. 5).
        expect(l10n.becomeSpecialistPromo('').contains('100'), isFalse);
      }
    });
  });
}
