import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:mocktail/mocktail.dart';
import 'package:pharmex/app.dart';
import 'package:pharmex/domain/entities/pos_entities.dart';
import 'package:pharmex/domain/repositories/auth_repository.dart';

import '../helpers/test_fakes.dart';

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
    registerFallbackValue(<CartItem>[]);
  });

  testWidgets('Full PHARMEX user flow: Onboarding -> Login -> Dashboard -> POS -> Cart -> Settings AR/EN',
      (tester) async {
    final harness = await TestHarness.create(authenticated: false);
    await harness.authCubit.initialize();

    when(
      () => harness.authRepo.signIn(
        email: 'sara@pharmex.iq',
        password: 'password123',
      ),
    ).thenAnswer(
      (_) async => AuthSessionBundle(
        profile: TestFixtures.profile,
        pharmacy: TestFixtures.pharmacy,
        boundDevice: TestFixtures.device,
      ),
    );

    when(
      () => harness.posRepo.createSale(
        pharmacyId: 'pharm-1',
        items: any(named: 'items'),
        discountAmount: any(named: 'discountAmount'),
        paymentMethod: any(named: 'paymentMethod'),
        customerName: any(named: 'customerName'),
        notes: any(named: 'notes'),
      ),
    ).thenAnswer((_) async => TestFixtures.sampleSale);

    // Desktop viewport to test split POS + persistent Sidebar
    tester.view.physicalSize = const Size(1280, 820);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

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

    // 1. Skip Onboarding
    await tester.tap(find.text('تخطي'));
    await tester.pumpAndSettle();

    // 2. Sign In
    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'sara@pharmex.iq');
    await tester.enterText(fields.at(1), 'password123');
    await tester.tap(find.text('تسجيل الدخول'));
    await tester.pumpAndSettle();

    // 3. Lands on Dashboard showing real pharmacy name & stats
    expect(find.text('صيدلية النور المركزية'), findsWidgets);
    expect(find.text('لوحة تحكم الصيدلية'), findsOneWidget);

    // 4. Navigate to POS via Sidebar
    await tester.tap(find.text('نقطة البيع').first);
    await tester.pumpAndSettle();
    expect(find.text('Amoxicillin 500mg'), findsOneWidget);

    // 5. Add Amoxicillin to Cart and complete sale
    await tester.tap(find.byIcon(Icons.add_shopping_cart_rounded).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('إتمام البيع'));
    await tester.pumpAndSettle();

    // 6. Invoice Details opens showing INV-2026-00001 and allocated FEFO batch
    expect(find.text('تفاصيل الفاتورة'), findsOneWidget);
    expect(find.text('رقم الفاتورة: INV-2026-00001'), findsOneWidget);
    expect(find.textContaining('AMX-2027-02'), findsOneWidget);

    // 7. Go back and toggle language instantly via TopBar EN button
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    await tester.tap(find.text('EN'));
    await tester.pumpAndSettle();

    expect(find.text('Point of Sale (POS)'), findsOneWidget);
    expect(
      tester.widget<Directionality>(find.byType(Directionality).first).textDirection,
      TextDirection.ltr,
    );
  });
}
