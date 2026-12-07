import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:pharmex/domain/entities/subscription_entities.dart';
import 'package:pharmex/domain/repositories/subscription_repository.dart';
import 'package:pharmex/presentation/subscriptions/cubit/subscription_state.dart';

class SubscriptionCubit extends Cubit<SubscriptionState> {
  SubscriptionCubit(this._repo) : super(const SubscriptionState());

  final SubscriptionRepository _repo;

  Future<void> loadWorkspace(String pharmacyId) async {
    emit(state.copyWith(isLoading: true, clearError: true));
    try {
      final results = await Future.wait([
        _repo.listPlans(),
        _repo.getCurrentSubscription(pharmacyId),
        _repo.listSubscriptionHistory(pharmacyId),
        _repo.listPayments(pharmacyId),
      ]);
      final plans = results[0] as List<SubscriptionPlan>;
      emit(
        state.copyWith(
          isLoading: false,
          plans: plans,
          currentSubscription: results[1] as PharmacySubscription,
          subscriptionHistory: results[2] as List<PharmacySubscription>,
          payments: results[3] as List<PaymentRecord>,
          selectedPlan: state.selectedPlan ??
              (plans.isNotEmpty ? plans.first : null),
        ),
      );
    } catch (e) {
      emit(state.copyWith(isLoading: false, error: e));
    }
  }

  void selectPlan(SubscriptionPlan plan) {
    emit(state.copyWith(selectedPlan: plan, clearError: true));
  }

  void setActivePayment(PaymentRecord payment) {
    emit(state.copyWith(activePayment: payment, clearError: true));
  }

  Future<PaymentRecord?> startWaylCheckout({
    required String pharmacyId,
    required String planId,
  }) async {
    emit(state.copyWith(isProcessingPayment: true, clearError: true));
    try {
      final payment = await _repo.createWaylPayment(
        pharmacyId: pharmacyId,
        planId: planId,
      );
      final payments = await _repo.listPayments(pharmacyId);
      emit(
        state.copyWith(
          isProcessingPayment: false,
          activePayment: payment,
          payments: payments,
        ),
      );
      return payment;
    } catch (e) {
      emit(state.copyWith(isProcessingPayment: false, error: e));
      return null;
    }
  }

  Future<PaymentRecord?> verifyPayment({
    required String pharmacyId,
    required String referenceId,
  }) async {
    emit(state.copyWith(isProcessingPayment: true, clearError: true));
    try {
      final updated = await _repo.verifyWaylPayment(referenceId: referenceId);
      await loadWorkspace(pharmacyId);
      emit(
        state.copyWith(
          isProcessingPayment: false,
          activePayment: updated,
        ),
      );
      return updated;
    } catch (e) {
      emit(state.copyWith(isProcessingPayment: false, error: e));
      return null;
    }
  }
}
