import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../core/di/injection.dart';
import '../../../core/errors/failures.dart';
import '../../../core/glass/liquid_glass.dart';
import '../../../core/l10n/l10n.dart';
import '../../auth/domain/entities.dart';
import '../../auth/presentation/cubit/auth_cubit.dart';
import '../../orders/presentation/widgets/refresh_on_return.dart';
import '../domain/notification_target.dart';

/// Открыть экран уведомления — из ленты и из push одинаково.
///
/// Вкладки и действия на экранах зависят от роли, поэтому чужой роли экран не
/// открываем: сначала спрашиваем, переключиться ли.
Future<void> openNotificationTarget(
  BuildContext context,
  GoRouter router,
  NotificationTarget target,
) async {
  final role = target.role;
  if (role != null && getIt<AuthCubit>().state.role != role) {
    final switched = await showGlassDialog<bool>(
      context: context,
      builder: (_) => _SwitchRoleDialog(role: role),
    );
    if (switched != true) return;
  }

  final path = target.path;
  final here = currentLocation(router);
  if (path.startsWith('/home/')) {
    // Вкладка уже перед глазами — сама она не обновится.
    if (here == path) RefreshOnReturn.refreshVisible();
    router.go(path);
  } else if (here != path) {
    router.push(path);
  } else if (!path.startsWith('/chat/')) {
    // Тот же экран открыт со старыми данными. Чат обновляется сам, и текст в
    // его поле терять нельзя.
    router.pushReplacement(path);
  }
}

/// Путь верхнего экрана.
String currentLocation(GoRouter router) {
  final configuration = router.routerDelegate.currentConfiguration;
  if (configuration.isEmpty) return '';
  RouteMatchBase match = configuration.matches.last;
  while (match is ShellRouteMatch) {
    match = match.matches.last;
  }
  return match.matchedLocation;
}

/// Переключает роль, не закрываясь: ответ сервера ждут на нём, и здесь же
/// видно отказ.
class _SwitchRoleDialog extends StatefulWidget {
  const _SwitchRoleDialog({required this.role});

  final UserRole role;

  @override
  State<_SwitchRoleDialog> createState() => _SwitchRoleDialogState();
}

class _SwitchRoleDialogState extends State<_SwitchRoleDialog> {
  final AuthCubit _auth = getIt<AuthCubit>();
  Failure? _failure;

  Future<void> _switch() async {
    setState(() => _failure = null);
    await _auth.switchRole(widget.role);
    if (!mounted) return;
    if (_auth.state.role == widget.role) {
      Navigator.of(context).pop(true);
    } else {
      setState(() => _failure = _auth.state.error);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final specialist = widget.role == UserRole.specialist;
    return BlocBuilder<AuthCubit, AuthState>(
      bloc: _auth,
      builder: (context, auth) {
        final busy = auth.pendingRole != null;
        return AlertDialog(
          insetPadding: EdgeInsets.zero,
          scrollable: true,
          title: Text(
            specialist
                ? l10n.notificationForSpecialistTitle
                : l10n.notificationForClientTitle,
          ),
          content: Text(
            _failure?.localized(l10n) ??
                (specialist
                    ? l10n.notificationForSpecialistMessage
                    : l10n.notificationForClientMessage),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: Text(l10n.cancel),
            ),
            FilledButton(
              key: const Key('notification_switch_role'),
              onPressed: busy ? null : _switch,
              child: busy
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Text(l10n.notificationSwitchRole),
            ),
          ],
        );
      },
    );
  }
}
