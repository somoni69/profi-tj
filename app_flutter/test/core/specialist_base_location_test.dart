import 'package:flutter_test/flutter_test.dart';
import 'package:profi_tj/features/specialist/data/repositories/remote_specialist_repository.dart';
import 'package:profi_tj/features/specialist/domain/entities.dart';

import '../helpers/fake_http.dart';

Map<String, dynamic> _profile({
  Object? latitude,
  Object? longitude,
}) =>
    {
      'data': {
        'id': 'user-1',
        'name': 'Фирдавс',
        'service_radius_km': 15,
        'services': <Object>[],
        'portfolio': <Object>[],
        'reviews': <Object>[],
        'base_latitude': latitude,
        'base_longitude': longitude,
      },
    };

void main() {
  test('свой профиль читает решение по анкете и причину отказа', () async {
    final body = _profile();
    (body['data'] as Map<String, dynamic>)
      ..['approval_status'] = 'declined'
      ..['decline_reason'] = 'Нет фото';
    final repo = RemoteSpecialistRepository(
      fakeApi(FakeAdapter((_) async => jsonResponse(200, body))),
    );
    final profile = await repo.myProfile();
    expect(profile.approval, ApprovalStatus.declined);
    expect(profile.declineReason, 'Нет фото');
  });

  test('свой профиль читает точку выезда, в том числе строкой decimal', () async {
    final adapter = FakeAdapter(
      (_) async => jsonResponse(200, _profile(
        latitude: '38.5598000',
        longitude: '68.7870000',
      )),
    );
    final repo = RemoteSpecialistRepository(fakeApi(adapter));

    final profile = await repo.myProfile();

    expect(profile.baseLatitude, closeTo(38.5598, 1e-6));
    expect(profile.baseLongitude, closeTo(68.787, 1e-6));
    expect(adapter.requests.single.path, '/specialist/profile');
  });

  test('PUT /specialist/profile отправляет base_latitude и base_longitude', () async {
    final adapter = FakeAdapter((options) async {
      final body = options.data as Map<String, dynamic>;
      return jsonResponse(200, _profile(
        latitude: body['base_latitude'],
        longitude: body['base_longitude'],
      ));
    });
    final repo = RemoteSpecialistRepository(fakeApi(adapter));

    final saved = await repo.updateProfile(
      baseLatitude: 40.2833,
      baseLongitude: 69.6333,
    );

    final request = adapter.requests.single;
    expect(request.method, 'PUT');
    expect(request.path, '/specialist/profile');
    expect(request.data['base_latitude'], 40.2833);
    expect(request.data['base_longitude'], 69.6333);
    expect(saved.baseLatitude, closeTo(40.2833, 1e-6));
    expect(saved.baseLongitude, closeTo(69.6333, 1e-6));
  });
}
