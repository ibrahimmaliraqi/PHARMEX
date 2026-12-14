import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_ar.dart';
import 'app_localizations_en.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('ar'),
    Locale('en'),
  ];

  /// No description provided for @appName.
  ///
  /// In en, this message translates to:
  /// **'PHARMEX'**
  String get appName;

  /// No description provided for @appTagline.
  ///
  /// In en, this message translates to:
  /// **'Smart Pharmacy SaaS Platform'**
  String get appTagline;

  /// No description provided for @loading.
  ///
  /// In en, this message translates to:
  /// **'Loading...'**
  String get loading;

  /// No description provided for @retry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get retry;

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @save.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get save;

  /// No description provided for @update.
  ///
  /// In en, this message translates to:
  /// **'Update'**
  String get update;

  /// No description provided for @delete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get delete;

  /// No description provided for @edit.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get edit;

  /// No description provided for @add.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get add;

  /// No description provided for @confirm.
  ///
  /// In en, this message translates to:
  /// **'Confirm'**
  String get confirm;

  /// No description provided for @close.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get close;

  /// No description provided for @search.
  ///
  /// In en, this message translates to:
  /// **'Search'**
  String get search;

  /// No description provided for @clear.
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get clear;

  /// No description provided for @apply.
  ///
  /// In en, this message translates to:
  /// **'Apply'**
  String get apply;

  /// No description provided for @reset.
  ///
  /// In en, this message translates to:
  /// **'Reset'**
  String get reset;

  /// No description provided for @refresh.
  ///
  /// In en, this message translates to:
  /// **'Refresh'**
  String get refresh;

  /// No description provided for @back.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get back;

  /// No description provided for @next.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get next;

  /// No description provided for @skip.
  ///
  /// In en, this message translates to:
  /// **'Skip'**
  String get skip;

  /// No description provided for @getStarted.
  ///
  /// In en, this message translates to:
  /// **'Get Started'**
  String get getStarted;

  /// No description provided for @yes.
  ///
  /// In en, this message translates to:
  /// **'Yes'**
  String get yes;

  /// No description provided for @no.
  ///
  /// In en, this message translates to:
  /// **'No'**
  String get no;

  /// No description provided for @all.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get all;

  /// No description provided for @none.
  ///
  /// In en, this message translates to:
  /// **'None'**
  String get none;

  /// No description provided for @optional.
  ///
  /// In en, this message translates to:
  /// **'Optional'**
  String get optional;

  /// No description provided for @requiredField.
  ///
  /// In en, this message translates to:
  /// **'This field is required'**
  String get requiredField;

  /// No description provided for @invalidEmail.
  ///
  /// In en, this message translates to:
  /// **'Please enter a valid email address'**
  String get invalidEmail;

  /// No description provided for @passwordTooShort.
  ///
  /// In en, this message translates to:
  /// **'Password must be at least 8 characters'**
  String get passwordTooShort;

  /// No description provided for @passwordsDoNotMatch.
  ///
  /// In en, this message translates to:
  /// **'Passwords do not match'**
  String get passwordsDoNotMatch;

  /// No description provided for @invalidNumber.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid number'**
  String get invalidNumber;

  /// No description provided for @mustBePositive.
  ///
  /// In en, this message translates to:
  /// **'Value must be greater than zero'**
  String get mustBePositive;

  /// No description provided for @mustBeNonNegative.
  ///
  /// In en, this message translates to:
  /// **'Value cannot be negative'**
  String get mustBeNonNegative;

  /// No description provided for @invalidDateRange.
  ///
  /// In en, this message translates to:
  /// **'Start date must be before or equal to end date'**
  String get invalidDateRange;

  /// No description provided for @onboardingTitle1.
  ///
  /// In en, this message translates to:
  /// **'Complete Pharmacy Control'**
  String get onboardingTitle1;

  /// No description provided for @onboardingDesc1.
  ///
  /// In en, this message translates to:
  /// **'Manage medicines, multi-batch inventory, prices, and expiry dates with isolated cloud data for your pharmacy.'**
  String get onboardingDesc1;

  /// No description provided for @onboardingTitle2.
  ///
  /// In en, this message translates to:
  /// **'Fast POS with FEFO Protection'**
  String get onboardingTitle2;

  /// No description provided for @onboardingDesc2.
  ///
  /// In en, this message translates to:
  /// **'Scan barcodes, sell with automatic First-Expired First-Out batch allocation, and issue instant invoices.'**
  String get onboardingDesc2;

  /// No description provided for @onboardingTitle3.
  ///
  /// In en, this message translates to:
  /// **'Real-Time Analytics & Security'**
  String get onboardingTitle3;

  /// No description provided for @onboardingDesc3.
  ///
  /// In en, this message translates to:
  /// **'Track daily revenue, top medicines, near-expiry alerts, and single-device account protection.'**
  String get onboardingDesc3;

  /// No description provided for @loginTitle.
  ///
  /// In en, this message translates to:
  /// **'Welcome Back'**
  String get loginTitle;

  /// No description provided for @loginSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Sign in to manage your pharmacy'**
  String get loginSubtitle;

  /// No description provided for @registerTitle.
  ///
  /// In en, this message translates to:
  /// **'Create Pharmacy Account'**
  String get registerTitle;

  /// No description provided for @registerSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Start managing your pharmacy with PHARMEX'**
  String get registerSubtitle;

  /// No description provided for @forgotPasswordTitle.
  ///
  /// In en, this message translates to:
  /// **'Reset Password'**
  String get forgotPasswordTitle;

  /// No description provided for @forgotPasswordSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Enter your email address to receive a password reset link'**
  String get forgotPasswordSubtitle;

  /// No description provided for @emailLabel.
  ///
  /// In en, this message translates to:
  /// **'Email Address'**
  String get emailLabel;

  /// No description provided for @emailHint.
  ///
  /// In en, this message translates to:
  /// **'owner@pharmacy.iq'**
  String get emailHint;

  /// No description provided for @passwordLabel.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get passwordLabel;

  /// No description provided for @confirmPasswordLabel.
  ///
  /// In en, this message translates to:
  /// **'Confirm Password'**
  String get confirmPasswordLabel;

  /// No description provided for @fullNameLabel.
  ///
  /// In en, this message translates to:
  /// **'Full Name'**
  String get fullNameLabel;

  /// No description provided for @phoneLabel.
  ///
  /// In en, this message translates to:
  /// **'Phone Number'**
  String get phoneLabel;

  /// No description provided for @signIn.
  ///
  /// In en, this message translates to:
  /// **'Sign In'**
  String get signIn;

  /// No description provided for @signUp.
  ///
  /// In en, this message translates to:
  /// **'Create Account'**
  String get signUp;

  /// No description provided for @signOut.
  ///
  /// In en, this message translates to:
  /// **'Sign Out'**
  String get signOut;

  /// No description provided for @signOutConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Sign Out'**
  String get signOutConfirmTitle;

  /// No description provided for @signOutConfirmMessage.
  ///
  /// In en, this message translates to:
  /// **'Are you sure you want to sign out of PHARMEX on this device?'**
  String get signOutConfirmMessage;

  /// No description provided for @forgotPasswordLink.
  ///
  /// In en, this message translates to:
  /// **'Forgot password?'**
  String get forgotPasswordLink;

  /// No description provided for @sendResetLink.
  ///
  /// In en, this message translates to:
  /// **'Send Reset Link'**
  String get sendResetLink;

  /// No description provided for @resetLinkSent.
  ///
  /// In en, this message translates to:
  /// **'Password reset instructions were sent to your email.'**
  String get resetLinkSent;

  /// No description provided for @noAccountPrompt.
  ///
  /// In en, this message translates to:
  /// **'Don\'t have an account?'**
  String get noAccountPrompt;

  /// No description provided for @haveAccountPrompt.
  ///
  /// In en, this message translates to:
  /// **'Already have an account?'**
  String get haveAccountPrompt;

  /// No description provided for @verificationEmailSentTitle.
  ///
  /// In en, this message translates to:
  /// **'Verify Your Email'**
  String get verificationEmailSentTitle;

  /// No description provided for @verificationEmailSentMessage.
  ///
  /// In en, this message translates to:
  /// **'We sent a confirmation link to {email}. Please verify your email before signing in.'**
  String verificationEmailSentMessage(String email);

  /// No description provided for @resendVerification.
  ///
  /// In en, this message translates to:
  /// **'Resend Verification Email'**
  String get resendVerification;

  /// No description provided for @verificationEmailResent.
  ///
  /// In en, this message translates to:
  /// **'Verification email sent again.'**
  String get verificationEmailResent;

  /// No description provided for @deviceBlockedTitle.
  ///
  /// In en, this message translates to:
  /// **'Unauthorized Device'**
  String get deviceBlockedTitle;

  /// No description provided for @deviceBlockedMessage.
  ///
  /// In en, this message translates to:
  /// **'This account is locked to another authorized device ({deviceName}). To protect your pharmacy data, each account can only run on one device at a time.'**
  String deviceBlockedMessage(String deviceName);

  /// No description provided for @deviceRecoveryReasonLabel.
  ///
  /// In en, this message translates to:
  /// **'Reason for device change or reinstall'**
  String get deviceRecoveryReasonLabel;

  /// No description provided for @deviceRecoveryReasonHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. App reinstalled or switched to a new pharmacy phone'**
  String get deviceRecoveryReasonHint;

  /// No description provided for @submitRecoveryRequest.
  ///
  /// In en, this message translates to:
  /// **'Request Device Unlink'**
  String get submitRecoveryRequest;

  /// No description provided for @recoveryRequestSubmitted.
  ///
  /// In en, this message translates to:
  /// **'Recovery request submitted. An administrator will unlink your previous device after verification.'**
  String get recoveryRequestSubmitted;

  /// No description provided for @recoveryRequestAlreadyPending.
  ///
  /// In en, this message translates to:
  /// **'A device recovery request is already pending administrative review.'**
  String get recoveryRequestAlreadyPending;

  /// No description provided for @sendDeviceChangeRequest.
  ///
  /// In en, this message translates to:
  /// **'Send Device Change Request'**
  String get sendDeviceChangeRequest;

  /// No description provided for @deviceChangeStepHint.
  ///
  /// In en, this message translates to:
  /// **'A verification code will be sent to your registered email address to authorize this device.'**
  String get deviceChangeStepHint;

  /// No description provided for @deviceChangeOtpSentMessage.
  ///
  /// In en, this message translates to:
  /// **'We sent a 6-digit verification code to {email}. Enter it below to authorize this device.'**
  String deviceChangeOtpSentMessage(String email);

  /// No description provided for @otpCodeLabel.
  ///
  /// In en, this message translates to:
  /// **'Verification Code (OTP)'**
  String get otpCodeLabel;

  /// No description provided for @otpCodeHint.
  ///
  /// In en, this message translates to:
  /// **'Enter 6-digit code'**
  String get otpCodeHint;

  /// No description provided for @verifyDeviceChangeBtn.
  ///
  /// In en, this message translates to:
  /// **'Verify & Switch Device'**
  String get verifyDeviceChangeBtn;

  /// No description provided for @resendOtpCode.
  ///
  /// In en, this message translates to:
  /// **'Resend Code'**
  String get resendOtpCode;

  /// No description provided for @invalidOtpCode.
  ///
  /// In en, this message translates to:
  /// **'Please enter a valid 6-digit verification code.'**
  String get invalidOtpCode;

  /// No description provided for @errorInvalidOrExpiredOtp.
  ///
  /// In en, this message translates to:
  /// **'The verification code is invalid or expired. Please try again or request a new code.'**
  String get errorInvalidOrExpiredOtp;

  /// No description provided for @errorOtpRateLimited.
  ///
  /// In en, this message translates to:
  /// **'Please wait a moment before requesting another verification code.'**
  String get errorOtpRateLimited;

  /// No description provided for @errorTooManyOtpAttempts.
  ///
  /// In en, this message translates to:
  /// **'Too many incorrect attempts. Please request a new verification code.'**
  String get errorTooManyOtpAttempts;

  /// No description provided for @deviceChangeSuccessMessage.
  ///
  /// In en, this message translates to:
  /// **'This device has been authorized successfully.'**
  String get deviceChangeSuccessMessage;

  /// No description provided for @deviceStatusBound.
  ///
  /// In en, this message translates to:
  /// **'Authorized & Bound'**
  String get deviceStatusBound;

  /// No description provided for @deviceSecuritySection.
  ///
  /// In en, this message translates to:
  /// **'Device Security'**
  String get deviceSecuritySection;

  /// No description provided for @boundDeviceLabel.
  ///
  /// In en, this message translates to:
  /// **'Bound Device'**
  String get boundDeviceLabel;

  /// No description provided for @platformLabel.
  ///
  /// In en, this message translates to:
  /// **'Platform'**
  String get platformLabel;

  /// No description provided for @lastVerifiedLabel.
  ///
  /// In en, this message translates to:
  /// **'Last Verified'**
  String get lastVerifiedLabel;

  /// No description provided for @pharmacySetupTitle.
  ///
  /// In en, this message translates to:
  /// **'Pharmacy Profile Setup'**
  String get pharmacySetupTitle;

  /// No description provided for @pharmacySetupSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Configure your independent pharmacy workspace'**
  String get pharmacySetupSubtitle;

  /// No description provided for @editPharmacyTitle.
  ///
  /// In en, this message translates to:
  /// **'Pharmacy Details'**
  String get editPharmacyTitle;

  /// No description provided for @pharmacyNameLabel.
  ///
  /// In en, this message translates to:
  /// **'Pharmacy Name'**
  String get pharmacyNameLabel;

  /// No description provided for @licenseNumberLabel.
  ///
  /// In en, this message translates to:
  /// **'Syndicate / License Number'**
  String get licenseNumberLabel;

  /// No description provided for @addressLabel.
  ///
  /// In en, this message translates to:
  /// **'Address'**
  String get addressLabel;

  /// No description provided for @cityLabel.
  ///
  /// In en, this message translates to:
  /// **'City'**
  String get cityLabel;

  /// No description provided for @nearExpiryThresholdLabel.
  ///
  /// In en, this message translates to:
  /// **'Near-Expiry Alert Window (Days)'**
  String get nearExpiryThresholdLabel;

  /// No description provided for @savePharmacyProfile.
  ///
  /// In en, this message translates to:
  /// **'Save Pharmacy Profile'**
  String get savePharmacyProfile;

  /// No description provided for @pharmacyProfileSaved.
  ///
  /// In en, this message translates to:
  /// **'Pharmacy profile saved successfully.'**
  String get pharmacyProfileSaved;

  /// No description provided for @navDashboard.
  ///
  /// In en, this message translates to:
  /// **'Dashboard'**
  String get navDashboard;

  /// No description provided for @navMedicines.
  ///
  /// In en, this message translates to:
  /// **'Medicines'**
  String get navMedicines;

  /// No description provided for @navPos.
  ///
  /// In en, this message translates to:
  /// **'POS'**
  String get navPos;

  /// No description provided for @navInventory.
  ///
  /// In en, this message translates to:
  /// **'Inventory'**
  String get navInventory;

  /// No description provided for @navReports.
  ///
  /// In en, this message translates to:
  /// **'Reports'**
  String get navReports;

  /// No description provided for @navSettings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get navSettings;

  /// No description provided for @navProfile.
  ///
  /// In en, this message translates to:
  /// **'Profile'**
  String get navProfile;

  /// No description provided for @navSubscriptions.
  ///
  /// In en, this message translates to:
  /// **'Subscription'**
  String get navSubscriptions;

  /// No description provided for @navSalesHistory.
  ///
  /// In en, this message translates to:
  /// **'Sales History'**
  String get navSalesHistory;

  /// No description provided for @navExpiry.
  ///
  /// In en, this message translates to:
  /// **'Expiry Alerts'**
  String get navExpiry;

  /// No description provided for @dashboardTitle.
  ///
  /// In en, this message translates to:
  /// **'Pharmacy Dashboard'**
  String get dashboardTitle;

  /// No description provided for @todaySales.
  ///
  /// In en, this message translates to:
  /// **'Today\'s Sales'**
  String get todaySales;

  /// No description provided for @weeklySales.
  ///
  /// In en, this message translates to:
  /// **'Weekly Sales'**
  String get weeklySales;

  /// No description provided for @monthlySales.
  ///
  /// In en, this message translates to:
  /// **'Monthly Sales'**
  String get monthlySales;

  /// No description provided for @totalInvoices.
  ///
  /// In en, this message translates to:
  /// **'Total Invoices'**
  String get totalInvoices;

  /// No description provided for @totalMedicines.
  ///
  /// In en, this message translates to:
  /// **'Total Medicines'**
  String get totalMedicines;

  /// No description provided for @availableStock.
  ///
  /// In en, this message translates to:
  /// **'Available Stock'**
  String get availableStock;

  /// No description provided for @expiredMedicines.
  ///
  /// In en, this message translates to:
  /// **'Expired Batches'**
  String get expiredMedicines;

  /// No description provided for @nearExpiryMedicines.
  ///
  /// In en, this message translates to:
  /// **'Near Expiry'**
  String get nearExpiryMedicines;

  /// No description provided for @unitsCount.
  ///
  /// In en, this message translates to:
  /// **'{count} units'**
  String unitsCount(int count);

  /// No description provided for @salesTrendTitle.
  ///
  /// In en, this message translates to:
  /// **'Sales Trend'**
  String get salesTrendTitle;

  /// No description provided for @bestSellingTitle.
  ///
  /// In en, this message translates to:
  /// **'Best-Selling Medicines'**
  String get bestSellingTitle;

  /// No description provided for @recentTransactionsTitle.
  ///
  /// In en, this message translates to:
  /// **'Recent Invoices'**
  String get recentTransactionsTitle;

  /// No description provided for @lowStockAlertsTitle.
  ///
  /// In en, this message translates to:
  /// **'Low Stock Alerts'**
  String get lowStockAlertsTitle;

  /// No description provided for @viewAll.
  ///
  /// In en, this message translates to:
  /// **'View All'**
  String get viewAll;

  /// No description provided for @noSalesYet.
  ///
  /// In en, this message translates to:
  /// **'No sales recorded in this period.'**
  String get noSalesYet;

  /// No description provided for @noLowStock.
  ///
  /// In en, this message translates to:
  /// **'All medicines are sufficiently stocked.'**
  String get noLowStock;

  /// No description provided for @medicinesTitle.
  ///
  /// In en, this message translates to:
  /// **'Medicines Catalog'**
  String get medicinesTitle;

  /// No description provided for @searchMedicinesHint.
  ///
  /// In en, this message translates to:
  /// **'Search by commercial name, scientific name, company, or barcode...'**
  String get searchMedicinesHint;

  /// No description provided for @addMedicineTitle.
  ///
  /// In en, this message translates to:
  /// **'Add Medicine'**
  String get addMedicineTitle;

  /// No description provided for @editMedicineTitle.
  ///
  /// In en, this message translates to:
  /// **'Edit Medicine'**
  String get editMedicineTitle;

  /// No description provided for @medicineDetailsTitle.
  ///
  /// In en, this message translates to:
  /// **'Medicine Details'**
  String get medicineDetailsTitle;

  /// No description provided for @barcodeLabel.
  ///
  /// In en, this message translates to:
  /// **'Barcode'**
  String get barcodeLabel;

  /// No description provided for @scanBarcode.
  ///
  /// In en, this message translates to:
  /// **'Scan Barcode'**
  String get scanBarcode;

  /// No description provided for @medicineNameLabel.
  ///
  /// In en, this message translates to:
  /// **'Commercial Medicine Name'**
  String get medicineNameLabel;

  /// No description provided for @activeIngredientLabel.
  ///
  /// In en, this message translates to:
  /// **'Active Ingredient (Scientific Name)'**
  String get activeIngredientLabel;

  /// No description provided for @companyNameLabel.
  ///
  /// In en, this message translates to:
  /// **'Manufacturer / Company'**
  String get companyNameLabel;

  /// No description provided for @dosageLabel.
  ///
  /// In en, this message translates to:
  /// **'Dosage Strength'**
  String get dosageLabel;

  /// No description provided for @dosageHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. 500 mg'**
  String get dosageHint;

  /// No description provided for @dosageFormLabel.
  ///
  /// In en, this message translates to:
  /// **'Dosage Form'**
  String get dosageFormLabel;

  /// No description provided for @purchasePriceLabel.
  ///
  /// In en, this message translates to:
  /// **'Purchase Price (IQD)'**
  String get purchasePriceLabel;

  /// No description provided for @salePriceLabel.
  ///
  /// In en, this message translates to:
  /// **'Sale Price (IQD)'**
  String get salePriceLabel;

  /// No description provided for @lowStockThresholdLabel.
  ///
  /// In en, this message translates to:
  /// **'Low Stock Alert Threshold'**
  String get lowStockThresholdLabel;

  /// No description provided for @notesLabel.
  ///
  /// In en, this message translates to:
  /// **'Notes'**
  String get notesLabel;

  /// No description provided for @uploadImage.
  ///
  /// In en, this message translates to:
  /// **'Upload Medicine Image'**
  String get uploadImage;

  /// No description provided for @changeImage.
  ///
  /// In en, this message translates to:
  /// **'Change Image'**
  String get changeImage;

  /// No description provided for @removeImage.
  ///
  /// In en, this message translates to:
  /// **'Remove Image'**
  String get removeImage;

  /// No description provided for @medicineCreated.
  ///
  /// In en, this message translates to:
  /// **'Medicine added successfully.'**
  String get medicineCreated;

  /// No description provided for @medicineUpdated.
  ///
  /// In en, this message translates to:
  /// **'Medicine updated successfully.'**
  String get medicineUpdated;

  /// No description provided for @medicineDeleted.
  ///
  /// In en, this message translates to:
  /// **'Medicine deleted successfully.'**
  String get medicineDeleted;

  /// No description provided for @medicineArchived.
  ///
  /// In en, this message translates to:
  /// **'Medicine archived because it appears on existing invoices.'**
  String get medicineArchived;

  /// No description provided for @deleteMedicineConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete Medicine'**
  String get deleteMedicineConfirmTitle;

  /// No description provided for @deleteMedicineConfirmMessage.
  ///
  /// In en, this message translates to:
  /// **'Are you sure you want to delete \"{name}\"? Batches without sales will also be removed.'**
  String deleteMedicineConfirmMessage(String name);

  /// No description provided for @noMedicinesEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No Medicines Found'**
  String get noMedicinesEmptyTitle;

  /// No description provided for @noMedicinesEmptySubtitle.
  ///
  /// In en, this message translates to:
  /// **'Add your first medicine or adjust your search query.'**
  String get noMedicinesEmptySubtitle;

  /// No description provided for @totalAvailableQty.
  ///
  /// In en, this message translates to:
  /// **'Total Available Quantity'**
  String get totalAvailableQty;

  /// No description provided for @batchesSectionTitle.
  ///
  /// In en, this message translates to:
  /// **'Medicine Batches'**
  String get batchesSectionTitle;

  /// No description provided for @manageBatches.
  ///
  /// In en, this message translates to:
  /// **'Manage Batches'**
  String get manageBatches;

  /// No description provided for @addBatch.
  ///
  /// In en, this message translates to:
  /// **'Add Batch'**
  String get addBatch;

  /// No description provided for @dosageFormTablet.
  ///
  /// In en, this message translates to:
  /// **'Tablet'**
  String get dosageFormTablet;

  /// No description provided for @dosageFormCapsule.
  ///
  /// In en, this message translates to:
  /// **'Capsule'**
  String get dosageFormCapsule;

  /// No description provided for @dosageFormSyrup.
  ///
  /// In en, this message translates to:
  /// **'Syrup'**
  String get dosageFormSyrup;

  /// No description provided for @dosageFormSuspension.
  ///
  /// In en, this message translates to:
  /// **'Suspension'**
  String get dosageFormSuspension;

  /// No description provided for @dosageFormSolution.
  ///
  /// In en, this message translates to:
  /// **'Solution'**
  String get dosageFormSolution;

  /// No description provided for @dosageFormSpray.
  ///
  /// In en, this message translates to:
  /// **'Spray'**
  String get dosageFormSpray;

  /// No description provided for @dosageFormCream.
  ///
  /// In en, this message translates to:
  /// **'Cream'**
  String get dosageFormCream;

  /// No description provided for @dosageFormOintment.
  ///
  /// In en, this message translates to:
  /// **'Ointment'**
  String get dosageFormOintment;

  /// No description provided for @dosageFormDrops.
  ///
  /// In en, this message translates to:
  /// **'Drops'**
  String get dosageFormDrops;

  /// No description provided for @dosageFormInjection.
  ///
  /// In en, this message translates to:
  /// **'Injection'**
  String get dosageFormInjection;

  /// No description provided for @dosageFormOther.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get dosageFormOther;

  /// No description provided for @scannerTitle.
  ///
  /// In en, this message translates to:
  /// **'Barcode Scanner'**
  String get scannerTitle;

  /// No description provided for @scannerInstruction.
  ///
  /// In en, this message translates to:
  /// **'Point the camera at the medicine barcode'**
  String get scannerInstruction;

  /// No description provided for @scannerManualHint.
  ///
  /// In en, this message translates to:
  /// **'Or enter barcode manually'**
  String get scannerManualHint;

  /// No description provided for @scannerManualSubmit.
  ///
  /// In en, this message translates to:
  /// **'Use Barcode'**
  String get scannerManualSubmit;

  /// No description provided for @scannerTorchToggle.
  ///
  /// In en, this message translates to:
  /// **'Toggle Flash'**
  String get scannerTorchToggle;

  /// No description provided for @scannerSwitchCamera.
  ///
  /// In en, this message translates to:
  /// **'Switch Camera'**
  String get scannerSwitchCamera;

  /// No description provided for @barcodeNotFound.
  ///
  /// In en, this message translates to:
  /// **'No medicine matched barcode: {code}'**
  String barcodeNotFound(String code);

  /// No description provided for @batchesTitle.
  ///
  /// In en, this message translates to:
  /// **'Medicine Batches'**
  String get batchesTitle;

  /// No description provided for @batchNumberLabel.
  ///
  /// In en, this message translates to:
  /// **'Batch Number'**
  String get batchNumberLabel;

  /// No description provided for @batchQuantityLabel.
  ///
  /// In en, this message translates to:
  /// **'Quantity'**
  String get batchQuantityLabel;

  /// No description provided for @expiryDateLabel.
  ///
  /// In en, this message translates to:
  /// **'Expiry Date'**
  String get expiryDateLabel;

  /// No description provided for @selectExpiryDate.
  ///
  /// In en, this message translates to:
  /// **'Select Expiry Date'**
  String get selectExpiryDate;

  /// No description provided for @batchAddedSuccess.
  ///
  /// In en, this message translates to:
  /// **'Batch received and inventory movement logged.'**
  String get batchAddedSuccess;

  /// No description provided for @noBatchesEmpty.
  ///
  /// In en, this message translates to:
  /// **'No batches registered for this medicine yet.'**
  String get noBatchesEmpty;

  /// No description provided for @expiredLabel.
  ///
  /// In en, this message translates to:
  /// **'Expired'**
  String get expiredLabel;

  /// No description provided for @nearExpiryLabel.
  ///
  /// In en, this message translates to:
  /// **'Near Expiry'**
  String get nearExpiryLabel;

  /// No description provided for @validLabel.
  ///
  /// In en, this message translates to:
  /// **'Valid'**
  String get validLabel;

  /// No description provided for @daysRemaining.
  ///
  /// In en, this message translates to:
  /// **'{days} days left'**
  String daysRemaining(int days);

  /// No description provided for @expiredDaysAgo.
  ///
  /// In en, this message translates to:
  /// **'Expired {days} days ago'**
  String expiredDaysAgo(int days);

  /// No description provided for @inventoryTitle.
  ///
  /// In en, this message translates to:
  /// **'Inventory Management'**
  String get inventoryTitle;

  /// No description provided for @receiveStock.
  ///
  /// In en, this message translates to:
  /// **'Receive Stock'**
  String get receiveStock;

  /// No description provided for @recordMovement.
  ///
  /// In en, this message translates to:
  /// **'Record Movement'**
  String get recordMovement;

  /// No description provided for @movementHistory.
  ///
  /// In en, this message translates to:
  /// **'Movement History'**
  String get movementHistory;

  /// No description provided for @stockOverview.
  ///
  /// In en, this message translates to:
  /// **'Stock Overview'**
  String get stockOverview;

  /// No description provided for @movementTypeLabel.
  ///
  /// In en, this message translates to:
  /// **'Movement Type'**
  String get movementTypeLabel;

  /// No description provided for @selectBatchLabel.
  ///
  /// In en, this message translates to:
  /// **'Select Batch'**
  String get selectBatchLabel;

  /// No description provided for @selectMedicineLabel.
  ///
  /// In en, this message translates to:
  /// **'Select Medicine'**
  String get selectMedicineLabel;

  /// No description provided for @movementTypeReceive.
  ///
  /// In en, this message translates to:
  /// **'Receive Stock'**
  String get movementTypeReceive;

  /// No description provided for @movementTypeSale.
  ///
  /// In en, this message translates to:
  /// **'POS Sale'**
  String get movementTypeSale;

  /// No description provided for @movementTypeOutgoing.
  ///
  /// In en, this message translates to:
  /// **'Outgoing Stock'**
  String get movementTypeOutgoing;

  /// No description provided for @movementTypeDamaged.
  ///
  /// In en, this message translates to:
  /// **'Damaged Stock'**
  String get movementTypeDamaged;

  /// No description provided for @movementTypeExpired.
  ///
  /// In en, this message translates to:
  /// **'Expired Write-Off'**
  String get movementTypeExpired;

  /// No description provided for @movementTypeAdjustmentIn.
  ///
  /// In en, this message translates to:
  /// **'Adjustment (+)'**
  String get movementTypeAdjustmentIn;

  /// No description provided for @movementTypeAdjustmentOut.
  ///
  /// In en, this message translates to:
  /// **'Adjustment (-)'**
  String get movementTypeAdjustmentOut;

  /// No description provided for @movementRecorded.
  ///
  /// In en, this message translates to:
  /// **'Inventory movement recorded successfully.'**
  String get movementRecorded;

  /// No description provided for @noMovementsEmpty.
  ///
  /// In en, this message translates to:
  /// **'No inventory movements recorded yet.'**
  String get noMovementsEmpty;

  /// No description provided for @balanceAfterLabel.
  ///
  /// In en, this message translates to:
  /// **'Balance After: {qty}'**
  String balanceAfterLabel(int qty);

  /// No description provided for @expiryManagementTitle.
  ///
  /// In en, this message translates to:
  /// **'Expiry Management'**
  String get expiryManagementTitle;

  /// No description provided for @tabNearExpiry.
  ///
  /// In en, this message translates to:
  /// **'Near Expiry'**
  String get tabNearExpiry;

  /// No description provided for @tabExpired.
  ///
  /// In en, this message translates to:
  /// **'Expired'**
  String get tabExpired;

  /// No description provided for @tabCustomRange.
  ///
  /// In en, this message translates to:
  /// **'Custom Range'**
  String get tabCustomRange;

  /// No description provided for @tabAllBatches.
  ///
  /// In en, this message translates to:
  /// **'All Batches'**
  String get tabAllBatches;

  /// No description provided for @startMonthYear.
  ///
  /// In en, this message translates to:
  /// **'Start Month / Year'**
  String get startMonthYear;

  /// No description provided for @endMonthYear.
  ///
  /// In en, this message translates to:
  /// **'End Month / Year'**
  String get endMonthYear;

  /// No description provided for @monthLabel.
  ///
  /// In en, this message translates to:
  /// **'Month'**
  String get monthLabel;

  /// No description provided for @yearLabel.
  ///
  /// In en, this message translates to:
  /// **'Year'**
  String get yearLabel;

  /// No description provided for @applyDateFilter.
  ///
  /// In en, this message translates to:
  /// **'Filter Batches'**
  String get applyDateFilter;

  /// No description provided for @noExpiryBatchesEmpty.
  ///
  /// In en, this message translates to:
  /// **'No batches match the selected expiry filter.'**
  String get noExpiryBatchesEmpty;

  /// No description provided for @markAsExpiredWriteOff.
  ///
  /// In en, this message translates to:
  /// **'Write Off Expired'**
  String get markAsExpiredWriteOff;

  /// No description provided for @posTitle.
  ///
  /// In en, this message translates to:
  /// **'Point of Sale (POS)'**
  String get posTitle;

  /// No description provided for @cartTitle.
  ///
  /// In en, this message translates to:
  /// **'Shopping Cart'**
  String get cartTitle;

  /// No description provided for @posSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search medicine or scan barcode to add...'**
  String get posSearchHint;

  /// No description provided for @addToCart.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get addToCart;

  /// No description provided for @outOfStock.
  ///
  /// In en, this message translates to:
  /// **'Out of Stock'**
  String get outOfStock;

  /// No description provided for @inStockCount.
  ///
  /// In en, this message translates to:
  /// **'{count} in stock'**
  String inStockCount(int count);

  /// No description provided for @cartEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'Cart is Empty'**
  String get cartEmptyTitle;

  /// No description provided for @cartEmptySubtitle.
  ///
  /// In en, this message translates to:
  /// **'Tap a medicine or scan a barcode to start a new sale.'**
  String get cartEmptySubtitle;

  /// No description provided for @customerNameLabel.
  ///
  /// In en, this message translates to:
  /// **'Customer Name (Optional)'**
  String get customerNameLabel;

  /// No description provided for @paymentMethodLabel.
  ///
  /// In en, this message translates to:
  /// **'Payment Method'**
  String get paymentMethodLabel;

  /// No description provided for @paymentMethodCash.
  ///
  /// In en, this message translates to:
  /// **'Cash'**
  String get paymentMethodCash;

  /// No description provided for @paymentMethodCard.
  ///
  /// In en, this message translates to:
  /// **'Card'**
  String get paymentMethodCard;

  /// No description provided for @paymentMethodTransfer.
  ///
  /// In en, this message translates to:
  /// **'Transfer'**
  String get paymentMethodTransfer;

  /// No description provided for @discountLabel.
  ///
  /// In en, this message translates to:
  /// **'Discount (IQD)'**
  String get discountLabel;

  /// No description provided for @subtotalLabel.
  ///
  /// In en, this message translates to:
  /// **'Subtotal'**
  String get subtotalLabel;

  /// No description provided for @totalLabel.
  ///
  /// In en, this message translates to:
  /// **'Final Total'**
  String get totalLabel;

  /// No description provided for @completeSale.
  ///
  /// In en, this message translates to:
  /// **'Complete Sale'**
  String get completeSale;

  /// No description provided for @viewCart.
  ///
  /// In en, this message translates to:
  /// **'View Cart ({count})'**
  String viewCart(int count);

  /// No description provided for @saleCompletedSuccess.
  ///
  /// In en, this message translates to:
  /// **'Sale completed! Invoice {invoiceNumber} created.'**
  String saleCompletedSuccess(String invoiceNumber);

  /// No description provided for @insufficientStockError.
  ///
  /// In en, this message translates to:
  /// **'Insufficient stock available.'**
  String get insufficientStockError;

  /// No description provided for @invoiceDetailsTitle.
  ///
  /// In en, this message translates to:
  /// **'Invoice Details'**
  String get invoiceDetailsTitle;

  /// No description provided for @invoiceNumberLabel.
  ///
  /// In en, this message translates to:
  /// **'Invoice No.'**
  String get invoiceNumberLabel;

  /// No description provided for @invoiceDateLabel.
  ///
  /// In en, this message translates to:
  /// **'Date & Time'**
  String get invoiceDateLabel;

  /// No description provided for @cashierLabel.
  ///
  /// In en, this message translates to:
  /// **'Cashier'**
  String get cashierLabel;

  /// No description provided for @batchAllocatedLabel.
  ///
  /// In en, this message translates to:
  /// **'Batch {batch} (Exp: {expiry})'**
  String batchAllocatedLabel(String batch, String expiry);

  /// No description provided for @printOrSharePdf.
  ///
  /// In en, this message translates to:
  /// **'Print / Export PDF'**
  String get printOrSharePdf;

  /// No description provided for @salesHistoryTitle.
  ///
  /// In en, this message translates to:
  /// **'Sales History'**
  String get salesHistoryTitle;

  /// No description provided for @searchInvoicesHint.
  ///
  /// In en, this message translates to:
  /// **'Search by invoice number or customer name...'**
  String get searchInvoicesHint;

  /// No description provided for @noInvoicesEmpty.
  ///
  /// In en, this message translates to:
  /// **'No invoices recorded yet.'**
  String get noInvoicesEmpty;

  /// No description provided for @reportsTitle.
  ///
  /// In en, this message translates to:
  /// **'Reports & Analytics'**
  String get reportsTitle;

  /// No description provided for @dateRangeLabel.
  ///
  /// In en, this message translates to:
  /// **'Date Range'**
  String get dateRangeLabel;

  /// No description provided for @last7Days.
  ///
  /// In en, this message translates to:
  /// **'Last 7 Days'**
  String get last7Days;

  /// No description provided for @last30Days.
  ///
  /// In en, this message translates to:
  /// **'Last 30 Days'**
  String get last30Days;

  /// No description provided for @thisMonth.
  ///
  /// In en, this message translates to:
  /// **'This Month'**
  String get thisMonth;

  /// No description provided for @customDateRange.
  ///
  /// In en, this message translates to:
  /// **'Custom'**
  String get customDateRange;

  /// No description provided for @estimatedProfit.
  ///
  /// In en, this message translates to:
  /// **'Estimated Gross Profit'**
  String get estimatedProfit;

  /// No description provided for @totalDiscounts.
  ///
  /// In en, this message translates to:
  /// **'Total Discounts'**
  String get totalDiscounts;

  /// No description provided for @inventoryCostValue.
  ///
  /// In en, this message translates to:
  /// **'Stock Cost Value'**
  String get inventoryCostValue;

  /// No description provided for @inventoryRetailValue.
  ///
  /// In en, this message translates to:
  /// **'Stock Retail Value'**
  String get inventoryRetailValue;

  /// No description provided for @expiredStockValue.
  ///
  /// In en, this message translates to:
  /// **'Expired Stock Cost'**
  String get expiredStockValue;

  /// No description provided for @paymentBreakdownTitle.
  ///
  /// In en, this message translates to:
  /// **'Sales by Payment Method'**
  String get paymentBreakdownTitle;

  /// No description provided for @movementSummaryTitle.
  ///
  /// In en, this message translates to:
  /// **'Inventory Movements Summary'**
  String get movementSummaryTitle;

  /// No description provided for @subscriptionsTitle.
  ///
  /// In en, this message translates to:
  /// **'Subscription Plans'**
  String get subscriptionsTitle;

  /// No description provided for @currentSubscriptionTitle.
  ///
  /// In en, this message translates to:
  /// **'Current Subscription'**
  String get currentSubscriptionTitle;

  /// No description provided for @subscriptionActiveBadge.
  ///
  /// In en, this message translates to:
  /// **'Active'**
  String get subscriptionActiveBadge;

  /// No description provided for @subscriptionExpiredBadge.
  ///
  /// In en, this message translates to:
  /// **'Expired'**
  String get subscriptionExpiredBadge;

  /// No description provided for @subscriptionNoneBadge.
  ///
  /// In en, this message translates to:
  /// **'No Active Plan'**
  String get subscriptionNoneBadge;

  /// No description provided for @subscriptionExpiredBanner.
  ///
  /// In en, this message translates to:
  /// **'Your subscription is inactive or expired. Your pharmacy data is safely preserved in read-only mode. Renew to resume POS and stock updates.'**
  String get subscriptionExpiredBanner;

  /// No description provided for @renewNow.
  ///
  /// In en, this message translates to:
  /// **'Renew Subscription'**
  String get renewNow;

  /// No description provided for @subscribeNow.
  ///
  /// In en, this message translates to:
  /// **'Subscribe Now'**
  String get subscribeNow;

  /// No description provided for @planDurationDays.
  ///
  /// In en, this message translates to:
  /// **'{days} days'**
  String planDurationDays(int days);

  /// No description provided for @popularBadge.
  ///
  /// In en, this message translates to:
  /// **'Best Value'**
  String get popularBadge;

  /// No description provided for @startsAtLabel.
  ///
  /// In en, this message translates to:
  /// **'Starts At'**
  String get startsAtLabel;

  /// No description provided for @expiresAtLabel.
  ///
  /// In en, this message translates to:
  /// **'Expires At'**
  String get expiresAtLabel;

  /// No description provided for @remainingDaysLabel.
  ///
  /// In en, this message translates to:
  /// **'Remaining Days'**
  String get remainingDaysLabel;

  /// No description provided for @paymentHistoryTitle.
  ///
  /// In en, this message translates to:
  /// **'Payment History'**
  String get paymentHistoryTitle;

  /// No description provided for @subscriptionHistoryTitle.
  ///
  /// In en, this message translates to:
  /// **'Subscription History'**
  String get subscriptionHistoryTitle;

  /// No description provided for @checkoutTitle.
  ///
  /// In en, this message translates to:
  /// **'Subscription Checkout'**
  String get checkoutTitle;

  /// No description provided for @checkoutSummaryTitle.
  ///
  /// In en, this message translates to:
  /// **'Order Summary'**
  String get checkoutSummaryTitle;

  /// No description provided for @selectedPlanLabel.
  ///
  /// In en, this message translates to:
  /// **'Selected Plan'**
  String get selectedPlanLabel;

  /// No description provided for @amountDueLabel.
  ///
  /// In en, this message translates to:
  /// **'Total Amount'**
  String get amountDueLabel;

  /// No description provided for @proceedToWayl.
  ///
  /// In en, this message translates to:
  /// **'Pay Securely with Wayl'**
  String get proceedToWayl;

  /// No description provided for @openCheckoutAgain.
  ///
  /// In en, this message translates to:
  /// **'Open Payment Link'**
  String get openCheckoutAgain;

  /// No description provided for @checkPaymentStatus.
  ///
  /// In en, this message translates to:
  /// **'Verify Payment Status'**
  String get checkPaymentStatus;

  /// No description provided for @waylCheckoutNotice.
  ///
  /// In en, this message translates to:
  /// **'You will be redirected to Wayl\'s secure Iraqi Dinar (IQD) checkout. Your subscription activates automatically once Wayl confirms payment.'**
  String get waylCheckoutNotice;

  /// No description provided for @paymentStatusTitle.
  ///
  /// In en, this message translates to:
  /// **'Payment Status'**
  String get paymentStatusTitle;

  /// No description provided for @referenceIdLabel.
  ///
  /// In en, this message translates to:
  /// **'Reference ID'**
  String get referenceIdLabel;

  /// No description provided for @waylTransactionIdLabel.
  ///
  /// In en, this message translates to:
  /// **'Wayl Transaction ID'**
  String get waylTransactionIdLabel;

  /// No description provided for @paymentStatusPending.
  ///
  /// In en, this message translates to:
  /// **'Pending'**
  String get paymentStatusPending;

  /// No description provided for @paymentStatusProcessing.
  ///
  /// In en, this message translates to:
  /// **'Processing'**
  String get paymentStatusProcessing;

  /// No description provided for @paymentStatusPaid.
  ///
  /// In en, this message translates to:
  /// **'Paid'**
  String get paymentStatusPaid;

  /// No description provided for @paymentStatusFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed'**
  String get paymentStatusFailed;

  /// No description provided for @paymentStatusCancelled.
  ///
  /// In en, this message translates to:
  /// **'Cancelled'**
  String get paymentStatusCancelled;

  /// No description provided for @paymentStatusRejected.
  ///
  /// In en, this message translates to:
  /// **'Rejected'**
  String get paymentStatusRejected;

  /// No description provided for @paymentStatusRefunded.
  ///
  /// In en, this message translates to:
  /// **'Refunded'**
  String get paymentStatusRefunded;

  /// No description provided for @paymentVerifiedPaidMessage.
  ///
  /// In en, this message translates to:
  /// **'Payment confirmed! Your PHARMEX subscription is now active.'**
  String get paymentVerifiedPaidMessage;

  /// No description provided for @paymentPendingMessage.
  ///
  /// In en, this message translates to:
  /// **'Waiting for Wayl payment confirmation. Tap refresh after completing checkout.'**
  String get paymentPendingMessage;

  /// No description provided for @profileTitle.
  ///
  /// In en, this message translates to:
  /// **'User Profile'**
  String get profileTitle;

  /// No description provided for @editProfile.
  ///
  /// In en, this message translates to:
  /// **'Update Profile'**
  String get editProfile;

  /// No description provided for @profileUpdated.
  ///
  /// In en, this message translates to:
  /// **'Profile updated successfully.'**
  String get profileUpdated;

  /// No description provided for @pharmacySummaryTitle.
  ///
  /// In en, this message translates to:
  /// **'Pharmacy Workspace'**
  String get pharmacySummaryTitle;

  /// No description provided for @accountSectionTitle.
  ///
  /// In en, this message translates to:
  /// **'Account Information'**
  String get accountSectionTitle;

  /// No description provided for @settingsTitle.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settingsTitle;

  /// No description provided for @languageSectionTitle.
  ///
  /// In en, this message translates to:
  /// **'Language & Region'**
  String get languageSectionTitle;

  /// No description provided for @languageLabel.
  ///
  /// In en, this message translates to:
  /// **'Application Language'**
  String get languageLabel;

  /// No description provided for @languageArabic.
  ///
  /// In en, this message translates to:
  /// **'العربية (Arabic)'**
  String get languageArabic;

  /// No description provided for @languageEnglish.
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get languageEnglish;

  /// No description provided for @appearanceSectionTitle.
  ///
  /// In en, this message translates to:
  /// **'Appearance'**
  String get appearanceSectionTitle;

  /// No description provided for @themeModeLabel.
  ///
  /// In en, this message translates to:
  /// **'Theme Mode'**
  String get themeModeLabel;

  /// No description provided for @themeSystem.
  ///
  /// In en, this message translates to:
  /// **'System'**
  String get themeSystem;

  /// No description provided for @themeLight.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get themeLight;

  /// No description provided for @themeDark.
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get themeDark;

  /// No description provided for @pharmacyPreferencesTitle.
  ///
  /// In en, this message translates to:
  /// **'Pharmacy Preferences'**
  String get pharmacyPreferencesTitle;

  /// No description provided for @securitySectionTitle.
  ///
  /// In en, this message translates to:
  /// **'Security & Subscription'**
  String get securitySectionTitle;

  /// No description provided for @currencyNotice.
  ///
  /// In en, this message translates to:
  /// **'Currency: Iraqi Dinar (IQD)'**
  String get currencyNotice;

  /// No description provided for @changePassword.
  ///
  /// In en, this message translates to:
  /// **'Change Password'**
  String get changePassword;

  /// No description provided for @newPasswordLabel.
  ///
  /// In en, this message translates to:
  /// **'New Password'**
  String get newPasswordLabel;

  /// No description provided for @resetPasswordSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Enter and confirm your new password to secure your account.'**
  String get resetPasswordSubtitle;

  /// No description provided for @saveNewPassword.
  ///
  /// In en, this message translates to:
  /// **'Save New Password'**
  String get saveNewPassword;

  /// No description provided for @passwordUpdated.
  ///
  /// In en, this message translates to:
  /// **'Password updated successfully.'**
  String get passwordUpdated;

  /// No description provided for @updateRequiredTitle.
  ///
  /// In en, this message translates to:
  /// **'Update Required'**
  String get updateRequiredTitle;

  /// No description provided for @updateAvailableTitle.
  ///
  /// In en, this message translates to:
  /// **'Update Available'**
  String get updateAvailableTitle;

  /// No description provided for @updateRequiredMessage.
  ///
  /// In en, this message translates to:
  /// **'A new version of PHARMEX is required to continue using the app.'**
  String get updateRequiredMessage;

  /// No description provided for @updateAvailableMessage.
  ///
  /// In en, this message translates to:
  /// **'A newer version of PHARMEX is available with improvements and bug fixes.'**
  String get updateAvailableMessage;

  /// No description provided for @currentVersionLabel.
  ///
  /// In en, this message translates to:
  /// **'Installed Version'**
  String get currentVersionLabel;

  /// No description provided for @latestVersionLabel.
  ///
  /// In en, this message translates to:
  /// **'Latest Version'**
  String get latestVersionLabel;

  /// No description provided for @whatsNewLabel.
  ///
  /// In en, this message translates to:
  /// **'What\'s New'**
  String get whatsNewLabel;

  /// No description provided for @updateNowBtn.
  ///
  /// In en, this message translates to:
  /// **'Update Now'**
  String get updateNowBtn;

  /// No description provided for @laterBtn.
  ///
  /// In en, this message translates to:
  /// **'Later'**
  String get laterBtn;

  /// No description provided for @updateLaunchFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not open the update link. Please try again.'**
  String get updateLaunchFailed;

  /// No description provided for @errorNetwork.
  ///
  /// In en, this message translates to:
  /// **'Network connection failed. Please check your internet connection.'**
  String get errorNetwork;

  /// No description provided for @errorUnauthorized.
  ///
  /// In en, this message translates to:
  /// **'Session expired or unauthorized. Please sign in again.'**
  String get errorUnauthorized;

  /// No description provided for @errorSubscriptionRequired.
  ///
  /// In en, this message translates to:
  /// **'An active subscription is required for this operation.'**
  String get errorSubscriptionRequired;

  /// No description provided for @errorPaymentGatewayUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Wayl payment gateway secrets are not yet configured on the server.'**
  String get errorPaymentGatewayUnavailable;

  /// No description provided for @errorGeneric.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong. Please try again.'**
  String get errorGeneric;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['ar', 'en'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'ar':
      return AppLocalizationsAr();
    case 'en':
      return AppLocalizationsEn();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
