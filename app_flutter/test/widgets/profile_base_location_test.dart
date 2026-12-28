import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import '../support/demo/demo_store.dart';
import 'package:profi_tj/core/di/injection.dart';
import 'package:profi_tj/features/auth/domain/entities.dart';
import 'package:profi_tj/features/auth/presentation/cubit/auth_cubit.dart';
import 'package:profi_tj/features/specialist/presentation/pages/profile_edit_page.dart';

import '../helpers/harness.dart';

void main() {
  tearDown(tearDownDependencies);

  testWidgets('точка выезда видна и уходит в анкету вместе с сохранением', (
    tester,
  ) async {
    await setupDemoDependencies();
    await loginDemo();
    await getIt<AuthCubit>().switchRole(UserRole.specialist);

    tester.view.physicalSize = const Size(800, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(wrapWithGlass(const ProfileEditPage()));
    await tester.pumpAndSettle();

    // Человеку — место словами, серверу — координаты.
    expect(find.text('Центр города: Душанбе'), findsOneWidget);
    expect(find.textContaining('38.5'), findsNothing);

    await tester.tap(find.byKey(const Key('profile_save_button')));
    await tester.pumpAndSettle();

    final profile = getIt<DemoStore>().mySpecialistProfile;
    expect(profile?.baseLatitude, closeTo(38.5598, 1e-4));
    expect(profile?.baseLongitude, closeTo(68.787, 1e-4));
  });

  testWidgets('пустая цена услуги не закрывает диалог', (tester) async {
    await setupDemoDependencies();
    await loginDemo();
    await getIt<AuthCubit>().switchRole(UserRole.specialist);
    tester.view.physicalSize = const Size(800, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(wrapWithGlass(const ProfileEditPage()));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('add_service_button')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('service_add_confirm')));
    await tester.pump();

    expect(find.byKey(const Key('service_price_field')), findsOneWidget);
    expect(find.text('Укажите цену цифрами, больше нуля'), findsOneWidget);

    await tester.enterText(find.byKey(const Key('service_price_field')), '50');
    await tester.tap(find.byKey(const Key('service_add_confirm')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('service_price_field')), findsNothing);
  });
}
