import 'dart:io';

import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';

export 'package:image_picker/image_picker.dart' show ImageSource;

/// Сжатие фото до ≤300 КБ перед загрузкой (ROADMAP Спринт 5.2).
Future<String> compressImageTo300Kb(String sourcePath) async {
  final source = File(sourcePath);
  if (await source.length() <= 300 * 1024) return sourcePath;
  final dir = await getTemporaryDirectory();
  for (final quality in [80, 60, 40, 25]) {
    final target =
        '${dir.path}/profi_${DateTime.now().microsecondsSinceEpoch}_$quality.jpg';
    final result = await FlutterImageCompress.compressAndGetFile(
      sourcePath,
      target,
      quality: quality,
      minWidth: 1600,
      minHeight: 1600,
      format: CompressFormat.jpeg,
    );
    if (result != null && await result.length() <= 300 * 1024) {
      return result.path;
    }
  }
  return sourcePath;
}

abstract interface class ImagePickerService {
  /// Возвращает путь к сжатому (≤300 КБ) jpeg или null.
  Future<String?> pick(ImageSource source);
}

class DeviceImagePickerService implements ImagePickerService {
  DeviceImagePickerService([ImagePicker? picker]) : _picker = picker ?? ImagePicker();

  final ImagePicker _picker;

  @override
  Future<String?> pick(ImageSource source) async {
    final file = await _picker.pickImage(source: source, maxWidth: 2400);
    if (file == null) return null;
    return compressImageTo300Kb(file.path);
  }
}