import '../../../../core/demo/demo_store.dart';
import '../../domain/catalog_repository.dart';
import '../../domain/entities.dart';

class DemoCatalogRepository implements CatalogRepository {
  DemoCatalogRepository(this._store);

  final DemoStore _store;

  @override
  Future<List<Category>> categories() async => _store.categories;

  @override
  Future<List<City>> cities() async => _store.cities;
}