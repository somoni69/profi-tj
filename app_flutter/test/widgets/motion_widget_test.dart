import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:profi_tj/core/a11y/large_text.dart';
import 'package:profi_tj/core/di/injection.dart';
import 'package:profi_tj/core/l10n/l10n.dart';
import 'package:profi_tj/core/motion/app_motion.dart';
import 'package:profi_tj/core/widgets/common_widgets.dart';
import 'package:profi_tj/features/auth/domain/entities.dart';
import 'package:profi_tj/features/auth/presentation/cubit/auth_cubit.dart';
import 'package:profi_tj/features/catalog/presentation/pages/categories_page.dart';
import 'package:profi_tj/features/orders/presentation/pages/create_order_page.dart';
import 'package:profi_tj/features/specialist/presentation/pages/profile_edit_page.dart';
import 'package:profi_tj/features/specialist/presentation/cubit/specialist_list_cubit.dart';
import 'package:profi_tj/features/specialist/presentation/pages/specialists_page.dart';
import 'package:profi_tj/features/specialist/presentation/widgets/specialist_card.dart';
import 'package:profi_tj/features/verification/presentation/pages/verification_page.dart';

import '../helpers/harness.dart';

/// Обёртка с системной настройкой «уменьшение движения».
Widget wrapWithReducedMotion(Widget child) {
  return MaterialApp(
    locale: const Locale('ru'),
    supportedLocales: AppL10n.supportedLocales,
    localizationsDelegates: appLocalizationsDelegates,
    builder: (context, inner) => MediaQuery(
      data: MediaQuery.of(context).copyWith(disableAnimations: true),
      child: inner!,
    ),
    home: child,
  );
}

/// Минимальная прозрачность среди всех [Opacity] в дереве.
/// null — прозрачных элементов нет вовсе.
double? _minOpacity(WidgetTester tester) {
  double? min;
  for (final element in tester.allElements) {
    final widget = element.widget;
    if (widget is Opacity && widget.opacity < 1) {
      min = min == null || widget.opacity < min ? widget.opacity : min;
    }
  }
  return min;
}

void main() {
  testWidgets(
    'Список мастеров: строка фильтров не дублируется при переходе список ↔ пусто',
    (tester) async {
      await setupDemoDependencies();
      addTearDown(tearDownDependencies);

      await tester.pumpWidget(
        wrapWithL10n(const SpecialistsPage(categoryId: 'cat-plumbing-electric')),
      );
      await tester.pumpAndSettle();

      // Стартовое состояние: есть список мастеров и строка фильтров.
      expect(find.byType(SpecialistCardWidget), findsWidgets);
      expect(find.byKey(const Key('city_filter')), findsOneWidget);
      // Фильтра по району нет: `GET /specialists?district_id=` отвечает 422.
      expect(find.byKey(const Key('district_filter')), findsNothing);

      // Фильтр по городу, где мастеров нет, переводит список в пустое состояние.
      final cubit = BlocProvider.of<SpecialistListCubit>(
        tester.element(find.byKey(const Key('city_filter'))),
      );
      unawaited(cubit.applyFilters(cityId: 'city-bokhtar'));

      // На всём протяжении перехода фильтры должны быть в дереве ровно один раз:
      // иначе строка фильтров дублируется и «прыгает» поверх пустого экрана.
      for (var frame = 0; frame < 10; frame++) {
        await tester.pump(const Duration(milliseconds: 30));
        expect(
          find.byKey(const Key('city_filter')),
          findsOneWidget,
          reason: 'строка фильтра «город» дублируется во время перехода',
        );
      }

      await tester.pumpAndSettle();
      expect(find.byType(EmptyView), findsOneWidget);
      expect(find.byKey(const Key('city_filter')), findsOneWidget);
    },
  );

  testWidgets(
    'Список мастеров: при отключённых в системе анимациях контент виден сразу',
    (tester) async {
      await setupDemoDependencies();
      addTearDown(tearDownDependencies);

      await tester.pumpWidget(
        wrapWithReducedMotion(
          const SpecialistsPage(categoryId: 'cat-plumbing-electric'),
        ),
      );
      await tester.pumpAndSettle();

      // Ни один элемент не должен остаться скрытым анимационным слоем.
      expect(_minOpacity(tester), isNull);
      expect(find.byType(SpecialistCardWidget), findsWidgets);
      expect(find.byKey(const Key('city_filter')), findsOneWidget);
    },
  );

  group('Каталог', () {
    testWidgets('результаты поиска появляются мягко, без переигрывания',
        (tester) async {
      await setupDemoDependencies();
      addTearDown(tearDownDependencies);

      await tester.pumpWidget(wrapWithL10n(const CategoriesPage()));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(const Key('catalog_search_field')),
        'сан',
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 60));

      // Результаты уже в дереве, но ещё не до конца проявились.
      final opacities = tester.widgetList<Opacity>(
        find.descendant(
          of: find.byType(FadeSlideIn),
          matching: find.byType(Opacity),
        ),
      );
      expect(opacities, isNotEmpty);
      expect(opacities.first.opacity, greaterThan(0.0));
      expect(opacities.first.opacity, lessThan(1.0));

      await tester.pumpAndSettle();
      // Ниша найдена сама и подписана под своей услугой «Сантехник».
      expect(
        find.byWidgetPredicate(
          (w) =>
              w is ListTile &&
              w.title is WholeWordsText &&
              (w.title! as WholeWordsText).data == 'Сантехника и электрика',
        ),
        findsOneWidget,
      );
    });
  });

  group('Экраны со сменой состояния', () {
    testWidgets('Знак «Проверено»: экран отрисовывается, форма и статус на месте',
        (tester) async {
      await setupDemoDependencies();
      addTearDown(tearDownDependencies);
      await loginDemo();

      await tester.pumpWidget(wrapWithL10n(const VerificationPage()));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('verification_status_card')), findsOneWidget);
      expect(find.byKey(const Key('socials_save_button')), findsOneWidget);
      expect(find.byKey(const Key('instagram_field')), findsOneWidget);
      expect(find.byKey(const Key('telegram_field')), findsOneWidget);
      // Открыли сами, а не после включения роли: пропускать нечего.
      expect(find.byKey(const Key('verification_skip_button')), findsNothing);
    });

    testWidgets('Анкета мастера: экран отрисовывается, форма и кнопка на месте',
        (tester) async {
      await setupDemoDependencies();
      addTearDown(tearDownDependencies);
      await loginDemo();
      await getIt<AuthCubit>().switchRole(UserRole.specialist);

      tester.view.physicalSize = const Size(800, 2400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(wrapWithL10n(const ProfileEditPage()));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('profile_bio_field')), findsOneWidget);
      expect(find.byKey(const Key('profile_save_button')), findsOneWidget);
    });

    testWidgets('Анкета мастера: при отключённых анимациях форма видна сразу',
        (tester) async {
      await setupDemoDependencies();
      addTearDown(tearDownDependencies);
      await loginDemo();
      await getIt<AuthCubit>().switchRole(UserRole.specialist);

      await tester.pumpWidget(wrapWithReducedMotion(const ProfileEditPage()));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('profile_bio_field')), findsOneWidget);
      // Ни один элемент не остался скрытым анимационным слоем.
      expect(_minOpacity(tester), isNull);
    });
  });

  group('Мастер создания заказа', () {
    /// Выбирает подкатегорию на первом шаге и уходит на следующий.
    Future<void> goToDetailsStep(WidgetTester tester) async {
      await tester.pumpAndSettle();
      // Раскрываем первую категорию, чтобы появились подкатегории.
      await tester.tap(find.byType(ExpansionTile).first);
      await tester.pumpAndSettle();

      final sub = find.byWidgetPredicate(
        (w) =>
            w.key is ValueKey<String> &&
            (w.key! as ValueKey<String>).value.startsWith('draft_subcategory_'),
      );
      expect(sub, findsWidgets);
      await tester.tap(sub.first);
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('next_step_button')));
    }

    testWidgets('переход между шагами проявляет новый шаг постепенно',
        (tester) async {
      await setupDemoDependencies();
      addTearDown(tearDownDependencies);

      await tester.pumpWidget(wrapWithL10n(const CreateOrderPage()));
      await goToDetailsStep(tester);

      // Кадр в середине перехода: новый шаг уже в дереве, но ещё не до конца виден.
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 60));

      expect(find.byKey(const Key('order_title_field')), findsOneWidget);
      final opacities = tester.widgetList<Opacity>(
        find.ancestor(
          of: find.byKey(const Key('order_title_field')),
          matching: find.byType(Opacity),
        ),
      );
      expect(opacities, isNotEmpty);
      expect(opacities.first.opacity, greaterThan(0.0));
      expect(opacities.first.opacity, lessThan(1.0));

      await tester.pumpAndSettle();
      expect(find.byKey(const Key('order_title_field')), findsOneWidget);
    });

    testWidgets('при отключённых в системе анимациях шаг меняется сразу',
        (tester) async {
      await setupDemoDependencies();
      addTearDown(tearDownDependencies);

      await tester.pumpWidget(
        wrapWithReducedMotion(const CreateOrderPage()),
      );
      await goToDetailsStep(tester);

      await tester.pump();

      // Шаг показан целиком, анимационного слоя нет.
      expect(find.byKey(const Key('order_title_field')), findsOneWidget);
      expect(
        find.ancestor(
          of: find.byKey(const Key('order_title_field')),
          matching: find.byType(Opacity),
        ),
        findsNothing,
      );
    });
  });
}
