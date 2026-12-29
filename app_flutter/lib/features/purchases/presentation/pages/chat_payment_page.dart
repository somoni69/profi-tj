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
import '../../../chat/domain/chat_repository.dart';
import '../../domain/entities.dart';
import '../../../orders/presentation/widgets/refresh_on_return.dart';
import '../../domain/purchases_repository.dart';
import '../cubit/purchases_cubit.dart';
import '../widgets/purchase_widgets.dart';

/// Клиент один раз платит за чат с выбранным мастером.
class ChatPaymentPage extends StatefulWidget {
  const ChatPaymentPage({super.key, required this.specialistId});

  final String specialistId;

  @override
  State<ChatPaymentPage> createState() => _ChatPaymentPageState();
}

class _ChatPaymentPageState extends State<ChatPaymentPage> {
  String get specialistId => widget.specialistId;

  /// Чат уже открывается: второй тап открыл бы его дважды.
  bool _openingChat = false;

  Future<void> _openChat(BuildContext context) async {
    if (_openingChat) return;
    _openingChat = true;
    try {
      final chatId = await getIt<ChatRepository>().openWithSpecialist(
        specialistId,
      );
      // Оплата позади: «назад» из чата ведёт в анкету мастера.
      if (context.mounted) context.pushReplacement('/chat/$chatId');
    } on Failure catch (failure) {
      if (context.mounted) {
        showAppSnackBar(context, failure.localized(context.l10n));
      }
    } finally {
      _openingChat = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: LiquidGlassAppBar(title: Text(context.l10n.chatPaymentTitle)),
      body: BlocProvider(
        create: (_) => PurchasesCubit(getIt<PurchasesRepository>())..load(),
        child: BlocConsumer<PurchasesCubit, PurchasesState>(
          listenWhen: (previous, current) =>
              current.actionError != null &&
              current.actionError != previous.actionError,
          listener: (context, state) => showAppSnackBar(
            context,
            state.actionError!.localized(context.l10n),
          ),
          builder: (context, state) => RefreshOnReturn(
            onReturn: context.read<PurchasesCubit>().load,
            child: AppStateSwitcher(child: _content(context, state)),
          ),
        ),
      ),
    );
  }

  Widget _content(BuildContext context, PurchasesState state) {
    final l10n = context.l10n;
    if (state.error != null && !state.ready) {
      return ErrorView(
        key: const ValueKey('chat-payment-error'),
        failure: state.error!,
        onRetry: () => context.read<PurchasesCubit>().load(),
      );
    }
    if (!state.ready) {
      return const LoadingView(
        key: ValueKey('chat-payment-loading'),
        shape: SkeletonShape.details,
      );
    }
    final prices = state.prices!;
    final overview = state.overview!;
    final purchase = overview.chatWith(specialistId);
    final status = purchase?.status;
    final details = overview.paymentDetails;
    final list = ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: LiquidGlassInsets.content(context),
      children: [
        if (status == PurchaseStatus.paid) ...[
          Text(l10n.chatPaymentPaid, key: const Key('chat_payment_paid')),
          const SizedBox(height: 16),
          FilledButton(
            key: const Key('chat_payment_open_chat'),
            onPressed: () => _openChat(context),
            child: Text(l10n.writeMessage),
          ),
        ] else ...[
        Text(l10n.chatPaymentIntro(formatSomoni(prices.chatPrice))),
        const SizedBox(height: 16),
        if (status == PurchaseStatus.rejected) ...[
          Text(
            [
              l10n.chatPaymentRejected,
              if (purchase!.rejectReason case final reason?)
                l10n.rejectionReason(reason),
            ].join(' '),
            key: const Key('chat_payment_rejected'),
          ),
          const SizedBox(height: 16),
        ],
        if (status == PurchaseStatus.pending && details != null) ...[
          PaymentInstructions(details: details, amount: purchase!.amount),
          const SizedBox(height: 12),
          Text(l10n.chatPaymentPending, key: const Key('chat_payment_pending')),
        ] else if (!prices.paymentsEnabled || details == null) ...[
          Text(
            l10n.paymentsUnavailable,
            key: const Key('payments_unavailable'),
          ),
          // Написать пока нельзя, а бесплатный заказ создать можно.
          const SizedBox(height: 24),
          Text(l10n.createOrderHint),
          const SizedBox(height: 12),
          FilledButton.icon(
            key: const Key('chat_payment_create_order'),
            onPressed: () => context.push('/order/create'),
            icon: const Icon(Icons.add),
            label: Text(l10n.createOrder),
          ),
        ] else
          FilledButton(
            key: const Key('chat_payment_button'),
            onPressed: state.busy
                ? null
                : () => context.read<PurchasesCubit>().request(
                    kind: PurchaseKind.chat,
                    specialistId: specialistId,
                  ),
            child: Text(
              l10n.chatPaymentAction(formatSomoni(prices.chatPrice)),
              textAlign: TextAlign.center,
            ),
          ),
        ],
      ],
    );
    // Оплату подтверждает человек: ждущему клиенту нужно чем-то обновить экран.
    return RefreshIndicator(
      key: const ValueKey('chat-payment-content'),
      displacement: LiquidGlassInsets.top(context) + 40,
      onRefresh: () => context.read<PurchasesCubit>().load(),
      child: list,
    );
  }
}
