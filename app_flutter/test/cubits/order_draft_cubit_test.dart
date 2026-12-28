import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:profi_tj/core/di/injection.dart';
import 'package:profi_tj/features/auth/presentation/cubit/auth_cubit.dart';
import 'package:profi_tj/features/orders/domain/entities.dart';
import 'package:profi_tj/features/orders/domain/orders_repository.dart';
import 'package:profi_tj/features/orders/presentation/cubit/order_draft_cubit.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/harness.dart';
import '../support/demo/demo_orders_repository.dart';
import '../support/demo/demo_store.dart';

/// Снимок из черновика система уже удалила: так падает MultipartFile.fromFile.
class _MissingPhotoOrders extends DemoOrdersRepository {
  _MissingPhotoOrders(super.store);

  @override
  Future<Order> create({
    required String categoryId,
    required String cityId,
    String? districtId,
    required String title,
    required String description,
    double? budget,
    String? addressText,
    DateTime? desiredDate,
    required Urgency urgency,
    List<String> photoPaths = const [],
    String? idempotencyKey,
  }) async => throw PathNotFoundException(photoPaths.first, const OSError());
}

void main() {
  setUp(() => setupDemoDependencies());
  tearDown(tearDownDependencies);

  OrderDraftCubit createCubit() {
    final cubit = OrderDraftCubit(
      getIt<OrdersRepository>(),
      getIt<AuthCubit>(),
      getIt<SharedPreferences>(),
    );
    addTearDown(cubit.close);
    return cubit;
  }

  void fillDraft(OrderDraftCubit cubit) {
    cubit.setCategory('sub-plumber');
    cubit.updateDetails(
      title: 'Течёт кран',
      description: 'Нужно заменить кран на кухне',
    );
    cubit.updatePlace(
      cityId: 'city-dushanbe',
      districtId: 'dist-sino',
      address: 'ул. Рудаки 10',
      budgetInput: '100',
      urgency: Urgency.today,
    );
  }

  group('Черновик заказа', () {
    test('guest заполняет все шаги, публикация требует вход', () async {
      final cubit = createCubit();
      fillDraft(cubit);
      expect(cubit.state.canPublish, isTrue);

      await cubit.publish();
      expect(cubit.state.authRequired, isTrue);
      expect(cubit.state.publishedOrder, isNull);

      // Черновик сохранён локально.
      final prefs = getIt<SharedPreferences>();
      expect(prefs.getString(OrderDraftCubit.draftKey), isNotNull);
    });

    test('после входа публикация succeeds и черновик очищается', () async {
      final cubit = createCubit();
      fillDraft(cubit);
      await cubit.publish();
      expect(cubit.state.authRequired, isTrue);
      cubit.clearAuthRequired();

      await loginDemo();
      await cubit.publish();
      final order = cubit.state.publishedOrder;
      expect(order, isNotNull);
      expect(order!.title, 'Течёт кран');
      expect(order.categoryLeadPrice, 5);
      expect(order.districtNameRu, 'Сино');
      expect(
        getIt<SharedPreferences>().getString(OrderDraftCubit.draftKey),
        isNull,
      );
    });

    test('после успешной публикации ключ не остаётся в prefs', () async {
      final cubit = createCubit();
      fillDraft(cubit);
      await loginDemo();

      await cubit.publish();
      expect(cubit.state.publishedOrder, isNotNull);

      // Черновик с ключом идемпотентности удалён целиком: следующий заказ
      // получит свежий ключ.
      final prefs = getIt<SharedPreferences>();
      expect(prefs.getString(OrderDraftCubit.draftKey), isNull);
      final leaked = prefs.getKeys().where((key) {
        final value = prefs.get(key);
        return value is String && value.contains('publish_key');
      });
      expect(leaked, isEmpty);
    });

    test('черновик восстанавливается между сессиями', () async {
      final first = createCubit();
      fillDraft(first);
      first.setStep(2);
      first.addPhoto('/tmp/kitchen.jpg');
      // Закрытие дописывает грязное состояние без ожидания дебаунса.
      await first.close();

      final second = createCubit()..restore();
      expect(second.state.step, 2);
      expect(second.state.categoryId, 'sub-plumber');
      expect(second.state.title, 'Течёт кран');
      expect(second.state.cityId, 'city-dushanbe');
      expect(second.state.districtId, 'dist-sino');
      expect(second.state.urgency, Urgency.today);
      expect(second.state.address, 'ул. Рудаки 10');
      expect(second.state.photos, ['/tmp/kitchen.jpg']);
      final saved = getIt<SharedPreferences>().getString(
        OrderDraftCubit.draftKey,
      );
      expect(saved, contains('ул. Рудаки'));
      expect(saved, contains('kitchen.jpg'));
    });

    test('неполный черновик → validationError', () async {
      final cubit = createCubit();
      cubit.setCategory('sub-plumber');
      await cubit.publish();
      expect(cubit.state.validationError, isTrue);
      expect(cubit.state.authRequired, isFalse);
    });

    test('каждая неудачная попытка меняет состояние и ведёт на первый шаг '
        'с ошибкой', () async {
      final cubit = createCubit();
      cubit.setCategory('sub-plumber');
      cubit.setStep(2);
      await cubit.publish();
      expect(cubit.state.step, 1);
      expect(cubit.state.fieldErrors.keys, {
        OrderDraftField.title,
        OrderDraftField.description,
        OrderDraftField.city,
      });
      final attempt = cubit.state.validationAttempt;
      expect(cubit.nextStep(), isFalse);
      expect(cubit.state.validationAttempt, attempt + 1);
    });

    test('услуга, которой больше нет в каталоге, дальше не пускает', () {
      final cubit = createCubit();
      cubit.setCategory('sub-gone');
      expect(cubit.nextStep(serviceIds: {'sub-plumber'}), isFalse);
      expect(cubit.state.fieldErrors, contains(OrderDraftField.category));
      cubit.setCategory('sub-plumber');
      expect(cubit.nextStep(serviceIds: {'sub-plumber'}), isTrue);
      expect(cubit.state.step, 1);
    });

    test('правка места во время публикации не разблокирует кнопку', () async {
      final cubit = createCubit();
      fillDraft(cubit);
      await loginDemo();
      final publishing = cubit.publish();
      expect(cubit.state.publishing, isTrue);
      cubit.updatePlace(address: 'другой адрес');
      expect(cubit.state.publishing, isTrue);
      await publishing;
      expect(cubit.state.publishedOrder, isNotNull);
    });

    test('удалённое с телефона фото: ошибка у фото, а не вечный спиннер', () async {
      final cubit = OrderDraftCubit(
        _MissingPhotoOrders(getIt<DemoStore>()),
        getIt<AuthCubit>(),
        getIt<SharedPreferences>(),
      );
      fillDraft(cubit);
      cubit.addPhoto('/tmp/gone.jpg');
      await loginDemo();
      await cubit.publish();
      expect(cubit.state.publishing, isFalse);
      expect(cubit.state.step, 1);
      expect(cubit.state.fieldErrors.keys, {OrderDraftField.photos});
      cubit.removePhoto('/tmp/gone.jpg');
      expect(cubit.state.validationError, isFalse);
      await cubit.close();
    });

    test('смена города сбрасывает район', () {
      final cubit = createCubit();
      cubit.updatePlace(cityId: 'city-dushanbe', districtId: 'dist-sino');
      cubit.updatePlace(cityId: 'city-khujand');
      expect(cubit.state.districtId, isNull);
    });

    test('серия правок пишется одним persist в конце дебаунса', () async {
      final prefs = _CountingPrefs();
      when(() => prefs.setString(any(), any())).thenAnswer((_) async => true);
      final cubit = OrderDraftCubit(
        getIt<OrdersRepository>(),
        getIt<AuthCubit>(),
        prefs,
      );
      addTearDown(cubit.close);

      cubit.updateDetails(title: 'К', description: 'а');
      cubit.updateDetails(title: 'Кран', description: 'б');
      cubit.updateDetails(title: 'Кран течёт', description: 'в');

      verifyNever(() => prefs.setString(any(), any()));

      await Future<void>.delayed(
        OrderDraftCubit.persistDebounce + const Duration(milliseconds: 100),
      );

      verify(() => prefs.setString(OrderDraftCubit.draftKey, any())).called(1);
    });

    test('лимит 5 фото', () {
      final cubit = createCubit();
      for (var i = 0; i < 7; i++) {
        cubit.addPhoto('/tmp/photo_$i.jpg');
      }
      expect(cubit.state.photos.length, OrderDraftCubit.maxPhotos);
      cubit.removePhoto('/tmp/photo_0.jpg');
      expect(cubit.state.photos.length, 4);
    });
  });
}

class _CountingPrefs extends Mock implements SharedPreferences {}
