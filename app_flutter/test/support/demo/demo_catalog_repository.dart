import 'demo_store.dart';
import 'package:profi_tj/features/catalog/domain/catalog_repository.dart';
import 'package:profi_tj/features/catalog/domain/entities.dart';

class DemoCatalogRepository implements CatalogRepository {
  DemoCatalogRepository(this._store);

  final DemoStore _store;

  @override
  Future<List<Category>> categories() async => _store.categories;

  @override
  Future<List<City>> cities() async => _store.cities;
}