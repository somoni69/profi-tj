import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:profi_tj/core/di/injection.dart';
import 'package:profi_tj/core/errors/failures.dart';
import 'package:profi_tj/features/auth/domain/entities.dart';
import 'package:profi_tj/features/auth/presentation/cubit/auth_cubit.dart';
import 'package:profi_tj/features/catalog/domain/catalog_repository.dart';
import 'package:profi_tj/features/specialist/domain/entities.dart';
import 'package:profi_tj/features/specialist/domain/specialist_repository.dart';
import 'package:profi_tj/features/specialist/presentation/cubit/specialist_list_cubit.dart';
import 'package:profi_tj/features/specialist/presentation/master_approval.dart';

import '../helpers/harness.dart';
import '../support/demo/demo_specialist_repository.dart';
import '../support/demo/demo_store.dart';

class _Specialists extends DemoSpecialistRepository {
  _Specialists(super.store);

  ApprovalStatus status = ApprovalStatus.pending;
  Failure? failure;
  Completer<void>? gate;
  int asked = 0;

  @override
  Future<SpecialistProfile> myProfile() async {
    asked++;
    final answer = status;
    await gate?.future;
    if (failure case final failure?) throw failure;
    return (await super.myProfile()).copyWith(approval: answer);
  }
}

void main() {
  late _Specialists repo;

  setUp(() async {
    await setupDemoDependencies();
    await loginDemo();
    getIt.unregister<SpecialistRepository>();
    getIt.registerSingleton<SpecialistRepository>(
      repo = _Specialists(getIt<DemoStore>()),
    );
  });
  tearDown(tearDownDependencies);

  test('пока не узнали и при сбое не запрещаем, статус при сбое цел', () async {
    final approval = MasterApproval.current();
    expect(approval.blocked, isFalse);
    repo.failure = const NetworkFailure();
    await approval.refresh();
    expect(approval.blocked, isFalse);

    repo.failure = null;
    await approval.refresh();
    expect(approval.blocked, isTrue);
    repo.failure = const NetworkFailure();
    await approval.refresh();
    expect(approval.value.status, ApprovalStatus.pending);
  });

  test('одобренного не переспрашиваем, пока сервер не откажет', () async {
    final approval = MasterApproval.current();
    repo.status = ApprovalStatus.approved;
    await approval.refresh();
    await approval.refresh();
    expect(repo.asked, 1);
    expect(approval.blocked, isFalse);

    repo.status = ApprovalStatus.declined;
    await approval.refresh(force: true);
    expect(approval.blocked, isTrue);
  });

  test('одновременные запросы — один; устаревший ответ новое не затирает', () async {
    final approval = MasterApproval.current();
    repo.gate = Completer<void>();
    final both = Future.wait([approval.refresh(), approval.refresh()]);
    expect(repo.asked, 1);
    approval.learn(
      getIt<DemoStore>().ensureMyProfile().copyWith(
        approval: ApprovalStatus.approved,
      ),
    );
    repo.gate!.complete();
    await both;
    expect(approval.blocked, isFalse);
  });

  test('другому мастеру чужой статус не достаётся', () async {
    await MasterApproval.current().refresh();
    expect(MasterApproval.current().blocked, isTrue);
    final session = getIt<DemoStore>().login('+992907654321');
    await getIt<AuthCubit>().onLoggedIn(
      AuthSession(
        token: session.token,
        user: const User(id: 'user-other', activeRole: UserRole.specialist),
        isNewUser: false,
      ),
    );
    expect(MasterApproval.current().blocked, isFalse);
  });

  test('каталог помнит, что мастеров нет нигде, пока их не появится', () async {
    final store = getIt<DemoStore>();
    final all = store.specialists;
    store.specialists = [];
    final cubit = SpecialistListCubit(repo, getIt<CatalogRepository>());
    addTearDown(cubit.close);
    await cubit.load();
    expect(cubit.state.noneAnywhere, isTrue);
    await cubit.applyFilters(cityId: 'city-dushanbe');
    expect(cubit.state.noneAnywhere, isTrue);

    store.specialists = all;
    await cubit.applyFilters();
    expect(cubit.state.noneAnywhere, isFalse);
    // Пустой город при живом каталоге — это уже фильтр.
    await cubit.applyFilters(cityId: 'city-without-masters');
    expect(cubit.state.specialists, isEmpty);
    expect(cubit.state.noneAnywhere, isFalse);
  });
}
