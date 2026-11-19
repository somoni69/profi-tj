import 'package:equatable/equatable.dart';

enum VerificationStatus { none, pending, approved, rejected }

VerificationStatus verificationStatusFromApi(String value) => switch (value) {
      'pending' => VerificationStatus.pending,
      'approved' => VerificationStatus.approved,
      'rejected' => VerificationStatus.rejected,
      _ => VerificationStatus.none,
    };

class VerificationInfo extends Equatable {
  const VerificationInfo({
    this.status = VerificationStatus.none,
    this.rejectionReason,
  });

  final VerificationStatus status;
  final String? rejectionReason;

  @override
  List<Object?> get props => [status, rejectionReason];
}