import 'entities.dart';

abstract interface class CatalogRepository {
  Future<List<Category>> categories();
  Future<List<City>> cities();
}