import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/glass/liquid_glass.dart';
import '../../../../core/errors/failures.dart';
import '../../../../core/l10n/l10n.dart';
import '../../../../core/motion/app_motion.dart';
import '../../../../core/utils/money.dart';
import '../../../../core/widgets/common_widgets.dart';
import '../../domain/entities.dart';
import '../../domain/orders_repository.dart';
import '../cubit/bid_cubit.dart';

/// Модалка отклика: цена лида, списание с бонусного баланса, 402 → пополнение.
class BidSheet extends StatelessWidget {
  const BidSheet({super.key, required this.order});

  final Order order;

  static Future<void> show(BuildContext context, Order order) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      // Поверх нижней панели: из ленты она закрывала кнопку отправки.
      useRootNavigator: true,
      useSafeArea: true,
      builder: (_) => BidSheet(order: order),
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => BidCubit(getIt<OrdersRepository>(), order),
      child: const _BidSheetView(),
    );
  }
}

class _BidSheetView extends StatelessWidget {
  const _BidSheetView();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final cubit = context.read<BidCubit>();
    return BlocConsumer<BidCubit, BidState>(
      listener: (context, state) async {
        if (state.sentBid != null) {
          Navigator.of(context).pop();
          showAppSnackBar(context, l10n.bidSent, success: true);
        } else if (state.insufficientBalance) {
          final topup = await showGlassDialog<bool>(
            context: context,
            builder: (dialogContext) => AlertDialog(
              insetPadding: EdgeInsets.zero,
              title: Text(l10n.insufficientBalanceTitle),
              content: Text(l10n.insufficientBalanceMessage),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(dialogContext).pop(false),
                  child: Text(l10n.cancel),
                ),
                FilledButton(
                  key: const Key('bid_topup_button'),
                  onPressed: () => Navigator.of(dialogContext).pop(true),
                  child: Text(l10n.topupAction),
                ),
              ],
            ),
          );
          if (topup == true && context.mounted) {
            // push, а не go: «назад» с пополнения возвращает к заказу, а не
            // закрывает приложение.
            final router = GoRouter.of(context);
            Navigator.of(context).pop();
            router.push('/wallet/topup');
          }
        }
      },
      builder: (context, state) {
        final scheme = Theme.of(context).colorScheme;
        final messageMissing =
            state.error is ValidationFailure && state.message.trim().isEmpty;
        return LiquidGlassSurface(
          sigma: LiquidGlassTokens.sigma(context, LiquidGlassTokens.blurXl),
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
          showShadow: false,
          padding: EdgeInsets.only(
            left: 16,
            right: 16,
            top: 10,
            bottom:
                MediaQuery.viewInsetsOf(context).bottom +
                MediaQuery.paddingOf(context).bottom +
                16,
          ),
          // С клавиатурой на невысоком экране форма длиннее шторки.
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 36,
                    height: 4,
                    margin: const EdgeInsets.only(bottom: 12),
                    decoration: BoxDecoration(
                      color: scheme.outlineVariant,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                Text(
                  l10n.bidTitle,
                  style: Theme.of(context).textTheme.titleLarge
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 12),
                Container(
                  key: const Key('bid_cost_notice'),
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Theme.of(context)
                        .colorScheme
                        .surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(Icons.info_outline, size: 20),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              l10n.bidCostNotice(formatMoney(cubit.leadPrice)),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              l10n.bonusFirstNotice,
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                            // Вторая плата — до отклика, а не сюрпризом после.
                            if (cubit.order.categoryContactOpenPrice > 0) ...[
                              const SizedBox(height: 2),
                              Text(
                                l10n.contactOpenCostNotice(
                                  formatMoney(
                                    cubit.order.categoryContactOpenPrice,
                                  ),
                                ),
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  key: const Key('bid_price_field'),
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: InputDecoration(labelText: l10n.bidPriceLabel),
                  onChanged: (value) => cubit.update(priceInput: value),
                ),
                const SizedBox(height: 12),
                TextField(
                  key: const Key('bid_message_field'),
                  maxLines: 3,
                  maxLength: 1000,
                  decoration: InputDecoration(
                    labelText: l10n.bidMessageLabel,
                    hintText: l10n.bidMessageHint,
                    errorText: messageMissing ? l10n.bidMessageRequired : null,
                    errorMaxLines: 2,
                    alignLabelWithHint: true,
                  ),
                  onChanged: (value) => cubit.update(message: value),
                ),
                const SizedBox(height: 8),
                // Ошибка — внутри шторки: снекбар рисуется под ней, и отказ
                // выглядел как не сработавшая кнопка.
                if (state.error != null && !messageMissing)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Semantics(
                      liveRegion: true,
                      child: Text(
                        state.error!.localized(l10n),
                        key: const Key('bid_error_text'),
                        style: TextStyle(color: scheme.error),
                      ),
                    ),
                  ),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    key: const Key('bid_submit_button'),
                    onPressed: state.submitting ? null : () => cubit.submit(),
                    // Отправка идёт: кнопка меняет состояние, а не прыгает.
                    child: AppStateSwitcher(
                      child: state.submitting
                          ? const SizedBox(
                              key: ValueKey('busy'),
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : Text(l10n.bidSubmit, key: const ValueKey('idle')),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
