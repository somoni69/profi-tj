// Обе библиотеки приходят вместе с cached_network_image.
// ignore_for_file: depend_on_referenced_packages
import 'dart:io' as io;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:cached_network_image/cached_network_image.dart';
import 'package:file/memory.dart';
import 'package:flutter/painting.dart';
import 'package:flutter_cache_manager/flutter_cache_manager.dart';
import 'package:profi_tj/core/utils/image_picker_service.dart';

/// Нарисованные снимки вместо фото из сети: запросов в сеть нет.
Future<ImagePickerService> installPhotos() async {
  final photos = [
    await _landscape(const Color(0xFFB9D3E0), const Color(0xFF6C8794)),
    await _landscape(const Color(0xFFE6D5BC), const Color(0xFF9C8262)),
    await _landscape(const Color(0xFFCBDCC5), const Color(0xFF6F8B67)),
  ];
  CachedNetworkImageProvider.defaultCacheManager = _DrawnPhotos(photos);
  final file = io.File(
    '${io.Directory.systemTemp.createTempSync('profi_shots').path}/photo.png',
  )..writeAsBytesSync(photos.first);
  return _Picker(file.path);
}

Future<Uint8List> _landscape(Color sky, Color hills) async {
  const size = Size(800, 600);
  final recorder = ui.PictureRecorder();
  Canvas(recorder)
    ..drawRect(Offset.zero & size, Paint()..color = sky)
    ..drawCircle(
      const Offset(600, 160),
      60,
      Paint()..color = const Color(0xCCFFFFFF),
    )
    ..drawPath(
      Path()
        ..moveTo(0, 600)
        ..lineTo(0, 420)
        ..lineTo(260, 220)
        ..lineTo(450, 430)
        ..lineTo(580, 320)
        ..lineTo(800, 500)
        ..lineTo(800, 600)
        ..close(),
      Paint()..color = hills,
    );
  final picture = recorder.endRecording();
  final image = await picture.toImage(size.width.toInt(), size.height.toInt());
  final data = await image.toByteData(format: ui.ImageByteFormat.png);
  image.dispose();
  picture.dispose();
  return data!.buffer.asUint8List();
}

class _Picker implements ImagePickerService {
  _Picker(this.path);

  final String path;

  @override
  Future<String?> pick(ImageSource source) async => path;
}

/// Отвечает на оба запроса картинки, остальное приложению не нужно.
class _DrawnPhotos implements ImageCacheManager {
  _DrawnPhotos(this.photos);

  final List<Uint8List> photos;
  final MemoryFileSystem _files = MemoryFileSystem();

  @override
  dynamic noSuchMethod(Invocation invocation) {
    if (invocation.memberName != #getImageFile &&
        invocation.memberName != #getFileStream) {
      return super.noSuchMethod(invocation);
    }
    final url = invocation.positionalArguments.first as String;
    final index = url.codeUnits.fold(0, (a, b) => a + b) % photos.length;
    final file = _files.file('/photo_$index.png');
    if (!file.existsSync()) file.writeAsBytesSync(photos[index]);
    return Stream<FileResponse>.value(
      FileInfo(file, FileSource.Cache, DateTime(2100), url),
    );
  }
}
