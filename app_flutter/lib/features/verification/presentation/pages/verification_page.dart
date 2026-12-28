import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/a11y/large_text.dart';
import '../../../../core/di/injection.dart';
import '../../../../core/errors/failures.dart';
import '../../../../core/glass/liquid_glass.dart';
import '../../../../core/l10n/l10n.dart';
import '../../../../core/motion/app_motion.dart';
import '../../../../core/widgets/common_widgets.dart';
import '../../domain/entities.dart';
import '../../domain/verification_repository.dart';
import '../cubit/verification_cubit.dart';

/// Соцсети мастера: за Instagram или Telegram анкета получает знак «Проверено».
class VerificationPage extends StatelessWidget {
  const VerificationPage({super.key, this.firstStep = false});

  /// Экран открылся сам, когда человек стал мастером: его можно пропустить.
  final bool firstStep;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => VerificationCubit(getIt<VerificationRepository>())..load(),
      child: Builder(
        // Администратор снимает знак, пока экран открыт: потянуть вниз — и
        // состояние свежее.
        builder: (context) => RefreshIndicator(
          displacement: MediaQuery.paddingOf(context).top + kToolbarHeight + 40,
          onRefresh: context.read<VerificationCubit>().load,
          child: _VerificationView(firstStep: firstStep),
        ),
      ),
    );
  }
}

class _VerificationView extends StatefulWidget {
  const _VerificationView({required this.firstStep});

  final bool firstStep;

  @override
  State<_VerificationView> createState() => _VerificationViewState();
}

class _VerificationViewState extends State<_VerificationView> {
  final _instagram = TextEditingController();
  final _telegram = TextEditingController();

  /// Что сервер прислал в поля последним.
  SocialLinks _filled = const SocialLinks();

  @override
  void dispose() {
    _instagram.dispose();
    _telegram.dispose();
    super.dispose();
  }

  /// Обновление экрана не стирает набранное, а после сохранения в полях то, что
  /// записал сервер: из ссылки остаётся имя.
  void _fill(SocialLinks next, {required bool saved}) {
    void fill(TextEditingController field, String? old, String? value) {
      if (saved || field.text == (old ?? '')) field.text = value ?? '';
    }

    fill(_instagram, _filled.instagram, next.instagram);
    fill(_telegram, _filled.telegram, next.telegram);
    _filled = next;
  }

  Future<void> _save() async {
    FocusScope.of(context).unfocus();
    final notice = LateNotice.of(context);
    final saved = context.l10n.socialsSaved;
    final failure = await context.read<VerificationCubit>().save(
      instagram: _instagram.text,
      telegram: _telegram.text,
    );
    // Экран закрыли раньше ответа.
    if (mounted) return;
    failure == null
        ? notice.done(saved)
        : notice.failed((l10n) => l10n.save, failure);
  }

  void _leave() =>
      context.canPop() ? context.pop() : context.go('/home/profile');

  void _onState(BuildContext context, VerificationState state) {
    final l10n = context.l10n;
    final error = state.error;
    if (state.saved) {
      showAppSnackBar(context, l10n.socialsSaved, success: true);
    } else if (error != null &&
        state.loaded &&
        // Эти отказы стоят под своими полями.
        state.fieldFailure('instagram') == null &&
        state.fieldFailure('telegram') == null) {
      showAppSnackBar(context, error.localized(l10n));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return MultiBlocListener(
      listeners: [
        BlocListener<VerificationCubit, VerificationState>(
          listenWhen: (previous, current) =>
              previous.socials != current.socials ||
              !previous.saved && current.saved,
          listener: (_, state) => _fill(state.socials, saved: state.saved),
        ),
        BlocListener<VerificationCubit, VerificationState>(
          listenWhen: (previous, current) =>
              !previous.saved && current.saved ||
              current.error != null && previous.error != current.error,
          listener: _onState,
        ),
      ],
      child: Scaffold(
        extendBodyBehindAppBar: true,
        appBar: LiquidGlassAppBar(title: Text(l10n.verificationTitle)),
        body: BlocBuilder<VerificationCubit, VerificationState>(
          builder: (context, state) => AppStateSwitcher(
            child: state.loaded
                ? _form(context, state)
                : state.error == null
                ? const LoadingView(key: ValueKey('verification-loading'))
                : ErrorView(
                    key: const ValueKey('verification-error'),
                    failure: state.error!,
                    onRetry: () => context.read<VerificationCubit>().load(),
                  ),
          ),
        ),
      ),
    );
  }

  Widget _form(BuildContext context, VerificationState state) {
    final l10n = context.l10n;
    final socials = state.socials;
    return ListView(
      key: const ValueKey('verification-content'),
      physics: const AlwaysScrollableScrollPhysics(),
      padding: LiquidGlassInsets.content(context),
      children: [
        _BadgeCard(socials: socials),
        const SizedBox(height: 16),
        Text(
          socials.verified
              ? l10n.verificationHintApproved
              : socials.revokedReason == null
              ? l10n.verificationIntro
              // Новая ссылка снятый знак не вернёт.
              : l10n.verificationRevokedHint,
        ),
        const SizedBox(height: 8),
        Text(
          l10n.verificationPrivacy,
          style: Theme.of(context).textTheme.bodySmall,
        ),
        const SizedBox(height: 24),
        _field(
          state,
          field: 'instagram',
          label: 'Instagram',
          controller: _instagram,
          error: state.linkMissing ? l10n.socialsRequired : null,
        ),
        const SizedBox(height: 16),
        _field(
          state,
          field: 'telegram',
          label: 'Telegram',
          controller: _telegram,
          last: true,
        ),
        const SizedBox(height: 24),
        FilledButton(
          key: const Key('socials_save_button'),
          onPressed: state.saving ? null : _save,
          // Отправка идёт: кнопка меняет состояние, а не прыгает.
          child: AppStateSwitcher(
            child: state.saving
                ? const BusyIndicator(key: ValueKey('busy'))
                : Text(l10n.save, key: const ValueKey('idle')),
          ),
        ),
        if (widget.firstStep) ...[
          const SizedBox(height: 8),
          TextButton(
            key: const Key('verification_skip_button'),
            onPressed: _leave,
            child: Text(socials.isEmpty ? l10n.skip : l10n.continueAction),
          ),
        ],
        const SizedBox(height: 24 + LiquidGlassInsets.notice),
      ],
    );
  }

  Widget _field(
    VerificationState state, {
    required String field,
    required String label,
    required TextEditingController controller,
    String? error,
    bool last = false,
  }) => TextField(
    key: Key('${field}_field'),
    controller: controller,
    enabled: !state.saving,
    autocorrect: false,
    enableSuggestions: false,
    keyboardType: TextInputType.url,
    textInputAction: last ? TextInputAction.done : TextInputAction.next,
    decoration: InputDecoration(
      labelText: context.largeText ? null : label,
      label: fittedLabel(context, label),
      errorText: error ?? state.fieldFailure(field)?.localized(context.l10n),
      errorMaxLines: 4,
    ),
    onChanged: (_) => context.read<VerificationCubit>().edited(),
  );
}

/// Есть ли знак, а если его сняли — почему.
class _BadgeCard extends StatelessWidget {
  const _BadgeCard({required this.socials});

  final SocialLinks socials;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    final reason = socials.verified ? null : socials.revokedReason;
    final (icon, title, background, foreground) = socials.verified
        ? (
            Icons.verified_user,
            l10n.passportVerified,
            scheme.tertiaryContainer,
            scheme.onTertiaryContainer,
          )
        : reason != null
        ? (
            Icons.gpp_bad_outlined,
            l10n.verificationRevoked,
            scheme.errorContainer,
            scheme.onErrorContainer,
          )
        : (
            Icons.verified_user_outlined,
            l10n.verificationOff,
            // Знака просто ещё нет: красная плашка читалась как отказ.
            scheme.surfaceContainerHigh,
            scheme.onSurface,
          );
    return Container(
      key: const Key('verification_status_card'),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        crossAxisAlignment: reason == null
            ? CrossAxisAlignment.center
            : CrossAxisAlignment.start,
        children: [
          Icon(icon, color: foreground),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: foreground,
                  ),
                ),
                if (reason != null) ...[
                  const SizedBox(height: 4),
                  Text(
                    l10n.rejectionReason(reason),
                    style: TextStyle(color: foreground),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
