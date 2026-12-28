import 'package:flutter/material.dart';

import '../../../../core/glass/liquid_glass.dart';

import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/errors/failures.dart';
import '../../../../core/l10n/l10n.dart';
import '../../../../core/motion/app_motion.dart';
import '../../../../core/utils/checkout_url.dart';
import '../../../../core/utils/money.dart';
import '../../../../core/widgets/common_widgets.dart';
import '../../domain/wallet_repository.dart';
import '../cubit/wallet_cubit.dart';

/// Пополнение: сумма ≥ 10 TJS + провайдер. Remote → checkout_url, demo → заглушка.
class TopupPage extends StatelessWidget {
  const TopupPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => WalletCubit(getIt<WalletRepository>()),
      child: const _TopupView(),
    );
  }
}

class _TopupView extends StatefulWidget {
  const _TopupView();

  @override
  State<_TopupView> createState() => _TopupViewState();
}

class _TopupViewState extends State<_TopupView> {
  final _amountController = TextEditingController(text: '50');
  String _provider = 'smartpay';

  static const _providers = ['smartpay', 'alif', 'dcnext', 'eskhata'];

  @override
  void dispose() {
    _amountController.dispose();
    super.dispose();
  }

  /// Сумма меньше минимума — ошибка у поля, а не исчезающий снекбар.
  bool _belowMinimum(WalletState state) => switch (state.error) {
    // Своя проверка: у отказа сервера есть текст.
    ValidationFailure(:final errors, :final message) =>
      errors.isEmpty && message == null,
    _ => false,
  };

  /// 503: приём платежей на сервере не включён. Повтор не поможет.
  bool _unavailable(WalletState state) => switch (state.error) {
    ServerFailure(statusCode: 503) => true,
    _ => false,
  };

  String _providerLabel(AppL10n l10n, String provider) => switch (provider) {
    'alif' => l10n.providerAlif,
    'dcnext' => l10n.providerDcnext,
    'eskhata' => l10n.providerEskhata,
    _ => l10n.providerSmartpay,
  };

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return BlocListener<WalletCubit, WalletState>(
      listener: (context, state) async {
        final cubit = context.read<WalletCubit>();
        if (state.invoice?.checkoutUrl != null) {
          final raw = state.invoice!.checkoutUrl!;
          cubit.acknowledgeInvoice();
          final url = Uri.tryParse(raw);
          if (url != null && isSafeCheckoutUrl(raw)) {
            // Ссылка может не открыться (нет приложения, запрет системы) —
            // об этом пользователь должен узнать, а не молча получить
            // неработающий экран оплаты.
            try {
              final opened = await launchUrl(
                url,
                mode: LaunchMode.externalApplication,
              );
              if (!opened && context.mounted) {
                showAppSnackBar(context, l10n.topupLinkOpenFailed);
              }
            } on PlatformException {
              if (context.mounted) {
                showAppSnackBar(context, l10n.topupLinkOpenFailed);
              }
            }
          } else if (context.mounted) {
            showAppSnackBar(context, l10n.topupUnsafeUrl);
          }
        } else if (state.demoTopup) {
          cubit.acknowledgeInvoice();
          await showGlassDialog<void>(
            context: context,
            builder: (dialogContext) => AlertDialog(
              key: const Key('demo_topup_dialog'),
              insetPadding: EdgeInsets.zero,
              title: Text(l10n.topupTitle),
              content: Text(l10n.topupDemoNotice),
              actions: [
                FilledButton(
                  onPressed: () => Navigator.of(dialogContext).pop(),
                  child: Text(l10n.close),
                ),
              ],
            ),
          );
        } else if (state.error != null &&
            !_belowMinimum(state) &&
            !_unavailable(state)) {
          showAppSnackBar(context, state.error!.localized(l10n));
        }
      },
      child: Scaffold(
        extendBodyBehindAppBar: true,
        appBar: LiquidGlassAppBar(title: Text(l10n.topupTitle)),
        body: BlocBuilder<WalletCubit, WalletState>(
          builder: (context, state) {
            return ListView(
              padding: LiquidGlassInsets.content(context),
              children: [
                TextField(
                  key: const Key('topup_amount_field'),
                  controller: _amountController,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: InputDecoration(
                    labelText: l10n.topupAmountLabel,
                    helperText: l10n.topupMinAmount,
                    helperMaxLines: 2,
                    errorText: _belowMinimum(state)
                        ? l10n.topupMinAmount
                        : null,
                    errorMaxLines: 2,
                  ),
                  onChanged: (_) => context.read<WalletCubit>().clearError(),
                ),
                const SizedBox(height: 16),
                GlassPickerField<String>(
                  key: const Key('topup_provider_dropdown'),
                  label: l10n.topupProviderLabel,
                  value: _provider,
                  options: [
                    for (final provider in _providers)
                      GlassOption(
                        value: provider,
                        label: _providerLabel(l10n, provider),
                      ),
                  ],
                  onChanged: (value) {
                    setState(() => _provider = value ?? 'smartpay');
                    context.read<WalletCubit>().clearError();
                  },
                ),
                const SizedBox(height: 24),
                if (_unavailable(state)) ...[
                  const _TopupUnavailable(),
                  const SizedBox(height: 16),
                ],
                FilledButton(
                  key: const Key('topup_pay_button'),
                  onPressed: state.toppingUp
                      ? null
                      : () {
                          final amount =
                              parseMoney(_amountController.text) ?? 0;
                          context.read<WalletCubit>().topup(amount, _provider);
                        },
                  child: AppStateSwitcher(
                    child: state.toppingUp
                        ? const SizedBox(
                            key: ValueKey('busy'),
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : Text(l10n.topupPay, key: const ValueKey('idle')),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

/// Почему не пополнить и что делать: остаётся на экране, в отличие от
/// снекбара, и говорит главное — деньги не списаны.
class _TopupUnavailable extends StatelessWidget {
  const _TopupUnavailable();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final foreground = theme.colorScheme.onSecondaryContainer;
    return Semantics(
      liveRegion: true,
      child: Container(
        key: const Key('topup_unavailable'),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: theme.colorScheme.secondaryContainer,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(Icons.info_outline, color: foreground),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l10n.topupUnavailableTitle,
                    style: theme.textTheme.titleMedium?.copyWith(
                      color: foreground,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    l10n.topupUnavailableMessage,
                    style: TextStyle(color: foreground),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
