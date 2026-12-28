import 'package:flutter/material.dart';

import '../../../../core/l10n/l10n.dart';
import '../../../../core/utils/money.dart';
import '../../domain/entities.dart';

/// Куда и сколько перевести. Реквизиты можно выделить и скопировать.
class PaymentInstructions extends StatelessWidget {
  const PaymentInstructions({super.key, required this.details, this.amount});

  final String details;
  final double? amount;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    return Container(
      key: const Key('payment_instructions'),
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            amount == null
                ? l10n.paymentTransferTitle
                : l10n.paymentTransferAmount(formatSomoni(amount!)),
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          SelectableText(details),
          const SizedBox(height: 8),
          Text(l10n.paymentTransferHint, style: theme.textTheme.bodySmall),
        ],
      ),
    );
  }
}

String purchaseStatusLabel(AppL10n l10n, PurchaseStatus status) =>
    switch (status) {
      PurchaseStatus.pending => l10n.purchasePending,
      PurchaseStatus.paid => l10n.purchasePaid,
      PurchaseStatus.rejected => l10n.purchaseRejected,
    };
