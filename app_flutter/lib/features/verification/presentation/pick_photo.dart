import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../../../core/di/injection.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/utils/image_picker_service.dart';
import '../../../core/widgets/common_widgets.dart';

/// Взять фото, не молча: запрет камеры или галереи и сбой чтения файла
/// плагин отдаёт исключением, и раньше кнопка просто «не работала».
///
/// Общий для проверки паспорта и портфолио. null — фото нет (отказались или
/// не вышло, причина уже показана).
Future<String?> pickPhotoOrExplain(
  BuildContext context,
  ImageSource source,
) async {
  try {
    return await getIt<ImagePickerService>().pick(source);
  } on Exception catch (error) {
    if (!context.mounted) return null;
    final l10n = context.l10n;
    final code = error is PlatformException ? error.code : '';
    showAppSnackBar(
      context,
      code.startsWith('camera_access')
          ? l10n.cameraAccessDenied
          : code.startsWith('photo_access')
          ? l10n.photoAccessDenied
          : l10n.photoPickFailed,
    );
    return null;
  }
}
