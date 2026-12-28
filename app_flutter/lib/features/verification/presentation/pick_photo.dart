import 'package:flutter/widgets.dart';

import '../../../core/di/injection.dart';
import '../../../core/errors/failures.dart';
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
    showAppSnackBar(
      context,
      error is Failure
          ? error.localized(context.l10n)
          : context.l10n.errorPhotoPick,
    );
    return null;
  }
}
