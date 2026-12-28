import 'package:flutter/material.dart';

import '../../../../core/glass/liquid_glass.dart';

import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/errors/failures.dart';
import '../../../../core/l10n/l10n.dart';
import '../../../../core/motion/app_motion.dart';
import '../../../../core/router/navigation.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/legal_links.dart';
import '../../../../core/utils/validators.dart';
import '../../../../core/widgets/common_widgets.dart';
import '../../domain/auth_repository.dart';
import '../cubit/auth_cubit.dart';
import '../cubit/otp_cubit.dart';

/// Auth: бренд-герой → телефон +992 → PIN из 4 цифр, resend 60с.
class AuthPage extends StatefulWidget {
  const AuthPage({super.key, this.returnTo});

  final String? returnTo;

  @override
  State<AuthPage> createState() => _AuthPageState();
}

class _AuthPageState extends State<AuthPage> {
  final _phoneController = TextEditingController(text: '+992 ');
  final _codeController = TextEditingController();

  @override
  void dispose() {
    _phoneController.dispose();
    _codeController.dispose();
    super.dispose();
  }

  void _backToPhone(BuildContext context) {
    _codeController.clear();
    context.read<OtpCubit>().editPhone();
    HapticFeedback.selectionClick();
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => OtpCubit(getIt<AuthRepository>(), getIt<AuthCubit>()),
      // Observer живёт под BlocProvider: отсюда context.read<OtpCubit>()
      // находит куби́т (паттерн как в chat_page).
      child: _OtpResendRefresher(
        child: _OtpConsumer(
          returnTo: widget.returnTo,
          phoneController: _phoneController,
          codeController: _codeController,
          onBackToPhone: _backToPhone,
        ),
      ),
    );
  }
}

/// Пересчёт OTP-таймера по wall-clock при возврате в foreground: пока
/// приложение свёрнуто, Timer.periodic не тикает.
class _OtpResendRefresher extends StatefulWidget {
  const _OtpResendRefresher({required this.child});

  final Widget child;

  @override
  State<_OtpResendRefresher> createState() => _OtpResendRefresherState();
}

class _OtpResendRefresherState extends State<_OtpResendRefresher>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed || !mounted) return;
    context.read<OtpCubit>().refreshResend();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

class _OtpConsumer extends StatelessWidget {
  const _OtpConsumer({
    required this.returnTo,
    required this.phoneController,
    required this.codeController,
    required this.onBackToPhone,
  });

  final String? returnTo;
  final TextEditingController phoneController;
  final TextEditingController codeController;
  final void Function(BuildContext context) onBackToPhone;

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<OtpCubit, OtpState>(
      // Тик таймера повторной отправки не должен повторять реакцию на ошибку.
      listenWhen: (previous, current) =>
          current.verified != previous.verified ||
          current.invalidCode != previous.invalidCode,
      listener: (context, state) {
        if (state.verified) {
          leaveTo(GoRouter.of(context), returnTo ?? '/home/main');
        } else if (state.invalidCode) {
          HapticFeedback.lightImpact();
          // Неверный код целиком освобождает ячейки: новый набирают сразу,
          // а не стирают старый по цифре.
          if (codeController.text.length == 4) codeController.clear();
        }
      },
      builder: (context, state) {
        final l10n = context.l10n;
        final onCodeStep = state.step == OtpStep.code && !state.verified;
        return PopScope(
          // Системное «назад» с кода возвращает к номеру, а не закрывает вход.
          canPop: !onCodeStep,
          onPopInvokedWithResult: (didPop, _) {
            if (!didPop) onBackToPhone(context);
          },
          child: Scaffold(
            extendBodyBehindAppBar: true,
            appBar: LiquidGlassAppBar(
              title: Text(l10n.authTitle),
              leading: state.step == OtpStep.code
                  ? IconButton(
                      key: const Key('otp_back_button'),
                      icon: const Icon(Icons.arrow_back),
                      tooltip: l10n.back,
                      onPressed: () => onBackToPhone(context),
                    )
                  : null,
            ),
            body: SafeArea(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
                children: [
                  const FadeSlideIn(
                    duration: AppMotion.revealItem,
                    child: _BrandHero(),
                  ),
                  const SizedBox(height: 24),
                  AppStateSwitcher(
                    child: state.step == OtpStep.phone
                        ? _PhoneStep(
                            key: const ValueKey('phone-step'),
                            controller: phoneController,
                            state: state,
                          )
                        : _CodeStep(
                            key: const ValueKey('code-step'),
                            controller: codeController,
                            state: state,
                            onChangeNumber: () => onBackToPhone(context),
                          ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _BrandHero extends StatelessWidget {
  const _BrandHero();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 56,
          height: 56,
          decoration: BoxDecoration(
            color: scheme.primaryContainer,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Icon(
            Icons.handyman_outlined,
            size: 28,
            color: scheme.onPrimaryContainer,
          ),
        ),
        const SizedBox(height: 16),
        Text(
          l10n.appName,
          style: text.headlineMedium?.copyWith(
            fontWeight: FontWeight.w800,
            color: scheme.primary,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          l10n.authHeroTagline,
          style: text.bodyMedium?.copyWith(color: scheme.onSurfaceVariant),
        ),
      ],
    );
  }
}

class _PhoneStep extends StatelessWidget {
  const _PhoneStep({super.key, required this.controller, required this.state});

  final TextEditingController controller;
  final OtpState state;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final cubit = context.read<OtpCubit>();
    // Пустой ValidationFailure — локальная проверка номера. Ответ 422
    // с картой errors показывает текст поля, а не общую «неверный телефон».
    final phoneError = switch (state.error) {
      ValidationFailure(:final errors, :final message) =>
        errors.isEmpty && message == null,
      _ => false,
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          container: true,
          header: true,
          child: Text(l10n.authTitle, style: text.titleLarge),
        ),
        const SizedBox(height: 8),
        Text(
          l10n.authPhoneSubtitle,
          style: text.bodyMedium?.copyWith(color: scheme.onSurfaceVariant),
        ),
        const SizedBox(height: 20),
        // Своя граница: без неё поле забирало себе весь текст экрана, и
        // TalkBack вместо «Номер телефона» читал абзац.
        Semantics(
          container: true,
          child: TextField(
          key: const Key('phone_field'),
          controller: controller,
          keyboardType: TextInputType.phone,
          textInputAction: TextInputAction.done,
          autofillHints: const [AutofillHints.telephoneNumber],
          inputFormatters: [PhoneInputFormatter()],
          // Над клавиатурой видны и поле, и кнопка с ошибкой под ним.
          scrollPadding: const EdgeInsets.fromLTRB(20, 20, 20, 120),
          decoration: InputDecoration(
            labelText: l10n.phoneLabel,
            hintText: l10n.phoneHint,
            prefixIcon: const Icon(Icons.phone_outlined),
            errorText: phoneError ? l10n.phoneInvalid : null,
            errorMaxLines: 3,
          ),
          onChanged: cubit.phoneChanged,
          onSubmitted: (_) => cubit.sendCode(),
          ),
        ),
        if (state.error != null && !phoneError) ...[
          const SizedBox(height: 8),
          LiveErrorText(state.error!.localized(l10n)),
        ],
        const SizedBox(height: 20),
        FilledButton(
          onPressed: state.sending ? null : cubit.sendCode,
          // Отправка идёт: кнопка меняет состояние, а не прыгает.
          child: AppStateSwitcher(
            child: state.sending
                ? const BusyIndicator(key: ValueKey('busy'))
                : Text(l10n.sendCode, key: const ValueKey('idle')),
          ),
        ),
        const SizedBox(height: 8),
        TextButton(
          key: const Key('auth_privacy_link'),
          onPressed: () => openPrivacyPolicy(context),
          child: Text(
            l10n.authPrivacyNotice,
            textAlign: TextAlign.center,
            style: text.bodySmall?.copyWith(
              color: scheme.onSurfaceVariant,
              decoration: TextDecoration.underline,
            ),
          ),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            _TrustChip(
              icon: Icons.verified_user_outlined,
              color: scheme.tertiary,
              label: l10n.passportVerified,
            ),
            _TrustChip(
              icon: Icons.shield_outlined,
              color: scheme.onSurfaceVariant,
              label: l10n.authBenefitNoPrepay,
            ),
            _TrustChip(
              icon: Icons.payments_outlined,
              color: scheme.onSurfaceVariant,
              label: l10n.authBenefitFast,
            ),
          ],
        ),
        const SizedBox(height: 12),
        Center(
          child: TextButton(
            onPressed: () => _continueAsGuest(context),
            child: Text(l10n.continueGuest),
          ),
        ),
      ],
    );
  }
}

/// Гость возвращается туда, откуда открыл вход (черновик заказа, анкета).
/// На закрытый для гостя экран не возвращаем: он снова откроет вход.
void _continueAsGuest(BuildContext context) {
  final router = GoRouter.of(context);
  final matches = router.routerDelegate.currentConfiguration.matches;
  final below = matches.length > 1
      ? matches[matches.length - 2].matchedLocation
      : '/splash';
  final open =
      below == '/order/create' ||
      const [
        '/home',
        '/category/',
        '/specialist/',
        '/settings',
        '/report/',
      ].any(below.startsWith);
  open ? router.pop() : router.go('/home/main');
}

class _TrustChip extends StatelessWidget {
  const _TrustChip({
    required this.icon,
    required this.color,
    required this.label,
  });

  final IconData icon;
  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: scheme.outlineVariant),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: color),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              label,
              style: Theme.of(context).textTheme.labelLarge
                  ?.copyWith(color: scheme.onSurface),
            ),
          ),
        ],
      ),
    );
  }
}

class _CodeStep extends StatelessWidget {
  const _CodeStep({
    super.key,
    required this.controller,
    required this.state,
    required this.onChangeNumber,
  });

  final TextEditingController controller;
  final OtpState state;
  final VoidCallback onChangeNumber;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final cubit = context.read<OtpCubit>();
    final channel = state.challenge?.channel;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          container: true,
          header: true,
          child: Text(l10n.otpTitle, style: text.titleLarge),
        ),
        const SizedBox(height: 8),
        // Wrap, а не Row: с крупным шрифтом кнопка сжимала номер в столбик.
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(
              l10n.otpSentTo(PhoneValidator.pretty(state.phone ?? '')),
              style: text.bodyMedium?.copyWith(color: scheme.onSurfaceVariant),
            ),
            TextButton(
              key: const Key('change_number_button'),
              onPressed: onChangeNumber,
              // Кнопка уходит на вторую строку: без полей она стоит в линию с
              // текстом над ней.
              style: TextButton.styleFrom(padding: EdgeInsets.zero),
              child: Text(l10n.changeNumber),
            ),
          ],
        ),
        if (channel != null) ...[
          const SizedBox(height: 4),
          Row(
            children: [
              Icon(
                channel == 'telegram'
                    ? Icons.send_outlined
                    : Icons.sms_outlined,
                size: 16,
                color: scheme.onSurfaceVariant,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  channel == 'telegram'
                      ? l10n.authChannelTelegram
                      : l10n.authChannelSms,
                  style: text.bodySmall,
                ),
              ),
            ],
          ),
        ],
        const SizedBox(height: 20),
        _PinInput(
          controller: controller,
          invalid: state.invalidCode,
          busy: state.verifying,
          onChanged: cubit.codeChanged,
          onCompleted: cubit.verify,
        ),
        if (state.invalidCode) ...[
          const SizedBox(height: 8),
          LiveErrorText(
            state.codeExpired ? l10n.otpExpired : l10n.otpInvalid,
          ),
        ],
        if (state.error != null) ...[
          const SizedBox(height: 8),
          LiveErrorText(state.error!.localized(l10n)),
        ],
        const SizedBox(height: 20),
        FilledButton(
          onPressed: state.verifying
              ? null
              : () => cubit.verify(controller.text),
          // Проверка идёт: кнопка меняет состояние, а не прыгает.
          child: AppStateSwitcher(
            child: state.verifying
                ? const BusyIndicator(key: ValueKey('busy'))
                : Text(l10n.verifyCode, key: const ValueKey('idle')),
          ),
        ),
        const SizedBox(height: 8),
        Center(
          child: TextButton(
            onPressed: state.resendSeconds > 0 || state.sending
                ? null
                : cubit.resend,
            child: Text(
              state.resendSeconds > 0
                  ? _resendLabel(l10n, state.resendSeconds)
                  : l10n.resendCodeNow,
              textAlign: TextAlign.center,
            ),
          ),
        ),
      ],
    );
  }
}

/// После суточного лимита ждать часы: «через 43000 с» никто не прочитает.
String _resendLabel(AppL10n l10n, int seconds) {
  if (seconds <= 90) return l10n.resendCode(seconds);
  String two(int value) => value.toString().padLeft(2, '0');
  final rest = '${two(seconds % 3600 ~/ 60)}:${two(seconds % 60)}';
  return l10n.resendCodeIn(seconds >= 3600 ? '${seconds ~/ 3600}:$rest' : rest);
}

/// PIN из 4 ячеек поверх невидимого TextField (key `code_field`).
class _PinInput extends StatelessWidget {
  const _PinInput({
    required this.controller,
    required this.invalid,
    required this.busy,
    required this.onChanged,
    required this.onCompleted,
  });

  final TextEditingController controller;
  final bool invalid;
  final bool busy;
  final ValueChanged<String> onChanged;
  final ValueChanged<String> onCompleted;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    return SizedBox(
      height: 64,
      child: Stack(
        children: [
          ListenableBuilder(
            listenable: controller,
            builder: (context, _) {
              final value = controller.text;
              return ExcludeSemantics(
                child: Row(
                  // Промежутки только между ячейками: крайние стоят в линию с
                  // кнопкой под ними.
                  spacing: 8,
                  children: [
                    for (var i = 0; i < 4; i++)
                      Expanded(
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 180),
                          height: 64,
                          decoration: BoxDecoration(
                            color: i < value.length
                                ? scheme.primaryContainer
                                : scheme.surfaceContainerLowest,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: invalid
                                  ? scheme.error
                                  : (i <= value.length
                                        ? scheme.primary
                                        : AppTheme.fieldBorder(
                                            scheme.brightness,
                                          )),
                              width: i == value.length && !busy ? 1.8 : 1.2,
                            ),
                          ),
                          child: Center(
                            child: Text(
                              i < value.length ? value[i] : '',
                              style: text.headlineSmall?.copyWith(
                                fontWeight: FontWeight.w700,
                                color: invalid
                                    ? scheme.error
                                    : scheme.onSurface,
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              );
            },
          ),
          Positioned.fill(
            // Ячейки — картинка; для TalkBack поле одно и с названием.
            child: Semantics(
              container: true,
              label: context.l10n.otpTitle,
              child: TextField(
                key: const Key('code_field'),
                controller: controller,
                keyboardType: TextInputType.number,
                maxLength: 4,
                autofocus: true,
                // Клавиатура и служба автозаполнения предложат код из SMS.
                autofillHints: const [AutofillHints.oneTimeCode],
                showCursor: false,
                // Над клавиатурой видны и ячейки, и «Неверный код» с кнопкой.
                scrollPadding: const EdgeInsets.fromLTRB(20, 20, 20, 176),
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                style: const TextStyle(color: Colors.transparent, fontSize: 1),
                cursorColor: Colors.transparent,
                decoration: const InputDecoration(
                  counterText: '',
                  isCollapsed: true,
                  filled: false,
                  contentPadding: EdgeInsets.zero,
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                ),
                onChanged: (value) {
                  onChanged(value);
                  if (value.length == 4) onCompleted(value);
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}
