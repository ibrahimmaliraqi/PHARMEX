import 'package:pharmex/core/config/app_config.dart';
import 'package:pharmex/core/error/error_mapper.dart';
import 'package:pharmex/domain/entities/subscription_entities.dart';
import 'package:pharmex/domain/repositories/subscription_repository.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class SubscriptionRepositoryImpl implements SubscriptionRepository {
  SubscriptionRepositoryImpl(this._client);

  final SupabaseClient _client;

  @override
  Future<List<SubscriptionPlan>> listPlans() async {
    try {
      final rows = await _client
          .from('subscription_plans')
          .select()
          .eq('is_active', true)
          .order('sort_order', ascending: true);

      return List<Map<String, dynamic>>.from(rows)
          .map(SubscriptionPlan.fromJson)
          .toList();
    } catch (e) {
      throw ErrorMapper.mapException(e);
    }
  }

  @override
  Future<PharmacySubscription> getCurrentSubscription(String pharmacyId) async {
    try {
      final res = await _client.rpc(
        'get_pharmacy_subscription_status',
        params: {'p_pharmacy_id': pharmacyId},
      );
      return PharmacySubscription.fromStatusJson(
        Map<String, dynamic>.from(res as Map),
      );
    } catch (e) {
      throw ErrorMapper.mapException(e);
    }
  }

  @override
  Future<List<PharmacySubscription>> listSubscriptionHistory(
    String pharmacyId,
  ) async {
    try {
      final rows = await _client
          .from('subscriptions')
          .select('*, subscription_plans(code, name_ar, name_en)')
          .eq('pharmacy_id', pharmacyId)
          .order('created_at', ascending: false);

      return List<Map<String, dynamic>>.from(rows)
          .map(PharmacySubscription.fromHistoryJson)
          .toList();
    } catch (e) {
      throw ErrorMapper.mapException(e);
    }
  }

  @override
  Future<List<PaymentRecord>> listPayments(String pharmacyId) async {
    try {
      final rows = await _client
          .from('payments')
          .select()
          .eq('pharmacy_id', pharmacyId)
          .order('created_at', ascending: false);

      return List<Map<String, dynamic>>.from(rows)
          .map(PaymentRecord.fromJson)
          .toList();
    } catch (e) {
      throw ErrorMapper.mapException(e);
    }
  }

  @override
  Future<PaymentRecord> createWaylPayment({
    required String pharmacyId,
    required String planId,
    String? redirectionUrl,
  }) async {
    try {
      final res = await _client.functions.invoke(
        'create-wayl-payment',
        body: {
          'pharmacyId': pharmacyId,
          'planId': planId,
          'redirectionUrl': redirectionUrl ?? AppConfig.paymentRedirectBaseUrl,
        },
      );

      final data = Map<String, dynamic>.from(res.data as Map);
      final paymentId = data['paymentId'].toString();
      final row = await _client
          .from('payments')
          .select()
          .eq('id', paymentId)
          .single();

      return PaymentRecord.fromJson(row);
    } catch (e) {
      throw ErrorMapper.mapException(e);
    }
  }

  @override
  Future<PaymentRecord> verifyWaylPayment({required String referenceId}) async {
    try {
      final res = await _client.functions.invoke(
        'verify-wayl-payment',
        body: {'referenceId': referenceId},
      );
      final data = Map<String, dynamic>.from(res.data as Map);
      final paymentMap = Map<String, dynamic>.from(data['payment'] as Map);
      return PaymentRecord.fromJson(paymentMap);
    } catch (e) {
      throw ErrorMapper.mapException(e);
    }
  }
}
