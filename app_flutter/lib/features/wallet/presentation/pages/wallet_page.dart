import 'package:flutter/material.dart';

import '../../../../core/glass/liquid_glass.dart';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/a11y/large_text.dart';
import '../../../../core/di/injection.dart';
import '../../../../core/errors/failures.dart';
import '../../../../core/l10n/l10n.dart';
import '../../../../core/motion/app_motion.dart';
import '../../../../core/utils/labels.dart';
import '../../../../core/utils/money.dart';
import '../../../../core/widgets/common_widgets.dart';
import '../../../auth/presentation/cubit/auth_cubit.dart';
import '../../../orders/presentation/widgets/refresh_on_return.dart';
import '../../domain/wallet_repository.dart';
import '../cubit/wallet_cubit.dart';

/// Кошелёк специалиста: реальный и бонусный баланс, история, пополнение.
class WalletPage extends StatelessWidget {
  const WalletPage({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: LiquidGlassAppBar(
        title: Text(l10n.walletTitle),
      ),
      body: BlocBuilder<AuthCubit, AuthState>(
        bloc: getIt<AuthCubit>(),
        builder: (context, auth) {
          if (!auth.isAuthenticated) {
            return const LoginRequiredView(returnTo: '/home/third');
          }
          return BlocProvider(
            create: (_) => WalletCubit(getIt<WalletRepository>())..load(),
            // Баланс меняется откликами с других вкладок.
            child: Builder(
              builder: (context) => RefreshOnReturn(
                onReturn: context.read<WalletCubit>().load,
                child: const _WalletView(),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _WalletView extends StatelessWidget {
  const _WalletView();

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<WalletCubit, WalletState>(
      builder: (context, state) {
        // Смена состояния (спиннер → данные) — плавным перекрёстным затуханием.
        return BlocListener<WalletCubit, WalletState>(
          // Ошибка догрузки истории не выбрасывает уже показанные операции:
          // сообщаем снекбаром. Ошибка первичной загрузки — снекбаром только
          // если кошелёк уже есть, иначе её показывает ErrorView.
          listenWhen: (previous, current) =>
              (current.loadMoreError != null &&
                  current.loadMoreError != previous.loadMoreError) ||
              (current.error != null &&
                  current.error != previous.error &&
                  current.wallet != null),
          listener: (context, state) {
            final failure = state.loadMoreError ?? state.error;
            if (failure != null) {
              showAppSnackBar(context, failure.localized(context.l10n));
            }
          },
          child: AppStateSwitcher(child: _content(context, state)),
        );
      },
    );
  }

  /// Содержимое кошелька: балансы и история с каскадным появлением.
  Widget _content(BuildContext context, WalletState state) {
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    final locale = Localizations.localeOf(context).languageCode;
    // Скелетон — только пока кошелёк не загружен ни разу. Пустая история при
    // известном балансе — уже данные, обновление их не прячет.
    if (state.loading && state.wallet == null) {
      return const LoadingView(key: ValueKey('wallet-loading'), shape: SkeletonShape.wallet);
    }
    if (state.error != null && state.wallet == null) {
      return ErrorView(
        key: const ValueKey('wallet-error'),
        failure: state.error!,
        onRetry: () => context.read<WalletCubit>().load(),
      );
    }
    final wallet = state.wallet!;
    final children = <Widget>[
      IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: _BalanceCard(
                key: const Key('real_balance_card'),
                title: l10n.realBalance,
                amount: wallet.balance,
                background: scheme.primaryContainer,
                foreground: scheme.onPrimaryContainer,
                icon: Icons.account_balance_wallet_outlined,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _BalanceCard(
                key: const Key('bonus_balance_card'),
                title: l10n.bonusBalance,
                amount: wallet.bonusBalance,
                background: scheme.secondaryContainer,
                foreground: scheme.onSecondaryContainer,
                icon: Icons.card_giftcard_outlined,
              ),
            ),
          ],
        ),
      ),
      const SizedBox(height: 12),
      Row(
        children: [
          Icon(
            Icons.info_outline,
            size: 18,
            color: scheme.onSurfaceVariant,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              l10n.bonusFirstNotice,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ),
        ],
      ),
      const SizedBox(height: 16),
      SizedBox(
        width: double.infinity,
        child: FilledButton.icon(
          key: const Key('wallet_topup_button'),
          // Баланс после возврата обновит RefreshOnReturn.
          onPressed: () => context.push('/wallet/topup'),
          icon: const Icon(Icons.add_card),
          label: Text(l10n.topupAction),
        ),
      ),
      const SizedBox(height: 8),
      SectionTitle(l10n.transactionsTitle),
      if (wallet.transactions.isEmpty)
        Text(l10n.noTransactions, style: Theme.of(context).textTheme.bodySmall),
      if (wallet.transactionsHasMore)
        Padding(
          padding: const EdgeInsets.only(top: 8),
          child: OutlinedButton(
            key: const Key('wallet_transactions_load_more'),
            onPressed: state.loadingMoreTransactions
                ? null
                : () => context.read<WalletCubit>().loadMoreTransactions(),
            child: state.loadingMoreTransactions
                ? const BusyIndicator(size: 18)
                : Text(l10n.loadMore),
          ),
        ),
      const SizedBox(height: 24),
    ];
    final transactions = wallet.transactions;

    return RefreshIndicator(
      key: const ValueKey('wallet-list'),
      displacement: LiquidGlassInsets.top(context) + 40,
      onRefresh: () => context.read<WalletCubit>().load(),
      child: RevealList(
        padding: LiquidGlassInsets.content(context),
        itemCount: children.length + transactions.length,
        itemBuilder: (context, index) {
          // История — после заголовка секции (и пустого текста, если его нет).
          // Строки собираются только для видимых индексов.
          final historyStart = children.indexWhere(
            (child) => child is SectionTitle,
          );
          final insertAt = historyStart + 1 +
              (transactions.isEmpty ? 1 : 0);
          if (index < insertAt) return children[index];
          final txIndex = index - insertAt;
          if (txIndex < transactions.length) {
            final tx = transactions[txIndex];
            final sum = '${tx.amount >= 0 ? '+' : ''}${formatSomoni(tx.amount)}';
            final amount = Text(
              sum,
              semanticsLabel: l10n.amountTjs(sum),
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
                // Списание — обычная операция, а не ошибка: красным оно спорило
                // с кнопкой «Пополнить».
                color: tx.amount < 0
                    ? scheme.onSurface
                    // Зелёный success на сером фоне — контраст 2.7.
                    : scheme.brightness == Brightness.light
                    ? scheme.onTertiaryContainer
                    : scheme.tertiary,
              ),
            );
            final largeText = context.largeText;
            return ListTile(
              key: Key('transaction_${tx.id}'),
              contentPadding: EdgeInsets.zero,
              titleAlignment: ListTileTitleAlignment.titleHeight,
              leading: largeText
                  ? null
                  : CircleAvatar(
                      backgroundColor: tx.amount >= 0
                          ? scheme.tertiaryContainer
                          : scheme.surfaceContainerHigh,
                      child: Icon(
                        tx.amount >= 0
                            ? Icons.arrow_downward
                            : Icons.arrow_upward,
                        color: tx.amount >= 0
                            ? scheme.onTertiaryContainer
                            : scheme.onSurfaceVariant,
                        size: 20,
                      ),
                    ),
              // Сумма — в строке названия, сколько бы строк ни было ниже.
              title: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: WholeWordsText(
                      tx.isContactOpen
                          ? l10n.txContactOpen
                          : transactionTypeLabel(l10n, tx.type),
                    ),
                  ),
                  const SizedBox(width: 8),
                  amount,
                ],
              ),
              subtitle: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (tx.orderTitle != null)
                    Text(
                      '«${tx.orderTitle}»',
                      maxLines: largeText ? null : 2,
                      overflow: largeText ? null : TextOverflow.ellipsis,
                    ),
                  // Не помещается в строку — дата переходит на новую целиком.
                  Wrap(
                    spacing: 4,
                    children: [
                      Text(
                        '${tx.balanceType == 'bonus' ? l10n.bonusBalance : l10n.realBalance} •',
                      ),
                      Text(formatDateTime(tx.createdAt, locale)),
                    ],
                  ),
                ],
              ),
            );
          }
          return children[index - transactions.length];
        },
      ),
    );
  }
}

class _BalanceCard extends StatelessWidget {
  const _BalanceCard({
    super.key,
    required this.title,
    required this.amount,
    required this.background,
    required this.foreground,
    required this.icon,
  });

  final String title;
  final double amount;
  final Color background;
  final Color foreground;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    // Каждый баланс — своя остановка TalkBack: читались одной фразой.
    return Semantics(
      container: true,
      child: Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        // Подпись одной карточки в две строки — суммы всё равно на одной линии.
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, color: foreground),
              const SizedBox(height: 8),
              Text(
                title,
                // В тёмной теме серый на красном и коричневом не читался.
                style: theme.brightness == Brightness.light
                    ? theme.textTheme.bodySmall
                    : theme.textTheme.bodySmall?.copyWith(color: foreground),
              ),
              const SizedBox(height: 4),
            ],
          ),
          // Сумма всегда в одну строку: «12345.5 / 0 с.» читается неверно.
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              context.l10n.amountTjs(formatSomoni(amount)),
              style: theme.textTheme.titleLarge
                  ?.copyWith(fontWeight: FontWeight.w800, color: foreground),
            ),
          ),
        ],
      ),
      ),
    );
  }
}
