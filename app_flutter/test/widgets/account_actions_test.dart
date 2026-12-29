import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';
import 'package:profi_tj/core/di/injection.dart';
import 'package:profi_tj/core/errors/failures.dart';
import 'package:profi_tj/core/network/session_events.dart';
import 'package:profi_tj/core/network/token_storage.dart';
import 'package:profi_tj/core/router/app_router.dart';
import 'package:profi_tj/core/settings/settings_cubit.dart';
import 'package:profi_tj/features/auth/domain/auth_repository.dart';
import 'package:profi_tj/features/auth/domain/entities.dart';
import 'package:profi_tj/features/auth/presentation/cubit/auth_cubit.dart';
import 'package:profi_tj/features/chat/presentation/pages/chat_page.dart';
import 'package:profi_tj/features/profile/domain/reports_repository.dart';
import 'package:profi_tj/features/profile/presentation/cubit/report_cubit.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/harness.dart';

class _MockAuth extends Mock implements AuthRepository {}

class _SlowReports implements ReportsRepository {
  int calls = 0;
  final gate = Completer<void>();

  @override
  Future<void> submit({
    required String reportableType,
    required String reportableId,
    required String reason,
    String? comment,
  }) {
    calls++;
    return gate.future;
  }
}

const _client = User(id: 'u1', phone: '+992901234567', name: 'Карим');

void main() {
  late _MockAuth repo;
  tearDown(tearDownDependencies);

  /// Приложение с вошедшим [user] поверх подменённого AuthRepository.
  Future<GoRouter> pumpApp(WidgetTester tester, User user) async {
    await setupDemoDependencies(initialPrefs: {'onboarding_done': true});
    await loginDemo();
    repo = _MockAuth();
    // close() ждёт настоящую очередь событий, а в testWidgets время поддельное.
    await getIt.unregister<AuthCubit>(disposingFunction: (_) {});
    final auth = AuthCubit(
      repository: repo,
      tokenStorage: InMemoryTokenStorage(),
      prefs: getIt<SharedPreferences>(),
      events: getIt<SessionEvents>(),
    );
    getIt.registerSingleton<AuthCubit>(auth, dispose: (c) => c.close());
    await auth.onLoggedIn(
      AuthSession(token: 't', user: user, isNewUser: false),
    );
    final router = buildRouter(auth, getIt<SettingsCubit>());
    addTearDown(router.dispose);
    await tester.pumpWidget(wrapWithRouter(router));
    await tester.pumpAndSettle();
    return router;
  }

  testWidgets('удаление: последствия, ошибка в диалоге, повтор, выход', (
    tester,
  ) async {
    final router = await pumpApp(tester, _client);
    when(() => repo.deleteAccount()).thenThrow(const NetworkFailure());
    router.push('/settings');
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const Key('delete_account_button')));
    await tester.tap(find.byKey(const Key('delete_account_button')));
    await tester.pumpAndSettle();

    expect(find.textContaining('Оставшиеся отклики пропадут'), findsOneWidget);
    expect(find.textContaining('активные заказы отменятся'), findsOneWidget);

    await tester.tap(find.byKey(const Key('confirm_delete_account')));
    await tester.pumpAndSettle();
    expect(find.text('Нет связи. Проверьте интернет'), findsOneWidget);
    expect(find.text('Повторить'), findsOneWidget);
    expect(getIt<AuthCubit>().state.isAuthenticated, isTrue);

    // Пока сервер удаляет, диалог не закрыть и второй раз не нажать.
    final reply = Completer<void>();
    when(() => repo.deleteAccount()).thenAnswer((_) => reply.future);
    await tester.tap(find.byKey(const Key('confirm_delete_account')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('confirm_delete_account')));
    await tester.binding.handlePopRoute();
    await tester.pump();
    expect(find.byKey(const Key('confirm_delete_account')), findsOneWidget);
    verify(() => repo.deleteAccount()).called(2);

    reply.complete();
    await tester.pumpAndSettle();
    expect(getIt<AuthCubit>().state.isGuest, isTrue);
    expect(find.text('Аккаунт удалён'), findsOneWidget);
    expect(router.state.uri.path, '/home/main');
  });

  testWidgets('имя: ошибка в диалоге, набранное не теряется', (tester) async {
    final router = await pumpApp(tester, _client);
    router.go('/home/profile');
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('edit_name_button')));
    await tester.pumpAndSettle();
    final field = find.byKey(const Key('edit_name_field'));
    final save = find.byKey(const Key('edit_name_save'));

    // Номер в имени сервер отклонил бы: говорим до отправки.
    await tester.enterText(field, 'Карим 90 123 45 67');
    await tester.tap(save);
    await tester.pumpAndSettle();
    expect(find.textContaining('без номера телефона'), findsOneWidget);
    verifyNever(() => repo.updateName(any()));

    when(() => repo.updateName('Усто Карим')).thenThrow(const NetworkFailure());
    await tester.enterText(field, 'Усто Карим');
    await tester.tap(save);
    await tester.pumpAndSettle();
    expect(find.text('Нет связи. Проверьте интернет'), findsOneWidget);
    expect(find.text('Усто Карим'), findsOneWidget);

    when(() => repo.updateName('Усто Карим'))
        .thenAnswer((_) async => _client.copyWith(name: 'Усто Карим'));
    await tester.tap(save);
    await tester.pumpAndSettle();
    expect(field, findsNothing);
    expect(find.text('Усто Карим'), findsOneWidget);
  });

  testWidgets('смена роли видна сразу, сбой возвращает прежнюю', (
    tester,
  ) async {
    final router = await pumpApp(tester, _client);
    final reply = Completer<User>();
    when(() => repo.switchRole(UserRole.specialist))
        .thenAnswer((_) => reply.future);
    router.go('/home/profile');
    await tester.pumpAndSettle();

    await tester.tap(find.text('Я специалист'));
    await tester.pump();
    expect(find.byKey(const Key('role_switch_progress')), findsOneWidget);

    reply.completeError(const NetworkFailure());
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('role_switch_progress')), findsNothing);
    expect(find.text('Нет связи. Проверьте интернет'), findsOneWidget);
    expect(getIt<AuthCubit>().state.role, UserRole.client);
  });

  testWidgets('мастер открывает список чатов и сам чат из профиля', (
    tester,
  ) async {
    final router = await pumpApp(
      tester,
      const User(
        id: 'u1',
        name: 'Усто',
        activeRole: UserRole.specialist,
        isSpecialistActivated: true,
      ),
    );
    router.go('/home/profile');
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('specialist_chats_tile')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('chat_thread_chat-1')));
    await tester.pumpAndSettle();
    expect(find.byType(ChatPage), findsOneWidget);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byType(ChatPage), findsNothing);
    expect(find.byKey(const Key('chat_thread_chat-1')), findsOneWidget);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('specialist_chats_tile')), findsOneWidget);
  });

  test('жалоба не уходит дважды', () async {
    final repo = _SlowReports();
    final cubit = ReportCubit(repo, reportableType: 'user', reportableId: 'u2');
    addTearDown(cubit.close);

    final first = cubit.submit();
    await cubit.submit();
    repo.gate.complete();
    await first;
    await cubit.submit();

    expect(repo.calls, 1);
    expect(cubit.state.submitted, isTrue);
  });
}
