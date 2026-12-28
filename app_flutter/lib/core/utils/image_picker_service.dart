import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_image_compress_lite/flutter_image_compress_lite.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';

import '../errors/failures.dart';

export 'package:image_picker/image_picker.dart' show ImageSource;

/// Сжатие фото до ≤300 КБ перед загрузкой (ROADMAP Спринт 5.2).
/// Если лимит не достигнут — финальный даунскейл и возврат наименьшего
/// результата, а не несжатого оригинала (аудит L27); промежуточные файлы
/// удаляются.
Future<String> compressImageTo300Kb(String sourcePath) async {
  final source = File(sourcePath);
  if (await source.length() <= 300 * 1024) return sourcePath;
  final dir = await getTemporaryDirectory();
  final stamp = DateTime.now().microsecondsSinceEpoch;
  final intermediates = <String>[];
  String? bestPath;
  int bestSize = await source.length();

  Future<void> attempt(int quality, int minSide) async {
    final target = '${dir.path}/profi_${stamp}_${quality}_$minSide.jpg';
    try {
      final result = await FlutterImageCompress.compressAndGetFile(
        sourcePath,
        target,
        quality: quality,
        minWidth: minSide,
        minHeight: minSide,
        format: CompressFormat.jpeg,
      );
      intermediates.add(result.path);
      final size = await result.length();
      if (size < bestSize) {
        bestSize = size;
        bestPath = result.path;
      }
    } on Exception {
      // Нативная ошибка — пробуем следующий шаг.
    }
  }

  for (final quality in [80, 60, 40, 25]) {
    await attempt(quality, 1600);
    if (bestSize <= 300 * 1024) break;
  }
  if (bestSize > 300 * 1024) {
    await attempt(25, 1024);
  }

  for (final path in intermediates) {
    if (path != bestPath) {
      try {
        await File(path).delete();
      } on Exception {
        // Файл уже удалён — не страшно.
      }
    }
  }

  if (bestPath != null && bestPath != sourcePath) {
    try {
      await source.delete();
    } on Exception {
      // Исходник уже исчез — сжатый файл всё равно отдаём.
    }
  }

  return bestPath ?? sourcePath;
}

abstract interface class ImagePickerService {
  /// Возвращает путь к сжатому (≤300 КБ) jpeg или null, если выбор отменён.
  /// Галерея или камера не открылись — [PhotoPickFailure].
  Future<String?> pick(ImageSource source);
}

class DeviceImagePickerService implements ImagePickerService {
  DeviceImagePickerService([ImagePicker? picker]) : _picker = picker ?? ImagePicker();

  final ImagePicker _picker;

  @override
  Future<String?> pick(ImageSource source) async {
    try {
      // Обе стороны: с одной шириной вертикальный снимок оставался до 5400 px
      // в высоту и дважды занимал в памяти десятки мегабайт.
      final file = await _picker.pickImage(
        source: source,
        maxWidth: 2400,
        maxHeight: 2400,
      );
      if (file == null) return null;
      return await compressImageTo300Kb(file.path);
    } on PlatformException catch (e) {
      // Двойной тап: галерея уже открывается, это не ошибка.
      if (e.code == 'already_active') return null;
      throw PhotoPickFailure(code: e.code);
    }
  }
}