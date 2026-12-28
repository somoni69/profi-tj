import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/di/injection.dart';
import '../cubit/unread_cubit.dart';

/// Счётчики приложения или null, если экран собран без них (тесты, превью).
UnreadCubit? unreadCounters() =>
    getIt.isRegistered<UnreadCubit>() ? getIt<UnreadCubit>() : null;

/// Перестраивает [builder], только когда меняется выбранная часть счётчиков.
class UnreadSelector<T> extends StatelessWidget {
  const UnreadSelector({
    super.key,
    required this.selector,
    required this.builder,
  });

  final T Function(UnreadState state) selector;
  final Widget Function(BuildContext context, T value) builder;

  @override
  Widget build(BuildContext context) {
    final cubit = unreadCounters();
    if (cubit == null) return builder(context, selector(const UnreadState()));
    return BlocSelector<UnreadCubit, UnreadState, T>(
      bloc: cubit,
      selector: selector,
      builder: builder,
    );
  }
}
