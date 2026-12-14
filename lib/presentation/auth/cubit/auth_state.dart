import 'package:equatable/equatable.dart';
import 'package:pharmex/domain/entities/auth_entities.dart';
import 'package:pharmex/domain/entities/subscription_entities.dart';

enum AuthStatus {
  initial,
  loading,
  needsOnboarding,
  unauthenticated,
  emailVerificationPending,
  passwordRecovery,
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
    this.deviceChangeRequestId,
    this.deviceChangeEmail,
    this.deviceChangeExpiresAt,
    this.deviceChangeOtpSent = false,
    this.error,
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
  final String? deviceChangeRequestId;
  final String? deviceChangeEmail;
  final DateTime? deviceChangeExpiresAt;
  final bool deviceChangeOtpSent;
  final Object? error;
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
    String? deviceChangeRequestId,
    String? deviceChangeEmail,
    DateTime? deviceChangeExpiresAt,
    bool? deviceChangeOtpSent,
    bool clearDeviceChange = false,
    Object? error,
    bool clearError = false,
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
      deviceChangeRequestId: clearDeviceChange
          ? null
          : (deviceChangeRequestId ?? this.deviceChangeRequestId),
      deviceChangeEmail: clearDeviceChange
          ? null
          : (deviceChangeEmail ?? this.deviceChangeEmail),
      deviceChangeExpiresAt: clearDeviceChange
          ? null
          : (deviceChangeExpiresAt ?? this.deviceChangeExpiresAt),
      deviceChangeOtpSent: clearDeviceChange
          ? false
          : (deviceChangeOtpSent ?? this.deviceChangeOtpSent),
      error: clearError ? null : (error ?? this.error),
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
        deviceChangeRequestId,
        deviceChangeEmail,
        deviceChangeExpiresAt,
        deviceChangeOtpSent,
        error,
        passwordResetSent,
      ];
}
