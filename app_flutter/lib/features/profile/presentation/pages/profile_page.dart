import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/errors/failures.dart';
import '../../../../core/l10n/l10n.dart';
import '../../../../core/motion/app_motion.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/common_widgets.dart';
import '../../../auth/domain/entities.dart';
import '../../../auth/presentation/cubit/auth_cubit.dart';

/// Профиль: смена роли клиент ↔ специалист, бонус при первой активации.
class ProfilePage extends StatelessWidget {
  const ProfilePage({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.profileTitle),
        actions: const [
          Padding(padding: EdgeInsets.only(right: 12), child: DemoBadge()),
        ],
      ),
      body: BlocConsumer<AuthCubit, AuthState>(
        bloc: getIt<AuthCubit>(),
        listener: (context, state) async {
          if (state.specialistBonusGranted) {
            getIt<AuthCubit>().acknowledgeBonus();
            await showDialog<void>(
              context: context,
              builder: (dialogContext) => AlertDialog(
                key: const Key('bonus_granted_dialog'),
                icon: const Icon(Icons.card_giftcard, color: AppColors.accent, size: 40),
                title: Text(l10n.bonusGrantedTitle),
                content: Text(l10n.bonusGrantedMessage),
                actions: [
                  FilledButton(
                    onPressed: () => Navigator.of(dialogContext).pop(),
                    child: Text(l10n.greatAction),
                  ),
                ],
              ),
            );
          } else if (state.error != null) {
            showAppSnackBar(context, state.error!.localized(l10n));
          }
        },
        builder: (context, state) {
          if (!state.isAuthenticated) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.person_outline, size: 56, color: AppColors.primary),
                    const SizedBox(height: 12),
                    Text(l10n.guestProfileTitle,
                        style: Theme.of(context).textTheme.titleMedium),
                    const SizedBox(height: 8),
                    Text(l10n.guestProfileMessage, textAlign: TextAlign.center),
                    const SizedBox(height: 16),
                    FilledButton(
                      onPressed: () => context.push(
                        '/auth?returnTo=${Uri.encodeComponent('/home/profile')}',
                      ),
                      child: Text(l10n.loginAction),
                    ),
                    const SizedBox(height: 16),
                    TextButton.icon(
                      onPressed: () => context.push('/settings'),
                      icon: const Icon(Icons.settings_outlined),
                      label: Text(l10n.settingsTitle),
                    ),
                  ],
                ),
              ),
            );
          }
          final user = state.user!;
          // После входа профиль появляется сразу целиком — смягчаем скачок.
          return FadeSlideIn(
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Row(
                  children: [
                    AppAvatar(name: user.name ?? '?', url: user.avatarUrl, radius: 32),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            user.name ?? '',
                            style: Theme.of(context)
                                .textTheme
                                .titleLarge
                                ?.copyWith(fontWeight: FontWeight.w700),
                          ),
                          if (user.phone != null)
                            Text(user.phone!,
                                style: Theme.of(context).textTheme.bodySmall),
                        ],
                      ),
                    ),
                  ],
                ),
                SectionTitle(l10n.switchRoleTitle),
                SegmentedButton<UserRole>(
                  key: const Key('role_switch'),
                  segments: [
                    ButtonSegment(
                      value: UserRole.client,
                      icon: const Icon(Icons.search),
                      label: Text(l10n.roleClient),
                    ),
                    ButtonSegment(
                      value: UserRole.specialist,
                      icon: const Icon(Icons.handyman_outlined),
                      label: Text(l10n.roleSpecialist),
                    ),
                  ],
                  selected: {user.activeRole},
                  onSelectionChanged: (selection) =>
                      getIt<AuthCubit>().switchRole(selection.first),
                ),
                if (user.activeRole == UserRole.client) ...[
                  const SizedBox(height: 12),
                  Card(
                    color: AppColors.accent.withValues(alpha: 0.1),
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Row(
                        children: [
                          const Icon(Icons.card_giftcard, color: AppColors.accent),
                          const SizedBox(width: 12),
                          Expanded(child: Text(l10n.becomeSpecialistPromo)),
                        ],
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 8),
                if (user.activeRole == UserRole.specialist)
                  ListTile(
                    key: const Key('edit_profile_tile'),
                    leading: const Icon(Icons.badge_outlined),
                    title: Text(l10n.specialistProfileTitle),
                    subtitle: Text(l10n.editProfile),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => context.push('/profile/edit'),
                  ),
                ListTile(
                  key: const Key('verification_tile'),
                  leading: const Icon(Icons.verified_user_outlined),
                  title: Text(l10n.verificationTitle),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => context.push('/verification'),
                ),
                ListTile(
                  key: const Key('settings_tile'),
                  leading: const Icon(Icons.settings_outlined),
                  title: Text(l10n.settingsTitle),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => context.push('/settings'),
                ),
                const SizedBox(height: 16),
                OutlinedButton.icon(
                  key: const Key('logout_button'),
                  onPressed: () async {
                    await getIt<AuthCubit>().logout();
                    if (context.mounted) context.go('/home/main');
                  },
                  style: OutlinedButton.styleFrom(foregroundColor: AppColors.danger),
                  icon: const Icon(Icons.logout),
                  label: Text(l10n.logout),
                ),
                const SizedBox(height: 24),
              ],
            ),
          );
        },
      ),
    );
  }
}