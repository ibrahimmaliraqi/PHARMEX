import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:pharmex/core/error/app_exception.dart';
import 'package:pharmex/domain/entities/medicine_entities.dart';
import 'package:pharmex/domain/entities/pos_entities.dart';
import 'package:pharmex/domain/repositories/medicine_repository.dart';
import 'package:pharmex/domain/repositories/pos_repository.dart';
import 'package:pharmex/presentation/pos/cubit/pos_cubit.dart';

class MockPosRepository extends Mock implements PosRepository {}

class MockMedicineRepository extends Mock implements MedicineRepository {}

void main() {
  late MockPosRepository posRepo;
  late MockMedicineRepository medRepo;

  const medA = Medicine(
    id: 'med-a',
    pharmacyId: 'pharm-1',
    barcode: '628100001',
    name: 'Amoxicillin 500mg',
    activeIngredient: 'Amoxicillin',
    companyName: 'Julphar',
    dosage: '500mg',
    dosageForm: 'capsule',
    purchasePrice: 3000,
    salePrice: 5000,
    lowStockThreshold: 10,
    isActive: true,
    availableStock: 2,
  );

  const medB = Medicine(
    id: 'med-b',
    pharmacyId: 'pharm-1',
    barcode: '628100002',
    name: 'Panadol Extra',
    activeIngredient: 'Paracetamol',
    companyName: 'GSK',
    dosage: '500mg',
    dosageForm: 'tablet',
    purchasePrice: 2000,
    salePrice: 3500,
    lowStockThreshold: 10,
    isActive: true,
    availableStock: 10,
  );

  setUp(() {
    posRepo = MockPosRepository();
    medRepo = MockMedicineRepository();
  });

  test('PosCubit manages multi-item cart, prevents exceeding stock, clamps discount, and completes sale',
      () async {
    final cubit = PosCubit(posRepo, medRepo);

    expect(cubit.addToCart(medA), isTrue);
    expect(cubit.addToCart(medA), isTrue);
    // 3rd unit exceeds availableStock = 2
    expect(cubit.addToCart(medA), isFalse);
    expect(cubit.state.error, isA<InsufficientStockException>());

    expect(cubit.addToCart(medB), isTrue);
    expect(cubit.state.totalItemCount, 3);
    expect(cubit.state.subtotal, 13500); // 2*5000 + 1*3500

    cubit.setDiscount(50000);
    expect(cubit.state.discountAmount, 13500); // clamped to subtotal
    cubit.setDiscount(1500);
    expect(cubit.state.finalTotal, 12000);

    final completedSale = SaleRecord(
      id: 'sale-1',
      pharmacyId: 'pharm-1',
      invoiceNumber: 'INV-2026-00001',
      cashierUserId: 'user-1',
      subtotal: 13500,
      discountAmount: 1500,
      totalAmount: 12000,
      paymentMethod: 'cash',
      status: 'completed',
      createdAt: DateTime(2026, 12, 7),
      items: [
        SaleItemRecord(
          id: 'si-1',
          saleId: 'sale-1',
          medicineId: 'med-a',
          batchId: 'batch-1',
          medicineName: 'Amoxicillin 500mg',
          batchNumber: 'B01',
          expiryDate: DateTime(2027, 2, 1),
          quantity: 2,
          unitPrice: 5000,
          costPrice: 3000,
          lineTotal: 10000,
        ),
      ],
    );

    when(
      () => posRepo.createSale(
        pharmacyId: 'pharm-1',
        items: cubit.state.cart,
        discountAmount: 1500,
        paymentMethod: 'cash',
        customerName: '',
        notes: '',
      ),
    ).thenAnswer((_) async => completedSale);

    when(() => medRepo.listMedicines(pharmacyId: 'pharm-1', query: ''))
        .thenAnswer((_) async => [medB]);

    final res = await cubit.completeSale('pharm-1');
    expect(res?.invoiceNumber, 'INV-2026-00001');
    expect(cubit.state.cart, isEmpty);
    expect(cubit.state.discountAmount, 0);
    expect(cubit.state.selectedSale?.items.first.batchNumber, 'B01');

    await cubit.close();
  });

  test('PosCubit addByBarcode looks up medicine and adds to cart', () async {
    when(
      () => medRepo.findByBarcode(
        pharmacyId: 'pharm-1',
        barcode: '628100002',
      ),
    ).thenAnswer((_) async => medB);

    final cubit = PosCubit(posRepo, medRepo);
    final found = await cubit.addByBarcode(
      pharmacyId: 'pharm-1',
      barcode: '628100002',
    );

    expect(found?.id, 'med-b');
    expect(cubit.state.quantityInCart('med-b'), 1);
    await cubit.close();
  });
}
