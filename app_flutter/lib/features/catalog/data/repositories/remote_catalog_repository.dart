import '../../../../core/network/api_client.dart';
import '../../../../core/utils/json_helpers.dart';
import '../../domain/catalog_repository.dart';
import '../../domain/entities.dart';
import '../models/catalog_models.dart';

class RemoteCatalogRepository implements CatalogRepository {
  RemoteCatalogRepository(this._api);

  final ApiClient _api;

  @override
  Future<List<Category>> categories() async {
    final data = await _api.get('/catalog/categories');
    return jsonList(data).map((e) => CategoryModel.fromJson(e).toEntity()).toList();
  }

  @override
  Future<List<City>> cities() async {
    final data = await _api.get('/catalog/cities');
    return jsonList(data).map((e) => CityModel.fromJson(e).toEntity()).toList();
  }
}