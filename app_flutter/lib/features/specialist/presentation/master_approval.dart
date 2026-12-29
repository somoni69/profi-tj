import 'dart:async';

import 'package:flutter/widgets.dart';

import '../../../core/di/injection.dart';
import '../../../core/errors/failures.dart';
import '../../auth/presentation/cubit/auth_cubit.dart';
import '../../orders/presentation/widgets/refresh_on_return.dart';
import '../domain/entities.dart';
import '../domain/specialist_repository.dart';

/// Одобрена ли анкета текущего мастера: до одобрения сервер отвечает на отклик
/// 403, и узнать об этом мастер должен до того, как напишет текст.
///
/// Значение `null` в статусе — ещё не узнали. Тогда ничего не запрещаем:
/// последнее слово за сервером.
class MasterApproval
    extends ValueNotifier<({ApprovalStatus? status, String? reason})> {
  MasterApproval._(this._repository, this._userId)
    : super((status: null, reason: null));

  /// Привязана к репозиторию и пользователю, как `MasterBidsSession`: статус
  /// одного мастера не достаётся другому.
  static final Expando<MasterApproval> _sessions = Expando();

  static MasterApproval current() {
    final repository = getIt<SpecialistRepository>();
    final userId = getIt<AuthCubit>().state.user?.id;
    final existing = _sessions[repository];
    if (existing != null && existing._userId == userId) return existing;
    return _sessions[repository] = MasterApproval._(repository, userId);
  }

  final SpecialistRepository _repository;
  final String? _userId;
  Future<void>? _inFlight;

  /// Растёт, когда статус узнали иначе: ответ, начатый раньше, устарел.
  int _revision = 0;

  /// Откликаться ещё нельзя.
  bool get blocked =>
      value.status == ApprovalStatus.pending ||
      value.status == ApprovalStatus.declined;

  /// Анкету загрузил другой экран.
  void learn(SpecialistProfile profile) {
    _revision++;
    value = (status: profile.approval, reason: profile.declineReason);
  }

  /// Одобренного больше не спрашиваем. [force] — сервер ответил отказом.
  Future<void> refresh({bool force = false}) {
    if (!force && value.status == ApprovalStatus.approved) {
      return Future.value();
    }
    return _inFlight ??= _load().whenComplete(() => _inFlight = null);
  }

  Future<void> _load() async {
    final revision = _revision;
    try {
      final profile = await _repository.myProfile();
      if (revision == _revision) learn(profile);
    } on Failure {
      // Остаётся прежний статус: отклик всё равно проверит сервер.
    }
  }
}

/// Строит по статусу анкеты и обновляет его, когда экран открыли или на него
/// вернулись.
class MasterApprovalBuilder extends StatefulWidget {
  const MasterApprovalBuilder({super.key, required this.builder});

  final Widget Function(BuildContext context, MasterApproval approval) builder;

  @override
  State<MasterApprovalBuilder> createState() => _MasterApprovalBuilderState();
}

class _MasterApprovalBuilderState extends State<MasterApprovalBuilder> {
  @override
  void initState() {
    super.initState();
    _refresh();
  }

  void _refresh() => unawaited(MasterApproval.current().refresh());

  @override
  Widget build(BuildContext context) {
    final approval = MasterApproval.current();
    return RefreshOnReturn(
      onReturn: _refresh,
      child: ValueListenableBuilder(
        valueListenable: approval,
        builder: (context, _, _) => widget.builder(context, approval),
      ),
    );
  }
}
