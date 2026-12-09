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
/// import 'generated/app_localizations.dart';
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

  /// App name shown in the OS task switcher and the placeholder screen
  ///
  /// In ar, this message translates to:
  /// **'هيكا'**
  String get appTitle;

  /// Shown when the app is opened on an unknown route (e.g. a broken deep link)
  ///
  /// In ar, this message translates to:
  /// **'الصفحة غير موجودة'**
  String get routeNotFound;

  /// An amount in Egyptian pounds. amount is pre-formatted (Western digits, thousands comma). Keep the non-breaking space so the unit never wraps alone.
  ///
  /// In ar, this message translates to:
  /// **'{amount} ج.م'**
  String moneyAmount(String amount);

  /// Clock time before noon, 12h (e.g. 9:30 ص). time is pre-formatted with Western digits. Non-breaking space keeps the period on the same line.
  ///
  /// In ar, this message translates to:
  /// **'{time} ص'**
  String timeAm(String time);

  /// Clock time from noon, 12h (e.g. 9:30 م). time is pre-formatted with Western digits. Non-breaking space keeps the period on the same line.
  ///
  /// In ar, this message translates to:
  /// **'{time} م'**
  String timePm(String time);

  /// Screen-reader label of a button while its action runs. label is the button's own text.
  ///
  /// In ar, this message translates to:
  /// **'{label} جار التحميل'**
  String buttonLoading(String label);

  /// Button text followed by a price, e.g. on the item details add button. price is already formatted with money().
  ///
  /// In ar, this message translates to:
  /// **'{label} {price}'**
  String buttonWithPrice(String label, String price);

  /// Screen-reader label of the eye button while the password is hidden.
  ///
  /// In ar, this message translates to:
  /// **'إظهار كلمة المرور'**
  String get passwordShow;

  /// Screen-reader label of the eye button while the password is shown.
  ///
  /// In ar, this message translates to:
  /// **'إخفاء كلمة المرور'**
  String get passwordHide;

  /// Character counter inside a multiline field, e.g. 0/150. Both numbers are pre-formatted with Western digits.
  ///
  /// In ar, this message translates to:
  /// **'{count}/{max}'**
  String fieldCounter(String count, String max);

  /// Screen-reader label of the clear button inside the search field.
  ///
  /// In ar, this message translates to:
  /// **'مسح البحث'**
  String get searchClear;

  /// Screen-reader label of the plus button in a quantity stepper.
  ///
  /// In ar, this message translates to:
  /// **'زيادة الكمية'**
  String get qtyIncrease;

  /// Screen-reader label of the minus button in a quantity stepper.
  ///
  /// In ar, this message translates to:
  /// **'تقليل الكمية'**
  String get qtyDecrease;

  /// Screen-reader label of the trash button that replaces minus when the quantity is 1 and the item can be removed.
  ///
  /// In ar, this message translates to:
  /// **'حذف من السلة'**
  String get qtyRemove;

  /// Screen-reader text of the quantity stepper count, announced when it changes. count is pre-formatted with Western digits.
  ///
  /// In ar, this message translates to:
  /// **'الكمية {count}'**
  String qtyValue(String count);

  /// Screen-reader label of star 1 in the order rating.
  ///
  /// In ar, this message translates to:
  /// **'1 من 5 سيئ جدا'**
  String get ratingStar1;

  /// Screen-reader label of star 2 in the order rating.
  ///
  /// In ar, this message translates to:
  /// **'2 من 5 سيئ'**
  String get ratingStar2;

  /// Screen-reader label of star 3 in the order rating.
  ///
  /// In ar, this message translates to:
  /// **'3 من 5 مقبول'**
  String get ratingStar3;

  /// Screen-reader label of star 4 in the order rating.
  ///
  /// In ar, this message translates to:
  /// **'4 من 5 جيد'**
  String get ratingStar4;

  /// Screen-reader label of star 5 in the order rating.
  ///
  /// In ar, this message translates to:
  /// **'5 من 5 ممتاز'**
  String get ratingStar5;

  /// Action on a snackbar that undoes what was just done (e.g. removing an item).
  ///
  /// In ar, this message translates to:
  /// **'تراجع'**
  String get snackbarUndo;

  /// Screen reader label of the back button in the app bar.
  ///
  /// In ar, this message translates to:
  /// **'رجوع'**
  String get appBarBack;

  /// Bottom nav tab label: home.
  ///
  /// In ar, this message translates to:
  /// **'الرئيسية'**
  String get navHome;

  /// Bottom nav tab label: the food menu.
  ///
  /// In ar, this message translates to:
  /// **'القائمة'**
  String get navMenu;

  /// Bottom nav tab label: the cart.
  ///
  /// In ar, this message translates to:
  /// **'السلة'**
  String get navCart;

  /// Bottom nav tab label: my orders.
  ///
  /// In ar, this message translates to:
  /// **'طلباتي'**
  String get navOrders;

  /// Bottom nav tab label: my account.
  ///
  /// In ar, this message translates to:
  /// **'حسابي'**
  String get navAccount;

  /// Screen reader label of the cart tab in the bottom nav, with the number of items (quantities, not lines).
  ///
  /// In ar, this message translates to:
  /// **'{count, plural, =0{السلة فارغة} other{السلة {count} قطعة}}'**
  String navCartItems(int count);

  /// Screen reader label of the orders tab in the bottom nav while an order is not yet delivered or cancelled.
  ///
  /// In ar, this message translates to:
  /// **'طلباتي فيه طلب جار'**
  String get navOrdersActive;

  /// Screen reader label of the close button in a bottom sheet header.
  ///
  /// In ar, this message translates to:
  /// **'إغلاق'**
  String get sheetClose;

  /// Screen reader label of a skeleton block shown while content loads.
  ///
  /// In ar, this message translates to:
  /// **'جار التحميل'**
  String get loadingLabel;

  /// Text on a menu photo tile when the photo failed to load.
  ///
  /// In ar, this message translates to:
  /// **'تعذر تحميل الصورة'**
  String get imageFailed;

  /// Action text on a failed menu photo tile: tap to load the photo again.
  ///
  /// In ar, this message translates to:
  /// **'إعادة التحميل'**
  String get imageRetry;

  /// Screen reader label of a failed menu photo tile (a button that reloads the photo).
  ///
  /// In ar, this message translates to:
  /// **'تعذر تحميل صورة {name} اضغط لإعادة التحميل'**
  String imageFailedLabel(String name);

  /// Small label under the order number inside the Hika stamp (order confirmed screen).
  ///
  /// In ar, this message translates to:
  /// **'رقم الطلب'**
  String get stampOrderNumber;

  /// Small label under the cashback amount inside the green Hika stamp (order delivered).
  ///
  /// In ar, this message translates to:
  /// **'أضيف إلى رصيدك'**
  String get stampAddedToBalance;

  /// Button that tries a failed load again.
  ///
  /// In ar, this message translates to:
  /// **'إعادة المحاولة'**
  String get retry;

  /// Default title of the full-screen server error state.
  ///
  /// In ar, this message translates to:
  /// **'حدثت مشكلة من جهتنا'**
  String get errorScreenTitle;

  /// Default message of the full-screen server error state.
  ///
  /// In ar, this message translates to:
  /// **'المشكلة من جهتنا وغالبا تحل بإعادة المحاولة بعد دقيقة'**
  String get errorScreenMessage;

  /// Title of the full-screen offline state (no saved data).
  ///
  /// In ar, this message translates to:
  /// **'لا يوجد اتصال بالإنترنت'**
  String get offlineTitle;

  /// Button on the 404 page that navigates back to the home tab.
  ///
  /// In ar, this message translates to:
  /// **'العودة للرئيسية'**
  String get notFoundGoHome;

  /// Welcome headline, line 1 of 3 (M2-02-Welcome-C, direction ج text 1).
  ///
  /// In ar, this message translates to:
  /// **'ساخن'**
  String get welcomeHeadlineLine1;

  /// Welcome headline, line 2 of 3.
  ///
  /// In ar, this message translates to:
  /// **'سريع'**
  String get welcomeHeadlineLine2;

  /// Welcome headline, line 3 of 3 (drawn in the text color, not primary).
  ///
  /// In ar, this message translates to:
  /// **'هيكا'**
  String get welcomeHeadlineLine3;

  /// Welcome screen line under the headline.
  ///
  /// In ar, this message translates to:
  /// **'بيتزا وفطير حتى باب البيت ونقاط مع كل طلب'**
  String get welcomeLine;

  /// Welcome primary button: opens sign up (placeholder until E3).
  ///
  /// In ar, this message translates to:
  /// **'إنشاء حساب'**
  String get welcomeCreateAccount;

  /// Welcome secondary button: opens log in (placeholder until E3).
  ///
  /// In ar, this message translates to:
  /// **'تسجيل الدخول'**
  String get welcomeLogin;

  /// Welcome text button: continue as a guest to home.
  ///
  /// In ar, this message translates to:
  /// **'المتابعة دون حساب'**
  String get welcomeGuest;

  /// Body of a placeholder page whose feature is not built yet.
  ///
  /// In ar, this message translates to:
  /// **'قريبا'**
  String get comingSoon;

  /// Title on the force update screen.
  ///
  /// In ar, this message translates to:
  /// **'إصدار جديد من هيكا'**
  String get forceUpdateTitle;

  /// Body message on the force update screen.
  ///
  /// In ar, this message translates to:
  /// **'هذا الإصدار لم يعد مدعوما ويستغرق التحديث دقيقة واحدة'**
  String get forceUpdateMessage;

  /// Button on the force update screen that opens the store listing.
  ///
  /// In ar, this message translates to:
  /// **'تحديث التطبيق'**
  String get forceUpdateButton;

  /// Snackbar when the store page for an app update cannot be opened.
  ///
  /// In ar, this message translates to:
  /// **'تعذر فتح المتجر'**
  String get storeOpenFailed;

  /// Title on the maintenance screen.
  ///
  /// In ar, this message translates to:
  /// **'نعمل على تحسين التطبيق'**
  String get maintenanceTitle;

  /// Secondary button on the maintenance screen that opens the dialer with the restaurant phone.
  ///
  /// In ar, this message translates to:
  /// **'الاتصال بالمطعم'**
  String get maintenanceCall;

  /// Snackbar when the dialer cannot be opened.
  ///
  /// In ar, this message translates to:
  /// **'تعذر فتح الاتصال'**
  String get callOpenFailed;

  /// Return time chip on the maintenance screen. time is the return time formatted with l10n.time().
  ///
  /// In ar, this message translates to:
  /// **'موعد العودة حوالي {time}'**
  String maintenanceReturnTime(String time);

  /// Title of the optional update sheet (M8-33-General optional).
  ///
  /// In ar, this message translates to:
  /// **'يتوفر إصدار جديد'**
  String get optionalUpdateTitle;

  /// Fixed line under the optional update sheet title.
  ///
  /// In ar, this message translates to:
  /// **'يوجد إصدار أحدث من التطبيق يمكنك تحميله الآن'**
  String get optionalUpdateMessage;

  /// Optional update sheet button that opens the store and keeps the sheet open.
  ///
  /// In ar, this message translates to:
  /// **'تحديث'**
  String get optionalUpdateButton;

  /// Optional update sheet text button that closes it and continues.
  ///
  /// In ar, this message translates to:
  /// **'ليس الآن'**
  String get optionalUpdateLater;

  /// Line under the splash spinner when loading takes longer than usual.
  ///
  /// In ar, this message translates to:
  /// **'جار تجهيز القائمة'**
  String get splashSlow;

  /// Message on the splash when the first launch has no internet (no saved data yet).
  ///
  /// In ar, this message translates to:
  /// **'يحتاج التطبيق إلى اتصال بالإنترنت أول مرة لتحميل القائمة'**
  String get splashOfflineMessage;

  /// Title on the splash when the first launch fails for a reason other than no internet.
  ///
  /// In ar, this message translates to:
  /// **'حدثت مشكلة أثناء التشغيل'**
  String get splashErrorTitle;

  /// Strength meter label under the signup password: shorter than 8 characters.
  ///
  /// In ar, this message translates to:
  /// **'ضعيف'**
  String get passwordStrengthWeak;

  /// Strength meter label under the signup password: 8 or more characters, no digit.
  ///
  /// In ar, this message translates to:
  /// **'متوسط'**
  String get passwordStrengthMedium;

  /// Strength meter label under the signup password: 8 or more characters with a digit.
  ///
  /// In ar, this message translates to:
  /// **'قوي'**
  String get passwordStrengthStrong;

  /// Screen-reader label of the strength meter. level is one of the three meter labels.
  ///
  /// In ar, this message translates to:
  /// **'قوة كلمة المرور {level}'**
  String passwordStrength(String level);

  /// Signup page title (M2-04-Signup).
  ///
  /// In ar, this message translates to:
  /// **'إنشاء حساب'**
  String get signupTitle;

  /// Signup first name field label (start side of the name row).
  ///
  /// In ar, this message translates to:
  /// **'الاسم الأول'**
  String get signupFirstNameLabel;

  /// Signup last name field label (end side of the name row).
  ///
  /// In ar, this message translates to:
  /// **'الاسم الأخير'**
  String get signupLastNameLabel;

  /// Signup email field label.
  ///
  /// In ar, this message translates to:
  /// **'البريد الإلكتروني'**
  String get signupEmailLabel;

  /// Signup phone field label.
  ///
  /// In ar, this message translates to:
  /// **'رقم الهاتف'**
  String get signupPhoneLabel;

  /// Signup password field label.
  ///
  /// In ar, this message translates to:
  /// **'كلمة المرور'**
  String get signupPasswordLabel;

  /// Hint under the signup strength meter, hidden while the password has an error.
  ///
  /// In ar, this message translates to:
  /// **'8 أحرف على الأقل وإضافة رقم تجعلها أقوى'**
  String get signupPasswordHint;

  /// Signup primary button, disabled until all four fields have text.
  ///
  /// In ar, this message translates to:
  /// **'إنشاء حساب'**
  String get signupSubmit;

  /// Line under the signup button. terms and privacy are the two link words; each is a link only when its URL is in the config.
  ///
  /// In ar, this message translates to:
  /// **'إنشاء الحساب يعني الموافقة على {terms} و{privacy}'**
  String signupTerms(String terms, String privacy);

  /// Terms link word inside signupTerms.
  ///
  /// In ar, this message translates to:
  /// **'الشروط'**
  String get signupTermsLink;

  /// Privacy link word inside signupTerms.
  ///
  /// In ar, this message translates to:
  /// **'سياسة الخصوصية'**
  String get signupPrivacyLink;

  /// Snackbar when the terms or privacy page cannot be opened.
  ///
  /// In ar, this message translates to:
  /// **'تعذر فتح الصفحة'**
  String get signupLinkOpenFailed;

  /// Signup first name error: fewer than 2 characters after trimming.
  ///
  /// In ar, this message translates to:
  /// **'الاسم الأول قصير جدا'**
  String get signupFirstNameTooShort;

  /// Signup first name error: longer than 50 characters or has hidden characters (not designed).
  ///
  /// In ar, this message translates to:
  /// **'الاسم الأول غير صالح'**
  String get signupFirstNameInvalid;

  /// Signup last name error: fewer than 2 characters after trimming.
  ///
  /// In ar, this message translates to:
  /// **'الاسم الأخير قصير جدا'**
  String get signupLastNameTooShort;

  /// Signup last name error: longer than 50 characters or has hidden characters (not designed).
  ///
  /// In ar, this message translates to:
  /// **'الاسم الأخير غير صالح'**
  String get signupLastNameInvalid;

  /// Signup email error: not a valid email.
  ///
  /// In ar, this message translates to:
  /// **'صيغة البريد الإلكتروني غير صحيحة'**
  String get signupEmailInvalid;

  /// Signup email error from the server: the email is already used.
  ///
  /// In ar, this message translates to:
  /// **'يوجد حساب بهذا البريد الإلكتروني'**
  String get signupEmailExists;

  /// Signup phone error: not 11 digits starting with 01.
  ///
  /// In ar, this message translates to:
  /// **'يجب أن يتكون رقم الهاتف من 11 رقما ويبدأ بـ 01'**
  String get signupPhoneInvalid;

  /// Signup phone error from the server: the phone is already used.
  ///
  /// In ar, this message translates to:
  /// **'يوجد حساب بهذا الرقم'**
  String get signupPhoneExists;

  /// Signup password error: fewer than 8 characters.
  ///
  /// In ar, this message translates to:
  /// **'يجب ألا تقل كلمة المرور عن 8 أحرف'**
  String get signupPasswordTooShort;

  /// Signup password error: more than 128 characters (not designed).
  ///
  /// In ar, this message translates to:
  /// **'كلمة المرور طويلة جدا'**
  String get signupPasswordTooLong;

  /// Signup alert when submit failed for no connection; the typed data stays.
  ///
  /// In ar, this message translates to:
  /// **'لا يوجد اتصال بالإنترنت إنشاء الحساب يحتاج إلى اتصال وستبقى البيانات المكتوبة كما هي'**
  String get signupOffline;

  /// Signup alert when the server or anything else failed.
  ///
  /// In ar, this message translates to:
  /// **'تعذر إنشاء الحساب بسبب مشكلة من جهتنا غالبا تحل بإعادة المحاولة بعد دقيقة'**
  String get signupError;

  /// Snackbar on home after the account is made and signed in.
  ///
  /// In ar, this message translates to:
  /// **'حسابك جاهز تبدأ نقاطك مع أول طلب'**
  String get signupSuccess;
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
