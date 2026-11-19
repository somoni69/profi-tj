// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'verification_models.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_VerificationInfoModel _$VerificationInfoModelFromJson(
  Map<String, dynamic> json,
) => _VerificationInfoModel(
  status: json['status'] as String? ?? 'none',
  rejectionReason: json['rejection_reason'] as String?,
);

Map<String, dynamic> _$VerificationInfoModelToJson(
  _VerificationInfoModel instance,
) => <String, dynamic>{
  'status': instance.status,
  'rejection_reason': instance.rejectionReason,
};
