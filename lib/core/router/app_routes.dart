class AppRoutes {
  const AppRoutes._();

  static const String splash = '/';
  static const String onboarding = '/onboarding';
  static const String login = '/login';
  static const String register = '/register';
  static const String forgotPassword = '/forgot-password';
  static const String resetPassword = '/reset-password';
  static const String pharmacySetup = '/pharmacy-setup';
  static const String deviceBlocked = '/device-blocked';

  static const String dashboard = '/dashboard';
  static const String medicines = '/medicines';
  static const String addMedicine = '/medicines/add';
  static String editMedicine(String id) => '/medicines/$id/edit';
  static String medicineDetails(String id) => '/medicines/$id';
  static String medicineBatches(String id) => '/medicines/$id/batches';
  static const String scanner = '/scanner';

  static const String inventory = '/inventory';
  static const String expiry = '/expiry';

  static const String pos = '/pos';
  static const String cart = '/pos/cart';
  static const String salesHistory = '/sales';
  static String invoiceDetails(String id) => '/sales/$id';

  static const String reports = '/reports';
  static const String subscriptions = '/subscriptions';
  static const String checkout = '/subscriptions/checkout';
  static const String paymentStatus = '/subscriptions/payment-status';
  static const String profile = '/profile';
  static const String settings = '/settings';
}
