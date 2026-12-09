import 'package:dio/dio.dart';

import '../../../../core/network/api_client.dart';
import '../../../../core/network/paged.dart';
import '../../../../core/utils/json_helpers.dart';
import '../../domain/entities.dart';
import '../../domain/specialist_repository.dart';
import '../models/specialist_models.dart';

class RemoteSpecialistRepository implements SpecialistRepository {
  RemoteSpecialistRepository(this._api);

  final ApiClient _api;

  @override
  Future<Page<SpecialistCard>> list({
    String? categoryId,
    String? cityId,
    String? districtId,
    String? query,
    int page = 1,
  }) async {
    final body = await _api.getBody('/specialists', query: {
      'category_id': ?categoryId,
      'city_id': ?cityId,
      'district_id': ?districtId,
      if (query != null && query.isNotEmpty) 'q': query,
      'page': page,
    });
    final cards = jsonList(body['data']).map((e) => SpecialistCardModel.fromJson(e).toEntity()).toList();
    return pageFrom(cards, body['meta'] as Map<String, dynamic>?);
  }

  @override
  Future<SpecialistProfile> byId(String userId) async {
    final data = await _api.get('/specialists/$userId');
    return SpecialistProfileModel.fromApiJson(jsonMap(data)).toEntity();
  }

  @override
  Future<Page<Review>> reviews(String userId, {int page = 1}) async {
    final body = await _api.getBody(
      '/specialists/$userId/reviews',
      query: {'page': page},
    );
    final items = jsonList(body['data'])
        .map((e) => ReviewModel.fromJson(e).toEntity())
        .toList();
    final meta = body['meta'];
    return pageFrom(
      items,
      meta is Map ? Map<String, dynamic>.from(meta) : null,
    );
  }

  @override
  Future<SpecialistProfile> myProfile() async {
    final data = jsonMap(await _api.get('/specialist/profile'));
    return _withBase(
      SpecialistProfileModel.fromApiJson(data).toEntity(),
      data,
    );
  }

  @override
  Future<SpecialistProfile> updateProfile({
    String? bio,
    int? experienceYears,
    String? cityId,
    int? serviceRadiusKm,
    bool? isAvailable,
    double? baseLatitude,
    double? baseLongitude,
  }) async {
    final data = jsonMap(await _api.put('/specialist/profile', body: {
      'bio': ?bio,
      'experience_years': ?experienceYears,
      'city_id': ?cityId,
      'service_radius_km': ?serviceRadiusKm,
      'is_available': ?isAvailable,
      'base_latitude': ?baseLatitude,
      'base_longitude': ?baseLongitude,
    }));
    return _withBase(
      SpecialistProfileModel.fromApiJson(data).toEntity(),
      data,
    );
  }

  @override
  Future<ServiceItem> addService({
    required String categoryId,
    required double priceFrom,
    required String priceUnit,
    String? comment,
  }) async {
    final data = await _api.post('/specialist/services', body: {
      'category_id': categoryId,
      'price_from_tjs': priceFrom.toStringAsFixed(2),
      'price_unit': priceUnit,
      'comment': ?comment,
    });
    return ServiceItemModel.fromJson(jsonMap(data)).toEntity();
  }

  @override
  Future<void> removeService(String serviceId) async =>
      _api.delete('/specialist/services/$serviceId');

  @override
  Future<List<PortfolioPhoto>> addPortfolio(List<String> photoPaths) async {
    final form = FormData();
    for (final path in photoPaths) {
      form.files.add(MapEntry('photos[]', await MultipartFile.fromFile(path)));
    }
    final data = await _api.postMultipart('/specialist/portfolio', form);
    return jsonList(data).map((e) => PortfolioPhotoModel.fromJson(e).toEntity()).toList();
  }

  @override
  Future<void> removePortfolio(String photoId) async =>
      _api.delete('/specialist/portfolio/$photoId');
}

SpecialistProfile _withBase(SpecialistProfile profile, Map<String, dynamic> json) {
  final latitude = _coord(json['base_latitude']);
  final longitude = _coord(json['base_longitude']);
  if (latitude == null && longitude == null) return profile;
  return profile.copyWith(
    baseLatitude: latitude ?? profile.baseLatitude,
    baseLongitude: longitude ?? profile.baseLongitude,
  );
}

double? _coord(Object? value) {
  if (value is num) return value.toDouble();
  if (value is String) return double.tryParse(value);
  return null;
}