import 'dart:io';

import 'package:flutter/material.dart';

import '../../../../core/glass/liquid_glass.dart';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/errors/failures.dart';
import '../../../../core/l10n/l10n.dart';
import '../../../../core/motion/app_motion.dart';
import '../../../../core/utils/image_picker_service.dart';
import '../../../../core/utils/secure_screen.dart';
import '../../../../core/utils/labels.dart';
import '../../../../core/widgets/common_widgets.dart';
import '../../domain/entities.dart';
import '../../domain/verification_repository.dart';
import '../cubit/verification_cubit.dart';

/// Верификация по паспорту: статус, фото паспорта + селфи.
class VerificationPage extends StatelessWidget {
  const VerificationPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => VerificationCubit(getIt<VerificationRepository>())..load(),
      child: const _VerificationView(),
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
    final path = await getIt<ImagePickerService>().pick(source);
    if (path == null) return;
    if (passport) {
      cubit.setPassport(path);
    } else {
      cubit.setSelfie(path);
    }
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

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return SecureScreenScope(
      child: BlocListener<VerificationCubit, VerificationState>(
        listener: (context, state) {
          if (state.submitted) {
            showAppSnackBar(context, l10n.verificationSubmitted);
          } else if (state.error != null) {
            showAppSnackBar(
              context,
              state.error is ValidationFailure &&
                      (state.error! as ValidationFailure).errors.isEmpty
                  ? l10n.attachBothPhotos
                  : state.error!.localized(l10n),
            );
          }
        },
        child: Scaffold(
          extendBodyBehindAppBar: true,
          appBar: LiquidGlassAppBar(title: Text(l10n.verificationTitle)),
          body: BlocBuilder<VerificationCubit, VerificationState>(
            builder: (context, state) {
              if (state.loading) {
                return const AppStateSwitcher(
                  child: LoadingView(key: ValueKey('verification-loading')),
                );
              }
              final cubit = context.read<VerificationCubit>();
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
                  padding: LiquidGlassInsets.content(context),
                  children: [
                    const DemoNoticeBar(),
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
                            Icons.verified_user_outlined,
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
                    Text(l10n.verificationIntro),
                    if (canUpload) ...[
                      SectionTitle(l10n.passportPhoto),
                      _PhotoPicker(
                        keyPrefix: 'passport',
                        path: state.passportPath,
                        onGallery: () => _pick(
                          context,
                          passport: true,
                          source: ImageSource.gallery,
                        ),
                        onCamera: () => _pick(
                          context,
                          passport: true,
                          source: ImageSource.camera,
                        ),
                      ),
                      SectionTitle(l10n.selfiePhoto),
                      _PhotoPicker(
                        keyPrefix: 'selfie',
                        path: state.selfiePath,
                        onGallery: () => _pick(
                          context,
                          passport: false,
                          source: ImageSource.gallery,
                        ),
                        onCamera: () => _pick(
                          context,
                          passport: false,
                          source: ImageSource.camera,
                        ),
                      ),
                      const SizedBox(height: 24),
                      FilledButton(
                        key: const Key('submit_verification_button'),
                        onPressed: state.submitting || !state.canSubmit
                            ? null
                            : cubit.submit,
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
                    const SizedBox(height: 24),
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

class _PhotoPicker extends StatelessWidget {
  const _PhotoPicker({
    required this.keyPrefix,
    required this.path,
    required this.onGallery,
    required this.onCamera,
  });

  final String keyPrefix;
  final String? path;
  final VoidCallback onGallery;
  final VoidCallback onCamera;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (path != null)
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: Image.file(
              File(path!),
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
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                key: Key('${keyPrefix}_gallery_button'),
                onPressed: onGallery,
                icon: const Icon(Icons.photo_library_outlined),
                label: Text(l10n.pickFromGallery),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: OutlinedButton.icon(
                key: Key('${keyPrefix}_camera_button'),
                onPressed: onCamera,
                icon: const Icon(Icons.photo_camera_outlined),
                label: Text(l10n.takePhoto),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
