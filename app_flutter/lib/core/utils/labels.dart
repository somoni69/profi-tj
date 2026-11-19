import '../../features/orders/domain/entities.dart';
import '../../features/verification/domain/entities.dart';
import '../../features/wallet/domain/entities.dart';
import '../l10n/gen/app_localizations.dart';

String orderStatusLabel(AppL10n l10n, OrderStatus status) => switch (status) {
      OrderStatus.published => l10n.orderStatusPublished,
      OrderStatus.inProgress => l10n.orderStatusInProgress,
      OrderStatus.completed => l10n.orderStatusCompleted,
      OrderStatus.cancelled => l10n.orderStatusCancelled,
    };

String bidStatusLabel(AppL10n l10n, BidStatus status) => switch (status) {
      BidStatus.sent => l10n.bidStatusSent,
      BidStatus.viewedByClient => l10n.bidStatusViewed,
      BidStatus.contactsExchanged => l10n.bidStatusContactsExchanged,
      BidStatus.accepted => l10n.bidStatusAccepted,
      BidStatus.rejected => l10n.bidStatusRejected,
      BidStatus.refunded => l10n.bidStatusRefunded,
    };

String urgencyLabel(AppL10n l10n, Urgency urgency) => switch (urgency) {
      Urgency.urgent => l10n.urgencyUrgent,
      Urgency.today => l10n.urgencyToday,
      Urgency.flexible => l10n.urgencyFlexible,
    };

String transactionTypeLabel(AppL10n l10n, TransactionType type) => switch (type) {
      TransactionType.topup => l10n.txTopup,
      TransactionType.welcomeBonus => l10n.txWelcomeBonus,
      TransactionType.bidCharge => l10n.txBidCharge,
      TransactionType.bidRefund => l10n.txBidRefund,
      TransactionType.vipBoost => l10n.txVipBoost,
      TransactionType.subscription => l10n.txSubscription,
    };

String verificationStatusLabel(AppL10n l10n, VerificationStatus status) =>
    switch (status) {
      VerificationStatus.none => l10n.verificationStatusNone,
      VerificationStatus.pending => l10n.verificationStatusPending,
      VerificationStatus.approved => l10n.verificationStatusApproved,
      VerificationStatus.rejected => l10n.verificationStatusRejected,
    };

String priceUnitLabel(AppL10n l10n, String unit) => switch (unit) {
      'hour' => l10n.priceUnitHour,
      'm2' => l10n.priceUnitM2,
      'item' => l10n.priceUnitItem,
      _ => l10n.priceUnitProject,
    };

String reportReasonLabel(AppL10n l10n, String reason) => switch (reason) {
      'spam' => l10n.reportReasonSpam,
      'fraud' => l10n.reportReasonFraud,
      'abuse' => l10n.reportReasonAbuse,
      _ => l10n.reportReasonOther,
    };