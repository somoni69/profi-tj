import 'package:flutter/material.dart' hide Page;
import 'package:flutter_test/flutter_test.dart';
import 'package:profi_tj/core/di/injection.dart';
import 'package:profi_tj/core/errors/failures.dart';
import 'package:profi_tj/core/network/paged.dart';
import 'package:profi_tj/core/router/app_router.dart';
import 'package:profi_tj/core/settings/settings_cubit.dart';
import 'package:profi_tj/core/utils/image_picker_service.dart';
import 'package:profi_tj/features/auth/presentation/cubit/auth_cubit.dart';
import 'package:profi_tj/features/chat/domain/chat_repository.dart';
import 'package:profi_tj/features/chat/domain/entities.dart';
import 'package:profi_tj/features/chat/presentation/pages/chat_page.dart';

import '../helpers/harness.dart';

class _Chat extends Fake implements ChatRepository {
  bool offline = false;
  bool loseReply = false;
  int posts = 0;
  int threadCalls = 0;
  int messageCalls = 0;
  int unread = 0;
  List<ChatMessage> stored = [];

  @override
  Future<Page<ChatMessage>> messages(String chatId, {int page = 1}) async {
    messageCalls++;
    if (offline) throw const NetworkFailure();
    return Page(items: stored);
  }

  @override
  Future<ChatMessage> send(
    String chatId,
    String body, {
    String? attachmentPath,
  }) async {
    if (offline) throw const NetworkFailure();
    posts++;
    final message = ChatMessage(
      id: 'sent-$posts',
      senderId: getIt<AuthCubit>().state.user!.id,
      body: body,
      createdAt: DateTime.utc(2026, 12, 20, 12, posts),
    );
    stored = [...stored, message];
    if (loseReply) throw const NetworkFailure();
    return message;
  }

  @override
  Future<Page<ChatThread>> threads({int page = 1}) async {
    threadCalls++;
    return Page(
      items: [
        ChatThread(
          id: 'c1',
          orderId: 'o1',
          orderTitle: 'Кран',
          interlocutorId: 'x',
          interlocutorName: 'Фирдавс',
          unreadCount: unread,
        ),
      ],
    );
  }
}

class _Picker implements ImagePickerService {
  _Picker(this.result);

  final Object result;

  @override
  Future<String?> pick(ImageSource source) async {
    if (result is Failure) throw result;
    return result as String;
  }
}

void main() {
  late _Chat chat;
  tearDown(tearDownDependencies);

  Future<void> setUpChat() async {
    await setupDemoDependencies(initialPrefs: {'onboarding_done': true});
    await loginDemo();
    chat = _Chat()
      ..stored = [
        for (var i = 0; i < 12; i++)
          ChatMessage(
            id: 'm$i',
            senderId: 'x',
            body: 'Сообщение $i',
            createdAt: DateTime.utc(2026, 12, 20, 10, i),
          ),
      ];
    await getIt.unregister<ChatRepository>();
    getIt.registerSingleton<ChatRepository>(chat);
  }

  Future<void> pumpChat(WidgetTester tester) async {
    await tester.pumpWidget(wrapWithL10n(const ChatPage(chatId: 'c1')));
    await tester.pumpAndSettle();
  }

  final input = find.byKey(const Key('chat_input_field'));
  String typed(WidgetTester tester) =>
      tester.widget<TextField>(input).controller!.text;

  testWidgets('чат без сети: ошибка и «Повторить», а не пустой экран', (
    tester,
  ) async {
    await setUpChat();
    chat.offline = true;
    await pumpChat(tester);
    expect(find.text('Нет связи. Проверьте интернет'), findsOneWidget);

    chat.offline = false;
    await tester.tap(find.text('Повторить'));
    await tester.pumpAndSettle();
    expect(find.text('Сообщение 11'), findsOneWidget);
  });

  testWidgets('пустой чат подсказывает, что делать', (tester) async {
    await setUpChat();
    chat.stored = [];
    await pumpChat(tester);
    expect(find.text('Сообщений пока нет. Напишите первым.'), findsOneWidget);
  });

  testWidgets('дошедшее без ответа сообщение убирается из поля ввода', (
    tester,
  ) async {
    await setUpChat();
    await pumpChat(tester);
    chat.loseReply = true;
    await tester.enterText(input, 'Приеду в 18:00');
    await tester.tap(find.byKey(const Key('chat_send_button')));
    await tester.pump();
    await tester.pump();
    expect(typed(tester), 'Приеду в 18:00');

    // Опрос увидел сообщение на сервере.
    await tester.pump(const Duration(seconds: 10));
    await tester.pumpAndSettle();

    expect(typed(tester), isEmpty);
    expect(find.text('Приеду в 18:00'), findsOneWidget);
    expect(chat.posts, 1);
  });

  testWidgets('фото не ушло: полоса с повтором, подпись не теряется', (
    tester,
  ) async {
    await setUpChat();
    await getIt.unregister<ImagePickerService>();
    getIt.registerSingleton<ImagePickerService>(_Picker('/tmp/none.jpg'));
    await pumpChat(tester);
    chat.offline = true;
    await tester.enterText(input, 'Вот поломка');
    await tester.tap(find.byKey(const Key('chat_attach_button')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Фото не отправлено'), findsOneWidget);
    expect(find.text('Вот поломка'), findsOneWidget);

    chat.offline = false;
    await tester.tap(find.byKey(const Key('chat_photo_retry')));
    await tester.pumpAndSettle();
    expect(find.text('Фото не отправлено'), findsNothing);
    expect(chat.stored.last.body, 'Вот поломка');
  });

  testWidgets('галерея не открылась — объяснение, а не тишина', (tester) async {
    await setUpChat();
    await getIt.unregister<ImagePickerService>();
    getIt.registerSingleton<ImagePickerService>(
      _Picker(const PhotoPickFailure()),
    );
    await pumpChat(tester);

    await tester.tap(find.byKey(const Key('chat_attach_button')));
    await tester.pumpAndSettle();

    expect(find.textContaining('Не удалось открыть фото'), findsOneWidget);
  });

  testWidgets('длинный ввод крупным шрифтом не закрывает последнее сообщение', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(360, 740);
    tester.view.padding = const FakeViewPadding(top: 24, bottom: 48);
    tester.platformDispatcher.textScaleFactorTestValue = 1.5;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await setUpChat();
    await pumpChat(tester);

    await tester.enterText(input, 'первая\nвторая\nтретья');
    await tester.pumpAndSettle();

    expect(
      tester.getRect(find.text('Сообщение 11')).bottom,
      lessThan(tester.getRect(input).top),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('затихший чат опрашивается реже', (tester) async {
    await setUpChat();
    await pumpChat(tester);
    Future<int> callsPerMinute() async {
      final before = chat.messageCalls;
      for (var i = 0; i < 60; i++) {
        await tester.pump(const Duration(seconds: 1));
      }
      return chat.messageCalls - before;
    }

    expect(await callsPerMinute(), 6);
    await callsPerMinute();
    expect(await callsPerMinute(), lessThanOrEqualTo(2));

    // Своё сообщение — снова живая переписка.
    await tester.enterText(input, 'Вы где?');
    await tester.tap(find.byKey(const Key('chat_send_button')));
    expect(await callsPerMinute(), greaterThanOrEqualTo(5));
  });

  testWidgets('непрочитанные обновляются при возврате на вкладку', (
    tester,
  ) async {
    await setUpChat();
    final router = buildRouter(getIt<AuthCubit>(), getIt<SettingsCubit>());
    addTearDown(router.dispose);
    await tester.pumpWidget(wrapWithRouter(router));
    await tester.pumpAndSettle();
    router.go('/home/third');
    await tester.pumpAndSettle();
    expect(chat.threadCalls, 1);
    expect(find.bySemanticsLabel(RegExp('3 новых')), findsNothing);

    router.go('/home/main');
    await tester.pumpAndSettle();
    chat.unread = 3;
    router.go('/home/third');
    await tester.pumpAndSettle();
    expect(chat.threadCalls, 2);
    expect(find.text('3'), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp('3 новых')), findsOneWidget);

    // Прочитали и вернулись — один запрос, счётчика нет.
    chat.unread = 0;
    await tester.tap(find.byKey(const Key('chat_thread_c1')));
    await tester.pumpAndSettle();
    router.pop();
    await tester.pumpAndSettle();
    expect(find.text('3'), findsNothing);
    expect(chat.threadCalls, 3);

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    expect(chat.threadCalls, 4);
  });
}
