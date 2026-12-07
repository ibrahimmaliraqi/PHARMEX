import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:pharmex/core/constants/app_constants.dart';
import 'package:pharmex/core/l10n/locale_cubit.dart';
import 'package:pharmex/core/theme/app_theme.dart';
import 'package:pharmex/core/theme/theme_cubit.dart';
import 'package:pharmex/l10n/app_localizations.dart';
import 'package:pharmex/presentation/auth/cubit/auth_cubit.dart';
import 'package:pharmex/presentation/auth/pages/device_blocked_page.dart';
import 'package:pharmex/presentation/auth/pages/forgot_password_page.dart';
import 'package:pharmex/presentation/auth/pages/login_page.dart';
import 'package:pharmex/presentation/auth/pages/onboarding_page.dart';
import 'package:pharmex/presentation/auth/pages/pharmacy_setup_page.dart';
import 'package:pharmex/presentation/auth/pages/register_page.dart';
import 'package:pharmex/presentation/auth/pages/splash_page.dart';
import 'package:pharmex/presentation/dashboard/cubit/dashboard_cubit.dart';
import 'package:pharmex/presentation/dashboard/pages/dashboard_page.dart';
import 'package:pharmex/presentation/inventory/cubit/inventory_cubit.dart';
import 'package:pharmex/presentation/inventory/pages/expiry_management_page.dart';
import 'package:pharmex/presentation/inventory/pages/inventory_page.dart';
import 'package:pharmex/presentation/medicines/cubit/medicines_cubit.dart';
import 'package:pharmex/presentation/medicines/pages/medicine_batches_page.dart';
import 'package:pharmex/presentation/medicines/pages/medicine_details_page.dart';
import 'package:pharmex/presentation/medicines/pages/medicine_form_page.dart';
import 'package:pharmex/presentation/medicines/pages/medicines_list_page.dart';
import 'package:pharmex/presentation/pos/cubit/pos_cubit.dart';
import 'package:pharmex/presentation/pos/pages/cart_page.dart';
import 'package:pharmex/presentation/pos/pages/invoice_details_page.dart';
import 'package:pharmex/presentation/pos/pages/pos_page.dart';
import 'package:pharmex/presentation/pos/pages/sales_history_page.dart';
import 'package:pharmex/presentation/profile/pages/settings_page.dart';
import 'package:pharmex/presentation/profile/pages/user_profile_page.dart';
import 'package:pharmex/presentation/reports/cubit/reports_cubit.dart';
import 'package:pharmex/presentation/reports/pages/reports_page.dart';
import 'package:pharmex/presentation/subscriptions/cubit/subscription_cubit.dart';
import 'package:pharmex/presentation/subscriptions/pages/checkout_page.dart';
import 'package:pharmex/presentation/subscriptions/pages/payment_status_page.dart';
import 'package:pharmex/presentation/subscriptions/pages/subscription_plans_page.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/test_fakes.dart';

Future<void> _pumpScreen(
  WidgetTester tester, {
  required TestHarness harness,
  required Widget child,
  required String localeCode,
  required Size size,
  bool settle = true,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);

  await harness.localeCubit.setLocale(localeCode);

  await tester.pumpWidget(
    MultiBlocProvider(
      providers: [
        BlocProvider<AuthCubit>.value(value: harness.authCubit),
        BlocProvider<LocaleCubit>.value(value: harness.localeCubit),
        BlocProvider<ThemeCubit>.value(value: harness.themeCubit),
        BlocProvider<DashboardCubit>.value(value: harness.dashboardCubit),
        BlocProvider<MedicinesCubit>.value(value: harness.medicinesCubit),
        BlocProvider<InventoryCubit>.value(value: harness.inventoryCubit),
        BlocProvider<PosCubit>.value(value: harness.posCubit),
        BlocProvider<ReportsCubit>.value(value: harness.reportsCubit),
        BlocProvider<SubscriptionCubit>.value(value: harness.subscriptionCubit),
      ],
      child: MaterialApp(
        locale: Locale(localeCode),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        theme: AppTheme.light(localeCode),
        home: Scaffold(body: child),
      ),
    ),
  );
  if (settle) {
    await tester.pumpAndSettle();
  } else {
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));
  }
}

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  test('LocaleCubit defaults to Arabic, persists selection, and restores on restart',
      () async {
    SharedPreferences.setMockInitialValues({});
    final prefs1 = await SharedPreferences.getInstance();
    final cubit1 = LocaleCubit(prefs1);
    expect(cubit1.state.languageCode, 'ar');

    await cubit1.setLocale('en');
    expect(cubit1.state.languageCode, 'en');
    expect(prefs1.getString(AppConstants.prefLocaleKey), 'en');
    await cubit1.close();

    // Simulate app restart reading persisted preference
    final cubit2 = LocaleCubit(prefs1);
    expect(cubit2.state.languageCode, 'en');
    await cubit2.close();
  });

  testWidgets('SettingsPage immediately switches Arabic RTL <-> English LTR without logout',
      (tester) async {
    final harness = await TestHarness.create(
      initialPrefs: {AppConstants.prefOnboardingSeenKey: true},
    );

    tester.view.physicalSize = const Size(412, 915);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(
      MultiBlocProvider(
        providers: [
          BlocProvider<AuthCubit>.value(value: harness.authCubit),
          BlocProvider<LocaleCubit>.value(value: harness.localeCubit),
          BlocProvider<ThemeCubit>.value(value: harness.themeCubit),
        ],
        child: BlocBuilder<LocaleCubit, Locale>(
          builder: (context, locale) => MaterialApp(
            locale: locale,
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            theme: AppTheme.light(locale.languageCode),
            home: const Scaffold(body: SettingsPage()),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('الإعدادات'), findsOneWidget);
    expect(
      tester.widget<Directionality>(find.byType(Directionality).first).textDirection,
      TextDirection.rtl,
    );

    await tester.tap(find.text('English (الإنجليزية)'));
    await tester.pumpAndSettle();

    expect(find.text('Settings'), findsOneWidget);
    expect(
      tester.widget<Directionality>(find.byType(Directionality).first).textDirection,
      TextDirection.ltr,
    );
  });

  testWidgets('All PHARMEX screens render cleanly without overflow in Arabic RTL & English LTR across mobile & desktop',
      (tester) async {
    final screenBuilders = <(String, Widget Function(), bool)>[
      (
        'SplashPage',
        () => const SplashPage(),
        false,
      ),
      ('OnboardingPage', () => const OnboardingPage(), true),
      ('LoginPage', () => const LoginPage(), true),
      ('RegisterPage', () => const RegisterPage(), true),
      ('ForgotPasswordPage', () => const ForgotPasswordPage(), true),
      ('PharmacySetupPage', () => const PharmacySetupPage(), true),
      ('DeviceBlockedPage', () => const DeviceBlockedPage(), true),
      ('DashboardPage', () => const DashboardPage(), true),
      ('MedicinesListPage', () => const MedicinesListPage(), true),
      ('MedicineFormPage', () => const MedicineFormPage(), true),
      (
        'MedicineDetailsPage',
        () => const MedicineDetailsPage(medicineId: 'med-1'),
        true,
      ),
      (
        'MedicineBatchesPage',
        () => const MedicineBatchesPage(medicineId: 'med-1'),
        true,
      ),
      ('InventoryPage', () => const InventoryPage(), true),
      ('ExpiryManagementPage', () => const ExpiryManagementPage(), true),
      ('PosPage', () => const PosPage(), true),
      ('CartPage', () => const CartPage(), true),
      (
        'InvoiceDetailsPage',
        () => const InvoiceDetailsPage(saleId: 'sale-1'),
        true,
      ),
      ('SalesHistoryPage', () => const SalesHistoryPage(), true),
      ('ReportsPage', () => const ReportsPage(), true),
      ('SubscriptionPlansPage', () => const SubscriptionPlansPage(), true),
      (
        'CheckoutPage',
        () => CheckoutPage(plan: TestFixtures.plans.last),
        true,
      ),
      (
        'PaymentStatusPage',
        () => PaymentStatusPage(initialPayment: TestFixtures.paymentRecord),
        true,
      ),
      ('UserProfilePage', () => const UserProfilePage(), true),
      ('SettingsPage', () => const SettingsPage(), true),
    ];

    final viewports = [
      const Size(390, 844), // Mobile
      const Size(1280, 800), // Desktop / Web
    ];

    final allFailures = <String>[];
    for (final localeCode in ['ar', 'en']) {
      for (final size in viewports) {
        for (final (name, builder, settle) in screenBuilders) {
          final harness = await TestHarness.create(
            initialPrefs: {AppConstants.prefOnboardingSeenKey: true},
          );
          final originalOnError = FlutterError.onError;
          final errors = <FlutterErrorDetails>[];
          FlutterError.onError = (details) {
            errors.add(details);
          };

          try {
            await _pumpScreen(
              tester,
              harness: harness,
              child: builder(),
              localeCode: localeCode,
              size: size,
              settle: settle,
            );
          } finally {
            FlutterError.onError = originalOnError;
          }

          if (errors.isNotEmpty) {
            allFailures.add(
              '$name [$localeCode ${size.width.toInt()}x${size.height.toInt()}]: ${errors.map((e) => e.exceptionAsString()).join(' | ')}',
            );
          }
        }
      }
    }

    expect(allFailures, isEmpty, reason: allFailures.join('\n\n'));
  });
}
