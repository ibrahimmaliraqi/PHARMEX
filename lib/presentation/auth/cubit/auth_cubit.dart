import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:pharmex/core/constants/app_constants.dart';
import 'package:pharmex/core/error/app_exception.dart';
import 'package:pharmex/domain/entities/subscription_entities.dart';
import 'package:pharmex/domain/repositories/auth_repository.dart';
import 'package:pharmex/domain/repositories/pharmacy_repository.dart';
import 'package:pharmex/domain/repositories/subscription_repository.dart';
import 'package:pharmex/presentation/auth/cubit/auth_state.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AuthCubit extends Cubit<AuthState> {
  AuthCubit(
    this._authRepo,
    this._pharmacyRepo,
    this._subscriptionRepo,
    this._prefs,
  ) : super(const AuthState()) {
    _recoverySub = _authRepo.onPasswordRecovery.listen((_) {
      emit(
        state.copyWith(
          status: AuthStatus.passwordRecovery,
          isBusy: false,
          passwordResetSent: false,
          clearError: true,
        ),
      );
    });
  }

  final AuthRepository _authRepo;
  final PharmacyRepository _pharmacyRepo;
  final SubscriptionRepository _subscriptionRepo;
  final SharedPreferences _prefs;
  StreamSubscription<bool>? _recoverySub;

  @override
  Future<void> close() async {
    await _recoverySub?.cancel();
    return super.close();
  }

  Future<void> initialize() async {
    emit(state.copyWith(status: AuthStatus.loading, clearError: true));
    final seenOnboarding =
        _prefs.getBool(AppConstants.prefOnboardingSeenKey) ?? false;

    try {
      final bundle = await _authRepo.restoreSession();
      if (state.status == AuthStatus.passwordRecovery) {
        return;
      }
      if (bundle == null) {
        emit(
          state.copyWith(
            status: seenOnboarding
                ? AuthStatus.unauthenticated
                : AuthStatus.needsOnboarding,
          ),
        );
        return;
      }

      await _applySessionBundle(bundle);
    } on DeviceUnauthorizedException catch (e) {
      emit(
        state.copyWith(
          status: AuthStatus.deviceBlocked,
          blockedDeviceName: e.registeredDeviceName,
          error: e,
        ),
      );
    } catch (e) {
      emit(
        state.copyWith(
          status: seenOnboarding
              ? AuthStatus.unauthenticated
              : AuthStatus.needsOnboarding,
          error: e,
        ),
      );
    }
  }

  Future<void> completeOnboarding() async {
    await _prefs.setBool(AppConstants.prefOnboardingSeenKey, true);
    if (state.status == AuthStatus.needsOnboarding) {
      emit(state.copyWith(status: AuthStatus.unauthenticated, clearError: true));
    }
  }

  Future<void> signIn({
    required String email,
    required String password,
  }) async {
    emit(state.copyWith(isBusy: true, clearError: true));
    try {
      await _prefs.setBool(AppConstants.prefOnboardingSeenKey, true);
      final bundle = await _authRepo.signIn(email: email, password: password);
      await _applySessionBundle(bundle);
    } on DeviceUnauthorizedException catch (e) {
      emit(
        state.copyWith(
          isBusy: false,
          status: AuthStatus.deviceBlocked,
          blockedDeviceName: e.registeredDeviceName,
          clearDeviceChange: true,
          error: e,
        ),
      );
    } on AppException catch (e) {
      if (e.code == 'EMAIL_NOT_CONFIRMED') {
        emit(
          state.copyWith(
            isBusy: false,
            status: AuthStatus.emailVerificationPending,
            pendingEmail: email.trim(),
            error: e,
          ),
        );
      } else {
        emit(state.copyWith(isBusy: false, error: e));
      }
    } catch (e) {
      emit(state.copyWith(isBusy: false, error: e));
    }
  }

  Future<void> signUp({
    required String email,
    required String password,
    required String fullName,
    String? phone,
    required String preferredLocale,
  }) async {
    emit(state.copyWith(isBusy: true, clearError: true));
    try {
      await _prefs.setBool(AppConstants.prefOnboardingSeenKey, true);
      final result = await _authRepo.signUp(
        email: email,
        password: password,
        fullName: fullName,
        phone: phone,
        preferredLocale: preferredLocale,
      );

      if (result.emailConfirmationRequired || result.sessionBundle == null) {
        emit(
          state.copyWith(
            isBusy: false,
            status: AuthStatus.emailVerificationPending,
            pendingEmail: email.trim(),
          ),
        );
        return;
      }

      await _applySessionBundle(result.sessionBundle!);
    } catch (e) {
      emit(state.copyWith(isBusy: false, error: e));
    }
  }

  Future<void> resendVerificationEmail() async {
    final email = state.pendingEmail;
    if (email == null || email.isEmpty) return;
    emit(state.copyWith(isBusy: true, clearError: true));
    try {
      await _authRepo.resendVerificationEmail(email);
      emit(state.copyWith(isBusy: false));
    } catch (e) {
      emit(state.copyWith(isBusy: false, error: e));
    }
  }

  Future<void> sendPasswordReset(String email) async {
    emit(
      state.copyWith(
        isBusy: true,
        passwordResetSent: false,
        clearError: true,
      ),
    );
    try {
      await _authRepo.sendPasswordResetEmail(email);
      emit(state.copyWith(isBusy: false, passwordResetSent: true));
    } catch (e) {
      emit(state.copyWith(isBusy: false, error: e));
    }
  }

  Future<void> setupPharmacy({
    required String name,
    String? licenseNumber,
    String? phone,
    String? address,
    String? city,
    int nearExpiryDays = 90,
  }) async {
    emit(state.copyWith(isBusy: true, clearError: true));
    try {
      final pharmacy = await _pharmacyRepo.setupPharmacy(
        name: name,
        licenseNumber: licenseNumber,
        phone: phone,
        address: address,
        city: city,
        nearExpiryDays: nearExpiryDays,
      );
      final sub = await _loadSubscriptionSafely(pharmacy.id);
      emit(
        state.copyWith(
          isBusy: false,
          status: AuthStatus.authenticated,
          pharmacy: pharmacy,
          profile: state.profile?.copyWith(defaultPharmacyId: pharmacy.id),
          subscription: sub,
        ),
      );
    } catch (e) {
      emit(state.copyWith(isBusy: false, error: e));
    }
  }

  Future<void> updatePharmacy({
    required String name,
    String? licenseNumber,
    String? phone,
    String? address,
    String? city,
    int? nearExpiryDays,
  }) async {
    final pharmacy = state.pharmacy;
    if (pharmacy == null) return;
    emit(state.copyWith(isBusy: true, clearError: true));
    try {
      final updated = await _pharmacyRepo.updatePharmacy(
        pharmacyId: pharmacy.id,
        name: name,
        licenseNumber: licenseNumber,
        phone: phone,
        address: address,
        city: city,
        nearExpiryDays: nearExpiryDays,
      );
      emit(state.copyWith(isBusy: false, pharmacy: updated));
    } catch (e) {
      emit(state.copyWith(isBusy: false, error: e));
    }
  }

  Future<void> updateProfile({
    required String fullName,
    String? phone,
    String? preferredLocale,
  }) async {
    if (state.profile == null) return;
    emit(state.copyWith(isBusy: true, clearError: true));
    try {
      final updated = await _authRepo.updateProfile(
        fullName: fullName,
        phone: phone,
        preferredLocale: preferredLocale,
      );
      emit(state.copyWith(isBusy: false, profile: updated));
    } catch (e) {
      emit(state.copyWith(isBusy: false, error: e));
    }
  }

  Future<bool> updatePassword(String newPassword) async {
    emit(state.copyWith(isBusy: true, clearError: true));
    try {
      await _authRepo.updatePassword(newPassword);
      emit(state.copyWith(isBusy: false));
      return true;
    } catch (e) {
      emit(state.copyWith(isBusy: false, error: e));
      return false;
    }
  }

  Future<void> syncLocalePreference(String localeCode) async {
    final profile = state.profile;
    if (profile == null || profile.preferredLocale == localeCode) return;
    try {
      final updated = await _authRepo.updateProfile(
        fullName: profile.fullName,
        phone: profile.phone,
        preferredLocale: localeCode,
      );
      emit(state.copyWith(profile: updated));
    } catch (_) {
      // Non-blocking preference sync
    }
  }

  Future<void> requestDeviceChange() async {
    emit(state.copyWith(isBusy: true, clearError: true));
    try {
      final result = await _authRepo.requestDeviceChange();
      emit(
        state.copyWith(
          isBusy: false,
          deviceChangeRequestId: result.requestId,
          deviceChangeEmail: result.email,
          deviceChangeExpiresAt: result.expiresAt,
          deviceChangeOtpSent: true,
        ),
      );
    } catch (e) {
      emit(state.copyWith(isBusy: false, error: e));
    }
  }

  Future<void> verifyDeviceChange(String otpCode) async {
    final requestId = state.deviceChangeRequestId;
    if (requestId == null || requestId.isEmpty) return;

    emit(state.copyWith(isBusy: true, clearError: true));
    try {
      final bundle = await _authRepo.verifyDeviceChange(
        requestId: requestId,
        otpCode: otpCode,
      );
      await _applySessionBundle(bundle);
    } catch (e) {
      emit(state.copyWith(isBusy: false, error: e));
    }
  }

  Future<void> refreshSubscriptionStatus() async {
    final pharmacyId = state.pharmacy?.id;
    if (pharmacyId == null) return;
    final sub = await _loadSubscriptionSafely(pharmacyId);
    emit(state.copyWith(subscription: sub));
  }

  Future<void> signOut() async {
    emit(state.copyWith(isBusy: true, clearError: true));
    await _authRepo.signOut();
    emit(
      const AuthState(
        status: AuthStatus.unauthenticated,
        isBusy: false,
      ),
    );
  }

  void clearError() {
    if (state.error != null) {
      emit(state.copyWith(clearError: true));
    }
  }

  Future<void> _applySessionBundle(AuthSessionBundle bundle) async {
    if (bundle.pharmacy == null) {
      emit(
        AuthState(
          status: AuthStatus.needsPharmacySetup,
          isBusy: false,
          profile: bundle.profile,
          boundDevice: bundle.boundDevice,
        ),
      );
      return;
    }

    final sub = await _loadSubscriptionSafely(bundle.pharmacy!.id);
    emit(
      AuthState(
        status: AuthStatus.authenticated,
        isBusy: false,
        profile: bundle.profile,
        pharmacy: bundle.pharmacy,
        boundDevice: bundle.boundDevice,
        subscription: sub,
      ),
    );
  }

  Future<void> completePasswordReset(String newPassword) async {
    emit(state.copyWith(isBusy: true, clearError: true));
    try {
      await _authRepo.updatePassword(newPassword);
      final bundle = await _authRepo.restoreSession();
      if (bundle == null) {
        emit(
          state.copyWith(
            status: AuthStatus.unauthenticated,
            isBusy: false,
          ),
        );
        return;
      }
      await _applySessionBundle(bundle);
    } on DeviceUnauthorizedException catch (e) {
      emit(
        state.copyWith(
          status: AuthStatus.deviceBlocked,
          blockedDeviceName: e.registeredDeviceName,
          isBusy: false,
          error: e,
        ),
      );
    } catch (e) {
      emit(state.copyWith(isBusy: false, error: e));
    }
  }

  Future<PharmacySubscription> _loadSubscriptionSafely(
    String pharmacyId,
  ) async {
    try {
      return await _subscriptionRepo.getCurrentSubscription(pharmacyId);
    } catch (_) {
      return const PharmacySubscription.none();
    }
  }
}
