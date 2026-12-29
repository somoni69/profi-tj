import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/l10n/l10n.dart';
import '../../domain/entities.dart';

/// Почему клиенты ещё не видят мастера, а откликаться нельзя, и что делать.
class ApprovalNotice extends StatelessWidget {
  const ApprovalNotice({
    super.key,
    required this.status,
    this.reason,
    this.missing = const [],
    this.openProfile = true,
  });

  final ApprovalStatus? status;
  final String? reason;

  /// Названия незаполненных разделов анкеты.
  final List<String> missing;

  /// Кнопка в анкету; в самой анкете она лишняя.
  final bool openProfile;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final why = reason?.trim() ?? '';
    final (title, lines) = switch (status) {
      ApprovalStatus.pending => (
        l10n.approvalPendingTitle,
        [l10n.approvalPendingHint],
      ),
      ApprovalStatus.declined => (
        l10n.approvalDeclinedTitle,
        [
          if (why.isNotEmpty) l10n.rejectionReason(why),
          l10n.approvalDeclinedHint,
        ],
      ),
      _ => (null, const <String>[]),
    };
    if (title == null) return const SizedBox.shrink();
    final theme = Theme.of(context);
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            title,
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          for (final line in [
            ...lines,
            if (missing.isNotEmpty) l10n.approvalMissing(missing.join(', ')),
          ]) ...[
            const SizedBox(height: 4),
            Text(line),
          ],
          if (openProfile) ...[
            const SizedBox(height: 12),
            OutlinedButton(
              key: const Key('approval_open_profile'),
              onPressed: () => context.push('/profile/edit'),
              child: Text(l10n.openProfile, textAlign: TextAlign.center),
            ),
          ],
        ],
      ),
    );
  }
}
