import 'package:equatable/equatable.dart';
import 'package:pharmex/domain/entities/subscription_entities.dart';

class SubscriptionState extends Equatable {
  const SubscriptionState({
    this.isLoading = false,
    this.isProcessingPayment = false,
    this.plans = const [],
    this.currentSubscription = const PharmacySubscription.none(),
    this.subscriptionHistory = const [],
    this.payments = const [],
    this.selectedPlan,
    this.activePayment,
    this.error,
  });

  final bool isLoading;
  final bool isProcessingPayment;
  final List<SubscriptionPlan> plans;
  final PharmacySubscription currentSubscription;
  final List<PharmacySubscription> subscriptionHistory;
  final List<PaymentRecord> payments;
  final SubscriptionPlan? selectedPlan;
  final PaymentRecord? activePayment;
  final Object? error;

  SubscriptionState copyWith({
    bool? isLoading,
    bool? isProcessingPayment,
    List<SubscriptionPlan>? plans,
    PharmacySubscription? currentSubscription,
    List<PharmacySubscription>? subscriptionHistory,
    List<PaymentRecord>? payments,
    SubscriptionPlan? selectedPlan,
    PaymentRecord? activePayment,
    Object? error,
    bool clearError = false,
  }) {
    return SubscriptionState(
      isLoading: isLoading ?? this.isLoading,
      isProcessingPayment: isProcessingPayment ?? this.isProcessingPayment,
      plans: plans ?? this.plans,
      currentSubscription: currentSubscription ?? this.currentSubscription,
      subscriptionHistory: subscriptionHistory ?? this.subscriptionHistory,
      payments: payments ?? this.payments,
      selectedPlan: selectedPlan ?? this.selectedPlan,
      activePayment: activePayment ?? this.activePayment,
      error: clearError ? null : (error ?? this.error),
    );
  }

  @override
  List<Object?> get props => [
        isLoading,
        isProcessingPayment,
        plans,
        currentSubscription,
        subscriptionHistory,
        payments,
        selectedPlan,
        activePayment,
        error,
      ];
}
