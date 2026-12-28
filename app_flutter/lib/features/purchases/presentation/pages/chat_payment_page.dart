import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/errors/failures.dart';
import '../../../../core/glass/liquid_glass.dart';
import '../../../../core/l10n/l10n.dart';
import '../../../../core/motion/app_motion.dart';
import '../../../../core/utils/money.dart';
import '../../../../core/widgets/common_widgets.dart';
import '../../domain/entities.dart';
import '../../domain/purchases_repository.dart';
import '../cubit/purchases_cubit.dart';
import '../widgets/purchase_widgets.dart';

/// Клиент один раз платит за чат с выбранным мастером.
class ChatPaymentPage extends StatelessWidget {
  const ChatPaymentPage({super.key, required this.specialistId});

  final String specialistId;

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
          builder: (context, state) =>
              AppStateSwitcher(child: _content(context, state)),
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
    final pending = overview.pendingChat(specialistId);
    final details = overview.paymentDetails;
    return ListView(
      key: const ValueKey('chat-payment-content'),
      padding: LiquidGlassInsets.content(context),
      children: [
        Text(l10n.chatPaymentIntro(formatSomoni(prices.chatPrice))),
        const SizedBox(height: 16),
        if (pending != null && details != null) ...[
          PaymentInstructions(details: details, amount: pending.amount),
          const SizedBox(height: 12),
          Text(l10n.chatPaymentPending, key: const Key('chat_payment_pending')),
        ] else if (!prices.paymentsEnabled || details == null)
          Text(l10n.paymentsUnavailable, key: const Key('payments_unavailable'))
        else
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
    );
  }
}
