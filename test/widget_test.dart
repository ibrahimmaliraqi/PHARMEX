import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:pharmex/app.dart';
import 'package:pharmex/core/constants/app_constants.dart';
import 'helpers/test_fakes.dart';

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  testWidgets('PHARMEX starts with Arabic RTL by default and transitions through onboarding',
      (tester) async {
    final harness = await TestHarness.create(authenticated: false);
    await harness.authCubit.initialize();

    await tester.pumpWidget(
      PharmexApp(
        authCubitOverride: harness.authCubit,
        localeCubitOverride: harness.localeCubit,
        themeCubitOverride: harness.themeCubit,
        dashboardCubitOverride: harness.dashboardCubit,
        medicinesCubitOverride: harness.medicinesCubit,
        inventoryCubitOverride: harness.inventoryCubit,
        posCubitOverride: harness.posCubit,
        reportsCubitOverride: harness.reportsCubit,
        subscriptionCubitOverride: harness.subscriptionCubit,
        skipInitialAuthCheck: true,
      ),
    );
    await tester.pumpAndSettle();

    // Default language for new users must be Arabic with RTL directionality
    expect(harness.localeCubit.state.languageCode, AppConstants.defaultLocaleCode);
    final dirWidget = tester.widget<Directionality>(
      find.byType(Directionality).first,
    );
    expect(dirWidget.textDirection, TextDirection.rtl);
    expect(find.text('تخطي'), findsOneWidget);

    // Skip onboarding -> Login screen in Arabic
    await tester.tap(find.text('تخطي'));
    await tester.pumpAndSettle();
    expect(find.text('تسجيل الدخول'), findsOneWidget);

    // Switch language directly on login screen -> English LTR immediately
    await tester.tap(find.text('English'));
    await tester.pumpAndSettle();
    expect(find.text('Sign In'), findsOneWidget);
    final ltrDir = tester.widget<Directionality>(
      find.byType(Directionality).first,
    );
    expect(ltrDir.textDirection, TextDirection.ltr);
  });
}
