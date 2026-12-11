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
        } else if (state.error != null) {
          showAppSnackBar(
            context,
            state.error is ValidationFailure &&
                    (state.error! as ValidationFailure).errors.isEmpty
                ? l10n.topupMinAmount
                : state.error!.localized(l10n),
          );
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
                const DemoNoticeBar(),
                TextField(
                  key: const Key('topup_amount_field'),
                  controller: _amountController,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: InputDecoration(
                    labelText: l10n.topupAmountLabel,
                    helperText: l10n.topupMinAmount,
                  ),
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
                  onChanged: (value) =>
                      setState(() => _provider = value ?? 'smartpay'),
                ),
                const SizedBox(height: 24),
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
