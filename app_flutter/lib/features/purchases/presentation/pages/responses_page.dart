import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/errors/failures.dart';
import '../../../../core/glass/liquid_glass.dart';
import '../../../../core/l10n/l10n.dart';
import '../../../../core/motion/app_motion.dart';
import '../../../../core/utils/money.dart';
import '../../../../core/widgets/common_widgets.dart';
import '../../../auth/presentation/cubit/auth_cubit.dart';
import '../../../orders/presentation/widgets/refresh_on_return.dart';
import '../../../specialist/presentation/master_approval.dart';
import '../../../specialist/presentation/widgets/approval_notice.dart';
import '../../domain/entities.dart';
import '../../domain/purchases_repository.dart';
import '../cubit/purchases_cubit.dart';
import '../widgets/purchase_widgets.dart';

/// Отклики мастера: остаток, пакеты и тариф для компаний.
class ResponsesPage extends StatelessWidget {
  const ResponsesPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: LiquidGlassAppBar(title: Text(context.l10n.responsesTitle)),
      body: BlocBuilder<AuthCubit, AuthState>(
        bloc: getIt<AuthCubit>(),
        builder: (context, auth) {
          if (!auth.isAuthenticated) {
            return const LoginRequiredView(returnTo: '/home/third');
          }
          return BlocProvider(
            create: (_) => PurchasesCubit(getIt<PurchasesRepository>())..load(),
            // Остаток меняется откликами с других вкладок.
            child: Builder(
              builder: (context) => RefreshOnReturn(
                onReturn: context.read<PurchasesCubit>().load,
                child: const _ResponsesView(),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _ResponsesView extends StatelessWidget {
  const _ResponsesView();

  Future<void> _buy(BuildContext context, ResponsePlan plan) async {
    final l10n = context.l10n;
    final sent = await context.read<PurchasesCubit>().request(
      kind: PurchaseKind.responses,
      planCode: plan.code,
    );
    if (sent && context.mounted) {
      showAppSnackBar(context, l10n.purchaseSent, success: true);
    }
  }

  Future<void> _company(BuildContext context) async {
    final l10n = context.l10n;
    final cubit = context.read<PurchasesCubit>();
    final comment = await showGlassDialog<String>(
      context: context,
      builder: (_) => const _CompanyDialog(),
    );
    if (comment == null) return;
    final sent = await cubit.request(
      kind: PurchaseKind.company,
      comment: comment,
    );
    if (sent && context.mounted) {
      showAppSnackBar(context, l10n.companySent, success: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<PurchasesCubit, PurchasesState>(
      listenWhen: (previous, current) =>
          current.actionError != null &&
          current.actionError != previous.actionError,
      listener: (context, state) => showAppSnackBar(
        context,
        state.actionError!.localized(context.l10n),
      ),
      builder: (context, state) => MasterApprovalBuilder(
        builder: (context, approval) =>
            AppStateSwitcher(child: _content(context, state, approval)),
      ),
    );
  }

  Widget _content(
    BuildContext context,
    PurchasesState state,
    MasterApproval approval,
  ) {
    final l10n = context.l10n;
    if (state.error != null && !state.ready) {
      return ErrorView(
        key: const ValueKey('responses-error'),
        failure: state.error!,
        onRetry: () => context.read<PurchasesCubit>().load(),
      );
    }
    if (!state.ready) {
      return const LoadingView(
        key: ValueKey('responses-loading'),
        shape: SkeletonShape.wallet,
      );
    }
    final theme = Theme.of(context);
    final locale = Localizations.localeOf(context).languageCode;
    final prices = state.prices!;
    final overview = state.overview!;
    final details = overview.paymentDetails;
    final pending = overview.purchases.where(
      (p) =>
          p.kind == PurchaseKind.responses &&
          p.status == PurchaseStatus.pending,
    );
    return RefreshIndicator(
      key: const ValueKey('responses-list'),
      displacement: LiquidGlassInsets.top(context) + 40,
      onRefresh: () => Future.wait([
        context.read<PurchasesCubit>().load(),
        approval.refresh(),
      ]),
      child: ListView(
        padding: LiquidGlassInsets.content(context),
        children: [
          Container(
            key: const Key('responses_left_card'),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: theme.colorScheme.primaryContainer,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Text(
              overview.companyUntil != null
                  ? l10n.companyActive(
                      formatDate(overview.companyUntil!, locale),
                    )
                  : l10n.responsesLeft(overview.responsesLeft),
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w800,
                color: theme.colorScheme.onPrimaryContainer,
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text(l10n.responsesHint, style: theme.textTheme.bodySmall),
          if (pending.isNotEmpty && details != null) ...[
            const SizedBox(height: 16),
            PaymentInstructions(
              details: details,
              // Заявок несколько — суммы стоят в списке ниже.
              amount: pending.length == 1 ? pending.single.amount : null,
            ),
          ],
          SectionTitle(l10n.plansTitle),
          // Пакет до одобрения анкеты сервер не продаёт.
          if (approval.blocked)
            ApprovalNotice(
              key: const Key('responses_approval_notice'),
              status: approval.value.status,
              reason: approval.value.reason,
            ),
          if (!prices.paymentsEnabled)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text(
                l10n.paymentsUnavailable,
                key: const Key('payments_unavailable'),
              ),
            ),
          for (final plan in prices.plans)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      plan.nameFor(locale),
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      l10n.planTerms(plan.responses, formatSomoni(plan.price)),
                    ),
                    const SizedBox(height: 12),
                    FilledButton(
                      key: Key('buy_plan_${plan.code}'),
                      onPressed:
                          state.busy ||
                              !prices.paymentsEnabled ||
                              approval.blocked
                          ? null
                          : () => _buy(context, plan),
                      child: Text(l10n.buyPlan, textAlign: TextAlign.center),
                    ),
                  ],
                ),
              ),
            ),
          SectionTitle(l10n.companyTitle),
          Text(l10n.companyHint),
          const SizedBox(height: 12),
          OutlinedButton(
            key: const Key('company_request_button'),
            onPressed: state.busy ? null : () => _company(context),
            child: Text(l10n.companyRequest, textAlign: TextAlign.center),
          ),
          if (overview.purchases.isNotEmpty)
            SectionTitle(l10n.purchasesTitle),
          for (final purchase in overview.purchases)
            ListTile(
              key: Key('purchase_${purchase.id}'),
              contentPadding: EdgeInsets.zero,
              title: Text(_title(l10n, purchase, prices, locale)),
              subtitle: Text(
                [
                  purchaseStatusLabel(l10n, purchase.status),
                  if (purchase.amount != null)
                    l10n.amountTjs(formatSomoni(purchase.amount!)),
                  if (purchase.rejectReason != null) purchase.rejectReason!,
                ].join(' • '),
              ),
            ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  String _title(
    AppL10n l10n,
    Purchase purchase,
    PriceList prices,
    String locale,
  ) => switch (purchase.kind) {
    PurchaseKind.chat => l10n.purchaseChat,
    PurchaseKind.company => l10n.companyTitle,
    PurchaseKind.responses =>
      prices.plans
              .where((plan) => plan.code == purchase.planCode)
              .firstOrNull
              ?.nameFor(locale) ??
          l10n.plansTitle,
  };
}

class _CompanyDialog extends StatefulWidget {
  const _CompanyDialog();

  @override
  State<_CompanyDialog> createState() => _CompanyDialogState();
}

class _CompanyDialogState extends State<_CompanyDialog> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return AlertDialog(
      insetPadding: EdgeInsets.zero,
      scrollable: true,
      title: Text(l10n.companyTitle),
      content: TextField(
        key: const Key('company_comment_field'),
        controller: _controller,
        maxLines: 3,
        maxLength: 500,
        onChanged: (_) => setState(() {}),
        decoration: InputDecoration(labelText: l10n.companyComment),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.cancel),
        ),
        FilledButton(
          key: const Key('company_submit_button'),
          onPressed: _controller.text.trim().isEmpty
              ? null
              : () => Navigator.of(context).pop(_controller.text.trim()),
          child: Text(l10n.send),
        ),
      ],
    );
  }
}
