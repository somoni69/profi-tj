import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:profi_tj/app.dart';
import 'package:profi_tj/core/di/injection.dart';
import 'package:profi_tj/features/auth/domain/entities.dart';
import 'package:profi_tj/features/auth/presentation/cubit/auth_cubit.dart';

import '../helpers/harness.dart';
import '../support/demo/demo_store.dart';

/// Мастер без активированной анкеты: лента закрыта, вместо неё — призыв
/// пройти верификацию.
Future<void> _loginSpecialist({required bool activated}) async {
  // Сессия есть и у фейкового сервера: иначе статус проверки ответил бы 401.
  getIt<DemoStore>().login('+992901234567');
  await getIt<AuthCubit>().onLoggedIn(
    AuthSession(
      token: 'demo-token',
      user: User(
        id: 'user-demo',
        name: 'Profi Demo',
        cityId: 'city-dushanbe',
        activeRole: UserRole.specialist,
        isSpecialistActivated: activated,
      ),
      isNewUser: false,
    ),
  );
}

void main() {
  tearDown(tearDownDependencies);

  testWidgets('мастер без верификации: ленты нет, есть призыв пройти её', (
    tester,
  ) async {
    await setupDemoDependencies(initialPrefs: {'onboarding_done': true});
    await tester.pumpWidget(const ProfiApp());
    await tester.pumpAndSettle();

    await _loginSpecialist(activated: false);
    await tester.pumpAndSettle();

    // Лента заказов закрыта.
    expect(find.byKey(const Key('specialist_activation_cta')), findsOneWidget);
    expect(find.text('Сначала проверим ваш паспорт'), findsOneWidget);
    expect(find.text('Починить стиральную машину Samsung'), findsNothing);
  });

  testWidgets('призыв ведёт на экран верификации', (tester) async {
    await setupDemoDependencies(initialPrefs: {'onboarding_done': true});
    await tester.pumpWidget(const ProfiApp());
    await tester.pumpAndSettle();

    await _loginSpecialist(activated: false);
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('specialist_activation_cta')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('verification_status_card')), findsOneWidget);
  });

  testWidgets('активированный мастер видит ленту заказов', (tester) async {
    await setupDemoDependencies(initialPrefs: {'onboarding_done': true});
    await tester.pumpWidget(const ProfiApp());
    await tester.pumpAndSettle();

    await _loginSpecialist(activated: true);
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('specialist_activation_cta')), findsNothing);
    expect(find.text('Починить стиральную машину Samsung'), findsOneWidget);
  });

  test('canBrowseOrderFeed: клиенту лента доступна всегда', () {
    const client = AuthState(
      status: AuthStatus.authenticated,
      user: User(id: 'u-1', activeRole: UserRole.client),
    );
    const specialistNoActivation = AuthState(
      status: AuthStatus.authenticated,
      user: User(
        id: 'u-1',
        activeRole: UserRole.specialist,
        isSpecialistActivated: false,
      ),
    );
    const specialistActivated = AuthState(
      status: AuthStatus.authenticated,
      user: User(
        id: 'u-1',
        activeRole: UserRole.specialist,
        isSpecialistActivated: true,
      ),
    );

    expect(client.canBrowseOrderFeed, isTrue);
    expect(specialistNoActivation.canBrowseOrderFeed, isFalse);
    expect(specialistActivated.canBrowseOrderFeed, isTrue);
  });
}
