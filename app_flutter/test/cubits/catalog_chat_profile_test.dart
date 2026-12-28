import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import '../support/demo/demo_store.dart';
import 'package:profi_tj/core/di/injection.dart';
import 'package:profi_tj/core/network/session_events.dart';
import 'package:profi_tj/core/settings/settings_cubit.dart';
import 'package:profi_tj/features/auth/domain/entities.dart';
import 'package:profi_tj/features/auth/presentation/cubit/auth_cubit.dart';
import 'package:profi_tj/features/catalog/domain/catalog_repository.dart';
import 'package:profi_tj/features/catalog/domain/entities.dart';
import 'package:profi_tj/features/catalog/presentation/cubit/catalog_cubit.dart';
import 'package:profi_tj/features/chat/domain/chat_repository.dart';
import 'package:profi_tj/features/chat/presentation/cubit/chat_cubit.dart';
import 'package:profi_tj/features/profile/domain/reports_repository.dart';
import 'package:profi_tj/features/profile/presentation/cubit/report_cubit.dart';
import 'package:profi_tj/features/specialist/domain/specialist_repository.dart';
import 'package:profi_tj/features/specialist/presentation/cubit/profile_edit_cubit.dart';
import 'package:profi_tj/features/specialist/presentation/cubit/specialist_list_cubit.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/harness.dart';

void main() {
  setUp(() => setupDemoDependencies());
  tearDown(tearDownDependencies);

  group('Каталог', () {
    test('6 городов, 5 районов Душанбе, 5 категорий с подкатегориями', () async {
      final cubit = CatalogCubit(getIt<CatalogRepository>());
      addTearDown(cubit.close);
      await cubit.load();
      expect(cubit.state.cities.length, 6);
      final dushanbe =
          cubit.state.cities.firstWhere((c) => c.id == 'city-dushanbe');
      expect(dushanbe.districts.length, 5);
      expect(cubit.state.categories.length, 5);
      expect(
        cubit.state.categories.every((c) => c.children.isNotEmpty),
        isTrue,
      );
      final flat = flattenCategories(cubit.state.categories);
      final leads = flat.where((c) => c.parentId != null).map((c) => c.leadPrice);
      expect(leads.every((p) => p >= 3 && p <= 10), isTrue);
    });

    test('поиск находит услуги на русском и таджикском', () async {
      final cubit = CatalogCubit(getIt<CatalogRepository>());
      addTearDown(cubit.close);
      await cubit.load();
      cubit.search('электрик');
      expect(cubit.state.searchMatches.map((c) => c.id), contains('sub-electric'));
      cubit.search('барқчиҳо');
      expect(cubit.state.searchMatches.map((c) => c.id), contains('sub-electric'));
      // Русская раскладка вместо таджикских букв, верхний регистр, порядок слов.
      cubit.search('  БАРКЧИХО ');
      expect(cubit.state.searchMatches.map((c) => c.id), contains('sub-electric'));
      cubit.search('чомашуи');
      expect(cubit.state.searchMatches.map((c) => c.id), contains('sub-washing'));
      cubit.search('квартир  уборка');
      expect(
        cubit.state.searchMatches.map((c) => c.id),
        ['sub-apartment-cleaning'],
      );
      cubit.search('несуществующая услуга');
      expect(cubit.state.searchMatches, isEmpty);
    });
  });

  group('Список мастеров', () {
    test('фильтр по категории и городу', () async {
      final cubit = SpecialistListCubit(
        getIt<SpecialistRepository>(),
        getIt<CatalogRepository>(),
        categoryId: 'cat-cleaning',
      );
      addTearDown(cubit.close);
      await cubit.load();
      expect(cubit.state.specialists, isNotEmpty);
      expect(
        cubit.state.specialists.every((s) =>
            s.services.any((svc) => svc.categoryId.startsWith('sub-') &&
                const ['sub-apartment-cleaning', 'sub-general-cleaning',
                        'sub-windows', 'sub-furniture-cleaning']
                    .contains(svc.categoryId))),
        isTrue,
      );

      await cubit.applyFilters(cityId: 'city-khujand');
      expect(
        cubit.state.specialists.every((s) => s.cityId == 'city-khujand'),
        isTrue,
      );
    });

    test('у demo-мастеров есть рейтинг и паспортный бейдж', () async {
      final repo = getIt<SpecialistRepository>();
      final list = await repo.list();
      expect(list.items.length, greaterThanOrEqualTo(8));
      expect(list.items.any((s) => s.isVerifiedPassport), isTrue);
      expect(list.items.every((s) => s.ratingAvg > 0), isTrue);
    });
  });

  group('Чат (demo echo)', () {
    test('отправка добавляет сообщение и обновляет тред', () async {
      await loginDemo();
      final repo = getIt<ChatRepository>();
      final threads = (await repo.threads()).items;
      expect(threads, isNotEmpty);
      final thread = threads.first;

      final cubit = ChatCubit(repo, thread.id, 'user-demo');
      addTearDown(cubit.close);
      await cubit.load();
      final before = cubit.state.messages.length;
      await cubit.send('Здравствуйте, когда сможете приехать?');
      expect(cubit.state.messages.length, before + 1);
      expect(cubit.state.messages.last.body, 'Здравствуйте, когда сможете приехать?');
      expect(cubit.state.messages.last.senderId, 'user-demo');

      final updated =
          (await repo.threads()).items.firstWhere((t) => t.id == thread.id);
      expect(updated.lastMessageBody, 'Здравствуйте, когда сможете приехать?');
    });

    test('пустое сообщение не отправляется', () async {
      await loginDemo();
      final repo = getIt<ChatRepository>();
      final thread = (await repo.threads()).items.first;
      final cubit = ChatCubit(repo, thread.id, 'user-demo');
      addTearDown(cubit.close);
      await cubit.load();
      final before = cubit.state.messages.length;
      await cubit.send('   ');
      expect(cubit.state.messages.length, before);
    });
  });

  group('Настройки', () {
    test('язык и тема сохраняются и восстанавливаются', () async {
      final settings = getIt<SettingsCubit>();
      await settings.setLocale('tg');
      await settings.setThemeMode(ThemeMode.dark);
      final prefs = getIt<SharedPreferences>();
      expect(prefs.getString('settings_locale'), 'tg');
      expect(prefs.getString('settings_theme'), 'dark');

      final restored = SettingsCubit(prefs, getIt<LocaleProvider>());
      addTearDown(restored.close);
      restored.load();
      expect(restored.state.locale.languageCode, 'tg');
      expect(restored.state.themeMode, ThemeMode.dark);
      expect(getIt<LocaleProvider>().locale, 'tg');
    });
  });

  group('Анкета мастера', () {
    test('услуги добавляются и удаляются', () async {
      await loginDemo();
      await getIt<AuthCubit>().switchRole(UserRole.specialist);
      final cubit = ProfileEditCubit(
        getIt<SpecialistRepository>(),
        getIt<CatalogRepository>(),
      );
      addTearDown(cubit.close);
      await cubit.load();
      expect(cubit.state.profile, isNotNull);

      await cubit.addService(categoryId: 'sub-plumber', priceFrom: 50, priceUnit: 'project');
      expect(
        cubit.state.profile!.card.services.any((s) => s.categoryId == 'sub-plumber'),
        isTrue,
      );
      final service = cubit.state.profile!.card.services
          .firstWhere((s) => s.categoryId == 'sub-plumber');
      await cubit.removeService(service.id!);
      expect(
        cubit.state.profile!.card.services.any((s) => s.categoryId == 'sub-plumber'),
        isFalse,
      );
    });

    test('save обновляет bio и доступность', () async {
      await loginDemo();
      await getIt<AuthCubit>().switchRole(UserRole.specialist);
      final cubit = ProfileEditCubit(
        getIt<SpecialistRepository>(),
        getIt<CatalogRepository>(),
      );
      addTearDown(cubit.close);
      await cubit.load();
      await cubit.save(bio: 'Опытный сантехник', experienceYears: 8, isAvailable: false);
      expect(cubit.state.saved, isTrue);
      expect(cubit.state.profile!.card.bio, 'Опытный сантехник');
      expect(cubit.state.profile!.card.experienceYears, 8);
      expect(cubit.state.profile!.card.isAvailable, isFalse);
    });
  });

  group('Жалобы', () {
    test('demo-жалоба сохраняется', () async {
      await loginDemo();
      final cubit = ReportCubit(
        getIt<ReportsRepository>(),
        reportableType: 'user',
        reportableId: 'spec-firdavs',
      );
      addTearDown(cubit.close);
      cubit.update(reason: 'fraud', comment: 'Подозрительное поведение');
      await cubit.submit();
      expect(cubit.state.submitted, isTrue);
      expect(getIt<DemoStore>().reports, hasLength(1));
      expect(getIt<DemoStore>().reports.first['reason'], 'fraud');
    });
  });
}