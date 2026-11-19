import 'package:freezed_annotation/freezed_annotation.dart';

import '../../domain/entities.dart';

part 'verification_models.freezed.dart';
part 'verification_models.g.dart';

@freezed
abstract class VerificationInfoModel with _$VerificationInfoModel {
  const factory VerificationInfoModel({
    @Default('none') String status,
    String? rejectionReason,
  }) = _VerificationInfoModel;

  factory VerificationInfoModel.fromJson(Map<String, dynamic> json) =>
      _$VerificationInfoModelFromJson(json);
}

extension VerificationInfoModelX on VerificationInfoModel {
  VerificationInfo toEntity() => VerificationInfo(
        status: verificationStatusFromApi(status),
        rejectionReason: rejectionReason,
      );
}