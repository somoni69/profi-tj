import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/l10n/l10n.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/labels.dart';
import '../../../../core/utils/money.dart';
import '../../../../core/widgets/common_widgets.dart';
import '../../../auth/presentation/cubit/auth_cubit.dart';
import '../../domain/wallet_repository.dart';
import '../cubit/wallet_cubit.dart';

/// Кошелёк специалиста: реальный и бонусный баланс, история, пополнение.
class WalletPage extends StatelessWidget {
  const WalletPage({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.walletTitle),
        actions: const [
          Padding(padding: EdgeInsets.only(right: 12), child: DemoBadge()),
        ],
      ),
      body: BlocBuilder<AuthCubit, AuthState>(
        bloc: getIt<AuthCubit>(),
        builder: (context, auth) {
          if (!auth.isAuthenticated) {
            return const LoginRequiredView(returnTo: '/home/third');
          }
          return BlocProvider(
            create: (_) => WalletCubit(getIt<WalletRepository>())..load(),
            child: const _WalletView(),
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
    final l10n = context.l10n;
    final locale = Localizations.localeOf(context).languageCode;
    return BlocBuilder<WalletCubit, WalletState>(
      builder: (context, state) {
        if (state.loading) return const LoadingView();
        if (state.error != null && state.wallet == null) {
          return ErrorView(
            failure: state.error!,
            onRetry: () => context.read<WalletCubit>().load(),
          );
        }
        final wallet = state.wallet!;
        return RefreshIndicator(
          onRefresh: () => context.read<WalletCubit>().load(),
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Row(
                children: [
                  Expanded(
                    child: _BalanceCard(
                      key: const Key('real_balance_card'),
                      title: l10n.realBalance,
                      amount: wallet.balance,
                      color: AppColors.primary,
                      icon: Icons.account_balance_wallet_outlined,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _BalanceCard(
                      key: const Key('bonus_balance_card'),
                      title: l10n.bonusBalance,
                      amount: wallet.bonusBalance,
                      color: AppColors.accent,
                      icon: Icons.card_giftcard_outlined,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  const Icon(Icons.info_outline, size: 18, color: AppColors.accent),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      l10n.bonusFirstNotice,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  key: const Key('wallet_topup_button'),
                  onPressed: () async {
                    await context.push('/wallet/topup');
                    if (context.mounted) context.read<WalletCubit>().load();
                  },
                  icon: const Icon(Icons.add_card),
                  label: Text(l10n.topupAction),
                ),
              ),
              SectionTitle(l10n.transactionsTitle),
              if (wallet.transactions.isEmpty)
                Text(l10n.noTransactions, style: Theme.of(context).textTheme.bodySmall)
              else
                for (final tx in wallet.transactions)
                  ListTile(
                    key: Key('transaction_${tx.id}'),
                    contentPadding: EdgeInsets.zero,
                    leading: CircleAvatar(
                      backgroundColor: (tx.amount >= 0 ? AppColors.success : AppColors.danger)
                          .withValues(alpha: 0.12),
                      child: Icon(
                        tx.amount >= 0 ? Icons.arrow_downward : Icons.arrow_upward,
                        color: tx.amount >= 0 ? AppColors.success : AppColors.danger,
                        size: 20,
                      ),
                    ),
                    title: Text(transactionTypeLabel(l10n, tx.type)),
                    subtitle: Text(
                      '${tx.balanceType == 'bonus' ? l10n.bonusBalance : l10n.realBalance}'
                      ' • ${formatDateTime(tx.createdAt, locale)}',
                    ),
                    trailing: Text(
                      '${tx.amount >= 0 ? '+' : ''}${formatMoney(tx.amount)}',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        color: tx.amount >= 0 ? AppColors.success : AppColors.danger,
                      ),
                    ),
                  ),
              const SizedBox(height: 24),
            ],
          ),
        );
      },
    );
  }
}

class _BalanceCard extends StatelessWidget {
  const _BalanceCard({
    super.key,
    required this.title,
    required this.amount,
    required this.color,
    required this.icon,
  });

  final String title;
  final double amount;
  final Color color;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color),
          const SizedBox(height: 8),
          Text(title, style: Theme.of(context).textTheme.bodySmall),
          const SizedBox(height: 4),
          Text(
            context.l10n.amountTjs(formatMoney(amount)),
            style: Theme.of(context)
                .textTheme
                .titleLarge
                ?.copyWith(fontWeight: FontWeight.w800, color: color),
          ),
        ],
      ),
    );
  }
}