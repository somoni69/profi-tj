import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/l10n/l10n.dart';
import '../../../auth/presentation/cubit/auth_cubit.dart';
import 'unread_selector.dart';

/// Колокольчик в шапке первой вкладки. Гостю уведомлять не о чем — его нет.
class NotificationsBell extends StatelessWidget {
  const NotificationsBell({super.key});

  @override
  Widget build(BuildContext context) =>
      BlocSelector<AuthCubit, AuthState, bool>(
        bloc: getIt<AuthCubit>(),
        selector: (auth) => auth.isAuthenticated,
        builder: (context, authenticated) => !authenticated
            ? const SizedBox.shrink()
            : UnreadSelector<int>(
                selector: (unread) => unread.notifications,
                builder: (context, count) => IconButton(
                  key: const Key('notifications_bell'),
                  tooltip: context.l10n.notificationsBell(count),
                  icon: UnreadBadge(
                    count: count,
                    child: const Icon(Icons.notifications_outlined),
                  ),
                  onPressed: () => context.push('/notifications'),
                ),
              ),
      );
}

/// Число непрочитанных у значка. Для скринридера его произносит подпись
/// кнопки, поэтому сама цифра из семантики исключена.
class UnreadBadge extends StatelessWidget {
  const UnreadBadge({super.key, required this.count, this.child});

  final int count;
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Badge(
      isLabelVisible: count > 0,
      // Графит: красный в бренде занят главным действием.
      backgroundColor: scheme.onSurface,
      textColor: scheme.surface,
      label: ExcludeSemantics(child: Text(count > 99 ? '99+' : '$count')),
      child: child,
    );
  }
}
