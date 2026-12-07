import 'package:pharmex/domain/entities/auth_entities.dart';

class SignUpResult {
  const SignUpResult({
    required this.emailConfirmationRequired,
    this.sessionBundle,
  });

  final bool emailConfirmationRequired;
  final AuthSessionBundle? sessionBundle;
}

class AuthSessionBundle {
  const AuthSessionBundle({
    required this.profile,
    this.pharmacy,
    this.boundDevice,
  });

  final UserProfile profile;
  final Pharmacy? pharmacy;
  final BoundDeviceInfo? boundDevice;
}

abstract class AuthRepository {
  Future<AuthSessionBundle?> restoreSession();

  Future<AuthSessionBundle> signIn({
    required String email,
    required String password,
  });

  Future<SignUpResult> signUp({
    required String email,
    required String password,
    required String fullName,
    String? phone,
    String preferredLocale = 'ar',
  });

  Future<void> resendVerificationEmail(String email);

  Future<void> sendPasswordResetEmail(String email);

  Future<void> signOut();

  Future<bool> submitDeviceRecoveryRequest({required String reason});

  Future<UserProfile> updateProfile({
    required String fullName,
    String? phone,
    String? preferredLocale,
  });

  Future<void> updatePassword(String newPassword);
}
