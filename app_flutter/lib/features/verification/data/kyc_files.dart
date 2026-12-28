import 'dart:io';

import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Снимки паспорта на телефоне.
///
/// Плагин камеры складывает их во временную папку приложения, и сама система
/// чистит её редко. Снимок нужен, только пока открыта форма, поэтому пути
/// записаны: если приложение закрыли посреди формы, следующий запуск сотрёт
/// оставшееся.
class KycFiles {
  KycFiles([this._prefs]);

  static const _key = 'kyc_files';

  final SharedPreferences? _prefs;

  List<String> get _known => _prefs?.getStringList(_key) ?? const [];

  Future<void> remember(String path) async {
    if (_known.contains(path)) return;
    await _prefs?.setStringList(_key, [..._known, path]);
  }

  /// Стереть снимок. Только внутри временной папки приложения: чужой путь и
  /// `..` не удаляем.
  Future<void> delete(String? path) async {
    if (path == null || path.isEmpty) return;
    await _erase(path);
    if (_known.contains(path)) {
      await _prefs?.setStringList(_key, [
        for (final known in _known)
          if (known != path) known,
      ]);
    }
  }

  /// Стереть всё записанное, кроме [keep]: это снимки формы, которой нет.
  Future<void> purge({Set<String> keep = const {}}) async {
    for (final path in _known) {
      if (!keep.contains(path)) await delete(path);
    }
  }

  /// Стереть копии, которые плагин оставил рядом с выбранным снимком: исходник
  /// из галереи и промежуточные размеры. Они появились не раньше [since] и не
  /// позже этого вызова: следующий снимок, сделанный тем временем, не трогаем.
  Future<void> sweep({required DateTime since, Set<String> keep = const {}}) async {
    // Время файла хранится с точностью до секунды.
    final from = since.subtract(const Duration(seconds: 2));
    final until = DateTime.now().add(const Duration(seconds: 1));
    try {
      final root = Directory((await getTemporaryDirectory()).path);
      final kept = {for (final path in keep) await _canonical(path)};
      final folders = [root];
      await for (final entity in root.list(followLinks: false)) {
        if (entity is Directory && _pickerFolder.hasMatch(entity.path)) {
          folders.add(entity);
        }
      }
      for (final folder in folders) {
        await for (final entity in folder.list(followLinks: false)) {
          if (entity is! File || !_image.hasMatch(entity.path)) continue;
          if (kept.contains(await _canonical(entity.path))) continue;
          final modified = await entity.lastModified();
          if (modified.isBefore(from) || modified.isAfter(until)) continue;
          await entity.delete();
        }
      }
    } on Exception {
      // Уборка не должна мешать проверке паспорта.
    }
  }

  /// Каждый снимок из галереи плагин кладёт в свою папку с UUID.
  static final _pickerFolder = RegExp(r'[\\/][0-9a-f]{8}(-[0-9a-f]{4}){3}-[0-9a-f]{12}$');
  static final _image = RegExp(r'\.(jpe?g|png|webp|heic)$', caseSensitive: false);

  static Future<String> _canonical(String path) async {
    try {
      return await File(path).resolveSymbolicLinks();
    } on FileSystemException {
      return path;
    }
  }

  static Future<void> _erase(String path) async {
    if (path.split(RegExp(r'[\\/]')).contains('..')) return;
    try {
      final file = File(path);
      if (!await file.exists()) return;
      final canonical = await file.resolveSymbolicLinks();
      final tempRoot = await Directory(
        (await getTemporaryDirectory()).path,
      ).resolveSymbolicLinks();
      if (!_isInside(tempRoot, canonical)) return;
      await File(canonical).delete();
    } on Exception {
      // Успешная отправка важнее локальной уборки.
    }
  }

  static bool _isInside(String root, String file) {
    final normalizedRoot = root
        .replaceAll('\\', '/')
        .replaceAll(RegExp(r'/+$'), '');
    return file.replaceAll('\\', '/').startsWith('$normalizedRoot/');
  }
}
