import 'package:mocktail/mocktail.dart';
import 'package:pharmex/core/l10n/locale_cubit.dart';
import 'package:pharmex/core/theme/theme_cubit.dart';
import 'package:pharmex/domain/entities/auth_entities.dart';
import 'package:pharmex/domain/entities/dashboard_entities.dart';
import 'package:pharmex/domain/entities/inventory_entities.dart';
import 'package:pharmex/domain/entities/medicine_entities.dart';
import 'package:pharmex/domain/entities/pos_entities.dart';
import 'package:pharmex/domain/entities/subscription_entities.dart';
import 'package:pharmex/domain/repositories/auth_repository.dart';
import 'package:pharmex/domain/repositories/dashboard_repository.dart';
import 'package:pharmex/domain/repositories/inventory_repository.dart';
import 'package:pharmex/domain/repositories/medicine_repository.dart';
import 'package:pharmex/domain/repositories/pharmacy_repository.dart';
import 'package:pharmex/domain/repositories/pos_repository.dart';
import 'package:pharmex/domain/repositories/subscription_repository.dart';
import 'package:pharmex/presentation/auth/cubit/auth_cubit.dart';
import 'package:pharmex/presentation/dashboard/cubit/dashboard_cubit.dart';
import 'package:pharmex/presentation/inventory/cubit/inventory_cubit.dart';
import 'package:pharmex/presentation/medicines/cubit/medicines_cubit.dart';
import 'package:pharmex/presentation/pos/cubit/pos_cubit.dart';
import 'package:pharmex/presentation/reports/cubit/reports_cubit.dart';
import 'package:pharmex/presentation/subscriptions/cubit/subscription_cubit.dart';
import 'package:shared_preferences/shared_preferences.dart';

class MockAuthRepository extends Mock implements AuthRepository {}

class MockPharmacyRepository extends Mock implements PharmacyRepository {}

class MockMedicineRepository extends Mock implements MedicineRepository {}

class MockInventoryRepository extends Mock implements InventoryRepository {}

class MockPosRepository extends Mock implements PosRepository {}

class MockDashboardRepository extends Mock implements DashboardRepository {}

class MockSubscriptionRepository extends Mock
    implements SubscriptionRepository {}

class TestFixtures {
  static const profile = UserProfile(
    id: 'user-1',
    fullName: 'د. سارة محمد',
    email: 'sara@pharmex.iq',
    phone: '07701234567',
    preferredLocale: 'ar',
    defaultPharmacyId: 'pharm-1',
  );

  static const pharmacy = Pharmacy(
    id: 'pharm-1',
    ownerUserId: 'user-1',
    name: 'صيدلية النور المركزية',
    licenseNumber: 'IRQ-9012',
    phone: '07701234567',
    address: 'شارع المنصور',
    city: 'بغداد',
    currencyCode: 'IQD',
    nearExpiryDays: 90,
  );

  static final device = BoundDeviceInfo(
    id: 'dev-1',
    deviceId: 'device-12345678',
    deviceName: 'Pixel 8 Pro',
    platform: 'android',
    status: 'active',
    lastVerifiedAt: DateTime(2026, 12, 7, 14, 0),
  );

  static final activeSubscription = PharmacySubscription(
    hasSubscription: true,
    isActive: true,
    status: 'active',
    remainingDays: 28,
    id: 'sub-1',
    planId: 'plan-m',
    planCode: 'monthly',
    planNameAr: 'الخطة الشهرية',
    planNameEn: 'Monthly Plan',
    paymentId: 'pay-1',
    startsAt: DateTime(2026, 12, 5),
    expiresAt: DateTime(2027, 1, 4),
  );

  static const plans = [
    SubscriptionPlan(
      id: 'plan-m',
      code: 'monthly',
      nameAr: 'الخطة الشهرية',
      nameEn: 'Monthly Plan',
      descriptionAr: 'وصول كامل لمدة 30 يوماً',
      descriptionEn: 'Full access for 30 days',
      priceIqd: 15000,
      durationDays: 30,
      currency: 'IQD',
      featuresAr: ['إدارة الأدوية', 'نقطة البيع السريعة'],
      featuresEn: ['Medicines management', 'Fast POS'],
      isPopular: false,
    ),
    SubscriptionPlan(
      id: 'plan-y',
      code: 'yearly',
      nameAr: 'الخطة السنوية',
      nameEn: 'Yearly Plan',
      descriptionAr: 'توفير شهرين لمدة 365 يوماً',
      descriptionEn: 'Save two months for 365 days',
      priceIqd: 150000,
      durationDays: 365,
      currency: 'IQD',
      featuresAr: ['كل ميزات الشهرية', 'توفير سنوي'],
      featuresEn: ['Everything in monthly', 'Annual savings'],
      isPopular: true,
    ),
  ];

  static final medicines = [
    Medicine(
      id: 'med-1',
      pharmacyId: 'pharm-1',
      barcode: '628100001',
      name: 'Amoxicillin 500mg',
      activeIngredient: 'Amoxicillin Trihydrate',
      companyName: 'Julphar',
      dosage: '500 mg',
      dosageForm: 'capsule',
      purchasePrice: 3500,
      salePrice: 5000,
      lowStockThreshold: 10,
      isActive: true,
      availableStock: 24,
      nearestExpiryDate: DateTime(2027, 2, 15),
    ),
    Medicine(
      id: 'med-2',
      pharmacyId: 'pharm-1',
      barcode: '628100002',
      name: 'بنادول إكسترا',
      activeIngredient: 'Paracetamol + Caffeine',
      companyName: 'GSK',
      dosage: '500 mg',
      dosageForm: 'tablet',
      purchasePrice: 2000,
      salePrice: 3500,
      lowStockThreshold: 10,
      isActive: true,
      availableStock: 40,
      nearestExpiryDate: DateTime(2027, 6, 1),
    ),
  ];

  static final batches = [
    MedicineBatch(
      id: 'batch-1',
      pharmacyId: 'pharm-1',
      medicineId: 'med-1',
      batchNumber: 'AMX-2027-02',
      quantity: 24,
      purchasePrice: 3500,
      salePrice: 5000,
      expiryDate: DateTime(2027, 2, 15),
    ),
  ];

  static final movements = [
    InventoryMovement(
      id: 'mov-1',
      pharmacyId: 'pharm-1',
      medicineId: 'med-1',
      batchId: 'batch-1',
      movementType: 'receive',
      quantity: 24,
      quantityDelta: 24,
      balanceAfter: 24,
      createdAt: DateTime(2026, 12, 7, 10, 0),
      medicineName: 'Amoxicillin 500mg',
      batchNumber: 'AMX-2027-02',
      notes: 'Initial batch',
    ),
  ];

  static final expiryItems = [
    ExpiryBatchItem(
      batchId: 'batch-1',
      medicineId: 'med-1',
      medicineName: 'Amoxicillin 500mg',
      activeIngredient: 'Amoxicillin Trihydrate',
      companyName: 'Julphar',
      dosage: '500 mg',
      dosageForm: 'capsule',
      batchNumber: 'AMX-2027-02',
      quantity: 24,
      purchasePrice: 3500,
      salePrice: 5000,
      expiryDate: DateTime(2027, 2, 15),
      daysUntilExpiry: 70,
      expiryStatus: 'near_expiry',
    ),
  ];

  static final sampleSale = SaleRecord(
    id: 'sale-1',
    pharmacyId: 'pharm-1',
    invoiceNumber: 'INV-2026-00001',
    cashierUserId: 'user-1',
    customerName: 'أحمد كريم',
    subtotal: 10000,
    discountAmount: 1000,
    totalAmount: 9000,
    paymentMethod: 'cash',
    status: 'completed',
    createdAt: DateTime(2026, 12, 7, 13, 30),
    items: [
      SaleItemRecord(
        id: 'si-1',
        saleId: 'sale-1',
        medicineId: 'med-1',
        batchId: 'batch-1',
        medicineName: 'Amoxicillin 500mg',
        batchNumber: 'AMX-2027-02',
        expiryDate: DateTime(2027, 2, 15),
        quantity: 2,
        unitPrice: 5000,
        costPrice: 3500,
        lineTotal: 10000,
      ),
    ],
  );

  static final dashboardMetrics = DashboardMetrics(
    totalMedicines: 2,
    totalAvailableStock: 64,
    expiredBatchesCount: 0,
    expiredMedicinesCount: 0,
    expiredUnits: 0,
    nearExpiryBatchesCount: 1,
    nearExpiryMedicinesCount: 1,
    nearExpiryUnits: 24,
    todaySales: 45000,
    weeklySales: 210000,
    monthlySales: 850000,
    rangeSales: 850000,
    totalInvoices: 18,
    rangeInvoices: 18,
    rangeEstimatedProfit: 240000,
    rangeDiscount: 5000,
    nearExpiryDays: 90,
    bestSellingMedicines: const [
      BestSellingMedicine(
        medicineId: 'med-1',
        medicineName: 'Amoxicillin 500mg',
        totalUnitsSold: 12,
        totalRevenue: 60000,
      ),
    ],
    salesSeries: [
      SalesSeriesPoint(
        day: DateTime(2026, 12, 5),
        totalSales: 25000,
        invoiceCount: 2,
      ),
      SalesSeriesPoint(
        day: DateTime(2026, 12, 6),
        totalSales: 40000,
        invoiceCount: 3,
      ),
      SalesSeriesPoint(
        day: DateTime(2026, 12, 7),
        totalSales: 45000,
        invoiceCount: 4,
      ),
    ],
    recentSales: [sampleSale],
    lowStockMedicines: const [
      LowStockMedicine(
        medicineId: 'med-1',
        medicineName: 'Amoxicillin 500mg',
        lowStockThreshold: 30,
        availableStock: 24,
      ),
    ],
    paymentBreakdown: const [
      PaymentBreakdownItem(
        paymentMethod: 'cash',
        invoiceCount: 15,
        totalAmount: 750000,
      ),
      PaymentBreakdownItem(
        paymentMethod: 'card',
        invoiceCount: 3,
        totalAmount: 100000,
      ),
    ],
    movementSummary: const [
      MovementSummaryItem(
        movementType: 'receive',
        eventCount: 2,
        totalUnits: 64,
      ),
    ],
    inventoryValuation: const InventoryValuation(
      activeCostValue: 164000,
      activeRetailValue: 260000,
      expiredCostValue: 0,
    ),
  );

  static final paymentRecord = PaymentRecord(
    id: 'pay-1',
    pharmacyId: 'pharm-1',
    subscriptionPlanId: 'plan-y',
    referenceId: 'PHX-pharm1-999',
    waylTransactionId: 'tx_wayl_001',
    amount: 150000,
    currency: 'IQD',
    status: 'pending',
    paymentUrl: 'https://checkout.thewayl.com/payment/action?id=test',
    waylEnv: 'test',
    createdAt: DateTime(2026, 12, 7, 12, 0),
  );
}

class TestHarness {
  TestHarness._({
    required this.prefs,
    required this.authRepo,
    required this.pharmacyRepo,
    required this.medRepo,
    required this.invRepo,
    required this.posRepo,
    required this.dashRepo,
    required this.subRepo,
    required this.localeCubit,
    required this.themeCubit,
    required this.authCubit,
    required this.dashboardCubit,
    required this.medicinesCubit,
    required this.inventoryCubit,
    required this.posCubit,
    required this.reportsCubit,
    required this.subscriptionCubit,
  });

  final SharedPreferences prefs;
  final MockAuthRepository authRepo;
  final MockPharmacyRepository pharmacyRepo;
  final MockMedicineRepository medRepo;
  final MockInventoryRepository invRepo;
  final MockPosRepository posRepo;
  final MockDashboardRepository dashRepo;
  final MockSubscriptionRepository subRepo;

  final LocaleCubit localeCubit;
  final ThemeCubit themeCubit;
  final AuthCubit authCubit;
  final DashboardCubit dashboardCubit;
  final MedicinesCubit medicinesCubit;
  final InventoryCubit inventoryCubit;
  final PosCubit posCubit;
  final ReportsCubit reportsCubit;
  final SubscriptionCubit subscriptionCubit;

  static Future<TestHarness> create({
    Map<String, Object> initialPrefs = const {},
    bool authenticated = true,
  }) async {
    SharedPreferences.setMockInitialValues(initialPrefs);
    final prefs = await SharedPreferences.getInstance();

    final authRepo = MockAuthRepository();
    when(() => authRepo.onPasswordRecovery)
        .thenAnswer((_) => const Stream.empty());
    final pharmacyRepo = MockPharmacyRepository();
    final medRepo = MockMedicineRepository();
    final invRepo = MockInventoryRepository();
    final posRepo = MockPosRepository();
    final dashRepo = MockDashboardRepository();
    final subRepo = MockSubscriptionRepository();

    when(() => authRepo.restoreSession()).thenAnswer(
      (_) async => authenticated
          ? AuthSessionBundle(
              profile: TestFixtures.profile,
              pharmacy: TestFixtures.pharmacy,
              boundDevice: TestFixtures.device,
            )
          : null,
    );
    when(() => authRepo.signOut()).thenAnswer((_) async {});
    when(
      () => authRepo.updateProfile(
        fullName: any(named: 'fullName'),
        phone: any(named: 'phone'),
        preferredLocale: any(named: 'preferredLocale'),
      ),
    ).thenAnswer((_) async => TestFixtures.profile);

    when(() => subRepo.getCurrentSubscription('pharm-1'))
        .thenAnswer((_) async => TestFixtures.activeSubscription);
    when(() => subRepo.listPlans())
        .thenAnswer((_) async => TestFixtures.plans);
    when(() => subRepo.listSubscriptionHistory('pharm-1'))
        .thenAnswer((_) async => [TestFixtures.activeSubscription]);
    when(() => subRepo.listPayments('pharm-1'))
        .thenAnswer((_) async => [TestFixtures.paymentRecord]);
    when(
      () => subRepo.createWaylPayment(
        pharmacyId: any(named: 'pharmacyId'),
        planId: any(named: 'planId'),
        redirectionUrl: any(named: 'redirectionUrl'),
      ),
    ).thenAnswer((_) async => TestFixtures.paymentRecord);
    when(
      () => subRepo.verifyWaylPayment(referenceId: any(named: 'referenceId')),
    ).thenAnswer((_) async => TestFixtures.paymentRecord);

    when(
      () => dashRepo.getDashboardMetrics(
        pharmacyId: any(named: 'pharmacyId'),
        startDate: any(named: 'startDate'),
        endDate: any(named: 'endDate'),
      ),
    ).thenAnswer((_) async => TestFixtures.dashboardMetrics);
    when(
      () => dashRepo.getReportsSummary(
        pharmacyId: any(named: 'pharmacyId'),
        startDate: any(named: 'startDate'),
        endDate: any(named: 'endDate'),
      ),
    ).thenAnswer((_) async => TestFixtures.dashboardMetrics);

    when(
      () => medRepo.listMedicines(
        pharmacyId: any(named: 'pharmacyId'),
        query: any(named: 'query'),
      ),
    ).thenAnswer((_) async => TestFixtures.medicines);
    when(
      () => medRepo.getMedicineById(
        pharmacyId: any(named: 'pharmacyId'),
        medicineId: any(named: 'medicineId'),
      ),
    ).thenAnswer((_) async => TestFixtures.medicines.first);
    when(
      () => medRepo.listBatches(
        pharmacyId: any(named: 'pharmacyId'),
        medicineId: any(named: 'medicineId'),
      ),
    ).thenAnswer((_) async => TestFixtures.batches);

    when(
      () => invRepo.listMovements(
        pharmacyId: any(named: 'pharmacyId'),
        medicineId: any(named: 'medicineId'),
        limit: any(named: 'limit'),
      ),
    ).thenAnswer((_) async => TestFixtures.movements);
    when(
      () => invRepo.listExpiryBatches(
        pharmacyId: any(named: 'pharmacyId'),
        mode: any(named: 'mode'),
        startYear: any(named: 'startYear'),
        startMonth: any(named: 'startMonth'),
        endYear: any(named: 'endYear'),
        endMonth: any(named: 'endMonth'),
      ),
    ).thenAnswer((_) async => TestFixtures.expiryItems);

    when(
      () => posRepo.listSales(
        pharmacyId: any(named: 'pharmacyId'),
        query: any(named: 'query'),
        limit: any(named: 'limit'),
      ),
    ).thenAnswer((_) async => [TestFixtures.sampleSale]);
    when(
      () => posRepo.getSaleById(
        pharmacyId: any(named: 'pharmacyId'),
        saleId: any(named: 'saleId'),
      ),
    ).thenAnswer((_) async => TestFixtures.sampleSale);

    final localeCubit = LocaleCubit(prefs);
    final themeCubit = ThemeCubit(prefs);
    final authCubit = AuthCubit(authRepo, pharmacyRepo, subRepo, prefs);
    if (authenticated) {
      await authCubit.initialize();
    }

    return TestHarness._(
      prefs: prefs,
      authRepo: authRepo,
      pharmacyRepo: pharmacyRepo,
      medRepo: medRepo,
      invRepo: invRepo,
      posRepo: posRepo,
      dashRepo: dashRepo,
      subRepo: subRepo,
      localeCubit: localeCubit,
      themeCubit: themeCubit,
      authCubit: authCubit,
      dashboardCubit: DashboardCubit(dashRepo),
      medicinesCubit: MedicinesCubit(medRepo),
      inventoryCubit: InventoryCubit(invRepo, medRepo),
      posCubit: PosCubit(posRepo, medRepo),
      reportsCubit: ReportsCubit(dashRepo),
      subscriptionCubit: SubscriptionCubit(subRepo),
    );
  }
}
