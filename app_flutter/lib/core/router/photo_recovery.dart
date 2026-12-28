import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../features/auth/presentation/cubit/auth_cubit.dart';
import '../../features/chat/presentation/chat_drafts.dart';
import '../../features/chat/presentation/cubit/chat_cubit.dart';
import '../../features/orders/data/order_draft_prefs.dart';
import '../../features/verification/data/kyc_files.dart';
import '../di/injection.dart';
import '../l10n/l10n.dart';
import '../utils/lost_photos.dart';
import '../widgets/common_widgets.dart';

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
  final documents = getIt<KycFiles>();
  final lost = await getIt<LostPhotos>().recover(
    owner: auth.state.user?.id,
    onDocument: (since, keep) => documents.sweep(since: since, keep: keep),
  );
  await documents.purge(
    keep: lost == null || !lost.target.isKyc
        ? const {}
        : {
            for (final value in lost.data.values)
              if (value is String) value,
          },
  );
  if (lost == null || auth.isClosed) return;

  final location = await _deliver(lost);
  if (location == null) return;
  // Заставку роутер сменит на главную в ближайшем кадре: экран кладём поверх.
  WidgetsBinding.instance.ensureVisualUpdate();
  await WidgetsBinding.instance.endOfFrame;
  if (auth.isClosed) return;
  unawaited(router.push(location));
  if (!lost.target.isKyc || lost.path != null) return;
  // Снимок паспорта система не вернула: говорим, а не показываем пустую форму.
  await WidgetsBinding.instance.endOfFrame;
  final context = router.routerDelegate.navigatorKey.currentContext;
  if (context != null && context.mounted) {
    showAppSnackBar(context, context.l10n.photosLost);
  }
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
    // Эти экраны забирают найденное сами: LostPhotos.take.
    case PhotoTarget.portfolio:
      return '/profile/edit';
    case PhotoTarget.passport || PhotoTarget.selfie:
      return '/verification';
  }
}
