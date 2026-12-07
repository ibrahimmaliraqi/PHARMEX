import 'package:equatable/equatable.dart';
import 'package:pharmex/domain/entities/auth_entities.dart';
import 'package:pharmex/domain/entities/subscription_entities.dart';

enum AuthStatus {
  initial,
  loading,
  needsOnboarding,
  unauthenticated,
  emailVerificationPending,
  deviceBlocked,
  needsPharmacySetup,
  authenticated,
}

class AuthState extends Equatable {
  const AuthState({
    this.status = AuthStatus.initial,
    this.isBusy = false,
    this.profile,
    this.pharmacy,
    this.boundDevice,
    this.subscription = const PharmacySubscription.none(),
    this.pendingEmail,
    this.blockedDeviceName,
    this.error,
    this.recoverySubmitted = false,
    this.recoveryAlreadyPending = false,
    this.passwordResetSent = false,
  });

  final AuthStatus status;
  final bool isBusy;
  final UserProfile? profile;
  final Pharmacy? pharmacy;
  final BoundDeviceInfo? boundDevice;
  final PharmacySubscription subscription;
  final String? pendingEmail;
  final String? blockedDeviceName;
  final Object? error;
  final bool recoverySubmitted;
  final bool recoveryAlreadyPending;
  final bool passwordResetSent;

  bool get hasActiveSubscription => subscription.isActive;

  AuthState copyWith({
    AuthStatus? status,
    bool? isBusy,
    UserProfile? profile,
    Pharmacy? pharmacy,
    BoundDeviceInfo? boundDevice,
    PharmacySubscription? subscription,
    String? pendingEmail,
    String? blockedDeviceName,
    Object? error,
    bool clearError = false,
    bool? recoverySubmitted,
    bool? recoveryAlreadyPending,
    bool? passwordResetSent,
  }) {
    return AuthState(
      status: status ?? this.status,
      isBusy: isBusy ?? this.isBusy,
      profile: profile ?? this.profile,
      pharmacy: pharmacy ?? this.pharmacy,
      boundDevice: boundDevice ?? this.boundDevice,
      subscription: subscription ?? this.subscription,
      pendingEmail: pendingEmail ?? this.pendingEmail,
      blockedDeviceName: blockedDeviceName ?? this.blockedDeviceName,
      error: clearError ? null : (error ?? this.error),
      recoverySubmitted: recoverySubmitted ?? this.recoverySubmitted,
      recoveryAlreadyPending:
          recoveryAlreadyPending ?? this.recoveryAlreadyPending,
      passwordResetSent: passwordResetSent ?? this.passwordResetSent,
    );
  }

  @override
  List<Object?> get props => [
        status,
        isBusy,
        profile,
        pharmacy,
        boundDevice,
        subscription,
        pendingEmail,
        blockedDeviceName,
        error,
        recoverySubmitted,
        recoveryAlreadyPending,
        passwordResetSent,
      ];
}
