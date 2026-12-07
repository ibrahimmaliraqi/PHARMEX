import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:mocktail/mocktail.dart';
import 'package:pharmex/core/utils/formatters.dart';
import 'package:pharmex/domain/entities/inventory_entities.dart';
import 'package:pharmex/domain/entities/medicine_entities.dart';
import 'package:pharmex/domain/repositories/inventory_repository.dart';
import 'package:pharmex/domain/repositories/medicine_repository.dart';
import 'package:pharmex/presentation/inventory/cubit/inventory_cubit.dart';
import 'package:pharmex/presentation/medicines/cubit/medicines_cubit.dart';

class MockInventoryRepository extends Mock implements InventoryRepository {}

class MockMedicineRepository extends Mock implements MedicineRepository {}

void main() {
  late MockInventoryRepository invRepo;
  late MockMedicineRepository medRepo;

  setUpAll(() async {
    await initializeDateFormatting('ar');
    await initializeDateFormatting('en');
  });

  setUp(() {
    invRepo = MockInventoryRepository();
    medRepo = MockMedicineRepository();
  });

  test('MedicineBatch expiry helpers accurately classify expired vs near-expiry', () {
    final ref = DateTime(2026, 12, 7);
    final expiredBatch = MedicineBatch(
      id: 'b1',
      pharmacyId: 'p1',
      medicineId: 'm1',
      batchNumber: 'EXP-1',
      quantity: 5,
      purchasePrice: 1000,
      salePrice: 1500,
      expiryDate: DateTime(2026, 12, 1),
    );
    final validBatch = MedicineBatch(
      id: 'b2',
      pharmacyId: 'p1',
      medicineId: 'm1',
      batchNumber: 'VAL-1',
      quantity: 12,
      purchasePrice: 1000,
      salePrice: 1500,
      expiryDate: DateTime(2027, 2, 15),
    );

    expect(expiredBatch.isExpiredAt(ref), isTrue);
    expect(expiredBatch.daysUntilExpiryAt(ref), -6);
    expect(validBatch.isExpiredAt(ref), isFalse);
    expect(validBatch.daysUntilExpiryAt(ref), 70);
  });

  test('AppFormatters formats IQD currency and dates in Arabic and English', () {
    expect(AppFormatters.formatIqd(15000, 'en'), contains('IQD'));
    expect(AppFormatters.formatIqd(15000, 'ar'), contains('د.ع'));
    expect(
      AppFormatters.formatDate(DateTime(2026, 12, 7), 'en'),
      isNotEmpty,
    );
    expect(
      AppFormatters.formatDate(DateTime(2026, 12, 7), 'ar'),
      isNotEmpty,
    );
  });

  test('InventoryCubit supports cross-year expiry date filter (Dec 2026 -> Mar 2027)',
      () async {
    final crossYearBatch = ExpiryBatchItem(
      batchId: 'b-cross',
      medicineId: 'm1',
      medicineName: 'Augmentin 1g',
      activeIngredient: 'Amoxicillin / Clavulanate',
      companyName: 'GSK',
      dosage: '1g',
      dosageForm: 'tablet',
      batchNumber: 'AUG-27',
      quantity: 18,
      purchasePrice: 7000,
      salePrice: 9500,
      expiryDate: DateTime(2027, 2, 20),
      daysUntilExpiry: 75,
      expiryStatus: 'near_expiry',
    );

    when(
      () => invRepo.listExpiryBatches(
        pharmacyId: 'pharm-1',
        mode: 'range',
        startYear: 2026,
        startMonth: 12,
        endYear: 2027,
        endMonth: 3,
      ),
    ).thenAnswer((_) async => [crossYearBatch]);

    final cubit = InventoryCubit(invRepo, medRepo);
    await cubit.loadExpiryBatches(
      'pharm-1',
      mode: 'range',
      startYear: 2026,
      startMonth: 12,
      endYear: 2027,
      endMonth: 3,
    );

    expect(cubit.state.expiryBatches.length, 1);
    expect(cubit.state.expiryBatches.first.batchNumber, 'AUG-27');
    await cubit.close();
  });

  test('MedicinesCubit deletes or archives medicine and refreshes list', () async {
    when(
      () => medRepo.deleteMedicine(
        pharmacyId: 'pharm-1',
        medicineId: 'm1',
      ),
    ).thenAnswer((_) async => (deleted: false, archived: true));
    when(() => medRepo.listMedicines(pharmacyId: 'pharm-1', query: ''))
        .thenAnswer((_) async => const []);

    final cubit = MedicinesCubit(medRepo);
    final res = await cubit.deleteMedicine(
      pharmacyId: 'pharm-1',
      medicineId: 'm1',
    );

    expect(res?.archived, isTrue);
    expect(cubit.state.lastActionMessageCode, 'archived');
    await cubit.close();
  });
}
