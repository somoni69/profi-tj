import 'package:flutter/material.dart';

import '../../../../core/glass/liquid_glass.dart';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/errors/failures.dart';
import '../../../../core/l10n/l10n.dart';
import '../../../../core/motion/app_motion.dart';
import '../../../../core/utils/money.dart';
import '../../../../core/widgets/common_widgets.dart';
import '../../../auth/presentation/cubit/auth_cubit.dart';
import '../../../notifications/presentation/cubit/unread_cubit.dart';
import '../../../notifications/presentation/widgets/unread_selector.dart';
import '../../domain/chat_repository.dart';
import '../../domain/entities.dart';
import '../cubit/chat_list_cubit.dart';

/// Текст превью треда в списке чатов. Фото без подписи бэкенд помечает
/// has_attachment, а body при этом — легаси-«Фото» (API всегда на ru):
/// показываем локализованное слово вместо русского фолбэка. Подпись
/// к фото (непустой body) выигрывает у плейсхолдера.
String chatThreadPreview(ChatThread thread, AppL10n l10n) {
  final body = thread.lastMessageBody;
  if (thread.lastMessageHasAttachment &&
      (body == null || body.isEmpty || body == 'Фото')) {
    return l10n.photoMessage;
  }
  return body ?? thread.orderTitle;
}

/// Список чатов. Guest → предложение войти.
class ChatsPage extends StatelessWidget {
  const ChatsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: LiquidGlassAppBar(
        title: Text(l10n.chatsTitle),
      ),
      body: BlocBuilder<AuthCubit, AuthState>(
        bloc: getIt<AuthCubit>(),
        builder: (context, auth) {
          if (!auth.isAuthenticated) {
            return const LoginRequiredView(returnTo: '/home/third');
          }
          return BlocProvider(
            create: (_) => ChatListCubit(getIt<ChatRepository>())..load(),
            child: const _UnreadSync(child: _ChatsList()),
          );
        },
      ),
    );
  }
}

/// Связывает список с общим счётчиком: загруженные чаты обновляют точку на
/// вкладке без второго запроса, а push о новом сообщении обновляет список.
class _UnreadSync extends StatelessWidget {
  const _UnreadSync({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final unread = unreadCounters();
    if (unread == null) return child;
    return MultiBlocListener(
      listeners: [
        BlocListener<ChatListCubit, ChatListState>(
          listenWhen: (previous, current) =>
              current.error == null &&
              !current.loading &&
              (previous.loading || previous.threads != current.threads),
          listener: (_, state) => unread.chatsLoaded(state.threads),
        ),
        BlocListener<UnreadCubit, UnreadState>(
          bloc: unread,
          listenWhen: (previous, current) =>
              current.chatIds.difference(previous.chatIds).isNotEmpty,
          listener: (context, state) {
            // Спрятанный список обновится сам, когда его откроют.
            if (!TickerMode.valuesOf(context).enabled) return;
            final cubit = context.read<ChatListCubit>();
            final shown = {
              for (final thread in cubit.state.threads)
                if (thread.unreadCount > 0) thread.id,
            };
            if (!shown.containsAll(state.chatIds)) cubit.refresh();
          },
        ),
      ],
      child: child,
    );
  }
}

class _ChatsList extends StatefulWidget {
  const _ChatsList();

  @override
  State<_ChatsList> createState() => _ChatsListState();
}

/// Вкладка живёт всё время работы приложения, поэтому список обновляем, когда
/// его снова видно: иначе непрочитанные не появлялись до ручного обновления.
class _ChatsListState extends State<_ChatsList> with WidgetsBindingObserver {
  bool? _visible;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Скрытой вкладке и экрану под чатом тикеры выключают.
    final visible = TickerMode.valuesOf(context).enabled;
    if (visible && _visible == false) context.read<ChatListCubit>().refresh();
    _visible = visible;
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && (_visible ?? false)) {
      context.read<ChatListCubit>().refresh();
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<ChatListCubit, ChatListState>(
      builder: (context, state) {
        // Смена состояния (спиннер → данные) — плавным перекрёстным затуханием.
        return BlocListener<ChatListCubit, ChatListState>(
          // Сбой обновления или догрузки при уже показанных чатах — снекбаром,
          // иначе ошибку показывает ErrorView.
          listenWhen: (previous, current) =>
              current.error != null &&
              current.error != previous.error &&
              current.threads.isNotEmpty,
          listener: (context, state) {
            final failure = state.error;
            if (failure != null) {
              showAppSnackBar(context, failure.localized(context.l10n));
            }
          },
          child: AppStateSwitcher(child: _content(context, state)),
        );
      },
    );
  }

  /// Содержимое списка чатов: диалоги с каскадным появлением.
  Widget _content(BuildContext context, ChatListState state) {
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    final locale = Localizations.localeOf(context).languageCode;
    // Скелетон — только когда показать нечего: обновление не должно
    // выбрасывать список, прокрутку и RefreshIndicator.
    if (state.loading && state.threads.isEmpty) {
      return const LoadingView(key: ValueKey('chats-loading'), shape: SkeletonShape.chats);
    }
    // Экран ошибки — только когда показать нечего: иначе сбой обновления или
    // догрузки выбрасывал бы уже загруженные чаты.
    if (state.error != null && state.threads.isEmpty) {
      return ErrorView(
        key: const ValueKey('chats-error'),
        failure: state.error!,
        onRetry: () => context.read<ChatListCubit>().load(),
      );
    }
    if (state.threads.isEmpty) {
      return EmptyView(
        key: const ValueKey('chats-empty'),
        message: l10n.noChats,
        icon: Icons.chat_bubble_outline,
      );
    }
    return RefreshIndicator(
      key: const ValueKey('chats-list'),
      displacement: LiquidGlassInsets.top(context) + 40,
      onRefresh: () => context.read<ChatListCubit>().load(),
      child: RevealList(
        padding: LiquidGlassInsets.content(
          context,
          base: const EdgeInsets.symmetric(vertical: 8),
        ),
        itemCount: state.threads.length + (state.hasMore ? 1 : 0),
        itemBuilder: (context, index) {
          if (index == state.threads.length) {
            return Padding(
              padding: const EdgeInsets.only(top: 8),
              child: OutlinedButton(
                key: const Key('chats_load_more'),
                onPressed: state.loadingMore
                    ? null
                    : () => context.read<ChatListCubit>().loadMore(),
                child: state.loadingMore
                    ? const SizedBox(
                        height: 18,
                        width: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : Text(l10n.loadMore),
              ),
            );
          }
          final thread = state.threads[index];
          return ListTile(
            key: Key('chat_thread_${thread.id}'),
            leading: AppAvatar(
              name: thread.interlocutorName,
              url: thread.interlocutorAvatarUrl,
            ),
            title: Text(
              thread.interlocutorName,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            subtitle: Text(
              chatThreadPreview(thread, l10n),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            trailing: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                if (thread.lastMessageAt != null)
                  Text(
                    formatDate(thread.lastMessageAt!, locale),
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                if (thread.unreadCount > 0)
                  Container(
                    margin: const EdgeInsets.only(top: 4),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: scheme.primary,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      thread.unreadCount > 99 ? '99+' : '${thread.unreadCount}',
                      semanticsLabel: l10n.unreadCount(thread.unreadCount),
                      style: Theme.of(context).textTheme.labelSmall
                          ?.copyWith(color: scheme.onPrimary),
                    ),
                  ),
              ],
            ),
            // Вернулись из чата — список снова виден и обновится сам.
            onTap: () => context.push(
              '/chat/${thread.id}?title=${Uri.encodeComponent(thread.interlocutorName)}',
            ),
          );
        },
      ),
    );
  }
}
