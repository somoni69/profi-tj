import 'package:dio/dio.dart';

import '../../../../core/network/api_client.dart';
import '../../../../core/utils/json_helpers.dart';
import '../../domain/entities.dart';
import '../../domain/verification_repository.dart';
import '../models/verification_models.dart';

class RemoteVerificationRepository implements VerificationRepository {
  RemoteVerificationRepository(this._api);

  final ApiClient _api;

  @override
  Future<VerificationInfo> status() async {
    final data = await _api.get('/verification/status');
    return jsonItem(data, (json) => VerificationInfoModel.fromJson(json).toEntity());
  }

  @override
  Future<VerificationInfo> submit({
    required String passportPhotoPath,
    required String selfiePhotoPath,
  }) async {
    final form = FormData.fromMap({
      'passport_front': await MultipartFile.fromFile(passportPhotoPath),
      'passport_selfie': await MultipartFile.fromFile(selfiePhotoPath),
    });
    final data = await _api.postMultipart('/verification/passport', form);
    return jsonItem(data, (json) => VerificationInfoModel.fromJson(json).toEntity());
  }
}