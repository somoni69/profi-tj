import 'package:flutter/material.dart';

import '../../../../core/glass/liquid_glass.dart';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/errors/failures.dart';
import '../../../../core/l10n/l10n.dart';
import '../../../../core/motion/app_motion.dart';
import '../../../../core/utils/labels.dart';
import '../../../../core/widgets/common_widgets.dart';
import '../../domain/reports_repository.dart';
import '../cubit/report_cubit.dart';

/// Жалоба: причина + комментарий.
class ReportPage extends StatelessWidget {
  const ReportPage({
    super.key,
    required this.reportableType,
    required this.reportableId,
  });

  final String reportableType;
  final String reportableId;

  static const reasons = ['spam', 'fraud', 'abuse', 'other'];

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => ReportCubit(
        getIt<ReportsRepository>(),
        reportableType: reportableType,
        reportableId: reportableId,
      ),
      child: const _ReportView(),
    );
  }
}

class _ReportView extends StatelessWidget {
  const _ReportView();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return BlocListener<ReportCubit, ReportState>(
      listener: (context, state) {
        if (state.submitted) {
          showAppSnackBar(context, l10n.reportSubmitted, success: true);
          // Поверх мог быть открыт выбор причины: закрываем экран, а не его.
          final page = ModalRoute.of(context);
          Navigator.of(context).popUntil((route) => route == page);
          context.pop();
        } else if (state.error != null) {
          showAppSnackBar(context, state.error!.localized(l10n));
        }
      },
      child: Scaffold(
        extendBodyBehindAppBar: true,
        appBar: LiquidGlassAppBar(title: Text(l10n.reportTitle)),
        body: BlocBuilder<ReportCubit, ReportState>(
          builder: (context, state) {
            final cubit = context.read<ReportCubit>();
            return ListView(
              padding: LiquidGlassInsets.content(context),
              children: [
                GlassPickerField<String>(
                  key: const Key('report_reason_dropdown'),
                  label: l10n.reportReasonLabel,
                  value: state.reason,
                  options: [
                    for (final reason in ReportPage.reasons)
                      GlassOption(
                        value: reason,
                        label: reportReasonLabel(l10n, reason),
                      ),
                  ],
                  onChanged: (value) => cubit.update(reason: value),
                ),
                const SizedBox(height: 16),
                TextField(
                  key: const Key('report_comment_field'),
                  maxLines: 4,
                  maxLength: 1000,
                  decoration: InputDecoration(
                    labelText: l10n.reportCommentLabel,
                    alignLabelWithHint: true,
                  ),
                  onChanged: (value) => cubit.update(comment: value),
                ),
                const SizedBox(height: 16),
                FilledButton(
                  key: const Key('report_submit_button'),
                  onPressed: state.submitting
                      ? null
                      : () async {
                          final notice = LateNotice.of(context);
                          final done = l10n.reportSubmitted;
                          final failure = await cubit.submit();
                          // Закрыли экран, не дождавшись ответа.
                          if (context.mounted) return;
                          failure == null
                              ? notice.done(done)
                              : notice.failed((l10n) => l10n.reportSubmit, failure);
                        },
                  // Отправка идёт: кнопка меняет состояние, а не прыгает.
                  child: AppStateSwitcher(
                    child: state.submitting
                        ? const SizedBox(
                            key: ValueKey('busy'),
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : Text(l10n.reportSubmit, key: const ValueKey('idle')),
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
