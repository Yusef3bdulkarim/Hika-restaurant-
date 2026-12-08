// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'هيكا';

  @override
  String get routeNotFound => 'الصفحة غير موجودة';

  @override
  String moneyAmount(String amount) {
    return '$amount ج.م';
  }

  @override
  String timeAm(String time) {
    return '$time ص';
  }

  @override
  String timePm(String time) {
    return '$time م';
  }

  @override
  String buttonLoading(String label) {
    return '$label جار التحميل';
  }

  @override
  String buttonWithPrice(String label, String price) {
    return '$label $price';
  }

  @override
  String get passwordShow => 'إظهار كلمة المرور';

  @override
  String get passwordHide => 'إخفاء كلمة المرور';

  @override
  String fieldCounter(String count, String max) {
    return '$count/$max';
  }

  @override
  String get searchClear => 'مسح البحث';

  @override
  String get qtyIncrease => 'زيادة الكمية';

  @override
  String get qtyDecrease => 'تقليل الكمية';

  @override
  String get qtyRemove => 'حذف من السلة';

  @override
  String qtyValue(String count) {
    return 'الكمية $count';
  }

  @override
  String get ratingStar1 => '1 من 5 سيئ جدا';

  @override
  String get ratingStar2 => '2 من 5 سيئ';

  @override
  String get ratingStar3 => '3 من 5 مقبول';

  @override
  String get ratingStar4 => '4 من 5 جيد';

  @override
  String get ratingStar5 => '5 من 5 ممتاز';

  @override
  String get snackbarUndo => 'تراجع';

  @override
  String get appBarBack => 'رجوع';

  @override
  String get navHome => 'الرئيسية';

  @override
  String get navMenu => 'القائمة';

  @override
  String get navCart => 'السلة';

  @override
  String get navOrders => 'طلباتي';

  @override
  String get navAccount => 'حسابي';

  @override
  String navCartItems(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'السلة $count قطعة',
      zero: 'السلة فارغة',
    );
    return '$_temp0';
  }

  @override
  String get navOrdersActive => 'طلباتي فيه طلب جار';

  @override
  String get sheetClose => 'إغلاق';

  @override
  String get loadingLabel => 'جار التحميل';

  @override
  String get imageFailed => 'تعذر تحميل الصورة';

  @override
  String get imageRetry => 'إعادة التحميل';

  @override
  String imageFailedLabel(String name) {
    return 'تعذر تحميل صورة $name اضغط لإعادة التحميل';
  }

  @override
  String get stampOrderNumber => 'رقم الطلب';

  @override
  String get stampAddedToBalance => 'أضيف إلى رصيدك';

  @override
  String get retry => 'إعادة المحاولة';

  @override
  String get errorScreenTitle => 'حدثت مشكلة من جهتنا';

  @override
  String get errorScreenMessage =>
      'المشكلة من جهتنا وغالبا تحل بإعادة المحاولة بعد دقيقة';

  @override
  String get offlineTitle => 'لا يوجد اتصال بالإنترنت';

  @override
  String get notFoundGoHome => 'العودة للرئيسية';

  @override
  String get welcomeHeadlineLine1 => 'ساخن';

  @override
  String get welcomeHeadlineLine2 => 'سريع';

  @override
  String get welcomeHeadlineLine3 => 'هيكا';

  @override
  String get welcomeLine => 'بيتزا وفطير حتى باب البيت ونقاط مع كل طلب';

  @override
  String get welcomeCreateAccount => 'إنشاء حساب';

  @override
  String get welcomeLogin => 'تسجيل الدخول';

  @override
  String get welcomeGuest => 'المتابعة دون حساب';

  @override
  String get comingSoon => 'قريبا';

  @override
  String get forceUpdateTitle => 'إصدار جديد من هيكا';

  @override
  String get forceUpdateMessage =>
      'هذا الإصدار لم يعد مدعوما ويستغرق التحديث دقيقة واحدة';

  @override
  String get forceUpdateButton => 'تحديث التطبيق';

  @override
  String get storeOpenFailed => 'تعذر فتح المتجر';

  @override
  String get maintenanceTitle => 'نعمل على تحسين التطبيق';

  @override
  String get maintenanceCall => 'الاتصال بالمطعم';

  @override
  String get callOpenFailed => 'تعذر فتح الاتصال';

  @override
  String maintenanceReturnTime(String time) {
    return 'موعد العودة حوالي $time';
  }

  @override
  String get optionalUpdateTitle => 'يتوفر إصدار جديد';

  @override
  String get optionalUpdateMessage =>
      'يوجد إصدار أحدث من التطبيق يمكنك تحميله الآن';

  @override
  String get optionalUpdateButton => 'تحديث';

  @override
  String get optionalUpdateLater => 'ليس الآن';

  @override
  String get splashSlow => 'جار تجهيز القائمة';

  @override
  String get splashOfflineMessage =>
      'يحتاج التطبيق إلى اتصال بالإنترنت أول مرة لتحميل القائمة';

  @override
  String get splashErrorTitle => 'حدثت مشكلة أثناء التشغيل';

  @override
  String get passwordStrengthWeak => 'ضعيف';

  @override
  String get passwordStrengthMedium => 'متوسط';

  @override
  String get passwordStrengthStrong => 'قوي';

  @override
  String passwordStrength(String level) {
    return 'قوة كلمة المرور $level';
  }

  @override
  String get signupTitle => 'إنشاء حساب';

  @override
  String get signupNameLabel => 'الاسم';

  @override
  String get signupNamePlaceholder => 'أحمد محمد';

  @override
  String get signupEmailLabel => 'البريد الإلكتروني';

  @override
  String get signupEmailPlaceholder => 'ahmed@gmail.com';

  @override
  String get signupPhoneLabel => 'رقم الهاتف';

  @override
  String get signupPhonePlaceholder => '01012345678';

  @override
  String get signupPasswordLabel => 'كلمة المرور';

  @override
  String get signupPasswordHint => '8 أحرف على الأقل وإضافة رقم تجعلها أقوى';

  @override
  String get signupSubmit => 'إنشاء حساب';

  @override
  String signupTerms(String terms, String privacy) {
    return 'إنشاء الحساب يعني الموافقة على $terms و$privacy';
  }

  @override
  String get signupTermsLink => 'الشروط';

  @override
  String get signupPrivacyLink => 'سياسة الخصوصية';

  @override
  String get signupLinkOpenFailed => 'تعذر فتح الصفحة';

  @override
  String get signupNameTooShort => 'الاسم قصير جدا';

  @override
  String get signupNameInvalid => 'الاسم غير صالح';

  @override
  String get signupEmailInvalid => 'صيغة البريد الإلكتروني غير صحيحة';

  @override
  String get signupEmailExists => 'يوجد حساب بهذا البريد الإلكتروني';

  @override
  String get signupPhoneInvalid =>
      'يجب أن يتكون رقم الهاتف من 11 رقما ويبدأ بـ 01';

  @override
  String get signupPhoneExists => 'يوجد حساب بهذا الرقم';

  @override
  String get signupPasswordTooShort => 'يجب ألا تقل كلمة المرور عن 8 أحرف';

  @override
  String get signupPasswordTooLong => 'كلمة المرور طويلة جدا';

  @override
  String get signupEmailExistsLogin => 'تسجيل الدخول';

  @override
  String get signupOffline =>
      'لا يوجد اتصال بالإنترنت إنشاء الحساب يحتاج إلى اتصال وستبقى البيانات المكتوبة كما هي';

  @override
  String get signupError =>
      'تعذر إنشاء الحساب بسبب مشكلة من جهتنا غالبا تحل بإعادة المحاولة بعد دقيقة';

  @override
  String get signupSuccess => 'حسابك جاهز تبدأ نقاطك مع أول طلب';
}
