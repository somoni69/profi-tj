import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/errors/failures.dart';
import '../../../../core/glass/liquid_glass.dart';
import '../../../../core/l10n/l10n.dart';
import '../../../../core/motion/app_motion.dart';
import '../../../../core/utils/money.dart';
import '../../../../core/widgets/common_widgets.dart';
import '../../../auth/domain/entities.dart';
import '../../../auth/presentation/cubit/auth_cubit.dart';
import '../../domain/entities.dart';
import '../../domain/notification_target.dart';
import '../../domain/notifications_repository.dart';
import '../cubit/notifications_cubit.dart';
import '../cubit/unread_cubit.dart';
import '../open_target.dart';
import '../widgets/notification_card.dart';
import '../widgets/unread_selector.dart';

/// Лента уведомлений: что произошло с заказами, откликами, деньгами и проверкой.
class NotificationsPage extends StatelessWidget {
  const NotificationsPage({super.key});

  @override
  Widget build(BuildContext context) =>
      BlocSelector<AuthCubit, AuthState, String?>(
        bloc: getIt<AuthCubit>(),
        selector: (auth) => auth.isAuthenticated ? auth.user!.id : null,
        builder: (context, userId) {
          // Сессия закрылась, пока лента открыта: чужому глазу её не оставляем.
          if (userId == null) {
            return Scaffold(
              extendBodyBehindAppBar: true,
              appBar: LiquidGlassAppBar(
                title: Text(context.l10n.notificationsTitle),
              ),
              body: const LoginRequiredView(returnTo: '/notifications'),
            );
          }
          return BlocProvider(
            key: ValueKey(userId),
            create: (_) => NotificationsCubit(
              getIt<NotificationsRepository>(),
              getIt<UnreadCubit>(),
            )..load(),
            child: const _NotificationsView(),
          );
        },
      );
}

class _NotificationsView extends StatefulWidget {
  const _NotificationsView();

  @override
  State<_NotificationsView> createState() => _NotificationsViewState();
}

class _NotificationsViewState extends State<_NotificationsView> {
  final _bodyKey = GlobalKey();

  /// Непрочитанные строки, которые сейчас построены: id → место на экране.
  final Map<String, BuildContext> _rows = {};

  bool _opening = false;

  /// Увиденным считаем то, чья середина попала между шапкой и низом экрана.
  /// Список строит строки и за краем, поэтому одного построения мало.
  void _reportSeen() {
    if (!mounted || !TickerMode.valuesOf(context).enabled) return;
    final bodyContext = _bodyKey.currentContext;
    final body = bodyContext?.findRenderObject();
    if (body is! RenderBox || !body.hasSize) return;
    // Отступы — из контекста тела: снаружи в них нет высоты шапки.
    final top = LiquidGlassInsets.top(bodyContext!);
    final bottom = body.size.height - LiquidGlassInsets.bottom(bodyContext);
    context.read<NotificationsCubit>().seen([
      for (final MapEntry(key: id, value: row) in _rows.entries)
        if (row.findRenderObject() case final RenderBox box when box.hasSize)
          if (box.localToGlobal(box.size.center(Offset.zero), ancestor: body).dy
              case final y when y >= top && y <= bottom)
            id,
    ]);
  }

  void _reportSeenAfterFrame() =>
      WidgetsBinding.instance.addPostFrameCallback((_) => _reportSeen());

  Future<void> _open(AppNotification item, NotificationTarget target) async {
    if (_opening) return;
    _opening = true;
    context.read<NotificationsCubit>().opened(item);
    try {
      await openNotificationTarget(context, GoRouter.of(context), target);
    } finally {
      _opening = false;
    }
  }

  Future<void> _readAll() async {
    final failure = await context.read<NotificationsCubit>().readAll();
    if (failure != null && mounted) {
      showAppSnackBar(context, failure.localized(context.l10n));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: LiquidGlassAppBar(
        title: Text(l10n.notificationsTitle),
        actions: [
          UnreadSelector<bool>(
            selector: (unread) => unread.notifications > 0,
            builder: (context, unread) => !unread
                ? const SizedBox.shrink()
                : BlocSelector<NotificationsCubit, NotificationsState, bool>(
                    selector: (state) =>
                        state.items.isNotEmpty && !state.markingAll,
                    builder: (context, enabled) => IconButton(
                      key: const Key('notifications_read_all'),
                      tooltip: l10n.notificationsReadAll,
                      icon: const Icon(Icons.done_all),
                      onPressed: enabled ? _readAll : null,
                    ),
                  ),
          ),
        ],
      ),
      body: MultiBlocListener(
        listeners: [
          BlocListener<NotificationsCubit, NotificationsState>(
            listenWhen: (previous, current) => previous.items != current.items,
            listener: (_, _) => _reportSeenAfterFrame(),
          ),
          // Сбой обновления или догрузки: лента остаётся, причина — снекбаром.
          BlocListener<NotificationsCubit, NotificationsState>(
            listenWhen: (previous, current) =>
                current.error != null &&
                current.error != previous.error &&
                current.items.isNotEmpty,
            listener: (context, state) =>
                showAppSnackBar(context, state.error!.localized(l10n)),
          ),
          // Пока лента открыта, пришло новое (push, возврат в приложение).
          BlocListener<UnreadCubit, UnreadState>(
            bloc: getIt<UnreadCubit>(),
            listenWhen: (previous, current) =>
                current.notifications > previous.notifications,
            listener: (context, _) =>
                context.read<NotificationsCubit>().refresh(),
          ),
        ],
        child: BlocBuilder<NotificationsCubit, NotificationsState>(
          key: _bodyKey,
          builder: (context, state) =>
              AppStateSwitcher(child: _content(context, state)),
        ),
      ),
    );
  }

  Widget _content(BuildContext context, NotificationsState state) {
    final l10n = context.l10n;
    final cubit = context.read<NotificationsCubit>();
    if (state.loading && state.items.isEmpty) {
      return const LoadingView(
        key: ValueKey('notifications-loading'),
        shape: SkeletonShape.notifications,
      );
    }
    if (state.error != null && state.items.isEmpty) {
      return ErrorView(
        key: const ValueKey('notifications-error'),
        failure: state.error!,
        onRetry: cubit.load,
      );
    }
    if (state.items.isEmpty) return _empty(context, cubit);

    final rows = _withDates(state.items, l10n);
    return NotificationListener<ScrollEndNotification>(
      key: const ValueKey('notifications-list'),
      onNotification: (_) {
        _reportSeen();
        return false;
      },
      child: RefreshIndicator(
        displacement: LiquidGlassInsets.top(context) + 40,
        onRefresh: cubit.load,
        child: RevealList(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: LiquidGlassInsets.content(context),
          itemCount: rows.length + (state.hasMore ? 1 : 0),
          itemBuilder: (context, index) {
            if (index == rows.length) return _loadMore(context, state);
            switch (rows[index]) {
              case final String date:
                return Semantics(
                  header: true,
                  child: SectionTitle(date),
                );
              case final AppNotification item:
                final target = NotificationTarget.of(item.type, item.data);
                final card = NotificationCard(
                  key: Key('notification_${item.id}'),
                  item: item,
                  onTap: target == null ? null : () => _open(item, target),
                );
                return item.isUnread
                    ? _RowProbe(
                        key: ValueKey(item.id),
                        id: item.id,
                        rows: _rows,
                        child: card,
                      )
                    : card;
            }
            return const SizedBox.shrink();
          },
        ),
      ),
    );
  }

  /// Лента с заголовками дней: «Сегодня», «Вчера», дальше дата.
  List<Object> _withDates(List<AppNotification> items, AppL10n l10n) {
    final locale = Localizations.localeOf(context).languageCode;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final yesterday = DateTime(now.year, now.month, now.day - 1);
    final rows = <Object>[];
    DateTime? shown;
    for (final item in items) {
      final at = item.createdAt.toLocal();
      final day = DateTime(at.year, at.month, at.day);
      if (day != shown) {
        shown = day;
        rows.add(
          day == today
              ? l10n.dateToday
              : day == yesterday
              ? l10n.dateYesterday
              : formatDate(day, locale),
        );
      }
      rows.add(item);
    }
    return rows;
  }

  Widget _loadMore(BuildContext context, NotificationsState state) => Padding(
    padding: const EdgeInsets.only(top: 8),
    child: OutlinedButton(
      key: const Key('notifications_load_more'),
      onPressed: state.loadingMore
          ? null
          : context.read<NotificationsCubit>().loadMore,
      child: state.loadingMore
          ? const SizedBox(
              height: 18,
              width: 18,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          : Text(context.l10n.loadMore),
    ),
  );

  Widget _empty(BuildContext context, NotificationsCubit cubit) {
    final l10n = context.l10n;
    final specialist = getIt<AuthCubit>().state.role == UserRole.specialist;
    return EmptyView(
      key: const ValueKey('notifications-empty'),
      icon: Icons.notifications_none,
      message: specialist
          ? l10n.notificationsEmptySpecialist
          : l10n.notificationsEmptyClient,
      action: Column(
        children: [
          FilledButton(
            key: const Key('notifications_next_step'),
            onPressed: () => specialist
                ? context.go('/home/main')
                : context.push('/order/create'),
            child: Text(
              specialist ? l10n.openFeedAction : l10n.createOrder,
              textAlign: TextAlign.center,
            ),
          ),
          const SizedBox(height: 8),
          TextButton(
            key: const Key('notifications_refresh'),
            onPressed: () => unawaited(cubit.load()),
            child: Text(l10n.refresh),
          ),
        ],
      ),
    );
  }
}

/// Сообщает ленте, где на экране лежит непрочитанная строка.
class _RowProbe extends StatefulWidget {
  const _RowProbe({
    super.key,
    required this.id,
    required this.rows,
    required this.child,
  });

  final String id;
  final Map<String, BuildContext> rows;
  final Widget child;

  @override
  State<_RowProbe> createState() => _RowProbeState();
}

class _RowProbeState extends State<_RowProbe> {
  @override
  void initState() {
    super.initState();
    widget.rows[widget.id] = context;
  }

  @override
  void dispose() {
    // Строку с тем же id мог уже построить обновлённый список.
    if (widget.rows[widget.id] == context) widget.rows.remove(widget.id);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
