// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Arabic (`ar`).
class AppLocalizationsAr extends AppLocalizations {
  AppLocalizationsAr([String locale = 'ar']) : super(locale);

  @override
  String get appName => 'PHARMEX';

  @override
  String get appTagline => 'منصة سحابية متكاملة لإدارة الصيدليات';

  @override
  String get loading => 'جارٍ التحميل...';

  @override
  String get retry => 'إعادة المحاولة';

  @override
  String get cancel => 'إلغاء';

  @override
  String get save => 'حفظ';

  @override
  String get update => 'تحديث';

  @override
  String get delete => 'حذف';

  @override
  String get edit => 'تعديل';

  @override
  String get add => 'إضافة';

  @override
  String get confirm => 'تأكيد';

  @override
  String get close => 'إغلاق';

  @override
  String get search => 'بحث';

  @override
  String get clear => 'مسح';

  @override
  String get apply => 'تطبيق';

  @override
  String get reset => 'إعادة ضبط';

  @override
  String get refresh => 'تحديث';

  @override
  String get back => 'رجوع';

  @override
  String get next => 'التالي';

  @override
  String get skip => 'تخطي';

  @override
  String get getStarted => 'ابدأ الآن';

  @override
  String get yes => 'نعم';

  @override
  String get no => 'لا';

  @override
  String get all => 'الكل';

  @override
  String get none => 'لا يوجد';

  @override
  String get optional => 'اختياري';

  @override
  String get requiredField => 'هذا الحقل مطلوب';

  @override
  String get invalidEmail => 'يرجى إدخال بريد إلكتروني صحيح';

  @override
  String get passwordTooShort => 'يجب أن تتكون كلمة المرور من 8 أحرف على الأقل';

  @override
  String get passwordsDoNotMatch => 'كلمتا المرور غير متطابقتين';

  @override
  String get invalidNumber => 'يرجى إدخال رقم صحيح';

  @override
  String get mustBePositive => 'يجب أن تكون القيمة أكبر من صفر';

  @override
  String get mustBeNonNegative => 'لا يمكن أن تكون القيمة سالبة';

  @override
  String get invalidDateRange =>
      'يجب أن يكون تاريخ البداية قبل أو مساوياً لتاريخ النهاية';

  @override
  String get onboardingTitle1 => 'إدارة شاملة لصيدليتك';

  @override
  String get onboardingDesc1 =>
      'نظّم الأدوية والوجبات والمخزون والأسعار وتواريخ الصلاحية ضمن مساحة سحابية معزولة وآمنة لصيدليتك.';

  @override
  String get onboardingTitle2 => 'نقطة بيع سريعة بنظام FEFO';

  @override
  String get onboardingDesc2 =>
      'امسح الباركود وبِع تلقائياً من الوجبة الأقرب انتهاءً وأصدر فواتير فورية دقيقة.';

  @override
  String get onboardingTitle3 => 'تقارير فورية وحماية متقدمة';

  @override
  String get onboardingDesc3 =>
      'راقب المبيعات اليومية والأدوية الأكثر طلباً وتنبيهات الانتهاء مع حماية الحساب بجهاز واحد.';

  @override
  String get loginTitle => 'مرحباً بعودتك';

  @override
  String get loginSubtitle => 'سجّل الدخول لإدارة صيدليتك';

  @override
  String get registerTitle => 'إنشاء حساب صيدلية';

  @override
  String get registerSubtitle => 'ابدأ إدارة صيدليتك باحترافية عبر PHARMEX';

  @override
  String get forgotPasswordTitle => 'استعادة كلمة المرور';

  @override
  String get forgotPasswordSubtitle =>
      'أدخل بريدك الإلكتروني لاستلام رابط إعادة تعيين كلمة المرور';

  @override
  String get emailLabel => 'البريد الإلكتروني';

  @override
  String get emailHint => 'owner@pharmacy.iq';

  @override
  String get passwordLabel => 'كلمة المرور';

  @override
  String get confirmPasswordLabel => 'تأكيد كلمة المرور';

  @override
  String get fullNameLabel => 'الاسم الكامل';

  @override
  String get phoneLabel => 'رقم الهاتف';

  @override
  String get signIn => 'تسجيل الدخول';

  @override
  String get signUp => 'إنشاء الحساب';

  @override
  String get signOut => 'تسجيل الخروج';

  @override
  String get signOutConfirmTitle => 'تسجيل الخروج';

  @override
  String get signOutConfirmMessage =>
      'هل أنت متأكد من رغبتك في تسجيل الخروج من هذا الجهاز؟';

  @override
  String get forgotPasswordLink => 'نسيت كلمة المرور؟';

  @override
  String get sendResetLink => 'إرسال رابط الاستعادة';

  @override
  String get resetLinkSent =>
      'تم إرسال تعليمات استعادة كلمة المرور إلى بريدك الإلكتروني.';

  @override
  String get noAccountPrompt => 'ليس لديك حساب؟';

  @override
  String get haveAccountPrompt => 'لديك حساب بالفعل؟';

  @override
  String get verificationEmailSentTitle => 'تأكيد البريد الإلكتروني';

  @override
  String verificationEmailSentMessage(String email) {
    return 'أرسلنا رابط التفعيل إلى $email. يرجى تأكيد بريدك الإلكتروني قبل تسجيل الدخول.';
  }

  @override
  String get resendVerification => 'إعادة إرسال رابط التأكيد';

  @override
  String get verificationEmailResent => 'تم إرسال رابط التفعيل مجدداً.';

  @override
  String get deviceBlockedTitle => 'جهاز غير مصرّح له';

  @override
  String deviceBlockedMessage(String deviceName) {
    return 'هذا الحساب مرتبط مسبقاً بجهاز آخر ($deviceName). لحماية بيانات صيدليتك، يسمح النظام بتشغيل الحساب على جهاز واحد فقط.';
  }

  @override
  String get deviceRecoveryReasonLabel => 'سبب تغيير الجهاز أو إعادة التثبيت';

  @override
  String get deviceRecoveryReasonHint =>
      'مثال: إعادة تثبيت التطبيق أو الانتقال إلى هاتف جديد';

  @override
  String get submitRecoveryRequest => 'طلب فك ارتباط الجهاز';

  @override
  String get recoveryRequestSubmitted =>
      'تم إرسال طلب الاستعادة بنجاح. سيقوم المسؤول بفك ارتباط الجهاز السابق بعد التحقق.';

  @override
  String get recoveryRequestAlreadyPending =>
      'يوجد طلب استعادة جهاز قيد المراجعة الإدارية حالياً.';

  @override
  String get sendDeviceChangeRequest => 'إرسال طلب تغيير الجهاز';

  @override
  String get deviceChangeStepHint =>
      'سيتم إرسال رمز تحقق إلى بريدك الإلكتروني المسجل لاعتماد هذا الجهاز.';

  @override
  String deviceChangeOtpSentMessage(String email) {
    return 'أرسلنا رمز تحقق مكوناً من 6 أرقام إلى $email. أدخله أدناه لاعتماد هذا الجهاز.';
  }

  @override
  String get otpCodeLabel => 'رمز التحقق (OTP)';

  @override
  String get otpCodeHint => 'أدخل الرمز المكون من 6 أرقام';

  @override
  String get verifyDeviceChangeBtn => 'تحقق وبدّل الجهاز';

  @override
  String get resendOtpCode => 'إعادة إرسال الرمز';

  @override
  String get invalidOtpCode => 'يرجى إدخال رمز تحقق صحيح مكون من 6 أرقام.';

  @override
  String get errorInvalidOrExpiredOtp =>
      'رمز التحقق غير صحيح أو منتهي الصلاحية. يرجى المحاولة مرة أخرى أو طلب رمز جديد.';

  @override
  String get errorOtpRateLimited =>
      'يرجى الانتظار قليلاً قبل طلب رمز تحقق جديد.';

  @override
  String get errorTooManyOtpAttempts =>
      'تم تجاوز الحد المسموح من المحاولات الخاطئة. يرجى طلب رمز تحقق جديد.';

  @override
  String get deviceChangeSuccessMessage => 'تم اعتماد هذا الجهاز بنجاح.';

  @override
  String get deviceStatusBound => 'موثق ومربوط';

  @override
  String get deviceSecuritySection => 'أمان الجهاز';

  @override
  String get boundDeviceLabel => 'الجهاز المرتبط';

  @override
  String get platformLabel => 'المنصة';

  @override
  String get lastVerifiedLabel => 'آخر تحقق';

  @override
  String get pharmacySetupTitle => 'إعداد ملف الصيدلية';

  @override
  String get pharmacySetupSubtitle => 'أنشئ مساحة العمل المستقلة لصيدليتك';

  @override
  String get editPharmacyTitle => 'بيانات الصيدلية';

  @override
  String get pharmacyNameLabel => 'اسم الصيدلية';

  @override
  String get licenseNumberLabel => 'رقم الإجازة / النقابة';

  @override
  String get addressLabel => 'العنوان';

  @override
  String get cityLabel => 'المدينة';

  @override
  String get nearExpiryThresholdLabel => 'نافذة تنبيه قرب الانتهاء (بالأيام)';

  @override
  String get savePharmacyProfile => 'حفظ ملف الصيدلية';

  @override
  String get pharmacyProfileSaved => 'تم حفظ بيانات الصيدلية بنجاح.';

  @override
  String get navDashboard => 'لوحة التحكم';

  @override
  String get navMedicines => 'الأدوية';

  @override
  String get navPos => 'نقطة البيع';

  @override
  String get navInventory => 'المخزون';

  @override
  String get navReports => 'التقارير';

  @override
  String get navSettings => 'الإعدادات';

  @override
  String get navProfile => 'الملف الشخصي';

  @override
  String get navSubscriptions => 'الاشتراك';

  @override
  String get navSalesHistory => 'سجل المبيعات';

  @override
  String get navExpiry => 'الصلاحية';

  @override
  String get dashboardTitle => 'لوحة تحكم الصيدلية';

  @override
  String get todaySales => 'مبيعات اليوم';

  @override
  String get weeklySales => 'المبيعات الأسبوعية';

  @override
  String get monthlySales => 'المبيعات الشهرية';

  @override
  String get totalInvoices => 'إجمالي الفواتير';

  @override
  String get totalMedicines => 'إجمالي الأدوية';

  @override
  String get availableStock => 'المخزون المتاح';

  @override
  String get expiredMedicines => 'وجبات منتهية';

  @override
  String get nearExpiryMedicines => 'قريبة الانتهاء';

  @override
  String unitsCount(int count) {
    return '$count قطعة';
  }

  @override
  String get salesTrendTitle => 'اتجاه المبيعات';

  @override
  String get bestSellingTitle => 'الأدوية الأكثر مبيعاً';

  @override
  String get recentTransactionsTitle => 'أحدث الفواتير';

  @override
  String get lowStockAlertsTitle => 'تنبيهات نقص المخزون';

  @override
  String get viewAll => 'عرض الكل';

  @override
  String get noSalesYet => 'لا توجد مبيعات مسجلة في هذه الفترة.';

  @override
  String get noLowStock => 'جميع الأدوية متوفرة بكميات كافية.';

  @override
  String get medicinesTitle => 'دليل الأدوية';

  @override
  String get searchMedicinesHint =>
      'ابحث بالاسم التجاري أو العلمي أو الشركة أو الباركود...';

  @override
  String get addMedicineTitle => 'إضافة دواء';

  @override
  String get editMedicineTitle => 'تعديل دواء';

  @override
  String get medicineDetailsTitle => 'تفاصيل الدواء';

  @override
  String get barcodeLabel => 'الباركود';

  @override
  String get scanBarcode => 'مسح الباركود';

  @override
  String get medicineNameLabel => 'الاسم التجاري للدواء';

  @override
  String get activeIngredientLabel => 'المادة الفعالة (الاسم العلمي)';

  @override
  String get companyNameLabel => 'الشركة المصنعة';

  @override
  String get dosageLabel => 'التركيز / الجرعة';

  @override
  String get dosageHint => 'مثال: 500 ملغ';

  @override
  String get dosageFormLabel => 'الشكل الصيدلاني';

  @override
  String get purchasePriceLabel => 'سعر الشراء (د.ع)';

  @override
  String get salePriceLabel => 'سعر البيع (د.ع)';

  @override
  String get lowStockThresholdLabel => 'حد تنبيه نقص المخزون';

  @override
  String get notesLabel => 'ملاحظات';

  @override
  String get uploadImage => 'رفع صورة الدواء';

  @override
  String get changeImage => 'تغيير الصورة';

  @override
  String get removeImage => 'إزالة الصورة';

  @override
  String get medicineCreated => 'تمت إضافة الدواء بنجاح.';

  @override
  String get medicineUpdated => 'تم تحديث بيانات الدواء بنجاح.';

  @override
  String get medicineDeleted => 'تم حذف الدواء بنجاح.';

  @override
  String get medicineArchived => 'تمت أرشفة الدواء لارتباطه بفواتير سابقة.';

  @override
  String get deleteMedicineConfirmTitle => 'حذف الدواء';

  @override
  String deleteMedicineConfirmMessage(String name) {
    return 'هل أنت متأكد من حذف \"$name\"؟ سيتم أيضاً حذف الوجبات التي لا ترتبط بفواتير.';
  }

  @override
  String get noMedicinesEmptyTitle => 'لا توجد أدوية';

  @override
  String get noMedicinesEmptySubtitle => 'أضف أول دواء أو غيّر كلمات البحث.';

  @override
  String get totalAvailableQty => 'إجمالي الكمية المتاحة';

  @override
  String get batchesSectionTitle => 'وجبات الدواء';

  @override
  String get manageBatches => 'إدارة الوجبات';

  @override
  String get addBatch => 'إضافة وجبة';

  @override
  String get dosageFormTablet => 'أقراص';

  @override
  String get dosageFormCapsule => 'كبسولات';

  @override
  String get dosageFormSyrup => 'شراب';

  @override
  String get dosageFormSuspension => 'معلق';

  @override
  String get dosageFormSolution => 'محلول';

  @override
  String get dosageFormSpray => 'بخاخ';

  @override
  String get dosageFormCream => 'كريم';

  @override
  String get dosageFormOintment => 'مرهم';

  @override
  String get dosageFormDrops => 'قطرات';

  @override
  String get dosageFormInjection => 'حقن';

  @override
  String get dosageFormOther => 'أخرى';

  @override
  String get scannerTitle => 'ماسح الباركود';

  @override
  String get scannerInstruction => 'وجّه الكاميرا نحو باركود عبوة الدواء';

  @override
  String get scannerManualHint => 'أو أدخل الباركود يدوياً';

  @override
  String get scannerManualSubmit => 'اعتماد الباركود';

  @override
  String get scannerTorchToggle => 'تشغيل الفلاش';

  @override
  String get scannerSwitchCamera => 'تبديل الكاميرا';

  @override
  String barcodeNotFound(String code) {
    return 'لا يوجد دواء مطابق للباركود: $code';
  }

  @override
  String get batchesTitle => 'وجبات الدواء';

  @override
  String get batchNumberLabel => 'رقم الوجبة';

  @override
  String get batchQuantityLabel => 'الكمية';

  @override
  String get expiryDateLabel => 'تاريخ الانتهاء';

  @override
  String get selectExpiryDate => 'اختر تاريخ الانتهاء';

  @override
  String get batchAddedSuccess => 'تم استلام الوجبة وتسجيل حركة المخزون بنجاح.';

  @override
  String get noBatchesEmpty => 'لا توجد وجبات مسجلة لهذا الدواء بعد.';

  @override
  String get expiredLabel => 'منتهي الصلاحية';

  @override
  String get nearExpiryLabel => 'قريب الانتهاء';

  @override
  String get validLabel => 'صالح';

  @override
  String daysRemaining(int days) {
    return 'متبقي $days يوم';
  }

  @override
  String expiredDaysAgo(int days) {
    return 'منتهي منذ $days يوم';
  }

  @override
  String get inventoryTitle => 'إدارة المخزون';

  @override
  String get receiveStock => 'استلام مخزون';

  @override
  String get recordMovement => 'تسجيل حركة';

  @override
  String get movementHistory => 'سجل الحركات';

  @override
  String get stockOverview => 'ملخص المخزون';

  @override
  String get movementTypeLabel => 'نوع الحركة';

  @override
  String get selectBatchLabel => 'اختر الوجبة';

  @override
  String get selectMedicineLabel => 'اختر الدواء';

  @override
  String get movementTypeReceive => 'استلام مخزون';

  @override
  String get movementTypeSale => 'بيع نقطة البيع';

  @override
  String get movementTypeOutgoing => 'صرف مخزني';

  @override
  String get movementTypeDamaged => 'تالف';

  @override
  String get movementTypeExpired => 'إتلاف منتهي الصلاحية';

  @override
  String get movementTypeAdjustmentIn => 'تسوية بالزيادة (+)';

  @override
  String get movementTypeAdjustmentOut => 'تسوية بالنقصان (-)';

  @override
  String get movementRecorded => 'تم تسجيل حركة المخزون بنجاح.';

  @override
  String get noMovementsEmpty => 'لا توجد حركات مخزنية مسجلة بعد.';

  @override
  String balanceAfterLabel(int qty) {
    return 'الرصيد بعد الحركة: $qty';
  }

  @override
  String get expiryManagementTitle => 'إدارة الصلاحية';

  @override
  String get tabNearExpiry => 'قريبة الانتهاء';

  @override
  String get tabExpired => 'منتهية الصلاحية';

  @override
  String get tabCustomRange => 'نطاق مخصص';

  @override
  String get tabAllBatches => 'كل الوجبات';

  @override
  String get startMonthYear => 'شهر وسنة البداية';

  @override
  String get endMonthYear => 'شهر وسنة النهاية';

  @override
  String get monthLabel => 'الشهر';

  @override
  String get yearLabel => 'السنة';

  @override
  String get applyDateFilter => 'تصفية الوجبات';

  @override
  String get noExpiryBatchesEmpty =>
      'لا توجد وجبات مطابقة لفلتر الصلاحية المحدد.';

  @override
  String get markAsExpiredWriteOff => 'إتلاف المنتهي';

  @override
  String get posTitle => 'نقطة البيع (POS)';

  @override
  String get cartTitle => 'سلة المبيعات';

  @override
  String get posSearchHint => 'ابحث عن دواء أو امسح الباركود للإضافة...';

  @override
  String get addToCart => 'إضافة';

  @override
  String get outOfStock => 'نفد المخزون';

  @override
  String inStockCount(int count) {
    return 'متاح: $count';
  }

  @override
  String get cartEmptyTitle => 'السلة فارغة';

  @override
  String get cartEmptySubtitle =>
      'اختر دواءً أو امسح الباركود لبدء عملية بيع جديدة.';

  @override
  String get customerNameLabel => 'اسم العميل (اختياري)';

  @override
  String get paymentMethodLabel => 'طريقة الدفع';

  @override
  String get paymentMethodCash => 'نقدي';

  @override
  String get paymentMethodCard => 'بطاقة';

  @override
  String get paymentMethodTransfer => 'تحويل';

  @override
  String get discountLabel => 'الخصم (د.ع)';

  @override
  String get subtotalLabel => 'المجموع الفرعي';

  @override
  String get totalLabel => 'الإجمالي النهائي';

  @override
  String get completeSale => 'إتمام البيع';

  @override
  String viewCart(int count) {
    return 'عرض السلة ($count)';
  }

  @override
  String saleCompletedSuccess(String invoiceNumber) {
    return 'تم إتمام البيع بنجاح! رقم الفاتورة: $invoiceNumber';
  }

  @override
  String get insufficientStockError => 'الكمية المطلوبة غير متوفرة في المخزون.';

  @override
  String get invoiceDetailsTitle => 'تفاصيل الفاتورة';

  @override
  String get invoiceNumberLabel => 'رقم الفاتورة';

  @override
  String get invoiceDateLabel => 'التاريخ والوقت';

  @override
  String get cashierLabel => 'الكاشير';

  @override
  String batchAllocatedLabel(String batch, String expiry) {
    return 'الوجبة $batch (انتهاء: $expiry)';
  }

  @override
  String get printOrSharePdf => 'طباعة / تصدير PDF';

  @override
  String get salesHistoryTitle => 'سجل المبيعات';

  @override
  String get searchInvoicesHint => 'ابحث برقم الفاتورة أو اسم العميل...';

  @override
  String get noInvoicesEmpty => 'لا توجد فواتير مبيعات مسجلة بعد.';

  @override
  String get reportsTitle => 'التقارير والتحليلات';

  @override
  String get dateRangeLabel => 'النطاق الزمني';

  @override
  String get last7Days => 'آخر 7 أيام';

  @override
  String get last30Days => 'آخر 30 يوماً';

  @override
  String get thisMonth => 'هذا الشهر';

  @override
  String get customDateRange => 'مخصص';

  @override
  String get estimatedProfit => 'إجمالي الربح التقديري';

  @override
  String get totalDiscounts => 'إجمالي الخصومات';

  @override
  String get inventoryCostValue => 'قيمة المخزون بالتكلفة';

  @override
  String get inventoryRetailValue => 'قيمة المخزون بسعر البيع';

  @override
  String get expiredStockValue => 'تكلفة المخزون المنتهي';

  @override
  String get paymentBreakdownTitle => 'المبيعات حسب طريقة الدفع';

  @override
  String get movementSummaryTitle => 'ملخص حركات المخزون';

  @override
  String get subscriptionsTitle => 'خطط الاشتراك';

  @override
  String get currentSubscriptionTitle => 'الاشتراك الحالي';

  @override
  String get subscriptionActiveBadge => 'فعّال';

  @override
  String get subscriptionExpiredBadge => 'منتهي';

  @override
  String get subscriptionNoneBadge => 'لا يوجد اشتراك فعّال';

  @override
  String get subscriptionExpiredBanner =>
      'اشتراكك غير فعّال أو منتهي. بيانات صيدليتك محفوظة بالكامل بوضع القراءة فقط. جدّد اشتراكك لاستئناف المبيعات وتحديث المخزون.';

  @override
  String get renewNow => 'تجديد الاشتراك';

  @override
  String get subscribeNow => 'اشترك الآن';

  @override
  String planDurationDays(int days) {
    return '$days يوماً';
  }

  @override
  String get popularBadge => 'الأكثر توفيراً';

  @override
  String get startsAtLabel => 'تاريخ البدء';

  @override
  String get expiresAtLabel => 'تاريخ الانتهاء';

  @override
  String get remainingDaysLabel => 'الأيام المتبقية';

  @override
  String get paymentHistoryTitle => 'سجل المدفوعات';

  @override
  String get subscriptionHistoryTitle => 'سجل الاشتراكات';

  @override
  String get checkoutTitle => 'إتمام الاشتراك';

  @override
  String get checkoutSummaryTitle => 'ملخص الطلب';

  @override
  String get selectedPlanLabel => 'الخطة المختارة';

  @override
  String get amountDueLabel => 'المبلغ المطلوب';

  @override
  String get proceedToWayl => 'ادفع بأمان عبر Wayl';

  @override
  String get openCheckoutAgain => 'فتح رابط الدفع';

  @override
  String get checkPaymentStatus => 'التحقق من حالة الدفع';

  @override
  String get waylCheckoutNotice =>
      'سيتم نقلك إلى بوابة Wayl الآمنة للدفع بالدينار العراقي (IQD). يتفعّل الاشتراك تلقائياً فور تأكيد الدفع من Wayl.';

  @override
  String get paymentStatusTitle => 'حالة الدفع';

  @override
  String get referenceIdLabel => 'الرقم المرجعي';

  @override
  String get waylTransactionIdLabel => 'معرّف معاملة Wayl';

  @override
  String get paymentStatusPending => 'قيد الانتظار';

  @override
  String get paymentStatusProcessing => 'قيد المعالجة';

  @override
  String get paymentStatusPaid => 'مدفوع';

  @override
  String get paymentStatusFailed => 'فاشل';

  @override
  String get paymentStatusCancelled => 'ملغي';

  @override
  String get paymentStatusRejected => 'مرفوض';

  @override
  String get paymentStatusRefunded => 'مسترد';

  @override
  String get paymentVerifiedPaidMessage =>
      'تم تأكيد الدفع بنجاح! اشتراكك في PHARMEX فعّال الآن.';

  @override
  String get paymentPendingMessage =>
      'بانتظار تأكيد الدفع من Wayl. اضغط تحديث بعد إتمام عملية الدفع.';

  @override
  String get profileTitle => 'الملف الشخصي';

  @override
  String get editProfile => 'تحديث الملف الشخصي';

  @override
  String get profileUpdated => 'تم تحديث الملف الشخصي بنجاح.';

  @override
  String get pharmacySummaryTitle => 'مساحة عمل الصيدلية';

  @override
  String get accountSectionTitle => 'بيانات الحساب';

  @override
  String get settingsTitle => 'الإعدادات';

  @override
  String get languageSectionTitle => 'اللغة والمنطقة';

  @override
  String get languageLabel => 'لغة التطبيق';

  @override
  String get languageArabic => 'العربية';

  @override
  String get languageEnglish => 'English (الإنجليزية)';

  @override
  String get appearanceSectionTitle => 'المظهر';

  @override
  String get themeModeLabel => 'وضع العرض';

  @override
  String get themeSystem => 'تلقائي حسب النظام';

  @override
  String get themeLight => 'فاتح';

  @override
  String get themeDark => 'داكن';

  @override
  String get pharmacyPreferencesTitle => 'تفضيلات الصيدلية';

  @override
  String get securitySectionTitle => 'الأمان والاشتراك';

  @override
  String get currencyNotice => 'العملة المعتمدة: الدينار العراقي (IQD)';

  @override
  String get changePassword => 'تغيير كلمة المرور';

  @override
  String get newPasswordLabel => 'كلمة المرور الجديدة';

  @override
  String get resetPasswordSubtitle =>
      'أدخل كلمة المرور الجديدة وأكّدها لتأمين حسابك.';

  @override
  String get saveNewPassword => 'حفظ كلمة المرور الجديدة';

  @override
  String get passwordUpdated => 'تم تحديث كلمة المرور بنجاح.';

  @override
  String get updateRequiredTitle => 'تحديث إجباري مطلوب';

  @override
  String get updateAvailableTitle => 'يتوفر تحديث جديد';

  @override
  String get updateRequiredMessage =>
      'يلزم تحديث تطبيق PHARMEX إلى الإصدار الجديد للاستمرار في استخدام التطبيق.';

  @override
  String get updateAvailableMessage =>
      'يتوفر إصدار أحدث من تطبيق PHARMEX يتضمن تحسينات وإصلاحات مهمة.';

  @override
  String get currentVersionLabel => 'الإصدار المثبّت';

  @override
  String get latestVersionLabel => 'الإصدار الجديد';

  @override
  String get whatsNewLabel => 'أهم التحسينات والإصلاحات';

  @override
  String get updateNowBtn => 'تحديث الآن';

  @override
  String get laterBtn => 'لاحقاً';

  @override
  String get updateLaunchFailed =>
      'تعذّر فتح رابط التحديث. يرجى المحاولة مرة أخرى.';

  @override
  String get errorNetwork =>
      'تعذّر الاتصال بالشبكة. يرجى التحقق من اتصال الإنترنت.';

  @override
  String get errorUnauthorized =>
      'انتهت الجلسة أو الوصول غير مصرّح به. يرجى تسجيل الدخول مجدداً.';

  @override
  String get errorSubscriptionRequired =>
      'يتطلب تنفيذ هذه العملية وجود اشتراك فعّال.';

  @override
  String get errorPaymentGatewayUnavailable =>
      'مفاتيح بوابة الدفع Wayl غير مهيأة على الخادم بعد.';

  @override
  String get errorGeneric => 'حدث خطأ غير متوقع. يرجى المحاولة مجدداً.';
}
