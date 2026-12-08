import 'package:pharmex/core/error/app_exception.dart';
import 'package:pharmex/core/error/error_mapper.dart';
import 'package:pharmex/core/security/device_identity_service.dart';
import 'package:pharmex/domain/entities/auth_entities.dart';
import 'package:pharmex/domain/repositories/auth_repository.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class AuthRepositoryImpl implements AuthRepository {
  AuthRepositoryImpl(this._client, this._deviceIdentity);

  final SupabaseClient _client;
  final DeviceIdentityService _deviceIdentity;

  @override
  Future<AuthSessionBundle?> restoreSession() async {
    final session = _client.auth.currentSession;
    final user = _client.auth.currentUser;
    if (session == null || user == null) {
      return null;
    }

    try {
      final device = await _verifyOrRegisterDevice(user.id);
      return await _loadSessionBundle(user, device);
    } on DeviceUnauthorizedException {
      rethrow;
    } catch (e) {
      final mapped = ErrorMapper.mapException(e);
      if (mapped is DeviceUnauthorizedException) {
        rethrow;
      }
      if (mapped is UnauthorizedException) {
        await _client.auth.signOut();
        return null;
      }
      rethrow;
    }
  }

  @override
  Future<AuthSessionBundle> signIn({
    required String email,
    required String password,
  }) async {
    try {
      final response = await _client.auth.signInWithPassword(
        email: email.trim(),
        password: password,
      );
      final user = response.user;
      if (user == null || response.session == null) {
        throw const UnauthorizedException('INVALID_CREDENTIALS');
      }

      final device = await _verifyOrRegisterDevice(user.id);
      return await _loadSessionBundle(user, device);
    } catch (e) {
      throw ErrorMapper.mapException(e);
    }
  }

  @override
  Future<SignUpResult> signUp({
    required String email,
    required String password,
    required String fullName,
    String? phone,
    String preferredLocale = 'ar',
  }) async {
    try {
      final response = await _client.auth.signUp(
        email: email.trim(),
        password: password,
        data: {
          'full_name': fullName.trim(),
          if (phone != null && phone.trim().isNotEmpty) 'phone': phone.trim(),
          'preferred_locale': preferredLocale,
        },
      );

      final user = response.user;
      if (user == null) {
        throw const AppException('SIGNUP_FAILED', 'Could not create account');
      }

      if (response.session == null) {
        return const SignUpResult(emailConfirmationRequired: true);
      }

      final device = await _verifyOrRegisterDevice(user.id);
      final bundle = await _loadSessionBundle(user, device);
      return SignUpResult(
        emailConfirmationRequired: false,
        sessionBundle: bundle,
      );
    } catch (e) {
      throw ErrorMapper.mapException(e);
    }
  }

  @override
  Future<void> resendVerificationEmail(String email) async {
    try {
      await _client.auth.resend(
        type: OtpType.signup,
        emailRedirectTo: 'io.pharmex.app://login-callback/',
        email: email.trim(),
      );
    } catch (e) {
      throw ErrorMapper.mapException(e);
    }
  }

  @override
  Future<void> sendPasswordResetEmail(String email) async {
    try {
      await _client.auth.resetPasswordForEmail(
        email.trim(),
        redirectTo: 'io.pharmex.app://login-callback/',
      );
    } catch (e) {
      throw ErrorMapper.mapException(e);
    }
  }

  @override
  Future<void> signOut() async {
    try {
      await _client.auth.signOut();
    } catch (_) {
      // Clear local session cleanly even if offline
    }
  }

  @override
  Future<bool> submitDeviceRecoveryRequest({required String reason}) async {
    try {
      final creds = await _deviceIdentity.getOrCreateDeviceCredentials();
      final res = await _client.functions.invoke(
        'device-guard',
        body: {
          'action': 'request_recovery',
          'deviceId': creds.deviceId,
          'deviceName': creds.deviceName,
          'platform': creds.platform,
          'deviceFingerprintHash': creds.fingerprintHash,
          'reason': reason.trim(),
        },
      );
      final data = res.data as Map<String, dynamic>? ?? const {};
      return data['alreadyPending'] == true;
    } catch (e) {
      throw ErrorMapper.mapException(e);
    }
  }

  @override
  Future<UserProfile> updateProfile({
    required String fullName,
    String? phone,
    String? preferredLocale,
  }) async {
    try {
      final userId = _client.auth.currentUser?.id;
      if (userId == null) {
        throw const UnauthorizedException();
      }

      final updates = <String, dynamic>{
        'full_name': fullName.trim(),
        'phone': phone?.trim().isEmpty == true ? null : phone?.trim(),
        'preferred_locale': ?preferredLocale,
      };

      final row = await _client
          .from('profiles')
          .update(updates)
          .eq('id', userId)
          .select()
          .single();

      return UserProfile.fromJson(row);
    } catch (e) {
      throw ErrorMapper.mapException(e);
    }
  }

  @override
  Future<void> updatePassword(String newPassword) async {
    try {
      await _client.auth.updateUser(UserAttributes(password: newPassword));
    } catch (e) {
      throw ErrorMapper.mapException(e);
    }
  }

  Future<BoundDeviceInfo?> _verifyOrRegisterDevice(String userId) async {
    final creds = await _deviceIdentity.getOrCreateDeviceCredentials();

    final challengeRes = await _client.functions.invoke(
      'device-guard',
      body: {'action': 'challenge'},
    );
    final challengeData = challengeRes.data as Map<String, dynamic>;
    final challenge = challengeData['challenge'] as String;
    final challengeProof = challengeData['challengeProof'] as String;

    final signature = await _deviceIdentity.signChallenge(
      challenge: challenge,
      userId: userId,
      deviceId: creds.deviceId,
    );

    final verifyRes = await _client.functions.invoke(
      'device-guard',
      body: {
        'action': 'verify_or_register',
        'deviceId': creds.deviceId,
        'devicePublicKey': creds.publicKeyBase64,
        'deviceFingerprintHash': creds.fingerprintHash,
        'deviceToken': ?creds.deviceToken,
        'deviceName': creds.deviceName,
        'platform': creds.platform,
        'osVersion': creds.osVersion,
        'appVersion': creds.appVersion,
        'challenge': challenge,
        'challengeProof': challengeProof,
        'signature': signature,
      },
    );

    final verifyData = verifyRes.data as Map<String, dynamic>;
    final newToken = verifyData['deviceToken']?.toString();
    if (newToken != null && newToken.isNotEmpty) {
      await _deviceIdentity.saveServerDeviceToken(newToken);
    }

    final deviceMap = verifyData['device'];
    if (deviceMap is Map<String, dynamic>) {
      return BoundDeviceInfo.fromJson(deviceMap);
    }
    return null;
  }

  Future<AuthSessionBundle> _loadSessionBundle(
    User user,
    BoundDeviceInfo? device,
  ) async {
    final profileRow = await _client
        .from('profiles')
        .select()
        .eq('id', user.id)
        .maybeSingle();

    final profile = profileRow != null
        ? UserProfile.fromJson(profileRow)
        : UserProfile(
            id: user.id,
            fullName: user.userMetadata?['full_name']?.toString() ?? '',
            email: user.email ?? '',
            preferredLocale:
                user.userMetadata?['preferred_locale']?.toString() ?? 'ar',
          );

    Pharmacy? pharmacy;
    if (profile.defaultPharmacyId != null) {
      final pharmacyRow = await _client
          .from('pharmacies')
          .select()
          .eq('id', profile.defaultPharmacyId!)
          .maybeSingle();
      if (pharmacyRow != null) {
        pharmacy = Pharmacy.fromJson(pharmacyRow);
      }
    }

    return AuthSessionBundle(
      profile: profile,
      pharmacy: pharmacy,
      boundDevice: device,
    );
  }
}
