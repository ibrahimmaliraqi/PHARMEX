class AppConstants {
  const AppConstants._();

  static const String defaultLocaleCode = 'ar';
  static const String fallbackLocaleCode = 'en';
  static const List<String> supportedLocales = ['ar', 'en'];

  static const double mobileBreakpoint = 720;
  static const double tabletBreakpoint = 1120;

  static const String prefLocaleKey = 'pharmex_locale';
  static const String prefThemeModeKey = 'pharmex_theme_mode';
  static const String prefOnboardingSeenKey = 'pharmex_onboarding_seen';

  static const String secureDeviceIdKey = 'pharmex_device_id';
  static const String secureDevicePrivKey = 'pharmex_device_ed25519_priv';
  static const String secureDevicePubKey = 'pharmex_device_ed25519_pub';
  static const String secureDeviceTokenKey = 'pharmex_device_token';

  static const List<String> dosageForms = [
    'tablet',
    'capsule',
    'syrup',
    'suspension',
    'solution',
    'spray',
    'cream',
    'ointment',
    'drops',
    'injection',
    'other',
  ];

  static const List<String> manualMovementTypes = [
    'receive',
    'outgoing',
    'damaged',
    'expired',
    'adjustment_in',
    'adjustment_out',
  ];

  static const List<String> paymentMethods = [
    'cash',
    'card',
    'transfer',
  ];
}
