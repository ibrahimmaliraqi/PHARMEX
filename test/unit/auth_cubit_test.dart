import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:pharmex/core/constants/app_constants.dart';
import 'package:pharmex/core/error/app_exception.dart';
import 'package:pharmex/domain/entities/auth_entities.dart';
import 'package:pharmex/domain/entities/subscription_entities.dart';
import 'package:pharmex/domain/repositories/auth_repository.dart';
import 'package:pharmex/domain/repositories/pharmacy_repository.dart';
import 'package:pharmex/domain/repositories/subscription_repository.dart';
import 'package:pharmex/presentation/auth/cubit/auth_cubit.dart';
import 'package:pharmex/presentation/auth/cubit/auth_state.dart';
import 'package:shared_preferences/shared_preferences.dart';

class MockAuthRepository extends Mock implements AuthRepository {}

class MockPharmacyRepository extends Mock implements PharmacyRepository {}

class MockSubscriptionRepository extends Mock
    implements SubscriptionRepository {}

void main() {
  late MockAuthRepository authRepo;
  late MockPharmacyRepository pharmacyRepo;
  late MockSubscriptionRepository subRepo;
  late SharedPreferences prefs;

  const sampleProfile = UserProfile(
    id: 'user-1',
    fullName: 'Dr. Ali',
    email: 'ali@pharmex.iq',
    preferredLocale: 'ar',
    defaultPharmacyId: 'pharm-1',
  );

  const samplePharmacy = Pharmacy(
    id: 'pharm-1',
    ownerUserId: 'user-1',
    name: 'Al-Shifa Pharmacy',
    currencyCode: 'IQD',
    nearExpiryDays: 90,
  );

  const sampleDevice = BoundDeviceInfo(
    id: 'dev-rec-1',
    deviceId: 'stable-device-1',
    deviceName: 'Pixel 8',
    platform: 'android',
    status: 'active',
  );

  const newDevice = BoundDeviceInfo(
    id: 'dev-rec-2',
    deviceId: 'stable-device-2',
    deviceName: 'Galaxy S25',
    platform: 'android',
    status: 'active',
  );

  final activeSub = PharmacySubscription(
    hasSubscription: true,
    isActive: true,
    status: 'active',
    remainingDays: 29,
    id: 'sub-1',
    planId: 'plan-1',
    planCode: 'monthly',
    planNameAr: 'الخطة الشهرية',
    planNameEn: 'Monthly Plan',
    startsAt: DateTime(2026, 12, 1),
    expiresAt: DateTime(2026, 12, 31),
  );

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
    authRepo = MockAuthRepository();
    when(() => authRepo.onPasswordRecovery)
        .thenAnswer((_) => const Stream.empty());
    pharmacyRepo = MockPharmacyRepository();
    subRepo = MockSubscriptionRepository();
  });

  AuthCubit buildCubit() => AuthCubit(authRepo, pharmacyRepo, subRepo, prefs);

  group('AuthCubit', () {
    test('initialize moves new user to needsOnboarding when no session', () async {
      when(() => authRepo.restoreSession()).thenAnswer((_) async => null);
      final cubit = buildCubit();

      await cubit.initialize();

      expect(cubit.state.status, AuthStatus.needsOnboarding);
      await cubit.close();
    });

    test('Scenario 1: authorized device login enters authenticated directly',
        () async {
      when(
        () => authRepo.signIn(
          email: 'ali@pharmex.iq',
          password: 'password123',
        ),
      ).thenAnswer(
        (_) async => const AuthSessionBundle(
          profile: sampleProfile,
          pharmacy: samplePharmacy,
          boundDevice: sampleDevice,
        ),
      );
      when(() => subRepo.getCurrentSubscription('pharm-1'))
          .thenAnswer((_) async => activeSub);

      final cubit = buildCubit();
      await cubit.signIn(email: 'ali@pharmex.iq', password: 'password123');

      expect(cubit.state.status, AuthStatus.authenticated);
      expect(cubit.state.boundDevice?.deviceId, 'stable-device-1');
      await cubit.close();
    });

    test('Scenario 2: logout then login on same device succeeds without verification',
        () async {
      when(() => authRepo.signOut()).thenAnswer((_) async {});
      when(
        () => authRepo.signIn(
          email: 'ali@pharmex.iq',
          password: 'password123',
        ),
      ).thenAnswer(
        (_) async => const AuthSessionBundle(
          profile: sampleProfile,
          pharmacy: samplePharmacy,
          boundDevice: sampleDevice,
        ),
      );
      when(() => subRepo.getCurrentSubscription('pharm-1'))
          .thenAnswer((_) async => activeSub);

      final cubit = buildCubit();
      await cubit.signOut();
      expect(cubit.state.status, AuthStatus.unauthenticated);

      await cubit.signIn(email: 'ali@pharmex.iq', password: 'password123');
      expect(cubit.state.status, AuthStatus.authenticated);
      expect(cubit.state.deviceChangeOtpSent, isFalse);
      await cubit.close();
    });

    test('initialize restores authenticated session with pharmacy and subscription',
        () async {
      await prefs.setBool(AppConstants.prefOnboardingSeenKey, true);
      when(() => authRepo.restoreSession()).thenAnswer(
        (_) async => const AuthSessionBundle(
          profile: sampleProfile,
          pharmacy: samplePharmacy,
          boundDevice: sampleDevice,
        ),
      );
      when(() => subRepo.getCurrentSubscription('pharm-1'))
          .thenAnswer((_) async => activeSub);

      final cubit = buildCubit();
      await cubit.initialize();

      expect(cubit.state.status, AuthStatus.authenticated);
      expect(cubit.state.pharmacy?.name, 'Al-Shifa Pharmacy');
      expect(cubit.state.hasActiveSubscription, isTrue);
      await cubit.close();
    });

    test('Scenario 4: login on new device moves to deviceBlocked state',
        () async {
      when(
        () => authRepo.signIn(
          email: 'ali@pharmex.iq',
          password: 'password123',
        ),
      ).thenThrow(
        const DeviceUnauthorizedException(
          message: 'Blocked',
          registeredDeviceName: 'Pixel 8',
          registeredPlatform: 'android',
        ),
      );

      final cubit = buildCubit();
      await cubit.signIn(email: 'ali@pharmex.iq', password: 'password123');

      expect(cubit.state.status, AuthStatus.deviceBlocked);
      expect(cubit.state.blockedDeviceName, 'Pixel 8');
      await cubit.close();
    });

    test('Scenario 5: requestDeviceChange sends OTP and stores request metadata',
        () async {
      when(() => authRepo.requestDeviceChange()).thenAnswer(
        (_) async => DeviceChangeRequestResult(
          requestId: 'req-123',
          email: 'ali@pharmex.iq',
          expiresAt: DateTime(2026, 12, 14, 14, 0),
        ),
      );

      final cubit = buildCubit();
      await cubit.requestDeviceChange();

      expect(cubit.state.deviceChangeOtpSent, isTrue);
      expect(cubit.state.deviceChangeRequestId, 'req-123');
      expect(cubit.state.deviceChangeEmail, 'ali@pharmex.iq');
      await cubit.close();
    });

    test('Scenario 6 & 7: wrong or expired OTP rejects verification and preserves error',
        () async {
      when(() => authRepo.requestDeviceChange()).thenAnswer(
        (_) async => DeviceChangeRequestResult(
          requestId: 'req-123',
          email: 'ali@pharmex.iq',
          expiresAt: DateTime(2026, 12, 14, 14, 0),
        ),
      );
      when(
        () => authRepo.verifyDeviceChange(
          requestId: 'req-123',
          otpCode: '000000',
        ),
      ).thenThrow(const AppException('INVALID_OTP', 'Invalid code'));
      when(
        () => authRepo.verifyDeviceChange(
          requestId: 'req-123',
          otpCode: '111111',
        ),
      ).thenThrow(const AppException('OTP_EXPIRED', 'Code expired'));

      final cubit = buildCubit();
      await cubit.requestDeviceChange();

      await cubit.verifyDeviceChange('000000');
      expect(cubit.state.error, isA<AppException>());
      expect((cubit.state.error as AppException).code, 'INVALID_OTP');

      await cubit.verifyDeviceChange('111111');
      expect((cubit.state.error as AppException).code, 'OTP_EXPIRED');
      await cubit.close();
    });

    test('Scenario 8, 9, 10: valid OTP activates new device, old device blocked, OTP reuse rejected',
        () async {
      when(() => authRepo.requestDeviceChange()).thenAnswer(
        (_) async => DeviceChangeRequestResult(
          requestId: 'req-123',
          email: 'ali@pharmex.iq',
          expiresAt: DateTime(2026, 12, 14, 14, 0),
        ),
      );
      when(
        () => authRepo.verifyDeviceChange(
          requestId: 'req-123',
          otpCode: '654321',
        ),
      ).thenAnswer(
        (_) async => const AuthSessionBundle(
          profile: sampleProfile,
          pharmacy: samplePharmacy,
          boundDevice: newDevice,
        ),
      );
      when(() => subRepo.getCurrentSubscription('pharm-1'))
          .thenAnswer((_) async => activeSub);

      final cubit = buildCubit();
      await cubit.requestDeviceChange();
      await cubit.verifyDeviceChange('654321');

      expect(cubit.state.status, AuthStatus.authenticated);
      expect(cubit.state.boundDevice?.deviceId, 'stable-device-2');
      expect(cubit.state.deviceChangeOtpSent, isFalse);

      // Scenario 10: Attempting to reuse same OTP requestId fails
      final reuseCubit = buildCubit();
      await reuseCubit.requestDeviceChange();
      when(
        () => authRepo.verifyDeviceChange(
          requestId: 'req-123',
          otpCode: '654321',
        ),
      ).thenThrow(
        const AppException('DEVICE_CHANGE_ALREADY_USED', 'Already used'),
      );
      await reuseCubit.verifyDeviceChange('654321');
      expect(
        (reuseCubit.state.error as AppException).code,
        'DEVICE_CHANGE_ALREADY_USED',
      );
      await reuseCubit.close();

      // Scenario 9: Returning to old device after switch is blocked
      when(
        () => authRepo.signIn(
          email: 'ali@pharmex.iq',
          password: 'password123',
        ),
      ).thenThrow(
        const DeviceUnauthorizedException(
          message: 'Blocked',
          registeredDeviceName: 'Galaxy S25',
          registeredPlatform: 'android',
        ),
      );
      await cubit.signIn(email: 'ali@pharmex.iq', password: 'password123');
      expect(cubit.state.status, AuthStatus.deviceBlocked);
      expect(cubit.state.blockedDeviceName, 'Galaxy S25');
      await cubit.close();
    });

    test('signUp requiring email verification transitions cleanly', () async {
      when(
        () => authRepo.signUp(
          email: 'new@pharmex.iq',
          password: 'password123',
          fullName: 'Sara',
          phone: null,
          preferredLocale: 'ar',
        ),
      ).thenAnswer(
        (_) async => const SignUpResult(emailConfirmationRequired: true),
      );

      final cubit = buildCubit();
      await cubit.signUp(
        email: 'new@pharmex.iq',
        password: 'password123',
        fullName: 'Sara',
        preferredLocale: 'ar',
      );

      expect(cubit.state.status, AuthStatus.emailVerificationPending);
      expect(cubit.state.pendingEmail, 'new@pharmex.iq');
      await cubit.close();
    });

    blocTest<AuthCubit, AuthState>(
      'signOut calls repository and resets to unauthenticated',
      build: () {
        when(() => authRepo.signOut()).thenAnswer((_) async {});
        return buildCubit();
      },
      act: (cubit) => cubit.signOut(),
      expect: () => [
        const AuthState(isBusy: true),
        const AuthState(status: AuthStatus.unauthenticated, isBusy: false),
      ],
    );

    test('passwordRecovery stream opens reset state and completePasswordReset authenticates',
        () async {
      final recoveryController = StreamController<bool>();
      when(() => authRepo.onPasswordRecovery)
          .thenAnswer((_) => recoveryController.stream);
      when(() => authRepo.updatePassword('NewPass123!'))
          .thenAnswer((_) async {});
      when(() => authRepo.restoreSession()).thenAnswer(
        (_) async => const AuthSessionBundle(
          profile: sampleProfile,
          pharmacy: samplePharmacy,
          boundDevice: sampleDevice,
        ),
      );
      when(() => subRepo.getCurrentSubscription('pharm-1'))
          .thenAnswer((_) async => activeSub);

      final cubit = buildCubit();
      recoveryController.add(true);
      await Future<void>.delayed(Duration.zero);

      expect(cubit.state.status, AuthStatus.passwordRecovery);

      await cubit.completePasswordReset('NewPass123!');
      expect(cubit.state.status, AuthStatus.authenticated);

      await recoveryController.close();
      await cubit.close();
    });
  });
}
