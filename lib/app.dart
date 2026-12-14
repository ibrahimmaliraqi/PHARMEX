import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:pharmex/core/di/injection_container.dart';
import 'package:pharmex/core/l10n/locale_cubit.dart';
import 'package:pharmex/core/router/app_router.dart';
import 'package:pharmex/core/theme/app_theme.dart';
import 'package:pharmex/core/theme/theme_cubit.dart';
import 'package:pharmex/l10n/app_localizations.dart';
import 'package:pharmex/presentation/auth/cubit/auth_cubit.dart';
import 'package:pharmex/presentation/dashboard/cubit/dashboard_cubit.dart';
import 'package:pharmex/presentation/inventory/cubit/inventory_cubit.dart';
import 'package:pharmex/presentation/medicines/cubit/medicines_cubit.dart';
import 'package:pharmex/presentation/notifications/cubit/notification_cubit.dart';
import 'package:pharmex/presentation/pos/cubit/pos_cubit.dart';
import 'package:pharmex/presentation/reports/cubit/reports_cubit.dart';
import 'package:pharmex/presentation/subscriptions/cubit/subscription_cubit.dart';
import 'package:pharmex/presentation/update/cubit/app_update_cubit.dart';
import 'package:pharmex/presentation/update/widgets/app_update_gate.dart';

class PharmexApp extends StatefulWidget {
  const PharmexApp({
    super.key,
    this.authCubitOverride,
    this.localeCubitOverride,
    this.themeCubitOverride,
    this.dashboardCubitOverride,
    this.medicinesCubitOverride,
    this.inventoryCubitOverride,
    this.posCubitOverride,
    this.reportsCubitOverride,
    this.subscriptionCubitOverride,
    this.appUpdateCubitOverride,
    this.notificationCubitOverride,
    this.skipInitialAuthCheck = false,
  });

  final AuthCubit? authCubitOverride;
  final LocaleCubit? localeCubitOverride;
  final ThemeCubit? themeCubitOverride;
  final DashboardCubit? dashboardCubitOverride;
  final MedicinesCubit? medicinesCubitOverride;
  final InventoryCubit? inventoryCubitOverride;
  final PosCubit? posCubitOverride;
  final ReportsCubit? reportsCubitOverride;
  final SubscriptionCubit? subscriptionCubitOverride;
  final AppUpdateCubit? appUpdateCubitOverride;
  final NotificationCubit? notificationCubitOverride;
  final bool skipInitialAuthCheck;

  @override
  State<PharmexApp> createState() => _PharmexAppState();
}

class _PharmexAppState extends State<PharmexApp> {
  late final AuthCubit _authCubit;
  late final AppUpdateCubit? _appUpdateCubit;
  late final NotificationCubit? _notificationCubit;
  late final AppRouter _appRouter;

  @override
  void initState() {
    super.initState();
    _authCubit = widget.authCubitOverride ?? sl<AuthCubit>();
    _appUpdateCubit = widget.appUpdateCubitOverride ??
        (sl.isRegistered<AppUpdateCubit>() ? sl<AppUpdateCubit>() : null);
    _notificationCubit = widget.notificationCubitOverride ??
        (sl.isRegistered<NotificationCubit>()
            ? sl<NotificationCubit>()
            : null);
    _appRouter = AppRouter(_authCubit);
    _notificationCubit?.attachNavigator((route) => _appRouter.router.go(route));
    if (!widget.skipInitialAuthCheck) {
      _authCubit.initialize();
      _notificationCubit?.initialize();
    }
  }

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider<AuthCubit>.value(value: _authCubit),
        BlocProvider<LocaleCubit>.value(
          value: widget.localeCubitOverride ?? sl<LocaleCubit>(),
        ),
        BlocProvider<ThemeCubit>.value(
          value: widget.themeCubitOverride ?? sl<ThemeCubit>(),
        ),
        BlocProvider<DashboardCubit>(
          create: (_) => widget.dashboardCubitOverride ?? sl<DashboardCubit>(),
        ),
        BlocProvider<MedicinesCubit>(
          create: (_) => widget.medicinesCubitOverride ?? sl<MedicinesCubit>(),
        ),
        BlocProvider<InventoryCubit>(
          create: (_) => widget.inventoryCubitOverride ?? sl<InventoryCubit>(),
        ),
        BlocProvider<PosCubit>(
          create: (_) => widget.posCubitOverride ?? sl<PosCubit>(),
        ),
        BlocProvider<ReportsCubit>(
          create: (_) => widget.reportsCubitOverride ?? sl<ReportsCubit>(),
        ),
        BlocProvider<SubscriptionCubit>(
          create: (_) =>
              widget.subscriptionCubitOverride ?? sl<SubscriptionCubit>(),
        ),
        if (_appUpdateCubit != null)
          BlocProvider<AppUpdateCubit>.value(value: _appUpdateCubit),
        if (_notificationCubit != null)
          BlocProvider<NotificationCubit>.value(value: _notificationCubit),
      ],
      child: BlocBuilder<LocaleCubit, Locale>(
        builder: (context, locale) {
          return BlocBuilder<ThemeCubit, ThemeMode>(
            builder: (context, themeMode) {
              return MaterialApp.router(
                title: 'PHARMEX',
                debugShowCheckedModeBanner: false,
                locale: locale,
                supportedLocales: AppLocalizations.supportedLocales,
                localizationsDelegates: AppLocalizations.localizationsDelegates,
                theme: AppTheme.light(locale.languageCode),
                darkTheme: AppTheme.dark(locale.languageCode),
                themeMode: themeMode,
                routerConfig: _appRouter.router,
                builder: (context, child) {
                  final content = child ?? const SizedBox.shrink();
                  if (_appUpdateCubit == null) return content;
                  return AppUpdateGate(child: content);
                },
              );
            },
          );
        },
      ),
    );
  }
}
