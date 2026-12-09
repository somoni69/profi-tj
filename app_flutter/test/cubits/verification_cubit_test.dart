import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:profi_tj/core/di/injection.dart';
import 'package:profi_tj/core/errors/failures.dart';
import 'package:profi_tj/features/verification/domain/entities.dart';
import 'package:profi_tj/features/verification/domain/verification_repository.dart';
import 'package:profi_tj/features/verification/presentation/cubit/verification_cubit.dart';

import '../helpers/harness.dart';

class MockVerificationRepository extends Mock implements VerificationRepository {}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    await setupDemoDependencies();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
      const MethodChannel('plugins.flutter.io/path_provider'),
      (call) async => Directory.systemTemp.path,
    );
  });
  tearDown(tearDownDependencies);

  group('VerificationCubit (demo)', () {
    test('начальный статус none', () async {
      await loginDemo();
      final cubit = VerificationCubit(getIt<VerificationRepository>());
      addTearDown(cubit.close);
      await cubit.load();
      expect(cubit.state.info.status, VerificationStatus.none);
    });

    test('без двух фото submit → ValidationFailure', () async {
      final cubit = VerificationCubit(getIt<VerificationRepository>());
      addTearDown(cubit.close);
      await cubit.submit();
      expect(cubit.state.error, isA<ValidationFailure>());
      expect(cubit.state.submitted, isFalse);
    });

    test('после отправки стирается только фото из временной папки', () async {
      await loginDemo();
      final temp = Directory.systemTemp;
      final inside = File('${temp.path}/profi_kyc_test.jpg');
      await inside.writeAsString('passport');
      final outsideDir = await Directory.systemTemp.createTemp('profi_outside');
      final outside = File('${outsideDir.path}/secret.jpg');
      await outside.writeAsString('secret');
      addTearDown(() async {
        if (await outside.exists()) await outside.delete();
        if (await outsideDir.exists()) await outsideDir.delete();
      });

      final cubit = VerificationCubit(getIt<VerificationRepository>());
      addTearDown(cubit.close);
      cubit.setPassport(inside.path);
      cubit.setSelfie('${temp.path}/nested/../secret.jpg');
      await cubit.submit();

      expect(inside.existsSync(), isFalse);
      expect(outside.existsSync(), isTrue);
    });

    test('паспорт + селфи → pending', () async {
      await loginDemo();
      final cubit = VerificationCubit(getIt<VerificationRepository>());
      addTearDown(cubit.close);
      cubit.setPassport('/tmp/passport.jpg');
      cubit.setSelfie('/tmp/selfie.jpg');
      expect(cubit.state.canSubmit, isTrue);
      await cubit.submit();
      expect(cubit.state.submitted, isTrue);
      expect(cubit.state.info.status, VerificationStatus.pending);
    });
  });

  group('VerificationCubit (mocktail)', () {
    test('rejected с причиной отображается', () async {
      final repo = MockVerificationRepository();
      when(repo.status).thenAnswer(
        (_) async => const VerificationInfo(
          status: VerificationStatus.rejected,
          rejectionReason: 'Фото паспорта нечитаемое',
        ),
      );
      final cubit = VerificationCubit(repo);
      addTearDown(cubit.close);
      await cubit.load();
      expect(cubit.state.info.status, VerificationStatus.rejected);
      expect(cubit.state.info.rejectionReason, 'Фото паспорта нечитаемое');
    });

    test('approved → повторная загрузка не требуется', () async {
      final repo = MockVerificationRepository();
      when(repo.status)
          .thenAnswer((_) async => const VerificationInfo(status: VerificationStatus.approved));
      final cubit = VerificationCubit(repo);
      addTearDown(cubit.close);
      await cubit.load();
      expect(cubit.state.info.status, VerificationStatus.approved);
      expect(cubit.state.error, isNull);
    });
  });
}