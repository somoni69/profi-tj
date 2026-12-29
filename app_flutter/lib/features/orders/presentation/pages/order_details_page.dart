import 'dart:async';

import 'package:flutter/material.dart';

import '../../../../core/glass/liquid_glass.dart';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/a11y/large_text.dart';
import '../../../../core/di/context_dependency.dart';
import '../../../../core/di/injection.dart';
import '../../../../core/errors/failures.dart';
import '../../../../core/l10n/l10n.dart';
import '../../../../core/motion/app_motion.dart';
import '../../../../core/router/session_gate.dart';
import '../../../../core/utils/money.dart';
import '../../../../core/utils/phone_launcher.dart';
import '../../../../core/widgets/common_widgets.dart';
import '../../../auth/domain/entities.dart';
import '../../../auth/presentation/cubit/auth_cubit.dart';
import '../../../chat/domain/chat_repository.dart';
import '../../../chat/domain/entities.dart';
import '../../../specialist/presentation/master_approval.dart';
import '../../../specialist/presentation/widgets/approval_notice.dart';
import '../../data/pending_bids_viewed.dart';
import '../../domain/entities.dart';
import '../../domain/orders_repository.dart';
import '../cubit/order_details_cubit.dart';
import '../master_bids_session.dart';
import '../widgets/bid_card.dart';
import '../widgets/bid_sheet.dart';
import '../widgets/card_parts.dart';
import '../../../../core/widgets/photo_viewer.dart';

/// Детали заказа: описание, фото, отклики (клиент), действия по статусу.
class OrderDetailsPage extends StatelessWidget {
  const OrderDetailsPage({super.key, required this.orderId});

  final String orderId;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => OrderDetailsCubit(
        getIt<OrdersRepository>(),
        orderId,
        pendingViewed: getIt.isRegistered<PendingBidsViewedQueue>()
            ? getIt<PendingBidsViewedQueue>()
            : null,
      )..load(),
      child: _OrderDetailsView(orderId: orderId),
    );
  }
}

class _OrderDetailsView extends StatefulWidget {
  const _OrderDetailsView({required this.orderId});

  final String orderId;

  @override
  State<_OrderDetailsView> createState() => _OrderDetailsViewState();
}

class _OrderDetailsViewState extends State<_OrderDetailsView>
    with WidgetsBindingObserver {
  String get orderId => widget.orderId;

  /// Клиент ждёт отклики на этом экране, а пуш мог не дойти: спрашиваем сами.
  static const _refreshInterval = Duration(seconds: 30);
  Timer? _refreshTimer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _startRefreshing();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _refreshTimer?.cancel();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (!mounted) return;
    if (state != AppLifecycleState.resumed) {
      // В фоне не спрашиваем: батарея и трафик.
      _refreshTimer?.cancel();
      return;
    }
    _refreshQuietly();
    _startRefreshing();
  }

  void _startRefreshing() {
    _refreshTimer?.cancel();
    _refreshTimer = Timer.periodic(
      _refreshInterval,
      (_) => _refreshQuietly(),
    );
  }

  /// Только владельцу и только пока экран сверху: под диалогом или чатом
  /// список менялся бы за спиной. Остальные условия проверяет кубит.
  void _refreshQuietly() {
    if (!mounted || SessionGate.expiredOf(context)) return;
    if (!(ModalRoute.of(context)?.isCurrent ?? true)) return;
    final cubit = context.read<OrderDetailsCubit>();
    final user = getIt<AuthCubit>().state.user;
    if (user == null || cubit.state.order?.clientId != user.id) return;
    unawaited(cubit.refreshQuietly());
  }

  /// Чат уже открывается: второй тап открыл бы его дважды.
  bool _openingChat = false;

  /// Набранный отзыв живёт дольше диалога и экрана: сбой сети, случайный тап
  /// мимо окна или уход, пока отзыв летит, не должны его стирать.
  late final _ReviewDraft _reviewDraft = _reviewDrafts.putIfAbsent(
    '${getIt<AuthCubit>().state.user?.id}/$orderId',
    _ReviewDraft.new,
  );

  static final Map<String, _ReviewDraft> _reviewDrafts = {};

  /// Выполнить действие и сказать, чем оно кончилось, — даже если с экрана уже
  /// ушли. Об ошибке на открытом экране сообщает состояние.
  Future<bool> _act(
    BuildContext context,
    Future<bool> Function(OrderDetailsCubit cubit) run, {
    required String Function(AppL10n l10n) action,
    required String done,
    bool success = true,
  }) async {
    final cubit = context.read<OrderDetailsCubit>();
    final notice = LateNotice.of(context);
    final ok = await run(cubit);
    if (context.mounted) {
      if (ok) showAppSnackBar(context, done, success: success);
      return ok;
    }
    final failure = cubit.lastFailure;
    failure == null ? notice.done(done) : notice.failed(action, failure);
    return false;
  }

  /// Открыть переписку по этому заказу.
  ///
  /// Тред ищем по паре «заказ + мастер». Только по мастеру нельзя: у него
  /// могут быть другие заказы этого клиента. Только по заказу — тоже: на
  /// заказ откликаются несколько мастеров, и у каждого свой тред.
  /// Серверные фильтры `order_id` и `specialist_id` (api-contract.md §Chat).
  Future<void> _writeToSpecialist(
    BuildContext context,
    String specialistId,
  ) async {
    if (_openingChat) return;
    _openingChat = true;
    final l10n = context.l10n;
    try {
      final thread = await dependencyOr<ChatRepository>(
        context,
        getIt<ChatRepository>(),
      ).threadForOrder(orderId, specialistId: specialistId);
      if (thread == null) throw const ChatNotOpenFailure();
      if (context.mounted) {
        context.push(
          '/chat/${thread.id}'
          '?title=${Uri.encodeComponent(thread.interlocutorName)}',
        );
      }
    } on Failure catch (failure) {
      if (context.mounted) {
        showAppSnackBar(context, failure.localized(l10n));
      }
    } finally {
      _openingChat = false;
    }
  }

  Future<void> _cancel(BuildContext context, OrderStatus status) async {
    final l10n = context.l10n;
    final confirmed = await showGlassDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        insetPadding: EdgeInsets.zero,
        scrollable: true,
        title: Text(l10n.cancelOrder),
        content: Text(
          status == OrderStatus.inProgress
              ? l10n.cancelOrderInProgressConfirm
              : l10n.cancelOrderConfirm,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(l10n.back),
          ),
          FilledButton(
            key: const Key('confirm_cancel_order'),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            // Глагол, а не «Подтвердить»: видно, что произойдёт.
            child: Text(l10n.cancelOrder, textAlign: TextAlign.center),
          ),
        ],
      ),
    );
    if (confirmed == true && context.mounted) {
      await _act(
        context,
        (cubit) => cubit.cancel(),
        action: (l10n) => l10n.cancelOrder,
        done: l10n.orderCancelled,
        success: false,
      );
    }
  }

  /// Подтверждение действия, которое нельзя отменить.
  Future<bool> _confirm(
    BuildContext context, {
    required String title,
    required String message,
    required Key confirmKey,
  }) async {
    final l10n = context.l10n;
    final confirmed = await showGlassDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        insetPadding: EdgeInsets.zero,
        scrollable: true,
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(l10n.back),
          ),
          FilledButton(
            key: confirmKey,
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(title, textAlign: TextAlign.center),
          ),
        ],
      ),
    );
    return confirmed == true;
  }

  Future<void> _choose(BuildContext context, Bid bid) async {
    final l10n = context.l10n;
    // Выбор необратим: остальные отклики закрываются, с мастера идёт списание.
    final confirmed = await _confirm(
      context,
      title: l10n.chooseSpecialist,
      message: l10n.chooseSpecialistConfirm(bid.specialist?.name ?? ''),
      confirmKey: const Key('confirm_choose_bid'),
    );
    if (!confirmed || !context.mounted) return;
    await _act(
      context,
      (cubit) => cubit.choose(bid.id),
      action: (l10n) => l10n.chooseSpecialist,
      done: l10n.specialistChosen,
    );
  }

  Future<void> _openContact(BuildContext context, String bidId) async {
    final l10n = context.l10n;
    await _act(
      context,
      (cubit) => cubit.openContact(bidId),
      action: (l10n) => l10n.openContactsAction,
      done: l10n.contactsOpened,
    );
  }

  /// Завершить можно только с оценкой: диалог один на оба действия.
  Future<void> _complete(BuildContext context) async {
    final l10n = context.l10n;
    final review = await showGlassDialog<(int, String)>(
      context: context,
      builder: (_) => _ReviewDialog(
        draft: _reviewDraft,
        title: l10n.completeOrder,
        message: l10n.completeOrderConfirm,
        submit: l10n.completeOrder,
      ),
    );
    if (review == null || !context.mounted) return;
    await _act(
      context,
      (cubit) => cubit.complete(
        review.$1,
        review.$2.isEmpty ? null : review.$2,
      ),
      action: (l10n) => l10n.completeOrder,
      done: l10n.orderCompleted,
    );
  }

  Future<void> _review(BuildContext context) async {
    final l10n = context.l10n;
    final review = await showGlassDialog<(int, String)>(
      context: context,
      builder: (_) => _ReviewDialog(draft: _reviewDraft),
    );
    if (review == null || !context.mounted) return;
    await _act(
      context,
      (cubit) => cubit.leaveReview(
        review.$1,
        review.$2.isEmpty ? null : review.$2,
      ),
      action: (l10n) => l10n.leaveReview,
      done: l10n.reviewSubmitted,
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    // Пользователь и роль — из состояния сессии: прямой getIt<AuthCubit>().state
    // не перерисовывает экран при смене роли.
    return BlocBuilder<AuthCubit, AuthState>(
      bloc: getIt<AuthCubit>(),
      builder: (context, auth) {
        final locale = Localizations.localeOf(context).languageCode;
        return Scaffold(
          extendBodyBehindAppBar: true,
          appBar: LiquidGlassAppBar(
            title: Text(l10n.orderPageTitle),
            actions: [
              IconButton(
                key: const Key('report_order_button'),
                tooltip: l10n.reportAction,
                icon: const Icon(Icons.flag_outlined),
                onPressed: () => context.push('/report/order/$orderId'),
              ),
            ],
          ),
          body: BlocListener<OrderDetailsCubit, OrderDetailsState>(
            // Ошибка действия — снекбар: заказ и список откликов остаются на
            // месте. Первичная загрузка — это ErrorView, а не снекбар.
            listenWhen: (previous, current) =>
                current.actionError != null &&
                current.actionError != previous.actionError,
            listener: (context, state) =>
                showAppSnackBar(context, state.actionError!.localized(l10n)),
            child: BlocBuilder<OrderDetailsCubit, OrderDetailsState>(
              builder: (context, state) {
                // Скелетон — только пока показать нечего: обновление после
                // отклика или выбора мастера не должно мигать всем экраном.
                if (state.loading && state.order == null) {
                  return const AppStateSwitcher(
                    child: LoadingView(key: ValueKey('order-loading'), shape: SkeletonShape.details),
                  );
                }
                if (state.order == null && state.error != null) {
                  return AppStateSwitcher(
                    // Сюда приходят и по старому уведомлению: заказа уже нет,
                    // повтор не поможет.
                    child: state.error is NotFoundFailure
                        ? EmptyView(
                            key: const ValueKey('order-gone'),
                            icon: Icons.search_off,
                            message: l10n.orderGone,
                            action: FilledButton(
                              key: const Key('order_gone_list'),
                              onPressed: () => context.go('/home/second'),
                              child: Text(
                                auth.role == UserRole.specialist
                                    ? l10n.myBidsTitle
                                    : l10n.myOrdersTitle,
                              ),
                            ),
                          )
                        : ErrorView(
                            key: const ValueKey('order-error'),
                            failure: state.error!,
                            onRetry: () =>
                                context.read<OrderDetailsCubit>().load(),
                          ),
                  );
                }
                final order = state.order!;
                final user = auth.user;
                final isOwner = user != null && order.clientId == user.id;
                // Выбранный мастер — первым: его телефон и чат нужны до конца
                // работы, а в общем порядке он терялся среди отклонённых.
                final bids = [
                  for (final bid in state.bids)
                    if (bid.status == BidStatus.accepted) bid,
                  for (final bid in state.bids)
                    if (bid.status != BidStatus.accepted) bid,
                ];
                final address = order.addressText?.trim() ?? '';
                final area = [
                  locale == 'tg' && order.cityNameTg.isNotEmpty
                      ? order.cityNameTg
                      : order.cityNameRu,
                  locale == 'tg'
                      ? (order.districtNameTg ?? order.districtNameRu)
                      : order.districtNameRu,
                ].where((s) => s != null && s.isNotEmpty).join(', ');
                // Смена состояния (спиннер → содержимое) — плавным перекрёстным
                // затуханием, а не скачком.
                return AppStateSwitcher(
                  // Клиент ждёт отклики на этом экране — их нужно чем-то
                  // подтянуть, не выходя из заказа.
                  child: RefreshIndicator(
                  key: const ValueKey('order-refresh'),
                  displacement: LiquidGlassInsets.top(context) + 40,
                  onRefresh: () => Future.wait([
                    context.read<OrderDetailsCubit>().load(),
                    if (!isOwner && auth.role == UserRole.specialist)
                      MasterApproval.current().refresh(),
                  ]),
                  child: CustomScrollView(
                    key: const ValueKey('order-content'),
                    physics: const AlwaysScrollableScrollPhysics(),
                    slivers: [
                      SliverPadding(
                        padding: LiquidGlassInsets.content(context),
                        sliver: SliverMainAxisGroup(
                          slivers: [
                            SliverList(
                              delegate: SliverChildListDelegate([
                                Semantics(
                                  header: true,
                                  child: WholeWordsText(
                                    order.title,
                                    style: Theme.of(context).textTheme.headlineSmall
                                        ?.copyWith(fontWeight: FontWeight.w700),
                                  ),
                                ),
                                const SizedBox(height: 12),
                                Wrap(
                                  spacing: 8,
                                  runSpacing: 8,
                                  children: [
                                    // Смена статуса заказа: старый статус уходит, новый появляется.
                                    AnimatedSwitcher(
                                      duration: AppMotion.duration(
                                        context,
                                        AppMotion.standard,
                                      ),
                                      switchInCurve: AppMotion.enter,
                                      switchOutCurve: AppMotion.exit,
                                      // Чипы разной ширины не должны прыгать по центру.
                                      layoutBuilder: (current, previous) => Stack(
                                        alignment: Alignment.centerLeft,
                                        children: [...previous, ?current],
                                      ),
                                      child: OrderBadge.order(
                                        context,
                                        order.status,
                                        key: ValueKey(order.status),
                                      ),
                                    ),
                                    OrderBadge.urgency(context, order.urgency),
                                  ],
                                ),
                                const SizedBox(height: 16),
                                if (order.budget != null) ...[
                                  Text(
                                    l10n.budgetTjs(formatSomoni(order.budget!)),
                                    style: Theme.of(context).textTheme.titleLarge,
                                  ),
                                  const SizedBox(height: 8),
                                ],
                                Text(
                                  order.description,
                                  style: Theme.of(context).textTheme.bodyLarge,
                                ),
                                const SizedBox(height: 8),
                                // Адрес необязателен, а город есть всегда:
                                // мастеру важно, куда ехать, до платного
                                // отклика.
                                if (address.isNotEmpty || area.isNotEmpty)
                                  _InfoRow(
                                    key: const Key('order_location'),
                                    icon: Icons.location_on_outlined,
                                    text: address.isNotEmpty ? address : area,
                                    note: address.isNotEmpty && area.isNotEmpty
                                        ? area
                                        : null,
                                  ),
                                if (order.desiredDate != null)
                                  _InfoRow(
                                    icon: Icons.calendar_today_outlined,
                                    text:
                                        '${l10n.desiredDateLabel}: '
                                        '${formatDate(order.desiredDate!, locale)}',
                                  ),
                                if (!isOwner)
                                  _InfoRow(
                                    icon: Icons.person_outline,
                                    text: l10n.ordersFeedCardClient(
                                      order.clientName,
                                    ),
                                  ),
                                if (order.attachments.isNotEmpty) ...[
                                  SectionTitle(l10n.photoMessage),
                                  SizedBox(
                                    height: 96,
                                    child: ListView.separated(
                                      scrollDirection: Axis.horizontal,
                                      itemCount: order.attachments.length,
                                      separatorBuilder: (_, _) =>
                                          const SizedBox(width: 8),
                                      itemBuilder: (context, index) =>
                                          PhotoThumbnail(
                                        key: Key('order_photo_$index'),
                                        sources: [
                                          for (final photo in order.attachments)
                                            photo.url,
                                        ],
                                        index: index,
                                        child: ClipRRect(
                                        borderRadius: BorderRadius.circular(12),
                                        child: SizedBox(
                                          width: 96,
                                          height: 96,
                                          child: AppNetworkImage(
                                            url: order.attachments[index].url,
                                            logicalWidth: 96,
                                          ),
                                        ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                                if (isOwner) ...[
                                  const SizedBox(height: 8),
                                  SectionTitle(l10n.orderBidsTitle),
                                ],
                              ]),
                            ),
                            if (isOwner && state.bids.isNotEmpty)
                              SliverList(
                                delegate: SliverChildBuilderDelegate(
                                  (context, index) {
                                    final bid = bids[index];
                                    return BidCardWidget(
                                      bid: bid,
                                      busy: state.busy,
                                      onChoose:
                                          order.status == OrderStatus.published
                                              ? () => _choose(context, bid)
                                              : null,
                                      onOpenContact:
                                          (order.status == OrderStatus.published ||
                                                  order.status ==
                                                      OrderStatus.inProgress) &&
                                              (bid.status == BidStatus.sent ||
                                                  bid.status ==
                                                      BidStatus.viewedByClient)
                                              ? () =>
                                                  _openContact(context, bid.id)
                                              : null,
                                      onOpenProfile: bid.specialist == null
                                          ? null
                                          : () => context.push(
                                              '/specialist/${bid.specialist!.id}',
                                            ),
                                      onWrite: bid.specialist == null
                                          ? null
                                          : () => _writeToSpecialist(
                                              context,
                                              bid.specialist!.id,
                                            ),
                                    );
                                  },
                                  childCount: bids.length,
                                ),
                              ),
                            SliverList(
                              delegate: SliverChildListDelegate([
                                if (isOwner) ...[
                                  if (state.bids.isEmpty)
                                    Text(
                                      order.status == OrderStatus.published
                                          ? l10n.noBidsYet
                                          : l10n.noBidsClosed,
                                      style: Theme.of(context)
                                          .textTheme
                                          .bodyMedium
                                          ?.copyWith(
                                            color: Theme.of(
                                              context,
                                            ).colorScheme.onSurfaceVariant,
                                          ),
                                    ),
                                  if (state.bidsHasMore)
                                    Padding(
                                      padding: const EdgeInsets.only(top: 8),
                                      child: OutlinedButton(
                                        key: const Key('order_bids_load_more'),
                                        onPressed: state.loadingMoreBids
                                            ? null
                                            : () => context
                                                .read<OrderDetailsCubit>()
                                                .loadMoreBids(),
                                        child: state.loadingMoreBids
                                            ? const BusyIndicator(size: 18)
                                            : Text(l10n.loadMore),
                                      ),
                                    ),
                                  const SizedBox(height: 16),
                                  if (order.status == OrderStatus.inProgress)
                                    Padding(
                                      padding: const EdgeInsets.only(bottom: 12),
                                      child: FilledButton.icon(
                                        key: const Key('complete_order_button'),
                                        onPressed: state.busy
                                            ? null
                                            : () => _complete(context),
                                        icon: const Icon(
                                          Icons.check_circle_outline,
                                        ),
                                        label: Text(l10n.completeOrder),
                                      ),
                                    ),
                                  if (order.status == OrderStatus.published ||
                                      order.status == OrderStatus.inProgress)
                                    OutlinedButton.icon(
                                      key: const Key('cancel_order_button'),
                                      onPressed: state.busy
                                          ? null
                                          : () => _cancel(context, order.status),
                                      style: OutlinedButton.styleFrom(
                                        foregroundColor:
                                            Theme.of(context).colorScheme.error,
                                      ),
                                      icon: const Icon(Icons.cancel_outlined),
                                      label: Text(l10n.cancelOrder),
                                    ),
                                  if (order.status == OrderStatus.completed &&
                                      order.chosenSpecialistId != null &&
                                      order.hasReview != true)
                                    FilledButton.icon(
                                      key: const Key('leave_review_button'),
                                      onPressed: state.busy
                                          ? null
                                          : () => _review(context),
                                      icon: const Icon(Icons.star_outline),
                                      label: Text(l10n.leaveReview),
                                    ),
                                ] else ...[
                                  const SizedBox(height: 16),
                                  if (auth.isAuthenticated)
                                    _OrderChatAction(
                                      // Чат создаёт сервер после отклика/обмена
                                      // контактами, поэтому после изменения
                                      // заказа тред перечитывается: ключ по
                                      // состоянию заказа пересоздаёт виджет и его
                                      // initState.
                                      key: ValueKey(
                                        Object.hash(
                                          order.id,
                                          order.status,
                                          order.bidsCount,
                                          order.clientPhone,
                                          order.chosenSpecialistId,
                                        ),
                                      ),
                                      orderId: order.id,
                                      // Телефон клиента виден только после
                                      // обмена контактами: отклик точно есть.
                                      respond:
                                          order.status ==
                                                  OrderStatus.published &&
                                              auth.role ==
                                                  UserRole.specialist &&
                                              order.clientPhone == null
                                          ? _RespondSection(order: order)
                                          : null,
                                    ),
                                  if (order.clientPhone != null) ...[
                                    PhoneRow(
                                      phone: order.clientPhone!,
                                      phoneKey: const Key('client_phone_text'),
                                      button:
                                        FilledButton.icon(
                                          key: const Key('call_client_button'),
                                          // В Row ширина «на весь экран» из темы
                                          // бесконечна, и экран ломался.
                                          style: softActionStyle(
                                            context,
                                            minimumSize: const Size(0, 48),
                                          ),
                                          onPressed: () =>
                                              callPhone(context, order.clientPhone!),
                                          icon: const Icon(Icons.call, size: 18),
                                          label: Text(l10n.callAction),
                                        ),
                                    ),
                                    const SizedBox(height: 16),
                                  ],
                                ],
                                const SizedBox(
                                  height: 24 + LiquidGlassInsets.notice,
                                ),
                              ]),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  ),
                );
              },
            ),
          ),
        );
      },
    );
  }
}

/// Строка сведений о заказе: значок и текст по одной линии. Штатная строка
/// списка занимала 56 по высоте, и три подряд разваливали экран.
class _InfoRow extends StatelessWidget {
  const _InfoRow({super.key, required this.icon, required this.text, this.note});

  final IconData icon;
  final String text;
  final String? note;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return MergeSemantics(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, size: 24, color: theme.colorScheme.onSurfaceVariant),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(text, style: theme.textTheme.bodyLarge),
                  if (note != null)
                    Text(note!, style: theme.textTheme.bodySmall),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Кнопка «Написать» для мастера: открывает переписку по этому заказу.
///
/// Чат создаёт сервер — после отклика/обмена контактами (api-contract.md §Chat),
/// поэтому до его появления действие скрыто: кнопка, ведущая в пустоту, хуже
/// отсутствия кнопки. Сбой списка чатов тоже не показывает действие — экран
/// заказа не должен падать из-за второстепенной переписки.
///
/// Тот же ответ говорит, есть ли у мастера отклик: чат по заказу сервер
/// заводит только вместе с ним. Тогда вместо платной кнопки [respond] — что
/// отклик уже отправлен. Не узнали (сбой) — кнопка остаётся: повтор сервер
/// отклонит без списания.
class _OrderChatAction extends StatefulWidget {
  const _OrderChatAction({super.key, required this.orderId, this.respond});

  final String orderId;

  /// Предложение откликнуться; null — на этот заказ откликаться нельзя.
  final Widget? respond;

  @override
  State<_OrderChatAction> createState() => _OrderChatActionState();
}

class _OrderChatActionState extends State<_OrderChatAction> {
  ChatThread? _thread;
  bool _resolved = false;

  /// Список чатов не прочитался: есть ли переписка, неизвестно.
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final thread = await dependencyOr<ChatRepository>(
        context,
        getIt<ChatRepository>(),
      ).threadForOrder(widget.orderId);
      if (!mounted) return;
      setState(() {
        _thread = thread;
        _resolved = true;
        _failed = false;
      });
      if (thread != null && widget.respond != null) {
        MasterBidsSession.current().markResponded([widget.orderId]);
      }
    } on Failure catch (failure) {
      if (!mounted) return;
      setState(() {
        _resolved = true;
        _failed = true;
      });
      showAppSnackBar(context, failure.localized(context.l10n));
    }
  }

  @override
  Widget build(BuildContext context) {
    final thread = _thread;
    // Пока список чатов не прочитан и когда треда нет — действия нет вовсе.
    if (!_resolved) {
      final respond = widget.respond;
      if (respond == null) return const SizedBox.shrink();
      // Ещё не знаем, есть ли отклик: платное действие видно, но не жмётся.
      return IgnorePointer(child: Opacity(opacity: 0.5, child: respond));
    }
    if (thread == null) {
      if (widget.respond != null || !_failed) {
        return widget.respond ?? const SizedBox.shrink();
      }
      // Работа уже идёт, и переписка скорее всего есть: без кнопки мастер
      // остался бы без связи с клиентом до следующего входа в заказ.
      return Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: OutlinedButton.icon(
          key: const Key('order_chat_retry'),
          onPressed: () {
            setState(() => _resolved = false);
            _load();
          },
          icon: const Icon(Icons.refresh),
          label: Text(context.l10n.writeMessage),
        ),
      );
    }
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (widget.respond != null) ...[
            const _AlreadyRespondedNotice(),
            const SizedBox(height: 12),
          ],
          FilledButton.icon(
            key: const Key('order_chat_button'),
            onPressed: () => context.push(
              '/chat/${thread.id}?title=${Uri.encodeComponent(thread.interlocutorName)}',
            ),
            icon: const Icon(Icons.chat_bubble_outline),
            label: Text(context.l10n.writeMessage),
          ),
        ],
      ),
    );
  }
}

class _AlreadyRespondedNotice extends StatelessWidget {
  const _AlreadyRespondedNotice();

  @override
  Widget build(BuildContext context) => Row(
    key: const Key('order_already_responded'),
    children: [
      Icon(Icons.check_circle, color: Theme.of(context).colorScheme.tertiary),
      const SizedBox(width: 8),
      Expanded(child: Text(context.l10n.bidAlreadySent)),
    ],
  );
}

/// Предложение откликнуться.
class _RespondSection extends StatelessWidget {
  const _RespondSection({required this.order});

  final Order order;

  Future<void> _respond(BuildContext context) async {
    final cubit = context.read<OrderDetailsCubit>();
    final responded = await BidSheet.show(context, order);
    // Закрыли без отклика — перечитывать нечего.
    if (responded && !cubit.isClosed) await cubit.load();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ValueListenableBuilder<Set<String>>(
          valueListenable: MasterBidsSession.current().respondedOrderIds,
          builder: (context, responded, _) =>
              order.myBidStatus != null || responded.contains(order.id)
              ? const _AlreadyRespondedNotice()
              : MasterApprovalBuilder(
                  builder: (context, approval) => approval.blocked
                      ? ApprovalNotice(
                          key: const Key('order_approval_notice'),
                          status: approval.value.status,
                          reason: approval.value.reason,
                        )
                      : FilledButton(
                          key: const Key('feed_order_bid_button'),
                          onPressed: () => _respond(context),
                          child: Text(
                            l10n.bidAction,
                            textAlign: TextAlign.center,
                          ),
                        ),
                ),
        ),
      ],
    );
  }
}

class _ReviewDraft {
  int rating = 5;
  String comment = '';
}

class _ReviewDialog extends StatefulWidget {
  const _ReviewDialog({
    required this.draft,
    this.title,
    this.message,
    this.submit,
  });

  final _ReviewDraft draft;

  /// Для завершения заказа: свой заголовок, пояснение и кнопка.
  final String? title;
  final String? message;
  final String? submit;

  @override
  State<_ReviewDialog> createState() => _ReviewDialogState();
}

class _ReviewDialogState extends State<_ReviewDialog> {
  late int _rating = widget.draft.rating;
  late final _commentController = TextEditingController(
    text: widget.draft.comment,
  );

  @override
  void dispose() {
    _commentController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    return AlertDialog(
      insetPadding: EdgeInsets.zero,
      // С клавиатурой и крупным шрифтом содержимое не помещается.
      scrollable: true,
      title: Text(widget.title ?? l10n.leaveReview),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (widget.message != null) ...[
            Text(widget.message!),
            const SizedBox(height: 12),
          ],
          // Звёзды янтарные и на белом видны плохо: оценка ещё и словами.
          Semantics(
            liveRegion: true,
            child: Text(
              '${l10n.reviewRating}: ${l10n.reviewRatingValue(_rating)}',
            ),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (var i = 1; i <= 5; i++)
                // Flexible: на 320 dp пять кнопок по 48 шире диалога.
                Flexible(
                  child: IconButton(
                    key: Key('review_star_$i'),
                    icon: Icon(
                      i <= _rating ? Icons.star : Icons.star_border,
                      color: i <= _rating
                          ? scheme.secondary
                          : scheme.onSurfaceVariant,
                    ),
                    tooltip: l10n.reviewRatingValue(i),
                    isSelected: i == _rating,
                    onPressed: () => setState(() {
                      _rating = i;
                      widget.draft.rating = i;
                    }),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
          TextField(
            key: const Key('review_comment_field'),
            controller: _commentController,
            maxLines: 3,
            // Предел сервера.
            maxLength: 2000,
            onChanged: (value) => widget.draft.comment = value,
            decoration: InputDecoration(labelText: l10n.reviewComment),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.cancel),
        ),
        FilledButton(
          key: const Key('review_submit_button'),
          onPressed: () =>
              Navigator.of(context)
                  .pop((_rating, _commentController.text.trim())),
          child: Text(
            widget.submit ?? l10n.send,
            textAlign: TextAlign.center,
          ),
        ),
      ],
    );
  }
}
