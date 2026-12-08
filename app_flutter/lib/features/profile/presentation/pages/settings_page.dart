import 'package:flutter/material.dart';

import '../../../../core/glass/liquid_glass.dart';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/errors/failures.dart';
import '../../../../core/l10n/l10n.dart';
import '../../../../core/motion/app_motion.dart';
import '../../../../core/settings/settings_cubit.dart';
import '../../../../core/widgets/common_widgets.dart';
import '../../../auth/presentation/cubit/auth_cubit.dart';

/// Настройки: язык ru/tg, тема, удаление аккаунта, выход.
class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  Future<void> _deleteAccount(BuildContext context) async {
    final l10n = context.l10n;
    final confirmed = await showGlassDialog<bool>(
      context: context,
      builder: (dialogContext) {
        final scheme = Theme.of(dialogContext).colorScheme;
        return AlertDialog(
          insetPadding: EdgeInsets.zero,
          title: Text(l10n.deleteAccount),
          content: Text(l10n.deleteAccountConfirm),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: Text(l10n.cancel),
            ),
            FilledButton(
              key: const Key('confirm_delete_account'),
              style: FilledButton.styleFrom(
                backgroundColor: scheme.error,
                foregroundColor: scheme.onError,
              ),
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: Text(l10n.delete),
            ),
          ],
        );
      },
    );
    if (confirmed == true && context.mounted) {
      final ok = await getIt<AuthCubit>().deleteAccount();
      if (!context.mounted) return;
      if (ok) {
        showAppSnackBar(context, l10n.accountDeleted);
        context.go('/home/main');
      } else {
        final failure = getIt<AuthCubit>().state.error;
        showAppSnackBar(context, failure?.localized(l10n) ?? l10n.errorUnknown);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final settings = getIt<SettingsCubit>();
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: LiquidGlassAppBar(title: Text(l10n.settingsTitle)),
      body: BlocBuilder<SettingsCubit, SettingsState>(
        bloc: settings,
        builder: (context, state) {
          return ListView(
            padding: LiquidGlassInsets.content(context),
            children: [
              const DemoNoticeBar(),
              SectionTitle(l10n.languageSetting),
              LiquidGlassSegmentedControl<String>(
                key: const Key('language_switch'),
                segments: [
                  LiquidGlassSegment(value: 'ru', label: Text(l10n.languageRu)),
                  LiquidGlassSegment(value: 'tg', label: Text(l10n.languageTg)),
                ],
                selected: state.locale.languageCode,
                onChanged: (code) {
                  settings.setLocale(code);
                  getIt<AuthCubit>().updateLocale(code);
                },
              ),
              SectionTitle(l10n.themeSetting),
              LiquidGlassSegmentedControl<ThemeMode>(
                key: const Key('theme_switch'),
                segments: [
                  LiquidGlassSegment(
                    value: ThemeMode.light,
                    label: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.light_mode_outlined),
                        const SizedBox(width: 4),
                        Text(l10n.themeLight),
                      ],
                    ),
                  ),
                  LiquidGlassSegment(
                    value: ThemeMode.dark,
                    label: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.dark_mode_outlined),
                        const SizedBox(width: 4),
                        Text(l10n.themeDark),
                      ],
                    ),
                  ),
                  LiquidGlassSegment(
                    value: ThemeMode.system,
                    label: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.brightness_auto_outlined),
                        const SizedBox(width: 4),
                        Text(l10n.themeSystem),
                      ],
                    ),
                  ),
                ],
                selected: state.themeMode,
                onChanged: settings.setThemeMode,
              ),
              const SizedBox(height: 24),
              BlocBuilder<AuthCubit, AuthState>(
                bloc: getIt<AuthCubit>(),
                builder: (context, auth) {
                  if (!auth.isAuthenticated) return const SizedBox.shrink();
                  // Блок действий появляется после входа — мягко, без скачка.
                  return FadeSlideIn(
                    child: Column(
                      children: [
                        OutlinedButton.icon(
                          key: const Key('settings_logout_button'),
                          onPressed: () async {
                            await getIt<AuthCubit>().logout();
                            if (context.mounted) context.go('/home/main');
                          },
                          icon: const Icon(Icons.logout),
                          label: Text(l10n.logout),
                        ),
                        const SizedBox(height: 12),
                        TextButton.icon(
                          key: const Key('delete_account_button'),
                          onPressed: () => _deleteAccount(context),
                          style: TextButton.styleFrom(
                            foregroundColor: Theme.of(context)
                                .colorScheme
                                .error,
                          ),
                          icon: const Icon(Icons.delete_forever_outlined),
                          label: Text(l10n.deleteAccount),
                        ),
                      ],
                    ),
                  );
                },
              ),
              const SizedBox(height: 24),
            ],
          );
        },
      ),
    );
  }
}
