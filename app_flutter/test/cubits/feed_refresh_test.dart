import 'package:flutter_test/flutter_test.dart';
import 'package:profi_tj/core/di/injection.dart';
import 'package:profi_tj/features/catalog/domain/catalog_repository.dart';
import 'package:profi_tj/features/catalog/domain/entities.dart';
import 'package:profi_tj/features/orders/domain/orders_repository.dart';
import 'package:profi_tj/features/orders/presentation/cubit/feed_cubit.dart';

import '../helpers/harness.dart';

class _CountingCatalog implements CatalogRepository {
  _CountingCatalog(this._inner);

  final CatalogRepository _inner;
  int categoryCalls = 0;
  int cityCalls = 0;

  @override
  Future<List<Category>> categories() async {
    categoryCalls++;
    return _inner.categories();
  }

  @override
  Future<List<City>> cities() async {
    cityCalls++;
    return _inner.cities();
  }
}

void main() {
  setUp(() => setupDemoDependencies());
  tearDown(tearDownDependencies);

  test('повторная загрузка ленты не запрашивает каталог ещё раз', () async {
    await loginDemo();
    final catalog = _CountingCatalog(getIt<CatalogRepository>());
    final cubit = FeedCubit(getIt<OrdersRepository>(), catalog);
    addTearDown(cubit.close);

    await cubit.load();
    expect(catalog.categoryCalls, 1);
    expect(catalog.cityCalls, 1);
    expect(cubit.state.orders, isNotEmpty);

    await cubit.load();

    expect(catalog.categoryCalls, 1);
    expect(catalog.cityCalls, 1);
    expect(cubit.state.loading, isFalse);
  });
}
