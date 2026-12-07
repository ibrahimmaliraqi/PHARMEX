import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:pharmex/domain/entities/subscription_entities.dart';
import 'package:pharmex/domain/repositories/subscription_repository.dart';
import 'package:pharmex/presentation/subscriptions/cubit/subscription_cubit.dart';

class MockSubscriptionRepository extends Mock
    implements SubscriptionRepository {}

void main() {
  late MockSubscriptionRepository repo;

  const monthlyPlan = SubscriptionPlan(
    id: 'plan-m',
    code: 'monthly',
    nameAr: 'الخطة الشهرية',
    nameEn: 'Monthly Plan',
    descriptionAr: 'شهري',
    descriptionEn: 'Monthly',
    priceIqd: 15000,
    durationDays: 30,
    currency: 'IQD',
    featuresAr: ['ميزة 1'],
    featuresEn: ['Feature 1'],
    isPopular: false,
  );

  const yearlyPlan = SubscriptionPlan(
    id: 'plan-y',
    code: 'yearly',
    nameAr: 'الخطة السنوية',
    nameEn: 'Yearly Plan',
    descriptionAr: 'سنوي',
    descriptionEn: 'Yearly',
    priceIqd: 150000,
    durationDays: 365,
    currency: 'IQD',
    featuresAr: ['ميزة 1'],
    featuresEn: ['Feature 1'],
    isPopular: true,
  );

  setUp(() {
    repo = MockSubscriptionRepository();
  });

  test('SubscriptionCubit loads DB plans, creates Wayl payment, and verifies activation',
      () async {
    final pendingPayment = PaymentRecord(
      id: 'pay-1',
      pharmacyId: 'pharm-1',
      subscriptionPlanId: 'plan-y',
      referenceId: 'PHX-12345',
      amount: 150000,
      currency: 'IQD',
      status: 'pending',
      paymentUrl: 'https://checkout.thewayl.com/payment/action?id=123',
      waylEnv: 'test',
      createdAt: DateTime(2026, 12, 7),
    );

    final paidPayment = PaymentRecord(
      id: 'pay-1',
      pharmacyId: 'pharm-1',
      subscriptionPlanId: 'plan-y',
      referenceId: 'PHX-12345',
      waylTransactionId: 'wayl_tx_1',
      amount: 150000,
      currency: 'IQD',
      status: 'paid',
      waylRawStatus: 'Complete',
      waylEnv: 'test',
      createdAt: DateTime(2026, 12, 7),
      paidAt: DateTime(2026, 12, 7, 15, 0),
    );

    final activeSub = PharmacySubscription(
      hasSubscription: true,
      isActive: true,
      status: 'active',
      remainingDays: 365,
      id: 'sub-1',
      planId: 'plan-y',
      planCode: 'yearly',
      planNameAr: 'الخطة السنوية',
      planNameEn: 'Yearly Plan',
      paymentId: 'pay-1',
      startsAt: DateTime(2026, 12, 7),
      expiresAt: DateTime(2027, 12, 7),
    );

    when(() => repo.listPlans())
        .thenAnswer((_) async => [monthlyPlan, yearlyPlan]);
    when(() => repo.getCurrentSubscription('pharm-1'))
        .thenAnswer((_) async => const PharmacySubscription.none());
    when(() => repo.listSubscriptionHistory('pharm-1'))
        .thenAnswer((_) async => const []);
    when(() => repo.listPayments('pharm-1'))
        .thenAnswer((_) async => const []);

    final cubit = SubscriptionCubit(repo);
    await cubit.loadWorkspace('pharm-1');

    expect(cubit.state.plans.length, 2);
    expect(cubit.state.currentSubscription.isActive, isFalse);

    when(
      () => repo.createWaylPayment(
        pharmacyId: 'pharm-1',
        planId: 'plan-y',
      ),
    ).thenAnswer((_) async => pendingPayment);
    when(() => repo.listPayments('pharm-1'))
        .thenAnswer((_) async => [pendingPayment]);

    final created = await cubit.startWaylCheckout(
      pharmacyId: 'pharm-1',
      planId: 'plan-y',
    );
    expect(created?.status, 'pending');
    expect(created?.amount, 150000);

    when(() => repo.verifyWaylPayment(referenceId: 'PHX-12345'))
        .thenAnswer((_) async => paidPayment);
    when(() => repo.getCurrentSubscription('pharm-1'))
        .thenAnswer((_) async => activeSub);
    when(() => repo.listSubscriptionHistory('pharm-1'))
        .thenAnswer((_) async => [activeSub]);
    when(() => repo.listPayments('pharm-1'))
        .thenAnswer((_) async => [paidPayment]);

    final verified = await cubit.verifyPayment(
      pharmacyId: 'pharm-1',
      referenceId: 'PHX-12345',
    );
    expect(verified?.status, 'paid');
    expect(cubit.state.currentSubscription.isActive, isTrue);
    expect(cubit.state.currentSubscription.remainingDays, 365);

    await cubit.close();
  });
}
