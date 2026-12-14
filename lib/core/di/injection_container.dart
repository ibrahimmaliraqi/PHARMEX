import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:get_it/get_it.dart';
import 'package:pharmex/core/l10n/locale_cubit.dart';
import 'package:pharmex/core/notifications/notification_service.dart';
import 'package:pharmex/core/security/device_identity_service.dart';
import 'package:pharmex/core/theme/theme_cubit.dart';
import 'package:pharmex/data/repositories/app_update_repository_impl.dart';
import 'package:pharmex/data/repositories/auth_repository_impl.dart';
import 'package:pharmex/data/repositories/dashboard_repository_impl.dart';
import 'package:pharmex/data/repositories/inventory_repository_impl.dart';
import 'package:pharmex/data/repositories/medicine_repository_impl.dart';
import 'package:pharmex/data/repositories/notification_repository_impl.dart';
import 'package:pharmex/data/repositories/pharmacy_repository_impl.dart';
import 'package:pharmex/data/repositories/pos_repository_impl.dart';
import 'package:pharmex/data/repositories/subscription_repository_impl.dart';
import 'package:pharmex/domain/repositories/app_update_repository.dart';
import 'package:pharmex/domain/repositories/auth_repository.dart';
import 'package:pharmex/domain/repositories/dashboard_repository.dart';
import 'package:pharmex/domain/repositories/inventory_repository.dart';
import 'package:pharmex/domain/repositories/medicine_repository.dart';
import 'package:pharmex/domain/repositories/notification_repository.dart';
import 'package:pharmex/domain/repositories/pharmacy_repository.dart';
import 'package:pharmex/domain/repositories/pos_repository.dart';
import 'package:pharmex/domain/repositories/subscription_repository.dart';
import 'package:pharmex/presentation/auth/cubit/auth_cubit.dart';
import 'package:pharmex/presentation/dashboard/cubit/dashboard_cubit.dart';
import 'package:pharmex/presentation/inventory/cubit/inventory_cubit.dart';
import 'package:pharmex/presentation/medicines/cubit/medicines_cubit.dart';
import 'package:pharmex/presentation/notifications/cubit/notification_cubit.dart';
import 'package:pharmex/presentation/pos/cubit/pos_cubit.dart';
import 'package:pharmex/presentation/reports/cubit/reports_cubit.dart';
import 'package:pharmex/presentation/subscriptions/cubit/subscription_cubit.dart';
import 'package:pharmex/presentation/update/cubit/app_update_cubit.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

final sl = GetIt.instance;

Future<void> configureDependencies() async {
  if (sl.isRegistered<SharedPreferences>()) {
    return;
  }

  final prefs = await SharedPreferences.getInstance();
  const secureStorage = FlutterSecureStorage(
    aOptions: AndroidOptions(encryptedSharedPreferences: true),
  );
  final supabaseClient = Supabase.instance.client;

  sl
    ..registerSingleton<SharedPreferences>(prefs)
    ..registerSingleton<FlutterSecureStorage>(secureStorage)
    ..registerSingleton<SupabaseClient>(supabaseClient)
    ..registerLazySingleton<DeviceIdentityService>(
      () => DeviceIdentityService(sl<FlutterSecureStorage>()),
    )
    ..registerLazySingleton<AuthRepository>(
      () => AuthRepositoryImpl(sl<SupabaseClient>(), sl<DeviceIdentityService>()),
    )
    ..registerLazySingleton<PharmacyRepository>(
      () => PharmacyRepositoryImpl(sl<SupabaseClient>()),
    )
    ..registerLazySingleton<MedicineRepository>(
      () => MedicineRepositoryImpl(sl<SupabaseClient>()),
    )
    ..registerLazySingleton<InventoryRepository>(
      () => InventoryRepositoryImpl(sl<SupabaseClient>()),
    )
    ..registerLazySingleton<PosRepository>(
      () => PosRepositoryImpl(sl<SupabaseClient>()),
    )
    ..registerLazySingleton<DashboardRepository>(
      () => DashboardRepositoryImpl(sl<SupabaseClient>()),
    )
    ..registerLazySingleton<SubscriptionRepository>(
      () => SubscriptionRepositoryImpl(sl<SupabaseClient>()),
    )
    ..registerLazySingleton<AppUpdateRepository>(
      () => AppUpdateRepositoryImpl(sl<SupabaseClient>()),
    )
    ..registerLazySingleton<LocaleCubit>(() => LocaleCubit(sl<SharedPreferences>()))
    ..registerLazySingleton<ThemeCubit>(() => ThemeCubit(sl<SharedPreferences>()))
    ..registerLazySingleton<AuthCubit>(
      () => AuthCubit(
        sl<AuthRepository>(),
        sl<PharmacyRepository>(),
        sl<SubscriptionRepository>(),
        sl<SharedPreferences>(),
      ),
    )
    ..registerFactory<DashboardCubit>(
      () => DashboardCubit(sl<DashboardRepository>()),
    )
    ..registerFactory<MedicinesCubit>(
      () => MedicinesCubit(sl<MedicineRepository>()),
    )
    ..registerFactory<InventoryCubit>(
      () => InventoryCubit(sl<InventoryRepository>(), sl<MedicineRepository>()),
    )
    ..registerFactory<PosCubit>(
      () => PosCubit(sl<PosRepository>(), sl<MedicineRepository>()),
    )
    ..registerFactory<ReportsCubit>(
      () => ReportsCubit(sl<DashboardRepository>()),
    )
    ..registerFactory<SubscriptionCubit>(
      () => SubscriptionCubit(sl<SubscriptionRepository>()),
    )
    ..registerLazySingleton<AppUpdateCubit>(
      () => AppUpdateCubit(sl<AppUpdateRepository>(), sl<SharedPreferences>()),
    )
    ..registerLazySingleton<NotificationService>(
      () => NotificationService(sl<SharedPreferences>()),
    )
    ..registerLazySingleton<NotificationRepository>(
      () => NotificationRepositoryImpl(sl<NotificationService>()),
    )
    ..registerLazySingleton<NotificationCubit>(
      () => NotificationCubit(sl<NotificationRepository>()),
    );
}
