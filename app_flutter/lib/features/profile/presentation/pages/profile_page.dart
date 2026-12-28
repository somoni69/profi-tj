import 'package:flutter/material.dart';

import '../../../../core/glass/liquid_glass.dart';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/a11y/large_text.dart';
import '../../../../core/di/injection.dart';
import '../../../../core/errors/failures.dart';
import '../../../../core/l10n/l10n.dart';
import '../../../../core/motion/app_motion.dart';
import '../../../../core/utils/validators.dart';
import '../../../../core/router/session_gate.dart';
import '../../../../core/widgets/common_widgets.dart';
import '../../../../core/widgets/unread_dot.dart';
import '../../../auth/domain/entities.dart';
import '../../../auth/presentation/cubit/auth_cubit.dart';
import '../../../chat/presentation/pages/chats_page.dart';
import '../../../notifications/presentation/widgets/notifications_bell.dart';
import '../../../notifications/presentation/widgets/unread_selector.dart';
import '../widgets/account_dialogs.dart';

/// Профиль: смена роли клиент ↔ специалист.
class ProfilePage extends StatelessWidget {
  const ProfilePage({super.key});

  /// У мастера третья вкладка — кошелёк, и списка чатов в панели нет: без
  /// этого входа ответ клиента он нашёл бы, только открыв нужный заказ.
  void _openChats(BuildContext context) =>
      Navigator.of(context, rootNavigator: true).push(
        MaterialPageRoute<void>(builder: (_) => const ChatsPage()),
      );

  /// Первое включение роли мастера, а не повторное и не вход в аккаунт, где
  /// она уже включена.
  static bool _becameMaster(AuthState previous, AuthState current) =>
      previous.pendingRole == UserRole.specialist &&
      previous.user?.isSpecialistActivated == false &&
      current.user?.isSpecialistActivated == true;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: LiquidGlassAppBar(
        title: Text(l10n.profileTitle),
      ),
      body: MultiBlocListener(
        listeners: [
          BlocListener<AuthCubit, AuthState>(
            bloc: getIt<AuthCubit>(),
            listenWhen: (previous, current) =>
                previous.user?.activeRole == UserRole.client &&
                current.user?.activeRole == UserRole.specialist &&
                !_becameMaster(previous, current),
            // Вкладки сменились молча: непонятно, где теперь заказы.
            listener: (context, _) =>
                showAppSnackBar(context, l10n.roleSpecialistOn, success: true),
          ),
          BlocListener<AuthCubit, AuthState>(
            bloc: getIt<AuthCubit>(),
            listenWhen: _becameMaster,
            // Сначала соцсети для знака «Проверено», а где заказы — после них.
            listener: (context, _) async {
              await context.push('/verification?first=1');
              if (!context.mounted) return;
              showAppSnackBar(context, l10n.roleSpecialistOn, success: true);
            },
          ),
        ],
        child: BlocConsumer<AuthCubit, AuthState>(
        bloc: getIt<AuthCubit>(),
        listener: (context, state) {
          if (state.error != null) {
            showAppSnackBar(context, state.error!.localized(l10n));
          }
        },
        builder: (context, state) {
          final scheme = Theme.of(context).colorScheme;
          if (!state.isAuthenticated) {
            return Center(
              child: SingleChildScrollView(
                primary: false,
                // Посередине между шапкой и панелью вкладок: крупным шрифтом
                // «Настройки» прятались под ней.
                padding: LiquidGlassInsets.content(
                  context,
                  base: const EdgeInsets.all(24),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Тот же вид, что у остальных пустых экранов.
                    Container(
                      width: 80,
                      height: 80,
                      decoration: BoxDecoration(
                        color: scheme.surfaceContainerHigh,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.person_outline,
                        size: 36,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      l10n.guestProfileTitle,
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      switch (state.ended) {
                        final ended? => sessionEndText(l10n, ended),
                        null => l10n.guestProfileMessage,
                      },
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 24),
                    FilledButton(
                      onPressed: () => context.push(
                        '/auth?returnTo=${Uri.encodeComponent('/home/profile')}',
                      ),
                      child: Text(l10n.loginAction),
                    ),
                    const SizedBox(height: 8),
                    TextButton.icon(
                      onPressed: () => context.push('/settings'),
                      icon: const Icon(Icons.settings_outlined),
                      label: Text(l10n.settingsTitle),
                    ),
                  ],
                ),
              ),
            );
          }
          final user = state.user!;
          final name = user.name?.trim() ?? '';
          final titleStyle = Theme.of(context).textTheme.titleLarge;
          // После входа профиль появляется сразу целиком — смягчаем скачок.
          return FadeSlideIn(
            child: ListView(
              padding: LiquidGlassInsets.content(context),
              children: [
                Row(
                  children: [
                    AppAvatar(
                      name: user.name ?? '?',
                      url: user.avatarUrl,
                      radius: 32,
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (name.isNotEmpty)
                            Text(
                              name,
                              maxLines: context.largeText ? null : 2,
                              overflow: context.largeText
                                  ? null
                                  : TextOverflow.ellipsis,
                              style: titleStyle,
                            ),
                          // Имени ещё нет: над номером оставалась пустая
                          // строка.
                          if (user.phone != null)
                            Text(
                              PhoneValidator.pretty(user.phone!),
                              style: name.isEmpty
                                  ? titleStyle
                                  : Theme.of(context).textTheme.bodySmall,
                            ),
                        ],
                      ),
                    ),
                    IconButton(
                      key: const Key('edit_name_button'),
                      tooltip: l10n.editName,
                      icon: const Icon(Icons.edit_outlined),
                      onPressed: () =>
                          showEditNameDialog(context, user.name ?? ''),
                    ),
                  ],
                ),
                SectionTitle(l10n.switchRoleTitle),
                LiquidGlassSegmentedControl<UserRole>(
                  key: const Key('role_switch'),
                  segments: [
                    LiquidGlassSegment(
                      value: UserRole.client,
                      title: l10n.roleClient,
                      icon: Icons.search,
                    ),
                    LiquidGlassSegment(
                      value: UserRole.specialist,
                      title: l10n.roleSpecialist,
                      icon: Icons.handyman_outlined,
                    ),
                  ],
                  // Выбор виден сразу, при отказе сервера возвращается назад.
                  selected: state.pendingRole ?? user.activeRole,
                  onChanged: getIt<AuthCubit>().switchRole,
                ),
                // Высота постоянная: полоска не сдвигает экран.
                SizedBox(
                  height: 8,
                  child: state.pendingRole == null
                      ? null
                      : const Align(
                          alignment: Alignment.bottomCenter,
                          child: LinearProgressIndicator(
                            key: Key('role_switch_progress'),
                            minHeight: 2,
                          ),
                        ),
                ),
                const SizedBox(height: 8),
                if (user.activeRole == UserRole.client)
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Row(
                        children: [
                          const Icon(Icons.handyman_outlined),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              l10n.becomeSpecialistPromo(l10n.roleSpecialist),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                // Общая карточка: значки и стрелки строк встают по её полям, а
                // не висят на фоне со своим отступом.
                Card(
                  semanticContainer: false,
                  child: Column(
                    children: [
                      if (user.activeRole == UserRole.specialist)
                        ListTile(
                          key: const Key('edit_profile_tile'),
                          leading: const Icon(Icons.badge_outlined),
                          title: Text(l10n.specialistProfileTitle),
                          subtitle: Text(l10n.editProfile),
                          trailing: const Icon(Icons.chevron_right),
                          onTap: () => context.push('/profile/edit'),
                        ),
                      if (user.activeRole == UserRole.specialist)
                        ListTile(
                          key: const Key('verification_tile'),
                          leading: const Icon(Icons.verified_user_outlined),
                          title: Text(l10n.verificationTitle),
                          trailing: const Icon(Icons.chevron_right),
                          onTap: () => context.push('/verification'),
                        ),
                      if (user.activeRole == UserRole.specialist)
                        UnreadSelector<bool>(
                          selector: (unread) => unread.hasUnreadChats,
                          builder: (context, unread) => ListTile(
                            key: const Key('specialist_chats_tile'),
                            leading: const Icon(Icons.chat_bubble_outline),
                            title: Text(
                              l10n.chatsTitle,
                              semanticsLabel: unread
                                  ? '${l10n.chatsTitle}, ${l10n.chatsUnread}'
                                  : null,
                            ),
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                if (unread) const UnreadDot(),
                                const Icon(Icons.chevron_right),
                              ],
                            ),
                            onTap: () => _openChats(context),
                          ),
                        ),
                      UnreadSelector<int>(
                        selector: (unread) => unread.notifications,
                        builder: (context, count) => ListTile(
                          key: const Key('notifications_tile'),
                          leading: const Icon(Icons.notifications_outlined),
                          title: WholeWordsText(
                            l10n.notificationsTitle,
                            semanticsLabel: l10n.notificationsBell(count),
                          ),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              UnreadBadge(count: count),
                              const Icon(Icons.chevron_right),
                            ],
                          ),
                          onTap: () => context.push('/notifications'),
                        ),
                      ),
                      ListTile(
                        key: const Key('settings_tile'),
                        leading: const Icon(Icons.settings_outlined),
                        title: Text(l10n.settingsTitle),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () => context.push('/settings'),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                OutlinedButton.icon(
                  key: const Key('logout_button'),
                  onPressed: state.leaving
                      ? null
                      : () async {
                          await getIt<AuthCubit>().logout();
                          if (context.mounted) context.go('/home/main');
                        },
                  icon: state.leaving
                      ? const BusyIndicator()
                      : const Icon(Icons.logout),
                  label: Text(l10n.logout),
                ),
                const SizedBox(height: 24),
              ],
            ),
          );
        },
      ),
      ),
    );
  }
}
