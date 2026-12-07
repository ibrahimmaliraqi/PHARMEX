import 'package:equatable/equatable.dart';

class SubscriptionPlan extends Equatable {
  const SubscriptionPlan({
    required this.id,
    required this.code,
    required this.nameAr,
    required this.nameEn,
    required this.descriptionAr,
    required this.descriptionEn,
    required this.priceIqd,
    required this.durationDays,
    required this.currency,
    required this.featuresAr,
    required this.featuresEn,
    required this.isPopular,
  });

  final String id;
  final String code;
  final String nameAr;
  final String nameEn;
  final String descriptionAr;
  final String descriptionEn;
  final double priceIqd;
  final int durationDays;
  final String currency;
  final List<String> featuresAr;
  final List<String> featuresEn;
  final bool isPopular;

  String localizedName(String localeCode) =>
      localeCode == 'ar' ? nameAr : nameEn;

  String localizedDescription(String localeCode) =>
      localeCode == 'ar' ? descriptionAr : descriptionEn;

  List<String> localizedFeatures(String localeCode) =>
      localeCode == 'ar' ? featuresAr : featuresEn;

  factory SubscriptionPlan.fromJson(Map<String, dynamic> json) {
    return SubscriptionPlan(
      id: json['id'].toString(),
      code: (json['code'] ?? '').toString(),
      nameAr: (json['name_ar'] ?? '').toString(),
      nameEn: (json['name_en'] ?? '').toString(),
      descriptionAr: (json['description_ar'] ?? '').toString(),
      descriptionEn: (json['description_en'] ?? '').toString(),
      priceIqd: (json['price_iqd'] as num?)?.toDouble() ?? 0,
      durationDays: (json['duration_days'] as num?)?.toInt() ?? 30,
      currency: (json['currency'] ?? 'IQD').toString(),
      featuresAr: (json['features_ar'] as List?)
              ?.map((e) => e.toString())
              .toList() ??
          const [],
      featuresEn: (json['features_en'] as List?)
              ?.map((e) => e.toString())
              .toList() ??
          const [],
      isPopular: json['is_popular'] as bool? ?? false,
    );
  }

  @override
  List<Object?> get props => [
        id,
        code,
        nameAr,
        nameEn,
        priceIqd,
        durationDays,
        currency,
        isPopular,
      ];
}

class PharmacySubscription extends Equatable {
  const PharmacySubscription({
    required this.hasSubscription,
    required this.isActive,
    required this.status,
    required this.remainingDays,
    this.id,
    this.planId,
    this.planCode,
    this.planNameAr,
    this.planNameEn,
    this.paymentId,
    this.startsAt,
    this.expiresAt,
  });

  const PharmacySubscription.none()
      : hasSubscription = false,
        isActive = false,
        status = 'none',
        remainingDays = 0,
        id = null,
        planId = null,
        planCode = null,
        planNameAr = null,
        planNameEn = null,
        paymentId = null,
        startsAt = null,
        expiresAt = null;

  final bool hasSubscription;
  final bool isActive;
  final String status;
  final int remainingDays;
  final String? id;
  final String? planId;
  final String? planCode;
  final String? planNameAr;
  final String? planNameEn;
  final String? paymentId;
  final DateTime? startsAt;
  final DateTime? expiresAt;

  String localizedPlanName(String localeCode) =>
      (localeCode == 'ar' ? planNameAr : planNameEn) ?? '';

  factory PharmacySubscription.fromStatusJson(Map<String, dynamic> json) {
    return PharmacySubscription(
      hasSubscription: json['has_subscription'] as bool? ?? false,
      isActive: json['is_active'] as bool? ?? false,
      status: (json['status'] ?? 'none').toString(),
      remainingDays: (json['remaining_days'] as num?)?.toInt() ?? 0,
      id: json['id']?.toString(),
      planId: json['plan_id']?.toString(),
      planCode: json['plan_code']?.toString(),
      planNameAr: json['plan_name_ar']?.toString(),
      planNameEn: json['plan_name_en']?.toString(),
      paymentId: json['payment_id']?.toString(),
      startsAt: json['starts_at'] != null
          ? DateTime.tryParse(json['starts_at'].toString())
          : null,
      expiresAt: json['expires_at'] != null
          ? DateTime.tryParse(json['expires_at'].toString())
          : null,
    );
  }

  factory PharmacySubscription.fromHistoryJson(Map<String, dynamic> json) {
    final plan = json['subscription_plans'];
    final expiresAt = DateTime.parse(json['expires_at'].toString());
    final status = (json['status'] ?? 'expired').toString();
    final active = status == 'active' && expiresAt.isAfter(DateTime.now());
    final remaining = active
        ? expiresAt.difference(DateTime.now()).inDays.clamp(1, 3650)
        : 0;
    return PharmacySubscription(
      hasSubscription: true,
      isActive: active,
      status: status,
      remainingDays: remaining,
      id: json['id']?.toString(),
      planId: json['plan_id']?.toString(),
      planCode:
          plan is Map<String, dynamic> ? plan['code']?.toString() : null,
      planNameAr:
          plan is Map<String, dynamic> ? plan['name_ar']?.toString() : null,
      planNameEn:
          plan is Map<String, dynamic> ? plan['name_en']?.toString() : null,
      paymentId: json['payment_id']?.toString(),
      startsAt: json['starts_at'] != null
          ? DateTime.tryParse(json['starts_at'].toString())
          : null,
      expiresAt: expiresAt,
    );
  }

  @override
  List<Object?> get props => [
        hasSubscription,
        isActive,
        status,
        remainingDays,
        id,
        planId,
        planCode,
        startsAt,
        expiresAt,
      ];
}

class PaymentRecord extends Equatable {
  const PaymentRecord({
    required this.id,
    required this.pharmacyId,
    required this.subscriptionPlanId,
    required this.referenceId,
    required this.amount,
    required this.currency,
    required this.status,
    required this.waylEnv,
    required this.createdAt,
    this.waylTransactionId,
    this.waylRawStatus,
    this.paymentUrl,
    this.paidAt,
  });

  final String id;
  final String pharmacyId;
  final String subscriptionPlanId;
  final String referenceId;
  final String? waylTransactionId;
  final double amount;
  final String currency;
  final String status;
  final String? waylRawStatus;
  final String? paymentUrl;
  final String waylEnv;
  final DateTime createdAt;
  final DateTime? paidAt;

  factory PaymentRecord.fromJson(Map<String, dynamic> json) {
    return PaymentRecord(
      id: json['id'].toString(),
      pharmacyId: json['pharmacy_id'].toString(),
      subscriptionPlanId: json['subscription_plan_id'].toString(),
      referenceId: (json['reference_id'] ?? '').toString(),
      waylTransactionId: json['wayl_transaction_id']?.toString(),
      amount: (json['amount'] as num?)?.toDouble() ?? 0,
      currency: (json['currency'] ?? 'IQD').toString(),
      status: (json['status'] ?? 'pending').toString(),
      waylRawStatus: json['wayl_raw_status']?.toString(),
      paymentUrl: json['payment_url']?.toString(),
      waylEnv: (json['wayl_env'] ?? 'test').toString(),
      createdAt: DateTime.parse(json['created_at'].toString()),
      paidAt: json['paid_at'] != null
          ? DateTime.tryParse(json['paid_at'].toString())
          : null,
    );
  }

  @override
  List<Object?> get props => [
        id,
        pharmacyId,
        subscriptionPlanId,
        referenceId,
        waylTransactionId,
        amount,
        currency,
        status,
        waylRawStatus,
        paymentUrl,
        waylEnv,
        createdAt,
        paidAt,
      ];
}
