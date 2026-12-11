import 'package:flutter_test/flutter_test.dart';
import 'package:profi_tj/features/specialist/data/repositories/remote_specialist_repository.dart';

import '../helpers/fake_http.dart';

void main() {
  test('GET /specialists: фильтра по району нет — бэкенд отвечает на него 422',
      () async {
    final adapter = FakeAdapter((_) async => jsonResponse(200, {'data': []}));
    final repo = RemoteSpecialistRepository(fakeApi(adapter));

    await repo.list(categoryId: 'cat-1', cityId: 'city-1', query: 'кран');

    final query = adapter.requests.single.uri.queryParameters;
    expect(query.containsKey('district_id'), isFalse);
    expect(query['category_id'], 'cat-1');
    expect(query['city_id'], 'city-1');
    expect(query['q'], 'кран');
  });
}
