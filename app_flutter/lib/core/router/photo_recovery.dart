import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../features/auth/presentation/cubit/auth_cubit.dart';
import '../../features/chat/presentation/chat_drafts.dart';
import '../../features/chat/presentation/cubit/chat_cubit.dart';
import '../../features/orders/data/order_draft_prefs.dart';
import '../di/injection.dart';
import '../utils/lost_photos.dart';

/// Android закрыл приложение, пока человек снимал: вернуть его на тот экран
/// вместе со снимком. Зовётся один раз при запуске.
Future<void> restoreLostPhoto(GoRouter router) async {
  final auth = getIt<AuthCubit>();
  if (auth.state.status == AuthStatus.initializing) {
    await auth.stream.firstWhere(
      (state) => state.status != AuthStatus.initializing,
      orElse: () => auth.state,
    );
  }
  final lost = await getIt<LostPhotos>().recover(owner: auth.state.user?.id);
  if (lost == null || auth.isClosed) return;

  final location = await _deliver(lost);
  if (location == null) return;
  // Заставку роутер сменит на главную в ближайшем кадре: экран кладём поверх.
  WidgetsBinding.instance.ensureVisualUpdate();
  await WidgetsBinding.instance.endOfFrame;
  if (auth.isClosed) return;
  unawaited(router.push(location));
}

/// Положить снимок туда, где его ждали; ответ — какой экран открыть.
Future<String?> _deliver(LostPhoto lost) async {
  final path = lost.path;
  switch (lost.target) {
    case PhotoTarget.order:
      if (path == null) return null;
      await appendDraftPhoto(getIt<SharedPreferences>(), path);
      return '/order/create';
    case PhotoTarget.chat:
      final id = lost.data['id'];
      if (path == null || id is! String) return null;
      // Само не уходит: человек видит снимок и отправляет его одним нажатием.
      ChatDrafts.current().of(id).photo = FailedMessage(
        body: '',
        attachmentPath: path,
      );
      final title = lost.data['title'];
      return title is String
          ? '/chat/$id?title=${Uri.encodeComponent(title)}'
          : '/chat/$id';
    // Анкета забирает найденное сама: LostPhotos.take.
    case PhotoTarget.portfolio:
      return '/profile/edit';
  }
}
