import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/a11y/large_text.dart';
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
import '../master_bids_session.dart';

/// Модалка отклика: цена лида, списание с бонусного баланса, 402 → пополнение.
class BidSheet extends StatelessWidget {
  const BidSheet({super.key, required this.order, this._cubit});

  final Order order;

  /// Кубит от [show]: он переживает шторку. Без него шторка заводит свой.
  final BidCubit? _cubit;

  /// `true` — отклик на заказ теперь точно есть (отправлен или уже был).
  static Future<bool> show(BuildContext context, Order order) async {
    final session = MasterBidsSession.current();
    final cubit = BidCubit(
      getIt<OrdersRepository>(),
      order,
      draft: session.draftFor(order.id),
    );
    final navigator = Navigator.of(context, rootNavigator: true);
    try {
      await showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
        // Поверх нижней панели вкладок: навигатор вкладки лежит под ней, и
        // панель закрывала кнопку отправки.
        useRootNavigator: true,
        builder: (_) => BidSheet(order: order, cubit: cubit),
      );
      // Шторку смахнули, пока запрос в пути: деньги могли списаться, поэтому
      // итог всё равно сообщаем.
      if (cubit.state.submitting) {
        await cubit.stream.firstWhere((state) => !state.submitting);
        if (navigator.mounted) _announce(navigator.context, cubit.state);
      }
      final state = cubit.state;
      final responded = state.sentBid != null || state.alreadySent;
      if (responded) session.bidPlaced(order.id);
      return responded;
    } finally {
      await cubit.close();
    }
  }

  static void _announce(BuildContext context, BidState state) {
    final l10n = context.l10n;
    final message = state.sentBid != null
        ? l10n.bidSent
        : state.alreadySent
        ? l10n.bidAlreadySent
        : state.insufficientBalance
        ? l10n.errorInsufficientBalance
        : state.error?.localized(l10n);
    if (message != null) {
      showAppSnackBar(context, message, success: state.sentBid != null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cubit = _cubit;
    if (cubit != null) {
      return BlocProvider.value(value: cubit, child: const _BidSheetView());
    }
    return BlocProvider(
      create: (_) => BidCubit(getIt<OrdersRepository>(), order),
      child: const _BidSheetView(),
    );
  }
}

class _BidSheetView extends StatefulWidget {
  const _BidSheetView();

  @override
  State<_BidSheetView> createState() => _BidSheetViewState();
}

class _BidSheetViewState extends State<_BidSheetView> {
  late final TextEditingController _price;
  late final TextEditingController _message;

  @override
  void initState() {
    super.initState();
    // Набранное в прошлый раз возвращается в поля.
    final state = context.read<BidCubit>().state;
    _price = TextEditingController(text: state.priceInput);
    _message = TextEditingController(text: state.message);
  }

  @override
  void dispose() {
    _price.dispose();
    _message.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final cubit = context.read<BidCubit>();
    return BlocConsumer<BidCubit, BidState>(
      listener: (context, state) async {
        // Шторку уже смахнули: итог сообщит BidSheet.show.
        if (ModalRoute.of(context)?.isActive != true) return;
        if (state.sentBid != null || state.alreadySent) {
          Navigator.of(context).pop();
          BidSheet._announce(context, state);
        } else if (state.insufficientBalance) {
          final topup = await showGlassDialog<bool>(
            context: context,
            builder: (dialogContext) => AlertDialog(
              insetPadding: EdgeInsets.zero,
              scrollable: true,
              title: Text(l10n.insufficientBalanceTitle),
              content: Text(
                l10n.insufficientBalanceForBid(formatSomoni(cubit.leadPrice)),
              ),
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
            // push поверх шторки: «назад» с пополнения возвращает к отклику с
            // тем же текстом и тем же ключом идемпотентности.
            context.push('/wallet/topup');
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
                Semantics(
                  header: true,
                  child: Text(
                    l10n.bidTitle,
                    style: Theme.of(context).textTheme.titleLarge
                        ?.copyWith(fontWeight: FontWeight.w700),
                  ),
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
                              cubit.leadPriceKnown
                                  ? l10n.bidCostNotice(
                                      formatSomoni(cubit.leadPrice),
                                    )
                                  : l10n.bidCostUnknown,
                            ),
                            if (cubit.leadPriceKnown) ...[
                              const SizedBox(height: 2),
                              Text(
                                l10n.bidRefundNotice,
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                              const SizedBox(height: 2),
                              Text(
                                l10n.bonusFirstNotice,
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                            ],
                            // Вторая плата — до отклика, а не сюрпризом после.
                            if (cubit.order.categoryContactOpenPrice > 0) ...[
                              const SizedBox(height: 2),
                              Text(
                                l10n.contactOpenCostNotice(
                                  formatSomoni(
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
                  controller: _price,
                  enabled: !state.submitting,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: InputDecoration(
                    labelText: context.largeText ? null : l10n.bidPriceLabel,
            label: fittedLabel(context, l10n.bidPriceLabel),
                    errorText: state.priceInvalid ? l10n.bidPriceInvalid : null,
                    errorMaxLines: 4,
                  ),
                  onChanged: (value) => cubit.update(priceInput: value),
                ),
                const SizedBox(height: 12),
                TextField(
                  key: const Key('bid_message_field'),
                  controller: _message,
                  enabled: !state.submitting,
                  maxLines: 3,
                  maxLength: 1000,
                  decoration: InputDecoration(
                    labelText: context.largeText ? null : l10n.bidMessageLabel,
            label: fittedLabel(context, l10n.bidMessageLabel),
                    hintText: l10n.bidMessageHint,
                    errorText: messageMissing ? l10n.bidMessageRequired : null,
                    errorMaxLines: 4,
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
                    onPressed: state.submitting || !cubit.leadPriceKnown
                        ? null
                        : () => cubit.submit(),
                    // Отправка идёт: кнопка меняет состояние, а не прыгает.
                    child: AppStateSwitcher(
                      child: state.submitting
                          ? const BusyIndicator(key: ValueKey('busy'))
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
