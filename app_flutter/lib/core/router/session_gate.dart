import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../features/auth/presentation/cubit/auth_cubit.dart';
import '../di/injection.dart';
import '../errors/failures.dart';
import '../l10n/l10n.dart';
import 'navigation.dart';

/// Закрытый экран, открытый поверх вкладок.
///
/// Сессия может закончиться, пока он открыт. Уводить с него нельзя: пропало бы
/// набранное сообщение или анкета. Поэтому экран остаётся как есть, а снизу
/// появляется полоса со входом; после входа [leaveTo] возвращает сюда же.
///
/// Вошёл другой человек — экран собирается заново: чужая переписка и заказ ему
/// не достаются.
class SessionGate extends StatefulWidget {
  const SessionGate({super.key, required this.location, required this.child});

  /// Адрес экрана: сюда вернёт вход.
  final String location;
  final Widget child;

  /// Экран открыт, а сессии нет: запросы с него бесполезны.
  static bool expiredOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_SessionScope>()?.expired ??
      false;

  @override
  State<SessionGate> createState() => _SessionGateState();
}

class _SessionGateState extends State<SessionGate> {
  String? _owner = getIt<AuthCubit>().state.user?.id;

  @override
  Widget build(BuildContext context) => BlocConsumer<AuthCubit, AuthState>(
    bloc: getIt<AuthCubit>(),
    listenWhen: (_, auth) => auth.isAuthenticated && auth.user!.id != _owner,
    listener: (_, auth) => setState(() => _owner = auth.user!.id),
    buildWhen: (before, auth) =>
        before.isAuthenticated != auth.isAuthenticated ||
        before.ended != auth.ended,
    builder: (context, auth) {
      final expired = !auth.isAuthenticated;
      final media = MediaQuery.of(context);
      // Место в дереве одно и то же с полосой и без: иначе экран потерял бы
      // своё состояние вместе с введённым.
      return Column(
        children: [
          Expanded(
            child: MediaQuery(
              // Низ экрана и клавиатуру учитывает полоса.
              data: expired
                  ? media
                        .removePadding(removeBottom: true)
                        .removeViewInsets(removeBottom: true)
                  : media,
              child: _SessionScope(
                expired: expired,
                child: KeyedSubtree(
                  key: ValueKey(_owner),
                  child: widget.child,
                ),
              ),
            ),
          ),
          if (expired)
            _LoginBar(ended: auth.ended, location: widget.location),
        ],
      );
    },
  );
}

class _SessionScope extends InheritedWidget {
  const _SessionScope({required this.expired, required super.child});

  final bool expired;

  @override
  bool updateShouldNotify(_SessionScope oldWidget) =>
      expired != oldWidget.expired;
}

class _LoginBar extends StatelessWidget {
  const _LoginBar({required this.ended, required this.location});

  final SessionEnd? ended;
  final String location;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    final media = MediaQuery.of(context);
    return Material(
      key: const Key('session_login_bar'),
      color: scheme.surfaceContainerHigh,
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          16,
          12,
          16,
          12 + math.max(media.padding.bottom, media.viewInsets.bottom),
        ),
        child: Semantics(
          liveRegion: true,
          container: true,
          child: Row(
            children: [
              Icon(Icons.lock_outline, color: scheme.onSurfaceVariant),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  sessionEndText(l10n, ended ?? SessionEnd.expired),
                  style: TextStyle(color: scheme.onSurface),
                ),
              ),
              const SizedBox(width: 12),
              FilledButton(
                key: const Key('session_login_button'),
                style: FilledButton.styleFrom(minimumSize: const Size(0, 48)),
                onPressed: () => openLogin(context, returnTo: location),
                child: Text(l10n.loginAction),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

String sessionEndText(AppL10n l10n, SessionEnd ended) => switch (ended) {
  SessionEnd.expired => l10n.errorUnauthorized,
  SessionEnd.blocked => l10n.errorAccountBlocked,
};

/// Сессия закрыта сервером: истекла или аккаунт заблокирован.
bool isSessionFailure(Failure failure) =>
    failure is UnauthorizedFailure ||
    failure is ForbiddenFailure && failure.accountBlocked;

/// Ошибка внутри окна или шторки. Окно лежит поверх [SessionGate], поэтому вход
/// предлагаем прямо здесь: закрыть окно значило бы потерять набранное. После
/// входа ошибка о сессии уже не нужна.
class ModalFailure extends StatelessWidget {
  const ModalFailure({super.key, required this.failure, this.textKey});

  final Failure failure;
  final Key? textKey;

  @override
  Widget build(BuildContext context) {
    final text = Semantics(
      liveRegion: true,
      child: Text(
        failure.localized(context.l10n),
        key: textKey,
        style: TextStyle(color: Theme.of(context).colorScheme.error),
      ),
    );
    if (!isSessionFailure(failure)) return text;
    return BlocSelector<AuthCubit, AuthState, bool>(
      bloc: getIt<AuthCubit>(),
      selector: (auth) => auth.isAuthenticated,
      builder: (context, loggedIn) => loggedIn
          ? const SizedBox.shrink()
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [text, const SizedBox(height: 8), const ModalLogin()],
            ),
    );
  }
}

/// Кнопка входа из окна: вход открывается поверх, и окно ждёт возвращения.
class ModalLogin extends StatelessWidget {
  const ModalLogin({super.key});

  @override
  Widget build(BuildContext context) => OutlinedButton(
    key: const Key('modal_login_button'),
    onPressed: () => openLogin(context),
    child: Text(context.l10n.loginAction),
  );
}

/// Зовёт [onLogin], когда человек вошёл: чтение, сорвавшееся из-за сессии,
/// повторяется само.
class RetryAfterLogin extends StatelessWidget {
  const RetryAfterLogin({
    super.key,
    required this.onLogin,
    required this.child,
  });

  final VoidCallback onLogin;
  final Widget child;

  @override
  Widget build(BuildContext context) => BlocListener<AuthCubit, AuthState>(
    bloc: getIt<AuthCubit>(),
    listenWhen: (before, auth) =>
        !before.isAuthenticated && auth.isAuthenticated,
    listener: (_, _) => onLogin(),
    child: child,
  );
}

/// Открыть вход; [returnTo] — куда вернуться, по умолчанию текущий экран.
void openLogin(BuildContext context, {String? returnTo}) {
  FocusManager.instance.primaryFocus?.unfocus();
  final router = GoRouter.of(context);
  final target = returnTo ?? currentLocation(router);
  router.push('/auth?returnTo=${Uri.encodeComponent(target)}');
}
