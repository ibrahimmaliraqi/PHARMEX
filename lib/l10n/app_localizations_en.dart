// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appName => 'PHARMEX';

  @override
  String get appTagline => 'Smart Pharmacy SaaS Platform';

  @override
  String get loading => 'Loading...';

  @override
  String get retry => 'Retry';

  @override
  String get cancel => 'Cancel';

  @override
  String get save => 'Save';

  @override
  String get update => 'Update';

  @override
  String get delete => 'Delete';

  @override
  String get edit => 'Edit';

  @override
  String get add => 'Add';

  @override
  String get confirm => 'Confirm';

  @override
  String get close => 'Close';

  @override
  String get search => 'Search';

  @override
  String get clear => 'Clear';

  @override
  String get apply => 'Apply';

  @override
  String get reset => 'Reset';

  @override
  String get refresh => 'Refresh';

  @override
  String get back => 'Back';

  @override
  String get next => 'Next';

  @override
  String get skip => 'Skip';

  @override
  String get getStarted => 'Get Started';

  @override
  String get yes => 'Yes';

  @override
  String get no => 'No';

  @override
  String get all => 'All';

  @override
  String get none => 'None';

  @override
  String get optional => 'Optional';

  @override
  String get requiredField => 'This field is required';

  @override
  String get invalidEmail => 'Please enter a valid email address';

  @override
  String get passwordTooShort => 'Password must be at least 8 characters';

  @override
  String get passwordsDoNotMatch => 'Passwords do not match';

  @override
  String get invalidNumber => 'Enter a valid number';

  @override
  String get mustBePositive => 'Value must be greater than zero';

  @override
  String get mustBeNonNegative => 'Value cannot be negative';

  @override
  String get invalidDateRange =>
      'Start date must be before or equal to end date';

  @override
  String get onboardingTitle1 => 'Complete Pharmacy Control';

  @override
  String get onboardingDesc1 =>
      'Manage medicines, multi-batch inventory, prices, and expiry dates with isolated cloud data for your pharmacy.';

  @override
  String get onboardingTitle2 => 'Fast POS with FEFO Protection';

  @override
  String get onboardingDesc2 =>
      'Scan barcodes, sell with automatic First-Expired First-Out batch allocation, and issue instant invoices.';

  @override
  String get onboardingTitle3 => 'Real-Time Analytics & Security';

  @override
  String get onboardingDesc3 =>
      'Track daily revenue, top medicines, near-expiry alerts, and single-device account protection.';

  @override
  String get loginTitle => 'Welcome Back';

  @override
  String get loginSubtitle => 'Sign in to manage your pharmacy';

  @override
  String get registerTitle => 'Create Pharmacy Account';

  @override
  String get registerSubtitle => 'Start managing your pharmacy with PHARMEX';

  @override
  String get forgotPasswordTitle => 'Reset Password';

  @override
  String get forgotPasswordSubtitle =>
      'Enter your email address to receive a password reset link';

  @override
  String get emailLabel => 'Email Address';

  @override
  String get emailHint => 'owner@pharmacy.iq';

  @override
  String get passwordLabel => 'Password';

  @override
  String get confirmPasswordLabel => 'Confirm Password';

  @override
  String get fullNameLabel => 'Full Name';

  @override
  String get phoneLabel => 'Phone Number';

  @override
  String get signIn => 'Sign In';

  @override
  String get signUp => 'Create Account';

  @override
  String get signOut => 'Sign Out';

  @override
  String get signOutConfirmTitle => 'Sign Out';

  @override
  String get signOutConfirmMessage =>
      'Are you sure you want to sign out of PHARMEX on this device?';

  @override
  String get forgotPasswordLink => 'Forgot password?';

  @override
  String get sendResetLink => 'Send Reset Link';

  @override
  String get resetLinkSent =>
      'Password reset instructions were sent to your email.';

  @override
  String get noAccountPrompt => 'Don\'t have an account?';

  @override
  String get haveAccountPrompt => 'Already have an account?';

  @override
  String get verificationEmailSentTitle => 'Verify Your Email';

  @override
  String verificationEmailSentMessage(String email) {
    return 'We sent a confirmation link to $email. Please verify your email before signing in.';
  }

  @override
  String get resendVerification => 'Resend Verification Email';

  @override
  String get verificationEmailResent => 'Verification email sent again.';

  @override
  String get deviceBlockedTitle => 'Unauthorized Device';

  @override
  String deviceBlockedMessage(String deviceName) {
    return 'This account is locked to another authorized device ($deviceName). To protect your pharmacy data, each account can only run on one device at a time.';
  }

  @override
  String get deviceRecoveryReasonLabel =>
      'Reason for device change or reinstall';

  @override
  String get deviceRecoveryReasonHint =>
      'e.g. App reinstalled or switched to a new pharmacy phone';

  @override
  String get submitRecoveryRequest => 'Request Device Unlink';

  @override
  String get recoveryRequestSubmitted =>
      'Recovery request submitted. An administrator will unlink your previous device after verification.';

  @override
  String get recoveryRequestAlreadyPending =>
      'A device recovery request is already pending administrative review.';

  @override
  String get sendDeviceChangeRequest => 'Send Device Change Request';

  @override
  String get deviceChangeStepHint =>
      'A verification code will be sent to your registered email address to authorize this device.';

  @override
  String deviceChangeOtpSentMessage(String email) {
    return 'We sent a 6-digit verification code to $email. Enter it below to authorize this device.';
  }

  @override
  String get otpCodeLabel => 'Verification Code (OTP)';

  @override
  String get otpCodeHint => 'Enter 6-digit code';

  @override
  String get verifyDeviceChangeBtn => 'Verify & Switch Device';

  @override
  String get resendOtpCode => 'Resend Code';

  @override
  String get invalidOtpCode =>
      'Please enter a valid 6-digit verification code.';

  @override
  String get errorInvalidOrExpiredOtp =>
      'The verification code is invalid or expired. Please try again or request a new code.';

  @override
  String get errorOtpRateLimited =>
      'Please wait a moment before requesting another verification code.';

  @override
  String get errorTooManyOtpAttempts =>
      'Too many incorrect attempts. Please request a new verification code.';

  @override
  String get deviceChangeSuccessMessage =>
      'This device has been authorized successfully.';

  @override
  String get deviceStatusBound => 'Authorized & Bound';

  @override
  String get deviceSecuritySection => 'Device Security';

  @override
  String get boundDeviceLabel => 'Bound Device';

  @override
  String get platformLabel => 'Platform';

  @override
  String get lastVerifiedLabel => 'Last Verified';

  @override
  String get pharmacySetupTitle => 'Pharmacy Profile Setup';

  @override
  String get pharmacySetupSubtitle =>
      'Configure your independent pharmacy workspace';

  @override
  String get editPharmacyTitle => 'Pharmacy Details';

  @override
  String get pharmacyNameLabel => 'Pharmacy Name';

  @override
  String get licenseNumberLabel => 'Syndicate / License Number';

  @override
  String get addressLabel => 'Address';

  @override
  String get cityLabel => 'City';

  @override
  String get nearExpiryThresholdLabel => 'Near-Expiry Alert Window (Days)';

  @override
  String get savePharmacyProfile => 'Save Pharmacy Profile';

  @override
  String get pharmacyProfileSaved => 'Pharmacy profile saved successfully.';

  @override
  String get navDashboard => 'Dashboard';

  @override
  String get navMedicines => 'Medicines';

  @override
  String get navPos => 'POS';

  @override
  String get navInventory => 'Inventory';

  @override
  String get navReports => 'Reports';

  @override
  String get navSettings => 'Settings';

  @override
  String get navProfile => 'Profile';

  @override
  String get navSubscriptions => 'Subscription';

  @override
  String get navSalesHistory => 'Sales History';

  @override
  String get navExpiry => 'Expiry Alerts';

  @override
  String get dashboardTitle => 'Pharmacy Dashboard';

  @override
  String get todaySales => 'Today\'s Sales';

  @override
  String get weeklySales => 'Weekly Sales';

  @override
  String get monthlySales => 'Monthly Sales';

  @override
  String get totalInvoices => 'Total Invoices';

  @override
  String get totalMedicines => 'Total Medicines';

  @override
  String get availableStock => 'Available Stock';

  @override
  String get expiredMedicines => 'Expired Batches';

  @override
  String get nearExpiryMedicines => 'Near Expiry';

  @override
  String unitsCount(int count) {
    return '$count units';
  }

  @override
  String get salesTrendTitle => 'Sales Trend';

  @override
  String get bestSellingTitle => 'Best-Selling Medicines';

  @override
  String get recentTransactionsTitle => 'Recent Invoices';

  @override
  String get lowStockAlertsTitle => 'Low Stock Alerts';

  @override
  String get viewAll => 'View All';

  @override
  String get noSalesYet => 'No sales recorded in this period.';

  @override
  String get noLowStock => 'All medicines are sufficiently stocked.';

  @override
  String get medicinesTitle => 'Medicines Catalog';

  @override
  String get searchMedicinesHint =>
      'Search by commercial name, scientific name, company, or barcode...';

  @override
  String get addMedicineTitle => 'Add Medicine';

  @override
  String get editMedicineTitle => 'Edit Medicine';

  @override
  String get medicineDetailsTitle => 'Medicine Details';

  @override
  String get barcodeLabel => 'Barcode';

  @override
  String get scanBarcode => 'Scan Barcode';

  @override
  String get medicineNameLabel => 'Commercial Medicine Name';

  @override
  String get activeIngredientLabel => 'Active Ingredient (Scientific Name)';

  @override
  String get companyNameLabel => 'Manufacturer / Company';

  @override
  String get dosageLabel => 'Dosage Strength';

  @override
  String get dosageHint => 'e.g. 500 mg';

  @override
  String get dosageFormLabel => 'Dosage Form';

  @override
  String get purchasePriceLabel => 'Purchase Price (IQD)';

  @override
  String get salePriceLabel => 'Sale Price (IQD)';

  @override
  String get lowStockThresholdLabel => 'Low Stock Alert Threshold';

  @override
  String get notesLabel => 'Notes';

  @override
  String get uploadImage => 'Upload Medicine Image';

  @override
  String get changeImage => 'Change Image';

  @override
  String get removeImage => 'Remove Image';

  @override
  String get medicineCreated => 'Medicine added successfully.';

  @override
  String get medicineUpdated => 'Medicine updated successfully.';

  @override
  String get medicineDeleted => 'Medicine deleted successfully.';

  @override
  String get medicineArchived =>
      'Medicine archived because it appears on existing invoices.';

  @override
  String get deleteMedicineConfirmTitle => 'Delete Medicine';

  @override
  String deleteMedicineConfirmMessage(String name) {
    return 'Are you sure you want to delete \"$name\"? Batches without sales will also be removed.';
  }

  @override
  String get noMedicinesEmptyTitle => 'No Medicines Found';

  @override
  String get noMedicinesEmptySubtitle =>
      'Add your first medicine or adjust your search query.';

  @override
  String get totalAvailableQty => 'Total Available Quantity';

  @override
  String get batchesSectionTitle => 'Medicine Batches';

  @override
  String get manageBatches => 'Manage Batches';

  @override
  String get addBatch => 'Add Batch';

  @override
  String get dosageFormTablet => 'Tablet';

  @override
  String get dosageFormCapsule => 'Capsule';

  @override
  String get dosageFormSyrup => 'Syrup';

  @override
  String get dosageFormSuspension => 'Suspension';

  @override
  String get dosageFormSolution => 'Solution';

  @override
  String get dosageFormSpray => 'Spray';

  @override
  String get dosageFormCream => 'Cream';

  @override
  String get dosageFormOintment => 'Ointment';

  @override
  String get dosageFormDrops => 'Drops';

  @override
  String get dosageFormInjection => 'Injection';

  @override
  String get dosageFormOther => 'Other';

  @override
  String get scannerTitle => 'Barcode Scanner';

  @override
  String get scannerInstruction => 'Point the camera at the medicine barcode';

  @override
  String get scannerManualHint => 'Or enter barcode manually';

  @override
  String get scannerManualSubmit => 'Use Barcode';

  @override
  String get scannerTorchToggle => 'Toggle Flash';

  @override
  String get scannerSwitchCamera => 'Switch Camera';

  @override
  String barcodeNotFound(String code) {
    return 'No medicine matched barcode: $code';
  }

  @override
  String get batchesTitle => 'Medicine Batches';

  @override
  String get batchNumberLabel => 'Batch Number';

  @override
  String get batchQuantityLabel => 'Quantity';

  @override
  String get expiryDateLabel => 'Expiry Date';

  @override
  String get selectExpiryDate => 'Select Expiry Date';

  @override
  String get batchAddedSuccess =>
      'Batch received and inventory movement logged.';

  @override
  String get noBatchesEmpty => 'No batches registered for this medicine yet.';

  @override
  String get expiredLabel => 'Expired';

  @override
  String get nearExpiryLabel => 'Near Expiry';

  @override
  String get validLabel => 'Valid';

  @override
  String daysRemaining(int days) {
    return '$days days left';
  }

  @override
  String expiredDaysAgo(int days) {
    return 'Expired $days days ago';
  }

  @override
  String get inventoryTitle => 'Inventory Management';

  @override
  String get receiveStock => 'Receive Stock';

  @override
  String get recordMovement => 'Record Movement';

  @override
  String get movementHistory => 'Movement History';

  @override
  String get stockOverview => 'Stock Overview';

  @override
  String get movementTypeLabel => 'Movement Type';

  @override
  String get selectBatchLabel => 'Select Batch';

  @override
  String get selectMedicineLabel => 'Select Medicine';

  @override
  String get movementTypeReceive => 'Receive Stock';

  @override
  String get movementTypeSale => 'POS Sale';

  @override
  String get movementTypeOutgoing => 'Outgoing Stock';

  @override
  String get movementTypeDamaged => 'Damaged Stock';

  @override
  String get movementTypeExpired => 'Expired Write-Off';

  @override
  String get movementTypeAdjustmentIn => 'Adjustment (+)';

  @override
  String get movementTypeAdjustmentOut => 'Adjustment (-)';

  @override
  String get movementRecorded => 'Inventory movement recorded successfully.';

  @override
  String get noMovementsEmpty => 'No inventory movements recorded yet.';

  @override
  String balanceAfterLabel(int qty) {
    return 'Balance After: $qty';
  }

  @override
  String get expiryManagementTitle => 'Expiry Management';

  @override
  String get tabNearExpiry => 'Near Expiry';

  @override
  String get tabExpired => 'Expired';

  @override
  String get tabCustomRange => 'Custom Range';

  @override
  String get tabAllBatches => 'All Batches';

  @override
  String get startMonthYear => 'Start Month / Year';

  @override
  String get endMonthYear => 'End Month / Year';

  @override
  String get monthLabel => 'Month';

  @override
  String get yearLabel => 'Year';

  @override
  String get applyDateFilter => 'Filter Batches';

  @override
  String get noExpiryBatchesEmpty =>
      'No batches match the selected expiry filter.';

  @override
  String get markAsExpiredWriteOff => 'Write Off Expired';

  @override
  String get posTitle => 'Point of Sale (POS)';

  @override
  String get cartTitle => 'Shopping Cart';

  @override
  String get posSearchHint => 'Search medicine or scan barcode to add...';

  @override
  String get addToCart => 'Add';

  @override
  String get outOfStock => 'Out of Stock';

  @override
  String inStockCount(int count) {
    return '$count in stock';
  }

  @override
  String get cartEmptyTitle => 'Cart is Empty';

  @override
  String get cartEmptySubtitle =>
      'Tap a medicine or scan a barcode to start a new sale.';

  @override
  String get customerNameLabel => 'Customer Name (Optional)';

  @override
  String get paymentMethodLabel => 'Payment Method';

  @override
  String get paymentMethodCash => 'Cash';

  @override
  String get paymentMethodCard => 'Card';

  @override
  String get paymentMethodTransfer => 'Transfer';

  @override
  String get discountLabel => 'Discount (IQD)';

  @override
  String get subtotalLabel => 'Subtotal';

  @override
  String get totalLabel => 'Final Total';

  @override
  String get completeSale => 'Complete Sale';

  @override
  String viewCart(int count) {
    return 'View Cart ($count)';
  }

  @override
  String saleCompletedSuccess(String invoiceNumber) {
    return 'Sale completed! Invoice $invoiceNumber created.';
  }

  @override
  String get insufficientStockError => 'Insufficient stock available.';

  @override
  String get invoiceDetailsTitle => 'Invoice Details';

  @override
  String get invoiceNumberLabel => 'Invoice No.';

  @override
  String get invoiceDateLabel => 'Date & Time';

  @override
  String get cashierLabel => 'Cashier';

  @override
  String batchAllocatedLabel(String batch, String expiry) {
    return 'Batch $batch (Exp: $expiry)';
  }

  @override
  String get printOrSharePdf => 'Print / Export PDF';

  @override
  String get salesHistoryTitle => 'Sales History';

  @override
  String get searchInvoicesHint =>
      'Search by invoice number or customer name...';

  @override
  String get noInvoicesEmpty => 'No invoices recorded yet.';

  @override
  String get reportsTitle => 'Reports & Analytics';

  @override
  String get dateRangeLabel => 'Date Range';

  @override
  String get last7Days => 'Last 7 Days';

  @override
  String get last30Days => 'Last 30 Days';

  @override
  String get thisMonth => 'This Month';

  @override
  String get customDateRange => 'Custom';

  @override
  String get estimatedProfit => 'Estimated Gross Profit';

  @override
  String get totalDiscounts => 'Total Discounts';

  @override
  String get inventoryCostValue => 'Stock Cost Value';

  @override
  String get inventoryRetailValue => 'Stock Retail Value';

  @override
  String get expiredStockValue => 'Expired Stock Cost';

  @override
  String get paymentBreakdownTitle => 'Sales by Payment Method';

  @override
  String get movementSummaryTitle => 'Inventory Movements Summary';

  @override
  String get subscriptionsTitle => 'Subscription Plans';

  @override
  String get currentSubscriptionTitle => 'Current Subscription';

  @override
  String get subscriptionActiveBadge => 'Active';

  @override
  String get subscriptionExpiredBadge => 'Expired';

  @override
  String get subscriptionNoneBadge => 'No Active Plan';

  @override
  String get subscriptionExpiredBanner =>
      'Your subscription is inactive or expired. Your pharmacy data is safely preserved in read-only mode. Renew to resume POS and stock updates.';

  @override
  String get renewNow => 'Renew Subscription';

  @override
  String get subscribeNow => 'Subscribe Now';

  @override
  String planDurationDays(int days) {
    return '$days days';
  }

  @override
  String get popularBadge => 'Best Value';

  @override
  String get startsAtLabel => 'Starts At';

  @override
  String get expiresAtLabel => 'Expires At';

  @override
  String get remainingDaysLabel => 'Remaining Days';

  @override
  String get paymentHistoryTitle => 'Payment History';

  @override
  String get subscriptionHistoryTitle => 'Subscription History';

  @override
  String get checkoutTitle => 'Subscription Checkout';

  @override
  String get checkoutSummaryTitle => 'Order Summary';

  @override
  String get selectedPlanLabel => 'Selected Plan';

  @override
  String get amountDueLabel => 'Total Amount';

  @override
  String get proceedToWayl => 'Pay Securely with Wayl';

  @override
  String get openCheckoutAgain => 'Open Payment Link';

  @override
  String get checkPaymentStatus => 'Verify Payment Status';

  @override
  String get waylCheckoutNotice =>
      'You will be redirected to Wayl\'s secure Iraqi Dinar (IQD) checkout. Your subscription activates automatically once Wayl confirms payment.';

  @override
  String get paymentStatusTitle => 'Payment Status';

  @override
  String get referenceIdLabel => 'Reference ID';

  @override
  String get waylTransactionIdLabel => 'Wayl Transaction ID';

  @override
  String get paymentStatusPending => 'Pending';

  @override
  String get paymentStatusProcessing => 'Processing';

  @override
  String get paymentStatusPaid => 'Paid';

  @override
  String get paymentStatusFailed => 'Failed';

  @override
  String get paymentStatusCancelled => 'Cancelled';

  @override
  String get paymentStatusRejected => 'Rejected';

  @override
  String get paymentStatusRefunded => 'Refunded';

  @override
  String get paymentVerifiedPaidMessage =>
      'Payment confirmed! Your PHARMEX subscription is now active.';

  @override
  String get paymentPendingMessage =>
      'Waiting for Wayl payment confirmation. Tap refresh after completing checkout.';

  @override
  String get profileTitle => 'User Profile';

  @override
  String get editProfile => 'Update Profile';

  @override
  String get profileUpdated => 'Profile updated successfully.';

  @override
  String get pharmacySummaryTitle => 'Pharmacy Workspace';

  @override
  String get accountSectionTitle => 'Account Information';

  @override
  String get settingsTitle => 'Settings';

  @override
  String get languageSectionTitle => 'Language & Region';

  @override
  String get languageLabel => 'Application Language';

  @override
  String get languageArabic => 'العربية (Arabic)';

  @override
  String get languageEnglish => 'English';

  @override
  String get appearanceSectionTitle => 'Appearance';

  @override
  String get themeModeLabel => 'Theme Mode';

  @override
  String get themeSystem => 'System';

  @override
  String get themeLight => 'Light';

  @override
  String get themeDark => 'Dark';

  @override
  String get pharmacyPreferencesTitle => 'Pharmacy Preferences';

  @override
  String get securitySectionTitle => 'Security & Subscription';

  @override
  String get currencyNotice => 'Currency: Iraqi Dinar (IQD)';

  @override
  String get changePassword => 'Change Password';

  @override
  String get newPasswordLabel => 'New Password';

  @override
  String get resetPasswordSubtitle =>
      'Enter and confirm your new password to secure your account.';

  @override
  String get saveNewPassword => 'Save New Password';

  @override
  String get passwordUpdated => 'Password updated successfully.';

  @override
  String get updateRequiredTitle => 'Update Required';

  @override
  String get updateAvailableTitle => 'Update Available';

  @override
  String get updateRequiredMessage =>
      'A new version of PHARMEX is required to continue using the app.';

  @override
  String get updateAvailableMessage =>
      'A newer version of PHARMEX is available with improvements and bug fixes.';

  @override
  String get currentVersionLabel => 'Installed Version';

  @override
  String get latestVersionLabel => 'Latest Version';

  @override
  String get whatsNewLabel => 'What\'s New';

  @override
  String get updateNowBtn => 'Update Now';

  @override
  String get laterBtn => 'Later';

  @override
  String get updateLaunchFailed =>
      'Could not open the update link. Please try again.';

  @override
  String get errorNetwork =>
      'Network connection failed. Please check your internet connection.';

  @override
  String get errorUnauthorized =>
      'Session expired or unauthorized. Please sign in again.';

  @override
  String get errorSubscriptionRequired =>
      'An active subscription is required for this operation.';

  @override
  String get errorPaymentGatewayUnavailable =>
      'Wayl payment gateway secrets are not yet configured on the server.';

  @override
  String get errorGeneric => 'Something went wrong. Please try again.';
}
