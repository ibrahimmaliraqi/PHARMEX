import 'package:pharmex/domain/entities/subscription_entities.dart';

abstract class SubscriptionRepository {
  Future<List<SubscriptionPlan>> listPlans();

  Future<PharmacySubscription> getCurrentSubscription(String pharmacyId);

  Future<List<PharmacySubscription>> listSubscriptionHistory(String pharmacyId);

  Future<List<PaymentRecord>> listPayments(String pharmacyId);

  Future<PaymentRecord> createWaylPayment({
    required String pharmacyId,
    required String planId,
    String? redirectionUrl,
  });

  Future<PaymentRecord> verifyWaylPayment({
    required String referenceId,
  });
}
