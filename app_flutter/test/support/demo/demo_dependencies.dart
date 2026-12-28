import 'package:get_it/get_it.dart';
import 'package:profi_tj/features/auth/domain/auth_repository.dart';
import 'package:profi_tj/features/catalog/domain/catalog_repository.dart';
import 'package:profi_tj/features/chat/domain/chat_repository.dart';
import 'package:profi_tj/features/notifications/domain/notifications_repository.dart';
import 'package:profi_tj/features/orders/domain/orders_repository.dart';
import 'package:profi_tj/features/profile/domain/reports_repository.dart';
import 'package:profi_tj/features/purchases/domain/purchases_repository.dart';
import 'package:profi_tj/features/specialist/domain/specialist_repository.dart';
import 'package:profi_tj/features/verification/domain/verification_repository.dart';

import 'demo_auth_repository.dart';
import 'demo_catalog_repository.dart';
import 'demo_chat_repository.dart';
import 'demo_notifications_repository.dart';
import 'demo_orders_repository.dart';
import 'demo_purchases_repository.dart';
import 'demo_reports_repository.dart';
import 'demo_specialist_repository.dart';
import 'demo_store.dart';
import 'demo_verification_repository.dart';

/// Фейковые репозитории для тестов: в приложении их нет.
void registerDemoRepositories(GetIt getIt) {
  final store = DemoStore();
  getIt.registerSingleton<DemoStore>(store);
  getIt.registerSingleton<AuthRepository>(DemoAuthRepository(store));
  getIt.registerSingleton<CatalogRepository>(DemoCatalogRepository(store));
  getIt.registerSingleton<SpecialistRepository>(DemoSpecialistRepository(store));
  getIt.registerSingleton<OrdersRepository>(DemoOrdersRepository(store));
  getIt.registerSingleton<PurchasesRepository>(DemoPurchasesRepository(store));
  getIt.registerSingleton<ChatRepository>(DemoChatRepository(store));
  getIt.registerSingleton<VerificationRepository>(DemoVerificationRepository(store));
  getIt.registerSingleton<ReportsRepository>(DemoReportsRepository(store));
  getIt.registerSingleton<NotificationsRepository>(DemoNotificationsRepository(store));
}
