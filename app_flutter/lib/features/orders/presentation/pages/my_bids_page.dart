import 'package:flutter/material.dart';

import '../../../../core/glass/liquid_glass.dart';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/errors/failures.dart';
import '../../../../core/l10n/l10n.dart';
import '../../../../core/motion/app_motion.dart';
import '../../../../core/utils/labels.dart';
import '../../../../core/utils/money.dart';
import '../../../../core/widgets/common_widgets.dart';
import '../../../auth/presentation/cubit/auth_cubit.dart';
import '../../domain/entities.dart';
import '../../domain/orders_repository.dart';
import '../cubit/my_bids_cubit.dart';
import '../master_bids_session.dart';
import '../widgets/refresh_on_return.dart';

/// «Мои отклики» специалиста: статусы отправлен/просмотрен/принят/отклонён/возврат.
class MyBidsPage extends StatelessWidget {
  const MyBidsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: LiquidGlassAppBar(
        title: Text(l10n.myBidsTitle),
      ),
      body: BlocBuilder<AuthCubit, AuthState>(
        bloc: getIt<AuthCubit>(),
        builder: (context, auth) {
          if (!auth.isAuthenticated) {
            return const LoginRequiredView(returnTo: '/home/second');
          }
          return BlocProvider(
            create: (_) => MyBidsCubit(getIt<OrdersRepository>())..load(),
            child: const _MyBidsList(),
          );
        },
      ),
    );
  }
}

class _MyBidsList extends StatefulWidget {
  const _MyBidsList();

  @override
  State<_MyBidsList> createState() => _MyBidsListState();
}

class _MyBidsListState extends State<_MyBidsList> {
  int _revision = MasterBidsSession.current().revision;

  void _onReturn() {
    final revision = MasterBidsSession.current().revision;
    final changed = revision != _revision;
    _revision = revision;
    context.read<MyBidsCubit>().refreshOnReturn(force: changed);
  }

  /// Что означает статус для мастера и его денег.
  String _statusHint(AppL10n l10n, Bid bid) => switch (bid.status) {
    BidStatus.sent => l10n.bidHintSent,
    BidStatus.viewedByClient => l10n.bidHintViewed,
    BidStatus.contactsExchanged => l10n.bidHintContacts,
    BidStatus.accepted => l10n.bidHintAccepted,
    BidStatus.rejected => l10n.bidHintRejected(formatMoney(bid.paidAmount)),
    BidStatus.refunded => l10n.bidHintRefunded(formatMoney(bid.paidAmount)),
  };

  ({Color background, Color foreground}) _statusColors(
    ColorScheme scheme,
    BidStatus status,
  ) => switch (status) {
    BidStatus.accepted => (
      background: scheme.tertiaryContainer,
      foreground: scheme.onTertiaryContainer,
    ),
    BidStatus.rejected => (
      background: scheme.errorContainer,
      foreground: scheme.onErrorContainer,
    ),
    BidStatus.refunded => (
      background: scheme.secondaryContainer,
      foreground: scheme.onSecondaryContainer,
    ),
    _ => (
      background: scheme.primaryContainer,
      foreground: scheme.onPrimaryContainer,
    ),
  };

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<MyBidsCubit, MyBidsState>(
      // Лента узнаёт отсюда, где отклик уже есть.
      listenWhen: (previous, current) => previous.bids != current.bids,
      listener: (context, state) => MasterBidsSession.current().markResponded(
        state.bids.map((bid) => bid.orderId),
      ),
      builder: (context, state) {
        // Смена состояния (спиннер → данные) — плавным перекрёстным затуханием.
        return BlocListener<MyBidsCubit, MyBidsState>(
          // Ошибка догрузки не выбрасывает уже загруженные отклики: сообщаем
          // снекбаром. Ошибка первичной загрузки — снекбаром только если
          // список уже есть, иначе её показывает ErrorView.
          listenWhen: (previous, current) =>
              (current.loadMoreError != null &&
                  current.loadMoreError != previous.loadMoreError) ||
              (current.error != null &&
                  current.error != previous.error &&
                  current.bids.isNotEmpty),
          listener: (context, state) {
            final failure = state.loadMoreError ?? state.error;
            if (failure != null) {
              showAppSnackBar(context, failure.localized(context.l10n));
            }
          },
          child: RefreshOnReturn(
            onReturn: _onReturn,
            child: AppStateSwitcher(child: _content(context, state)),
          ),
        );
      },
    );
  }

  /// Содержимое списка: карточки откликов с каскадным появлением.
  Widget _content(BuildContext context, MyBidsState state) {
    final l10n = context.l10n;
    final locale = Localizations.localeOf(context).languageCode;
    // Скелетон — только когда показать нечего: обновление не должно
    // выбрасывать список, прокрутку и RefreshIndicator.
    if (state.loading && state.bids.isEmpty) {
      return const LoadingView(key: ValueKey('my-bids-loading'), shape: SkeletonShape.tiles);
    }
    // Экран ошибки — только когда показать нечем: иначе сбой обновления
    // выбрасывал бы уже загруженные отклики.
    if (state.error != null && state.bids.isEmpty) {
      return ErrorView(
        key: const ValueKey('my-bids-error'),
        failure: state.error!,
        onRetry: () => context.read<MyBidsCubit>().load(),
      );
    }
    if (state.bids.isEmpty) {
      return EmptyView(
        key: const ValueKey('my-bids-empty'),
        message: l10n.noBids,
        icon: Icons.send_outlined,
        action: Column(
          children: [
            FilledButton(
              key: const Key('my_bids_open_feed'),
              onPressed: () => context.go('/home/main'),
              child: Text(l10n.openFeedAction, textAlign: TextAlign.center),
            ),
            const SizedBox(height: 8),
            TextButton(
              key: const Key('my_bids_refresh'),
              onPressed: () => context.read<MyBidsCubit>().load(),
              child: Text(l10n.refresh),
            ),
            // С крупным шрифтом кнопки иначе остаются под панелью вкладок.
            SizedBox(height: LiquidGlassInsets.bottom(context)),
          ],
        ),
      );
    }
    return RefreshIndicator(
      key: const ValueKey('my-bids-list'),
      displacement: LiquidGlassInsets.top(context) + 40,
      onRefresh: () => context.read<MyBidsCubit>().load(),
      child: RevealList(
        padding: LiquidGlassInsets.content(context),
        itemCount: state.bids.length + (state.hasMore ? 1 : 0),
        itemBuilder: (context, index) {
          if (index == state.bids.length) {
            return Padding(
              padding: const EdgeInsets.only(top: 8),
              child: OutlinedButton(
                key: const Key('my_bids_load_more'),
                onPressed: state.loadingMore
                    ? null
                    : () => context.read<MyBidsCubit>().loadMore(),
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
          final bid = state.bids[index];
          final statusColors = _statusColors(
            Theme.of(context).colorScheme,
            bid.status,
          );
          final card = Card(
            child: ListTile(
              key: Key('my_bid_${bid.id}'),
              onTap: () => context.push('/order/${bid.orderId}'),
              title: Text(bid.orderTitle ?? l10n.orderPageTitle),
              subtitle: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 8),
                  // Статус — над текстом, а не справа: на узком экране и с
                  // крупным шрифтом он сжимал заголовок до обрывков слов.
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: statusColors.background,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      bidStatusLabel(l10n, bid.status),
                      style: TextStyle(
                        color: statusColors.foreground,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    _statusHint(l10n, bid),
                    key: Key('my_bid_hint_${bid.id}'),
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    bid.message,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${l10n.bidPaid(formatMoney(bid.paidAmount))}'
                    '${bid.proposedPrice == null ? '' : ' • ${l10n.proposedPrice(formatMoney(bid.proposedPrice!))}'}'
                    ' • ${formatDate(bid.createdAt, locale)}',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
            ),
          );
          return PressableScale(child: card);
        },
      ),
    );
  }
}
