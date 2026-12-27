import '../../../../core/network/api_client.dart';
import '../../../../core/network/offline_cache.dart';
import '../../../../core/utils/json_helpers.dart';
import '../../domain/catalog_repository.dart';
import '../../domain/entities.dart';
import '../models/catalog_models.dart';

class RemoteCatalogRepository implements CatalogRepository {
  RemoteCatalogRepository(this._api, [this._cache]);

  final ApiClient _api;
  final OfflineCache? _cache;

  /// Незавершённые запросы каталога: лента и цены лида спрашивают его
  /// одновременно. Результат после ответа не хранится.
  final Map<String, Future<dynamic>> _inFlight = {};

  @override
  Future<List<Category>> categories() async {
    final data = await _cachedGet('catalog.categories', '/catalog/categories');
    return jsonList(data).map((e) => CategoryModel.fromJson(e).toEntity()).toList();
  }

  @override
  Future<List<City>> cities() async {
    final data = await _cachedGet('catalog.cities', '/catalog/cities');
    return jsonList(data).map((e) => CityModel.fromJson(e).toEntity()).toList();
  }

  Future<dynamic> _cachedGet(String key, String path) =>
      _inFlight[key] ??= _fetch(key, path).whenComplete(() {
        _inFlight.remove(key);
      });

  Future<dynamic> _fetch(String key, String path) {
    final cache = _cache;
    if (cache == null) return _api.get(path);
    return cache.getOrFetch(key, () => _api.get(path));
  }
}