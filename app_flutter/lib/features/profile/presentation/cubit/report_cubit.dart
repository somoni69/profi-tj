import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/errors/failures.dart';
import '../../domain/reports_repository.dart';

class ReportState extends Equatable {
  const ReportState({
    this.reason = 'spam',
    this.comment = '',
    this.submitting = false,
    this.submitted = false,
    this.error,
  });

  final String reason;
  final String comment;
  final bool submitting;
  final bool submitted;
  final Failure? error;

  ReportState copyWith({
    String? reason,
    String? comment,
    bool? submitting,
    bool? submitted,
    Failure? error,
  }) =>
      ReportState(
        reason: reason ?? this.reason,
        comment: comment ?? this.comment,
        submitting: submitting ?? this.submitting,
        submitted: submitted ?? this.submitted,
        error: error,
      );

  @override
  List<Object?> get props => [reason, comment, submitting, submitted, error];
}

class ReportCubit extends Cubit<ReportState> {
  ReportCubit(this._repository, {required this.reportableType, required this.reportableId})
      : super(const ReportState());

  final ReportsRepository _repository;
  final String reportableType;
  final String reportableId;

  void update({String? reason, String? comment}) =>
      emit(state.copyWith(reason: reason, comment: comment));

  /// null — жалоба принята (или уже отправляется).
  Future<Failure?> submit() async {
    // Второй тап отправил бы вторую жалобу и потратил суточный лимит.
    if (state.submitting || state.submitted) return null;
    emit(state.copyWith(submitting: true));
    try {
      await _repository.submit(
        reportableType: reportableType,
        reportableId: reportableId,
        reason: state.reason,
        comment: state.comment.trim().isEmpty ? null : state.comment.trim(),
      );
      if (!isClosed) {
        emit(state.copyWith(submitting: false, submitted: true));
      }
      return null;
    } on Failure catch (failure) {
      if (!isClosed) emit(state.copyWith(submitting: false, error: failure));
      return failure;
    }
  }
}