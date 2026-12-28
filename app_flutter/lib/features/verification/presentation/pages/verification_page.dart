import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';

import '../../../../core/glass/liquid_glass.dart';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/errors/failures.dart';
import '../../../../core/l10n/l10n.dart';
import '../../../../core/motion/app_motion.dart';
import '../../../../core/utils/image_picker_service.dart';
import '../../../../core/utils/lost_photos.dart';
import '../../../../core/utils/secure_screen.dart';
import '../../../../core/utils/labels.dart';
import '../../../../core/widgets/common_widgets.dart';
import '../../../auth/presentation/cubit/auth_cubit.dart';
import '../../data/kyc_files.dart';
import '../../domain/entities.dart';
import '../../domain/verification_repository.dart';
import '../cubit/verification_cubit.dart';
import '../pick_photo.dart';

/// Верификация по паспорту: статус, фото паспорта + селфи.
class VerificationPage extends StatelessWidget {
  const VerificationPage({super.key});

  /// Система закрыла приложение посреди съёмки — форма начинается с тех же
  /// снимков.
  static VerificationCubit _createCubit() {
    final repository = getIt<VerificationRepository>();
    final files = getIt<KycFiles>();
    final lost = getIt<LostPhotos>().take({
      PhotoTarget.passport,
      PhotoTarget.selfie,
    });
    if (lost == null) return VerificationCubit(repository, files: files);
    final photo = lost.path;
    final passport = lost.target == PhotoTarget.passport ? photo : null;
    final selfie = lost.target == PhotoTarget.selfie ? photo : null;
    if (photo != null) unawaited(files.remember(photo));
    return VerificationCubit(
      repository,
      files: files,
      passportPath: passport ?? lost.data['passport'] as String?,
      selfiePath: selfie ?? lost.data['selfie'] as String?,
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => _createCubit()..load(),
      child: Builder(
        // Решение модератора приходит, пока экран открыт: потянуть вниз — и
        // статус свежий.
        builder: (context) => RefreshIndicator(
          displacement: MediaQuery.paddingOf(context).top + kToolbarHeight + 40,
          onRefresh: context.read<VerificationCubit>().load,
          child: const _VerificationView(),
        ),
      ),
    );
  }
}

class _VerificationView extends StatelessWidget {
  const _VerificationView();

  Future<void> _pick(
    BuildContext context, {
    required bool passport,
    required ImageSource source,
  }) async {
    final cubit = context.read<VerificationCubit>();
    final files = getIt<KycFiles>();
    final started = DateTime.now();
    final state = cubit.state;
    final path = await getIt<LostPhotos>().track(
      passport ? PhotoTarget.passport : PhotoTarget.selfie,
      () => pickPhotoOrExplain(context, source),
      owner: getIt<AuthCubit>().state.user?.id,
      data: {'passport': ?state.passportPath, 'selfie': ?state.selfiePath},
    );
    // Плагин оставляет рядом исходник: паспорту там лежать нельзя. Форма уборку
    // не ждёт.
    unawaited(
      files.sweep(
        since: started,
        keep: {?path, ?state.passportPath, ?state.selfiePath},
      ),
    );
    if (path == null) return;
    if (passport) {
      cubit.setPassport(path);
    } else {
      cubit.setSelfie(path);
    }
  }

  Future<void> _submit(BuildContext context) async {
    final cubit = context.read<VerificationCubit>();
    final notice = LateNotice.of(context);
    final submitted = context.l10n.verificationSubmitted;
    final failure = await cubit.submit();
    // Фото уходят долго, и экран часто закрывают раньше ответа.
    if (context.mounted) return;
    failure == null
        ? notice.done(submitted)
        : notice.failed((l10n) => l10n.submitVerification, failure);
  }

  ({Color background, Color foreground}) _statusColors(
    ColorScheme scheme,
    VerificationStatus status,
  ) => switch (status) {
    VerificationStatus.approved => (
      background: scheme.tertiaryContainer,
      foreground: scheme.onTertiaryContainer,
    ),
    VerificationStatus.rejected => (
      background: scheme.errorContainer,
      foreground: scheme.onErrorContainer,
    ),
    VerificationStatus.pending => (
      background: scheme.secondaryContainer,
      foreground: scheme.onSecondaryContainer,
    ),
    VerificationStatus.none => (
      background: scheme.primaryContainer,
      foreground: scheme.onPrimaryContainer,
    ),
  };

  IconData _statusIcon(VerificationStatus status) => switch (status) {
    VerificationStatus.approved => Icons.verified_user,
    VerificationStatus.pending => Icons.hourglass_top,
    VerificationStatus.rejected => Icons.gpp_bad_outlined,
    VerificationStatus.none => Icons.verified_user_outlined,
  };

  /// Что происходит и нужно ли что-то делать мастеру.
  String _statusHint(AppL10n l10n, VerificationStatus status) =>
      switch (status) {
        VerificationStatus.none => l10n.verificationIntro,
        VerificationStatus.pending => l10n.verificationHintPending,
        VerificationStatus.approved => l10n.verificationHintApproved,
        VerificationStatus.rejected =>
          '${l10n.verificationHintRejected} ${l10n.verificationIntro}',
      };

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return SecureScreenScope(
      child: BlocListener<VerificationCubit, VerificationState>(
        listenWhen: (previous, current) =>
            previous.submitted != current.submitted ||
            previous.photosLost != current.photosLost ||
            previous.error != current.error,
        listener: (context, state) {
          if (state.submitted) {
            showAppSnackBar(context, l10n.verificationSubmitted, success: true);
          } else if (state.photosLost) {
            showAppSnackBar(context, l10n.photosLost);
          } else if (state.error != null && state.loaded) {
            showAppSnackBar(
              context,
              switch (state.error!) {
                ValidationFailure(errors: Map(isEmpty: true), message: null) =>
                  l10n.attachBothPhotos,
                final failure => failure.localized(l10n),
              },
            );
          }
        },
        child: Scaffold(
          extendBodyBehindAppBar: true,
          appBar: LiquidGlassAppBar(title: Text(l10n.verificationTitle)),
          body: BlocBuilder<VerificationCubit, VerificationState>(
            builder: (context, state) {
              if (!state.loaded) {
                return AppStateSwitcher(
                  child: state.error == null
                      ? const LoadingView(key: ValueKey('verification-loading'))
                      : ErrorView(
                          key: const ValueKey('verification-error'),
                          failure: state.error!,
                          onRetry: () =>
                              context.read<VerificationCubit>().load(),
                        ),
                );
              }
              final status = state.info.status;
              final statusColors = _statusColors(
                Theme.of(context).colorScheme,
                status,
              );
              final canUpload =
                  status == VerificationStatus.none ||
                  status == VerificationStatus.rejected;
              return AppStateSwitcher(
                child: ListView(
                  key: const ValueKey('verification-content'),
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: LiquidGlassInsets.content(context),
                  children: [
                    Container(
                      key: const Key('verification_status_card'),
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: statusColors.background,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            _statusIcon(status),
                            color: statusColors.foreground,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                // Статус верификации меняется — показываем переход.
                                AnimatedSwitcher(
                                  duration: AppMotion.duration(
                                    context,
                                    AppMotion.standard,
                                  ),
                                  switchInCurve: AppMotion.enter,
                                  switchOutCurve: AppMotion.exit,
                                  child: Text(
                                    verificationStatusLabel(l10n, status),
                                    key: ValueKey(
                                      'verification_status_$status',
                                    ),
                                    style: TextStyle(
                                      fontWeight: FontWeight.w700,
                                      color: statusColors.foreground,
                                    ),
                                  ),
                                ),
                                if (status == VerificationStatus.rejected &&
                                    state.info.rejectionReason != null) ...[
                                  const SizedBox(height: 4),
                                  Text(
                                    l10n.rejectionReason(
                                      state.info.rejectionReason!,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(_statusHint(l10n, status)),
                    if (canUpload) ...[
                      SectionTitle(l10n.passportPhoto),
                      _PhotoPicker(
                        keyPrefix: 'passport',
                        path: state.passportPath,
                        enabled: !state.submitting,
                        onPick: (source) =>
                            _pick(context, passport: true, source: source),
                      ),
                      SectionTitle(l10n.selfiePhoto),
                      _PhotoPicker(
                        keyPrefix: 'selfie',
                        path: state.selfiePath,
                        enabled: !state.submitting,
                        onPick: (source) =>
                            _pick(context, passport: false, source: source),
                      ),
                      const SizedBox(height: 24),
                      // Почему кнопка серая.
                      if (!state.canSubmit)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: Text(
                            l10n.attachBothPhotos,
                            key: const Key('verification_photos_hint'),
                            textAlign: TextAlign.center,
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ),
                      FilledButton(
                        key: const Key('submit_verification_button'),
                        onPressed: state.submitting || !state.canSubmit
                            ? null
                            : () => _submit(context),
                        // Отправка идёт: кнопка меняет состояние, а не прыгает.
                        child: AppStateSwitcher(
                          child: state.submitting
                              ? const SizedBox(
                                  key: ValueKey('busy'),
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : Text(
                                  l10n.submitVerification,
                                  key: const ValueKey('idle'),
                                ),
                        ),
                      ),
                    ],
                    const SizedBox(height: 24 + LiquidGlassInsets.notice),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

class _PhotoPicker extends StatefulWidget {
  const _PhotoPicker({
    required this.keyPrefix,
    required this.path,
    required this.enabled,
    required this.onPick,
  });

  final String keyPrefix;
  final String? path;
  final bool enabled;
  final Future<void> Function(ImageSource source) onPick;

  @override
  State<_PhotoPicker> createState() => _PhotoPickerState();
}

class _PhotoPickerState extends State<_PhotoPicker> {
  /// Снимок сжимается несколько секунд: без признака работы кнопка кажется
  /// мёртвой, а второе нажатие плагин отклоняет.
  bool _picking = false;

  Future<void> _pick(ImageSource source) async {
    setState(() => _picking = true);
    await widget.onPick(source);
    if (mounted) setState(() => _picking = false);
  }

  Widget _button(ImageSource source, IconData icon, String label) =>
      OutlinedButton.icon(
        key: Key(
          '${widget.keyPrefix}_'
          '${source == ImageSource.camera ? 'camera' : 'gallery'}_button',
        ),
        onPressed: widget.enabled && !_picking ? () => _pick(source) : null,
        icon: Icon(icon),
        label: Text(label),
      );

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final path = widget.path;
    final gallery = _button(
      ImageSource.gallery,
      Icons.photo_library_outlined,
      l10n.pickFromGallery,
    );
    final camera = _button(
      ImageSource.camera,
      Icons.photo_camera_outlined,
      l10n.takePhoto,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (path != null)
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: Image.file(
              File(path),
              height: 140,
              fit: BoxFit.cover,
              // Фото с камеры — мегапиксели: декодируем под слот, не целиком.
              cacheWidth:
                  (MediaQuery.sizeOf(context).width *
                          MediaQuery.devicePixelRatioOf(context))
                      .round(),
              cacheHeight: (140 * MediaQuery.devicePixelRatioOf(context))
                  .round(),
              errorBuilder: (_, _, _) => Container(
                height: 140,
                color: Theme.of(context).colorScheme.surfaceContainerHighest,
                child: const Center(
                  child: Icon(Icons.image_outlined, size: 40),
                ),
              ),
            ),
          ),
        const SizedBox(height: 8),
        if (_picking) ...[
          const LinearProgressIndicator(),
          const SizedBox(height: 8),
        ],
        // С крупным шрифтом две кнопки в ряд рвут слова по буквам.
        if (MediaQuery.textScalerOf(context).scale(1) > 1.15)
          SizedBox(
            width: double.infinity,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [gallery, const SizedBox(height: 8), camera],
            ),
          )
        else
          Row(
            children: [
              Expanded(child: gallery),
              const SizedBox(width: 12),
              Expanded(child: camera),
            ],
          ),
      ],
    );
  }
}
