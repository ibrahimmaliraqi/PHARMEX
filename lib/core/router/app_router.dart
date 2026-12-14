import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:pharmex/core/router/app_routes.dart';
import 'package:pharmex/core/widgets/app_shell_scaffold.dart';
import 'package:pharmex/domain/entities/subscription_entities.dart';
import 'package:pharmex/presentation/auth/cubit/auth_cubit.dart';
import 'package:pharmex/presentation/auth/cubit/auth_state.dart';
import 'package:pharmex/presentation/auth/pages/device_blocked_page.dart';
import 'package:pharmex/presentation/auth/pages/forgot_password_page.dart';
import 'package:pharmex/presentation/auth/pages/login_page.dart';
import 'package:pharmex/presentation/auth/pages/onboarding_page.dart';
import 'package:pharmex/presentation/auth/pages/pharmacy_setup_page.dart';
import 'package:pharmex/presentation/auth/pages/register_page.dart';
import 'package:pharmex/presentation/auth/pages/reset_password_page.dart';
import 'package:pharmex/presentation/auth/pages/splash_page.dart';
import 'package:pharmex/presentation/dashboard/pages/dashboard_page.dart';
import 'package:pharmex/presentation/inventory/pages/expiry_management_page.dart';
import 'package:pharmex/presentation/inventory/pages/inventory_page.dart';
import 'package:pharmex/presentation/medicines/pages/barcode_scanner_page.dart';
import 'package:pharmex/presentation/medicines/pages/medicine_batches_page.dart';
import 'package:pharmex/presentation/medicines/pages/medicine_details_page.dart';
import 'package:pharmex/presentation/medicines/pages/medicine_form_page.dart';
import 'package:pharmex/presentation/medicines/pages/medicines_list_page.dart';
import 'package:pharmex/presentation/pos/pages/cart_page.dart';
import 'package:pharmex/presentation/pos/pages/invoice_details_page.dart';
import 'package:pharmex/presentation/pos/pages/pos_page.dart';
import 'package:pharmex/presentation/pos/pages/sales_history_page.dart';
import 'package:pharmex/presentation/profile/pages/settings_page.dart';
import 'package:pharmex/presentation/profile/pages/user_profile_page.dart';
import 'package:pharmex/presentation/reports/pages/reports_page.dart';
import 'package:pharmex/presentation/subscriptions/pages/checkout_page.dart';
import 'package:pharmex/presentation/subscriptions/pages/payment_status_page.dart';
import 'package:pharmex/presentation/subscriptions/pages/subscription_plans_page.dart';

class _GoRouterRefreshStream extends ChangeNotifier {
  _GoRouterRefreshStream(Stream<dynamic> stream) {
    _subscription = stream.asBroadcastStream().listen((_) => notifyListeners());
  }

  late final StreamSubscription<dynamic> _subscription;

  @override
  void dispose() {
    _subscription.cancel();
    super.dispose();
  }
}

class AppRouter {
  AppRouter(this._authCubit);

  final AuthCubit _authCubit;
  final _rootNavigatorKey = GlobalKey<NavigatorState>();
  final _shellNavigatorKey = GlobalKey<NavigatorState>();

  late final GoRouter router = GoRouter(
    navigatorKey: _rootNavigatorKey,
    initialLocation: AppRoutes.splash,
    refreshListenable: _GoRouterRefreshStream(_authCubit.stream),
    redirect: (context, state) {
      final authState = _authCubit.state;
      final loc = state.matchedLocation;

      const publicAuthRoutes = {
        AppRoutes.login,
        AppRoutes.register,
        AppRoutes.forgotPassword,
      };

      switch (authState.status) {
        case AuthStatus.initial:
        case AuthStatus.loading:
          return loc == AppRoutes.splash ? null : AppRoutes.splash;

        case AuthStatus.needsOnboarding:
          return loc == AppRoutes.onboarding ? null : AppRoutes.onboarding;

        case AuthStatus.unauthenticated:
        case AuthStatus.emailVerificationPending:
          if (publicAuthRoutes.contains(loc)) return null;
          return AppRoutes.login;

        case AuthStatus.passwordRecovery:
          return loc == AppRoutes.resetPassword
              ? null
              : AppRoutes.resetPassword;

        case AuthStatus.deviceBlocked:
          return loc == AppRoutes.deviceBlocked
              ? null
              : AppRoutes.deviceBlocked;

        case AuthStatus.needsPharmacySetup:
          return loc == AppRoutes.pharmacySetup
              ? null
              : AppRoutes.pharmacySetup;

        case AuthStatus.authenticated:
          final isEditSetup = loc == AppRoutes.pharmacySetup &&
              state.uri.queryParameters['edit'] == 'true';
          if (isEditSetup) return null;

          if (loc == AppRoutes.splash ||
              loc == AppRoutes.onboarding ||
              loc == AppRoutes.deviceBlocked ||
              loc == AppRoutes.pharmacySetup ||
              loc == AppRoutes.resetPassword ||
              publicAuthRoutes.contains(loc)) {
            return AppRoutes.dashboard;
          }
          return null;
      }
    },
    routes: [
      GoRoute(
        path: AppRoutes.splash,
        builder: (_, _) => const SplashPage(),
      ),
      GoRoute(
        path: AppRoutes.onboarding,
        builder: (_, _) => const OnboardingPage(),
      ),
      GoRoute(
        path: AppRoutes.login,
        builder: (_, _) => const LoginPage(),
      ),
      GoRoute(
        path: AppRoutes.register,
        builder: (_, _) => const RegisterPage(),
      ),
      GoRoute(
        path: AppRoutes.forgotPassword,
        builder: (_, _) => const ForgotPasswordPage(),
      ),
      GoRoute(
        path: AppRoutes.resetPassword,
        builder: (_, _) => const ResetPasswordPage(),
      ),
      GoRoute(
        path: AppRoutes.deviceBlocked,
        builder: (_, _) => const DeviceBlockedPage(),
      ),
      GoRoute(
        path: AppRoutes.pharmacySetup,
        builder: (_, state) => PharmacySetupPage(
          isEditing: state.uri.queryParameters['edit'] == 'true',
        ),
      ),
      ShellRoute(
        navigatorKey: _shellNavigatorKey,
        builder: (context, state, child) => AppShellScaffold(
          currentLocation: state.matchedLocation,
          child: child,
        ),
        routes: [
          GoRoute(
            path: AppRoutes.dashboard,
            builder: (_, _) => const DashboardPage(),
          ),
          GoRoute(
            path: AppRoutes.medicines,
            builder: (_, _) => const MedicinesListPage(),
          ),
          GoRoute(
            path: AppRoutes.inventory,
            builder: (_, _) => const InventoryPage(),
          ),
          GoRoute(
            path: AppRoutes.expiry,
            builder: (_, _) => const ExpiryManagementPage(),
          ),
          GoRoute(
            path: AppRoutes.pos,
            builder: (_, _) => const PosPage(),
          ),
          GoRoute(
            path: AppRoutes.salesHistory,
            builder: (_, _) => const SalesHistoryPage(),
          ),
          GoRoute(
            path: AppRoutes.reports,
            builder: (_, _) => const ReportsPage(),
          ),
          GoRoute(
            path: AppRoutes.subscriptions,
            builder: (_, _) => const SubscriptionPlansPage(),
          ),
          GoRoute(
            path: AppRoutes.profile,
            builder: (_, _) => const UserProfilePage(),
          ),
          GoRoute(
            path: AppRoutes.settings,
            builder: (_, _) => const SettingsPage(),
          ),
        ],
      ),
      GoRoute(
        parentNavigatorKey: _rootNavigatorKey,
        path: AppRoutes.addMedicine,
        builder: (_, _) => const MedicineFormPage(),
      ),
      GoRoute(
        parentNavigatorKey: _rootNavigatorKey,
        path: AppRoutes.scanner,
        builder: (_, _) => const BarcodeScannerPage(),
      ),
      GoRoute(
        parentNavigatorKey: _rootNavigatorKey,
        path: '/medicines/:id',
        builder: (_, state) => MedicineDetailsPage(
          medicineId: state.pathParameters['id']!,
        ),
      ),
      GoRoute(
        parentNavigatorKey: _rootNavigatorKey,
        path: '/medicines/:id/edit',
        builder: (_, state) => MedicineFormPage(
          medicineId: state.pathParameters['id']!,
        ),
      ),
      GoRoute(
        parentNavigatorKey: _rootNavigatorKey,
        path: '/medicines/:id/batches',
        builder: (_, state) => MedicineBatchesPage(
          medicineId: state.pathParameters['id']!,
        ),
      ),
      GoRoute(
        parentNavigatorKey: _rootNavigatorKey,
        path: AppRoutes.cart,
        builder: (_, _) => const CartPage(),
      ),
      GoRoute(
        parentNavigatorKey: _rootNavigatorKey,
        path: '/sales/:id',
        builder: (_, state) => InvoiceDetailsPage(
          saleId: state.pathParameters['id']!,
        ),
      ),
      GoRoute(
        parentNavigatorKey: _rootNavigatorKey,
        path: AppRoutes.checkout,
        builder: (_, state) => CheckoutPage(
          plan: state.extra is SubscriptionPlan
              ? state.extra as SubscriptionPlan
              : null,
        ),
      ),
      GoRoute(
        parentNavigatorKey: _rootNavigatorKey,
        path: AppRoutes.paymentStatus,
        builder: (_, state) => PaymentStatusPage(
          initialPayment: state.extra is PaymentRecord
              ? state.extra as PaymentRecord
              : null,
          referenceId: state.uri.queryParameters['referenceId'],
        ),
      ),
    ],
  );
}
