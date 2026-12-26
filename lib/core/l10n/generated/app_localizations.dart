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

  /// A date with no year (e.g. 5 نوفمبر). The day is an int, so its digits stay Western on any device locale. Non-breaking space keeps both on the same line.
  ///
  /// In ar, this message translates to:
  /// **'{day} {month}'**
  String dayAndMonth(int day, DateTime month);

  /// A date under a day tab with its weekday and no year (e.g. الخميس 22 أكتوبر). The day is an int, so its digits stay Western on any device locale. Non-breaking space keeps the day and month on the same line.
  ///
  /// In ar, this message translates to:
  /// **'{weekday} {day} {month}'**
  String weekdayDayAndMonth(DateTime weekday, int day, DateTime month);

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
  /// **'{count, plural, =0{السلة فارغة} one{السلة قطعة واحدة} two{السلة قطعتان} few{السلة {count} قطع} many{السلة {count} قطعة} other{السلة {count} قطعة}}'**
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

  /// Welcome main button pinned at the bottom: continue as a guest to home.
  ///
  /// In ar, this message translates to:
  /// **'يلا نطلب'**
  String get welcomeGuest;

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

  /// Auth screen title, also the screen's dialog label.
  ///
  /// In ar, this message translates to:
  /// **'سجل دخولك'**
  String get authTitle;

  /// Auth screen subtitle when no specific reason opened it (cart add, account tab).
  ///
  /// In ar, this message translates to:
  /// **'سجل دخولك عشان تستمتع بكل مميزات هيكا'**
  String get authSubtitleGeneral;

  /// Auth screen subtitle when opened from checkout.
  ///
  /// In ar, this message translates to:
  /// **'سجل دخولك عشان تكمل طلبك'**
  String get authSubtitleCheckout;

  /// Auth screen subtitle when opened from favorites.
  ///
  /// In ar, this message translates to:
  /// **'سجل دخولك عشان تحفظ أكلاتك المفضلة'**
  String get authSubtitleFavorites;

  /// Auth screen subtitle when opened from orders.
  ///
  /// In ar, this message translates to:
  /// **'سجل دخولك عشان تتابع طلباتك'**
  String get authSubtitleOrders;

  /// Auth screen subtitle when opened from loyalty points.
  ///
  /// In ar, this message translates to:
  /// **'سجل دخولك عشان تجمع نقاطك'**
  String get authSubtitleLoyalty;

  /// Google sign-in button label. Google is a brand name, kept in Latin letters.
  ///
  /// In ar, this message translates to:
  /// **'المتابعة باستخدام Google'**
  String get authGoogleButton;

  /// Screen-reader label of the Google button while sign-in runs.
  ///
  /// In ar, this message translates to:
  /// **'جار تسجيل الدخول'**
  String get authSigningIn;

  /// Start of the terms line under the sign-in buttons, before the terms link.
  ///
  /// In ar, this message translates to:
  /// **'بالمتابعة أنت توافق على'**
  String get authTermsPrefix;

  /// Link in the terms line that opens the terms page.
  ///
  /// In ar, this message translates to:
  /// **'الشروط والأحكام'**
  String get authTermsLink;

  /// The word and between the two links of the terms line, written joined to the next link.
  ///
  /// In ar, this message translates to:
  /// **'و'**
  String get authTermsJoin;

  /// Link in the terms line that opens the privacy page.
  ///
  /// In ar, this message translates to:
  /// **'سياسة الخصوصية'**
  String get authPrivacyLink;

  /// Line with a shield icon at the bottom of the auth card.
  ///
  /// In ar, this message translates to:
  /// **'تسجيل الدخول آمن'**
  String get authSecure;

  /// Snackbar when the terms or privacy page cannot be opened.
  ///
  /// In ar, this message translates to:
  /// **'تعذر فتح الصفحة'**
  String get authLinkOpenFailed;

  /// Warning above the Google button when sign-in failed for no network.
  ///
  /// In ar, this message translates to:
  /// **'مفيش انترنت جرب تاني'**
  String get authOffline;

  /// Error above the Google button when sign-in failed for any other reason.
  ///
  /// In ar, this message translates to:
  /// **'حصلت مشكلة جرب تاني'**
  String get authError;

  /// Title of the phone screen shown once after the first sign-in.
  ///
  /// In ar, this message translates to:
  /// **'رقم موبايلك'**
  String get phoneTitle;

  /// Line under the phone screen title that says why the number is needed.
  ///
  /// In ar, this message translates to:
  /// **'هنستخدم الرقم ده عشان المندوب يكلمك لما يوصل طلبك'**
  String get phoneSubtitle;

  /// Label of the phone number field.
  ///
  /// In ar, this message translates to:
  /// **'رقم الموبايل'**
  String get phoneLabel;

  /// Button that saves the phone number and finishes the account.
  ///
  /// In ar, this message translates to:
  /// **'حفظ ومتابعة'**
  String get phoneSave;

  /// Error under the phone field when the number is not an Egyptian mobile number.
  ///
  /// In ar, this message translates to:
  /// **'الرقم لازم يبدأ بـ 01 ويكون 11 رقم'**
  String get phoneInvalid;

  /// Error under the phone field when another account already uses the number.
  ///
  /// In ar, this message translates to:
  /// **'الرقم ده مسجل بحساب تاني'**
  String get phoneTaken;

  /// Success snackbar after the phone number is saved.
  ///
  /// In ar, this message translates to:
  /// **'حسابك جاهز تبدأ نقاطك مع أول طلب'**
  String get phoneDone;

  /// Title of the session lost sheet and text of the session lost snackbar, shown once when Firebase signed the user out on its own.
  ///
  /// In ar, this message translates to:
  /// **'يلزم تسجيل الدخول مرة أخرى'**
  String get sessionLostTitle;

  /// Body of the session lost sheet.
  ///
  /// In ar, this message translates to:
  /// **'السلة كما هي وبعد الدخول تكمل من نفس المكان'**
  String get sessionLostBody;

  /// Session lost sheet button and snackbar action; opens the sign in screen.
  ///
  /// In ar, this message translates to:
  /// **'تسجيل الدخول'**
  String get sessionLostSignIn;

  /// Session lost sheet button that closes the sheet.
  ///
  /// In ar, this message translates to:
  /// **'لاحقا'**
  String get sessionLostLater;

  /// Snackbar when an add would pass the max quantity of one cart line; the line was set to the max.
  ///
  /// In ar, this message translates to:
  /// **'الحد الأقصى {max} قطعة'**
  String cartQtyCapped(int max);

  /// Success snackbar when an edited cart line became the same as another line and joined it.
  ///
  /// In ar, this message translates to:
  /// **'تم دمج الصنف مع صنف مماثل'**
  String get cartLineMerged;

  /// Snackbar with an undo action when every line was removed from the cart.
  ///
  /// In ar, this message translates to:
  /// **'تم إفراغ السلة'**
  String get cartCleared;

  /// Success snackbar when a promo code was saved in the cart in place of another one.
  ///
  /// In ar, this message translates to:
  /// **'تم استبدال الكود السابق'**
  String get cartPromoReplaced;

  /// Error snackbar when a cart change could not be saved; the cart stayed as it was.
  ///
  /// In ar, this message translates to:
  /// **'تعذر تحديث السلة'**
  String get cartSaveFailed;

  /// Button in the header of the cart: removes every line. A snackbar offers to undo it.
  ///
  /// In ar, this message translates to:
  /// **'إفراغ السلة'**
  String get cartClear;

  /// Title over the card with the cart lines.
  ///
  /// In ar, this message translates to:
  /// **'أصنافك'**
  String get cartYourOrder;

  /// Last row of the card with the cart lines; opens the Menu tab.
  ///
  /// In ar, this message translates to:
  /// **'إضافة أصناف أخرى'**
  String get cartAddMore;

  /// Title over the row of small extras in the cart.
  ///
  /// In ar, this message translates to:
  /// **'أضف إلى طلبك'**
  String get cartCrossSell;

  /// Title over the bill of the cart.
  ///
  /// In ar, this message translates to:
  /// **'الفاتورة'**
  String get cartBill;

  /// Title of the full-screen error when the saved cart could not be read.
  ///
  /// In ar, this message translates to:
  /// **'تعذر تحميل السلة'**
  String get cartLoadFailed;

  /// Line under cartLoadFailed, above the retry button.
  ///
  /// In ar, this message translates to:
  /// **'حاول مرة أخرى'**
  String get cartLoadFailedMessage;

  /// Warning under a cart line whose item is sold out today.
  ///
  /// In ar, this message translates to:
  /// **'نفد هذا الصنف اليوم ولن يحسب في الطلب'**
  String get cartItemSoldOut;

  /// Warning under a cart line whose whole meal is sold out today.
  ///
  /// In ar, this message translates to:
  /// **'نفدت هذه الوجبة اليوم ولن تحسب في الطلب'**
  String get cartMealSoldOut;

  /// Warning under a meal line when one item picked for it is sold out today.
  ///
  /// In ar, this message translates to:
  /// **'نفد {item} اليوم ولن تحسب الوجبة في الطلب'**
  String cartMealPartOut(String item);

  /// Same as cartMealPartOut when the menu does not know the name of the sold-out item.
  ///
  /// In ar, this message translates to:
  /// **'نفد صنف من هذه الوجبة اليوم ولن تحسب في الطلب'**
  String get cartMealPartOutUnknown;

  /// Warning under a cart line whose item, meal or one of its choices left the menu.
  ///
  /// In ar, this message translates to:
  /// **'لم يعد هذا الاختيار متاحا ولن يحسب في الطلب'**
  String get cartLineGone;

  /// Text button in the warning under a cart line; takes the line out of the cart.
  ///
  /// In ar, this message translates to:
  /// **'إزالة'**
  String get cartRemoveLine;

  /// Text button under the choices of a cart line; opens the sheet with its choices and their prices.
  ///
  /// In ar, this message translates to:
  /// **'عرض التفاصيل'**
  String get cartLineDetails;

  /// Screen reader label of cartLineDetails, with the item or meal name.
  ///
  /// In ar, this message translates to:
  /// **'عرض تفاصيل {name}'**
  String cartLineDetailsLabel(String name);

  /// Row of the details sheet of a cart line: the chosen size.
  ///
  /// In ar, this message translates to:
  /// **'الحجم {size}'**
  String cartDetailsSize(String size);

  /// Row of the details sheet when the item can take add-ons and nothing is chosen.
  ///
  /// In ar, this message translates to:
  /// **'بدون إضافات'**
  String get cartDetailsNoExtras;

  /// Small title over the customer's note in the details sheet of a cart line.
  ///
  /// In ar, this message translates to:
  /// **'ملاحظة'**
  String get cartDetailsNote;

  /// Main button of the details sheet of a cart line; opens the item or meal page filled with its choices.
  ///
  /// In ar, this message translates to:
  /// **'تعديل'**
  String get cartEditLine;

  /// Second button of the details sheet of a cart line; closes it.
  ///
  /// In ar, this message translates to:
  /// **'إغلاق'**
  String get cartDetailsClose;

  /// Text button in the warning cartSizeOut; opens the item page to pick another size.
  ///
  /// In ar, this message translates to:
  /// **'تغيير الحجم'**
  String get cartChangeSize;

  /// Warning under a cart line when only its size is sold out today. size is a SizeKey name: small, medium or large.
  ///
  /// In ar, this message translates to:
  /// **'نفد الحجم {size, select, small{الصغير} medium{المتوسط} other{الكبير}} اليوم ولن يحسب الصنف في الطلب'**
  String cartSizeOut(String size);

  /// Cart alert when the price of one line changed. name is the item with its size name, prices are for one piece and already formatted with money().
  ///
  /// In ar, this message translates to:
  /// **'أصبح سعر {name} {price} بدلا من {oldPrice}'**
  String cartPriceChanged(String name, String price, String oldPrice);

  /// Small text under the new price of a cart line when its price changed, also read by screen readers. price is the old one for all the pieces, already formatted with money().
  ///
  /// In ar, this message translates to:
  /// **'كان {price}'**
  String cartPriceWas(String price);

  /// Cart alert when the prices of 2 or more lines changed; one line uses cartPriceChanged.
  ///
  /// In ar, this message translates to:
  /// **'{count, plural, two{تغيرت أسعار صنفين في السلة} few{تغيرت أسعار {count} أصناف في السلة} many{تغيرت أسعار {count} صنفا في السلة} other{تغيرت أسعار {count} صنف في السلة}}'**
  String cartPricesChanged(int count);

  /// Title of the cart alert when the server could not price the cart.
  ///
  /// In ar, this message translates to:
  /// **'تعذر تحديث الأسعار'**
  String get cartPriceErrorTitle;

  /// Line under cartPriceErrorTitle, above the retry link.
  ///
  /// In ar, this message translates to:
  /// **'الأسعار المعروضة من آخر تحديث وقد تتغير عند إتمام الطلب'**
  String get cartPriceErrorMessage;

  /// Screen-reader text of the cart bill skeleton, while the server prices the cart.
  ///
  /// In ar, this message translates to:
  /// **'جار تحميل السلة'**
  String get cartLoadingLabel;

  /// Bill row: the items total before the discounts.
  ///
  /// In ar, this message translates to:
  /// **'المجموع'**
  String get cartSubtotal;

  /// Bill row: what the promo code takes off.
  ///
  /// In ar, this message translates to:
  /// **'خصم الكود'**
  String get cartCodeDiscount;

  /// Bill row: the delivery fee.
  ///
  /// In ar, this message translates to:
  /// **'رسوم التوصيل'**
  String get cartDeliveryFee;

  /// In place of the delivery fee while the customer has no area that can be delivered to.
  ///
  /// In ar, this message translates to:
  /// **'تحدد بعد اختيار المنطقة'**
  String get cartDeliveryFeeLater;

  /// In place of the delivery fee when the restaurant tells the fee of the area by phone.
  ///
  /// In ar, this message translates to:
  /// **'يحددها المطعم عند التواصل'**
  String get cartDeliveryFeeByPhone;

  /// In place of the delivery fee when an area is chosen and the cart cannot be priced with no connection.
  ///
  /// In ar, this message translates to:
  /// **'تحدد عند عودة الاتصال'**
  String get cartDeliveryFeeOffline;

  /// In place of the delivery fee when the order reached free delivery.
  ///
  /// In ar, this message translates to:
  /// **'مجانا'**
  String get cartDeliveryFree;

  /// Last bill row: what the customer pays.
  ///
  /// In ar, this message translates to:
  /// **'الإجمالي'**
  String get cartTotal;

  /// Last line of the balance panel of the cart: the loyalty points this order earns. count picks the plural, points is the same number already formatted, value is their worth formatted with money().
  ///
  /// In ar, this message translates to:
  /// **'{count, plural, one{ستكسب نقطة واحدة بقيمة {value} بعد التوصيل} two{ستكسب نقطتين بقيمة {value} بعد التوصيل} few{ستكسب {points} نقاط بقيمة {value} بعد التوصيل} many{ستكسب {points} نقطة بقيمة {value} بعد التوصيل} other{ستكسب {points} نقطة بقيمة {value} بعد التوصيل}}'**
  String cartPoints(int count, String points, String value);

  /// Strip over the checkout button: how much is missing to free delivery. amount is formatted with money().
  ///
  /// In ar, this message translates to:
  /// **'تبقى {amount} للتوصيل المجاني'**
  String cartFreeDeliveryLeft(String amount);

  /// Strip over the checkout button, in place of cartFreeDeliveryLeft when the order reached free delivery.
  ///
  /// In ar, this message translates to:
  /// **'التوصيل مجاني لهذا الطلب'**
  String get cartFreeDeliveryReached;

  /// Main button of the cart, with the bill total at its end.
  ///
  /// In ar, this message translates to:
  /// **'إتمام الطلب'**
  String get cartCheckout;

  /// Reason under the disabled checkout button when every cart line is sold out or removed.
  ///
  /// In ar, this message translates to:
  /// **'لا توجد أصناف متاحة في السلة'**
  String get cartNothingToOrder;

  /// Title of the cart when it has no lines.
  ///
  /// In ar, this message translates to:
  /// **'السلة فارغة'**
  String get cartEmptyTitle;

  /// Line under cartEmptyTitle when nothing follows the card (no menu yet).
  ///
  /// In ar, this message translates to:
  /// **'اختر من القائمة وابدأ طلبك'**
  String get cartEmptyMessage;

  /// Line under cartEmptyTitle when the best sellers, an offer or the categories follow the card.
  ///
  /// In ar, this message translates to:
  /// **'ابدأ طلبك من القائمة أو من الأصناف التالية'**
  String get cartEmptySuggest;

  /// Main button of the empty cart; opens the Menu tab.
  ///
  /// In ar, this message translates to:
  /// **'تصفح القائمة'**
  String get cartEmptyAction;

  /// Section title of the empty cart, over one offer or promo code.
  ///
  /// In ar, this message translates to:
  /// **'عروض وأكواد'**
  String get cartEmptyOffersTitle;

  /// Link at the end of the cartEmptyOffersTitle line; opens the Offers page.
  ///
  /// In ar, this message translates to:
  /// **'كل العروض'**
  String get cartEmptyOffersAll;

  /// Screen reader text of the cartRemoveLine button next to the promo code of the cart.
  ///
  /// In ar, this message translates to:
  /// **'إزالة الكود {code}'**
  String cartCodeRemove(String code);

  /// Warning under the promo code of the cart when the items are below its lowest order. amount is formatted with money().
  ///
  /// In ar, this message translates to:
  /// **'يطبق {code} على الطلبات من {amount}'**
  String cartCodeBelowMin(String code, String amount);

  /// Line under cartCodeBelowMin: how much is missing to the lowest order of the code. amount is formatted with money().
  ///
  /// In ar, this message translates to:
  /// **'تبقى {amount}'**
  String cartCodeLeft(String amount);

  /// Title over the card with the promo code and the balance switch of the cart.
  ///
  /// In ar, this message translates to:
  /// **'الخصومات'**
  String get cartDiscounts;

  /// Screen reader name of the promo code field of the cart.
  ///
  /// In ar, this message translates to:
  /// **'كود الخصم'**
  String get cartCodeLabel;

  /// Hint inside the empty promo code field of the cart. The field has no visible label.
  ///
  /// In ar, this message translates to:
  /// **'أدخل كود الخصم'**
  String get cartCodeHint;

  /// Button next to the promo code field of the cart.
  ///
  /// In ar, this message translates to:
  /// **'تطبيق'**
  String get cartCodeApply;

  /// Error under the promo code field of the cart: no such code.
  ///
  /// In ar, this message translates to:
  /// **'هذا الكود غير موجود'**
  String get cartCodeNotFound;

  /// Error under the promo code field of the cart: the code ended. day is its last day, already formatted with dayMonth().
  ///
  /// In ar, this message translates to:
  /// **'انتهت صلاحية هذا الكود يوم {day}'**
  String cartCodeExpired(String day);

  /// Error under the promo code field of the cart: the customer already used the code in an order.
  ///
  /// In ar, this message translates to:
  /// **'سبق استخدام هذا الكود على حسابك'**
  String get cartCodeUsed;

  /// Title of the switch of the cart discounts card that pays with the balance.
  ///
  /// In ar, this message translates to:
  /// **'استخدام الرصيد'**
  String get cartUseBalance;

  /// Line under cartUseBalance: the balance of the customer. amount is formatted with money().
  ///
  /// In ar, this message translates to:
  /// **'رصيدك {amount}'**
  String cartBalanceYours(String amount);

  /// Second line under cartBalanceYours when the balance is below the least one that can be used; the switch is disabled. amount is formatted with money().
  ///
  /// In ar, this message translates to:
  /// **'يستخدم الرصيد بدءا من {amount}'**
  String cartBalanceMin(String amount);

  /// Line under cartUseBalance when it is on and this bill uses the whole balance. amount is formatted with money().
  ///
  /// In ar, this message translates to:
  /// **'سيخصم {amount} من الإجمالي'**
  String cartBalanceOff(String amount);

  /// Second line under cartBalanceYours when the switch is on and this bill uses a part of the balance. amount and left are formatted with money().
  ///
  /// In ar, this message translates to:
  /// **'سيخصم {amount} ويتبقى {left}'**
  String cartBalancePart(String amount, String left);

  /// Bill row: what the balance takes off.
  ///
  /// In ar, this message translates to:
  /// **'الرصيد'**
  String get cartBalanceRow;

  /// Title of the cart delivery row when no area is chosen, or the chosen one is closed or gone.
  ///
  /// In ar, this message translates to:
  /// **'اختيار منطقة التوصيل'**
  String get cartPlaceChoose;

  /// Button of the cart delivery row that opens the areas when none is chosen.
  ///
  /// In ar, this message translates to:
  /// **'اختيار'**
  String get cartPlacePick;

  /// Button of the cart delivery row that opens the areas to choose another one.
  ///
  /// In ar, this message translates to:
  /// **'تغيير'**
  String get cartPlaceChange;

  /// Title of the cart delivery row. name is the name of the address (addressHome, addressWork or a typed one), or of the area.
  ///
  /// In ar, this message translates to:
  /// **'التوصيل إلى {name}'**
  String cartPlaceTo(String name);

  /// Name of the home address.
  ///
  /// In ar, this message translates to:
  /// **'البيت'**
  String get addressHome;

  /// Name of the work address.
  ///
  /// In ar, this message translates to:
  /// **'العمل'**
  String get addressWork;

  /// Cart delivery row: what the delivery to the area costs. fee is already formatted with money().
  ///
  /// In ar, this message translates to:
  /// **'رسوم التوصيل {fee}'**
  String cartPlaceFee(String fee);

  /// Cart delivery row when the restaurant tells the delivery fee by phone.
  ///
  /// In ar, this message translates to:
  /// **'رسوم التوصيل يحددها المطعم عند التواصل'**
  String get cartPlaceFeeByPhone;

  /// Title of the cart alert when the chosen area is closed.
  ///
  /// In ar, this message translates to:
  /// **'توقف التوصيل إلى {area} الآن'**
  String cartAreaClosed(String area);

  /// Line under cartAreaClosed.
  ///
  /// In ar, this message translates to:
  /// **'يمكن اختيار منطقة أخرى أو الاستلام من الفرع'**
  String get cartAreaClosedMessage;

  /// Action of the cart alert of a closed area: opens the areas.
  ///
  /// In ar, this message translates to:
  /// **'تغيير المنطقة'**
  String get cartAreaChange;

  /// Cart snackbar when the delivery costs the customer another amount than before. fee is the new one, already formatted with money().
  ///
  /// In ar, this message translates to:
  /// **'تغيرت رسوم التوصيل إلى {fee}'**
  String cartFeeChanged(String fee);

  /// Error snackbar when the delivery area is chosen but could not be saved on the phone: the next start of the app has the old one.
  ///
  /// In ar, this message translates to:
  /// **'تم اختيار المنطقة لكن تعذر حفظها على الهاتف'**
  String get placeSaveFailed;

  /// As placeSaveFailed, when a saved address is chosen.
  ///
  /// In ar, this message translates to:
  /// **'تم اختيار العنوان لكن تعذر حفظه على الهاتف'**
  String get placeAddressSaveFailed;

  /// Price of an item with several sizes: the lowest size. price is a formatted amount (moneyAmount).
  ///
  /// In ar, this message translates to:
  /// **'يبدأ من {price}'**
  String menuStartsFrom(String price);

  /// Screen reader text for the struck old price before a discount. price is a formatted amount (moneyAmount).
  ///
  /// In ar, this message translates to:
  /// **'بدلا من {price}'**
  String menuOldPriceLabel(String price);

  /// Shown in place of the price on a sold out item; it is back tomorrow.
  ///
  /// In ar, this message translates to:
  /// **'نفد اليوم'**
  String get menuSoldOutToday;

  /// Badge on an item with an active discount.
  ///
  /// In ar, this message translates to:
  /// **'خصم {percent}%'**
  String menuBadgeDiscount(int percent);

  /// Badge on a new item.
  ///
  /// In ar, this message translates to:
  /// **'جديد'**
  String get menuBadgeNew;

  /// Badge on a best seller item.
  ///
  /// In ar, this message translates to:
  /// **'الأكثر طلبا'**
  String get menuBadgeBestSeller;

  /// Badge on a meal card: what the meal saves against its old price. price is a formatted amount (moneyAmount).
  ///
  /// In ar, this message translates to:
  /// **'توفير {price}'**
  String menuMealSaving(String price);

  /// Shown in place of the price on a sold out meal (feminine form of menuSoldOutToday); it is back tomorrow.
  ///
  /// In ar, this message translates to:
  /// **'نفدت اليوم'**
  String get menuMealSoldOutToday;

  /// Joins the meal components on a meal card, one pair at a time: «صاروخ فراخ وباكيت بطاطس وصوص رانش».
  ///
  /// In ar, this message translates to:
  /// **'{first} و{next}'**
  String menuMealComponentsJoin(String first, String next);

  /// Title of the meals carousel section on the Menu screen.
  ///
  /// In ar, this message translates to:
  /// **'الوجبات'**
  String get menuSectionMeals;

  /// Title of the best sellers row section on the Menu screen.
  ///
  /// In ar, this message translates to:
  /// **'الأكثر طلبا'**
  String get menuSectionBestSellers;

  /// Number of meals next to the meals section title on the Menu screen.
  ///
  /// In ar, this message translates to:
  /// **'{count, plural, one{وجبة واحدة} two{وجبتان} few{{count} وجبات} many{{count} وجبة} other{{count} وجبة}}'**
  String menuMealsCount(int count);

  /// Number of items next to a category title on the Menu screen, sold out items included.
  ///
  /// In ar, this message translates to:
  /// **'{count, plural, one{صنف واحد} two{صنفان} few{{count} أصناف} many{{count} صنفا} other{{count} صنف}}'**
  String menuItemsCount(int count);

  /// Line under a category title when every item in it is sold out; they are back tomorrow.
  ///
  /// In ar, this message translates to:
  /// **'نفدت أصناف هذا القسم اليوم'**
  String get menuCategorySoldOut;

  /// Title of the Menu screen when the menu could not be loaded for a server reason and none is saved.
  ///
  /// In ar, this message translates to:
  /// **'تعذر تحميل القائمة'**
  String get menuErrorTitle;

  /// Line under the Menu error title, above the retry button.
  ///
  /// In ar, this message translates to:
  /// **'نعمل على حل المشكلة'**
  String get menuErrorMessage;

  /// Line under the no internet title on the Menu screen when no menu is saved yet.
  ///
  /// In ar, this message translates to:
  /// **'ستظهر القائمة عند عودة الاتصال'**
  String get menuOfflineMessage;

  /// Title of the Menu screen when the menu loaded but has no items.
  ///
  /// In ar, this message translates to:
  /// **'لا توجد أصناف الآن'**
  String get menuEmptyTitle;

  /// Line under the empty Menu title; items show up here once the restaurant adds them.
  ///
  /// In ar, this message translates to:
  /// **'ستظهر الأصناف هنا عند إضافتها'**
  String get menuEmptyMessage;

  /// Screen reader label of the Menu plus button on an item with more than one size; it opens the item page.
  ///
  /// In ar, this message translates to:
  /// **'اختيار حجم {name}'**
  String menuChooseSize(String name);

  /// Screen reader label of the Menu plus button on a one size item with flavors to pick; it opens the item page.
  ///
  /// In ar, this message translates to:
  /// **'اختيار نكهات {name}'**
  String menuChooseFlavors(String name);

  /// Screen reader label of the Menu plus button on a meal; it opens the meal page.
  ///
  /// In ar, this message translates to:
  /// **'اختيار مكونات {name}'**
  String menuChooseMealParts(String name);

  /// Screen reader label of the Menu plus button on a simple item; it adds one to the cart.
  ///
  /// In ar, this message translates to:
  /// **'إضافة {name}'**
  String menuAddItem(String name);

  /// Screen reader label of the Menu row stepper group: how many of this item are in the cart.
  ///
  /// In ar, this message translates to:
  /// **'كمية {name} في السلة'**
  String menuQtyInCart(String name);

  /// Title of the Menu banner shown while the restaurant is closed (outside opening hours or closed by hand).
  ///
  /// In ar, this message translates to:
  /// **'مغلق الآن'**
  String get menuClosedTitle;

  /// Closed banner line: when the restaurant opens next. time is already formatted with its period (e.g. 11:00 ص). Not shown when the owner closed by hand.
  ///
  /// In ar, this message translates to:
  /// **'نفتح {time}'**
  String menuClosedOpensAt(String time);

  /// The user can still order for later: line in the Menu closed banner, and the whole Home alert while closed.
  ///
  /// In ar, this message translates to:
  /// **'يمكن الطلب لوقت لاحق'**
  String get menuClosedOrderLater;

  /// Home header greeting for a guest, at any hour.
  ///
  /// In ar, this message translates to:
  /// **'أهلا بك'**
  String get homeGreetingGuest;

  /// Home header greeting from 5:00 to 11:59 for an account with no name.
  ///
  /// In ar, this message translates to:
  /// **'صباح الخير'**
  String get homeGreetingMorning;

  /// Home header greeting from 5:00 to 11:59. name is the first name only.
  ///
  /// In ar, this message translates to:
  /// **'صباح الخير {name}'**
  String homeGreetingMorningName(String name);

  /// Home header greeting from 12:00 to 4:59 for an account with no name.
  ///
  /// In ar, this message translates to:
  /// **'مساء الخير'**
  String get homeGreetingEvening;

  /// Home header greeting from 12:00 to 4:59. name is the first name only.
  ///
  /// In ar, this message translates to:
  /// **'مساء الخير {name}'**
  String homeGreetingEveningName(String name);

  /// Home alert in the last hour before orders stop. time is already formatted with its period (e.g. 2:30 ص).
  ///
  /// In ar, this message translates to:
  /// **'آخر طلب اليوم الساعة {time}'**
  String homeLastCall(String time);

  /// Home alert while the owner marks the kitchen as busy: orders still work but take longer.
  ///
  /// In ar, this message translates to:
  /// **'الطلبات كثيرة الآن وقد يستغرق التوصيل وقتا أطول'**
  String get homeKitchenBusy;

  /// Last tile of the Home category grid: opens the Menu tab.
  ///
  /// In ar, this message translates to:
  /// **'كل القائمة'**
  String get homeAllMenu;

  /// Button on every Home banner: opens the item, meal, category or offers it shows.
  ///
  /// In ar, this message translates to:
  /// **'اطلب الآن'**
  String get homeBannerOrder;

  /// Small text before the big price on a Home banner, when the item has several sizes. The price is its own text.
  ///
  /// In ar, this message translates to:
  /// **'يبدأ من'**
  String get homeBannerStartsFrom;

  /// Screen reader name of a Home banner with its place in the row (e.g. كومبو السهرة 1 من 3).
  ///
  /// In ar, this message translates to:
  /// **'{name} {index} من {count}'**
  String homeBannerPosition(String name, int index, int count);

  /// Link next to the title of the Home offers row: opens the Offers page.
  ///
  /// In ar, this message translates to:
  /// **'عرض الكل'**
  String get homeOffersShowAll;

  /// Title of the Home row of the new items, after the meals.
  ///
  /// In ar, this message translates to:
  /// **'جديد'**
  String get homeNewItemsTitle;

  /// Home points card for a guest: why an account is worth it, next to the create account button.
  ///
  /// In ar, this message translates to:
  /// **'مع الحساب يمنحك كل طلب نقاطا تتحول إلى رصيد'**
  String get homePointsGuest;

  /// Button on the guest Home points card: opens the sign in screen with the loyalty subtitle.
  ///
  /// In ar, this message translates to:
  /// **'إنشاء حساب'**
  String get homePointsCreateAccount;

  /// Small label above the points count on the Home points card.
  ///
  /// In ar, this message translates to:
  /// **'نقاطك'**
  String get homePointsTitle;

  /// Chip next to homePointsTitle: the bronze loyalty level, the first one.
  ///
  /// In ar, this message translates to:
  /// **'برونزي'**
  String get homePointsTierBronze;

  /// Points count on the Home points card of an account with no order yet.
  ///
  /// In ar, this message translates to:
  /// **'0 نقطة'**
  String get homePointsZero;

  /// Line under the empty progress bar on the Home points card of an account with no order yet.
  ///
  /// In ar, this message translates to:
  /// **'تبدأ نقاطك مع أول طلب'**
  String get homePointsFirstOrder;

  /// Screen reader text of the whole Home points card of an account with no order yet.
  ///
  /// In ar, this message translates to:
  /// **'0 نقطة المستوى البرونزي تبدأ نقاطك مع أول طلب'**
  String get homePointsFirstTimeLabel;

  /// Item page skeleton: spoken while the item loads.
  ///
  /// In ar, this message translates to:
  /// **'جار تحميل الصنف'**
  String get itemLoadingLabel;

  /// Item page error title.
  ///
  /// In ar, this message translates to:
  /// **'تعذر تحميل الصنف'**
  String get itemErrorTitle;

  /// Item page error line.
  ///
  /// In ar, this message translates to:
  /// **'نعمل على حل المشكلة'**
  String get itemErrorMessage;

  /// Item page offline with no saved menu: what needs the connection.
  ///
  /// In ar, this message translates to:
  /// **'سيظهر الصنف عند عودة الاتصال'**
  String get itemOfflineMessage;

  /// Item page: the item is no longer on the menu.
  ///
  /// In ar, this message translates to:
  /// **'هذا الصنف لم يعد متاحا في القائمة'**
  String get itemRemovedTitle;

  /// Item page removed: hint to pick another item.
  ///
  /// In ar, this message translates to:
  /// **'يمكن اختيار صنف آخر من القائمة'**
  String get itemRemovedMessage;

  /// Item page removed: button that opens the Menu tab.
  ///
  /// In ar, this message translates to:
  /// **'عرض القائمة كاملة'**
  String get itemRemovedAction;

  /// Item page: tag next to a section title the user must fill (size, flavors).
  ///
  /// In ar, this message translates to:
  /// **'مطلوب'**
  String get itemRequired;

  /// Item page: title of the size picker.
  ///
  /// In ar, this message translates to:
  /// **'الحجم'**
  String get itemSizeTitle;

  /// Screen reader label of the size picker. name is the item name.
  ///
  /// In ar, this message translates to:
  /// **'حجم {name}'**
  String itemSizeGroupLabel(String name);

  /// Item size name: small.
  ///
  /// In ar, this message translates to:
  /// **'صغير'**
  String get itemSizeSmall;

  /// Item size name: medium.
  ///
  /// In ar, this message translates to:
  /// **'متوسط'**
  String get itemSizeMedium;

  /// Item size name: large.
  ///
  /// In ar, this message translates to:
  /// **'كبير'**
  String get itemSizeLarge;

  /// Item page: tag next to a section the user may skip (add-ons, notes).
  ///
  /// In ar, this message translates to:
  /// **'اختياري'**
  String get itemOptional;

  /// Item page opened from a cart line: its size is sold out, so another one was picked in its place. out and picked are SizeKey names: small, medium or large.
  ///
  /// In ar, this message translates to:
  /// **'نفد الحجم {out, select, small{الصغير} medium{المتوسط} other{الكبير}} فاخترنا الحجم {picked, select, small{الصغير} medium{المتوسط} other{الكبير}} بدلا منه'**
  String itemSizeSwapNotice(String out, String picked);

  /// Item page: title of the add-ons section.
  ///
  /// In ar, this message translates to:
  /// **'إضافات'**
  String get itemAddonsTitle;

  /// Item page: price at the end of an add-on row. price is already formatted with the currency.
  ///
  /// In ar, this message translates to:
  /// **'+{price}'**
  String itemAddonPrice(String price);

  /// Item page: row under the first 4 add-ons that shows the rest. count is how many are hidden, at least 1.
  ///
  /// In ar, this message translates to:
  /// **'{count, plural, one{إضافة أخرى} two{إضافتان أخريان} few{{count} إضافات أخرى} many{{count} إضافة أخرى} other{{count} إضافة أخرى}}'**
  String itemAddonsMore(int count);

  /// Item page: title of the flavors section.
  ///
  /// In ar, this message translates to:
  /// **'النكهات'**
  String get itemFlavorsTitle;

  /// Item page: small label next to the flavors title. count is how many flavors the item takes.
  ///
  /// In ar, this message translates to:
  /// **'اختيار {count}'**
  String itemFlavorsPick(int count);

  /// Item page flavors: how many are picked out of how many the item takes.
  ///
  /// In ar, this message translates to:
  /// **'{picked} من {count}'**
  String itemFlavorsProgress(int picked, int count);

  /// Item page flavors: red hint while flavors are missing. count is how many are left, at least 1.
  ///
  /// In ar, this message translates to:
  /// **'{count, plural, one{يتبقى اختيار نكهة واحدة} two{يتبقى اختيار نكهتين} few{يتبقى اختيار {count} نكهات} many{يتبقى اختيار {count} نكهة} other{يتبقى اختيار {count} نكهة}}'**
  String itemFlavorsMissing(int count);

  /// Item page flavors: line shown once every flavor is picked.
  ///
  /// In ar, this message translates to:
  /// **'يمكن اختيار النكهة نفسها أكثر من مرة'**
  String get itemFlavorsRepeat;

  /// Screen reader label of a flavor plus button. name is the flavor name.
  ///
  /// In ar, this message translates to:
  /// **'زيادة {name}'**
  String itemFlavorIncrease(String name);

  /// Screen reader label of a flavor minus button. name is the flavor name.
  ///
  /// In ar, this message translates to:
  /// **'تقليل {name}'**
  String itemFlavorDecrease(String name);

  /// Screen reader text of a flavor count, read when it changes. name is the flavor name, count how many of it.
  ///
  /// In ar, this message translates to:
  /// **'{name} {count}'**
  String itemFlavorCount(String name, int count);

  /// Item page snackbar: a flavor plus was tapped with every flavor already picked. count is how many the item takes.
  ///
  /// In ar, this message translates to:
  /// **'{count, plural, one{الحد الأقصى نكهة واحدة} two{الحد الأقصى نكهتان} few{الحد الأقصى {count} نكهات} many{الحد الأقصى {count} نكهة} other{الحد الأقصى {count} نكهة}}'**
  String itemFlavorsMax(int count);

  /// Item page: title of the row that opens the note for the kitchen.
  ///
  /// In ar, this message translates to:
  /// **'ملاحظات للمطبخ'**
  String get itemNotesTitle;

  /// Item page: label of the note field once the notes row is open.
  ///
  /// In ar, this message translates to:
  /// **'اكتب ملاحظتك'**
  String get itemNotesFieldLabel;

  /// Item page bottom bar: add button label, followed by the total.
  ///
  /// In ar, this message translates to:
  /// **'إضافة إلى السلة'**
  String get itemAddToCart;

  /// Item and meal pages opened from a cart line, bottom bar: save button label, followed by the total.
  ///
  /// In ar, this message translates to:
  /// **'حفظ التعديل'**
  String get itemSaveEdit;

  /// Item page bottom bar: soft add button while flavors are missing; a tap scrolls to the flavors. count is how many are left, at least 1.
  ///
  /// In ar, this message translates to:
  /// **'{count, plural, one{اختيار نكهة إضافية} two{اختيار نكهتين إضافيتين} few{اختيار {count} نكهات إضافية} many{اختيار {count} نكهة إضافية} other{اختيار {count} نكهة إضافية}}'**
  String itemAddMissing(int count);

  /// Item page sold out: status line under the price; the item is back tomorrow.
  ///
  /// In ar, this message translates to:
  /// **'نفد اليوم ويعود غدا'**
  String get itemSoldOutLine;

  /// Item page sold out: title of the row of up to 3 similar available items.
  ///
  /// In ar, this message translates to:
  /// **'أصناف مشابهة'**
  String get itemSimilarTitle;

  /// Item page: screen reader label of the outline heart on the stage and in the collapsed bar; a tap adds the item to the favorites.
  ///
  /// In ar, this message translates to:
  /// **'إضافة إلى المفضلة'**
  String get itemFavoriteAdd;

  /// Item page: screen reader label of the filled heart; a tap removes the item from the favorites.
  ///
  /// In ar, this message translates to:
  /// **'إزالة من المفضلة'**
  String get itemFavoriteRemove;

  /// Item page: error snackbar when the favorite could not be read or saved.
  ///
  /// In ar, this message translates to:
  /// **'تعذر تحديث المفضلة'**
  String get itemFavoriteFailed;

  /// Meal page error title.
  ///
  /// In ar, this message translates to:
  /// **'تعذر تحميل الوجبة'**
  String get mealErrorTitle;

  /// Meal page error message.
  ///
  /// In ar, this message translates to:
  /// **'نعمل على حل المشكلة'**
  String get mealErrorMessage;

  /// Meal page offline with no saved menu: what needs the connection.
  ///
  /// In ar, this message translates to:
  /// **'ستظهر الوجبة عند عودة الاتصال'**
  String get mealOfflineMessage;

  /// Meal page: the meal is no longer on the menu.
  ///
  /// In ar, this message translates to:
  /// **'هذه الوجبة لم تعد متاحة في القائمة'**
  String get mealRemovedTitle;

  /// Meal page removed: hint to pick another meal.
  ///
  /// In ar, this message translates to:
  /// **'يمكن اختيار وجبة أخرى من القائمة'**
  String get mealRemovedMessage;

  /// Meal page removed: button that opens the Menu tab.
  ///
  /// In ar, this message translates to:
  /// **'عرض القائمة كاملة'**
  String get mealRemovedAction;

  /// Meal page: a picked item with its size name: «بيتزا ميكس لحوم متوسط».
  ///
  /// In ar, this message translates to:
  /// **'{name} {size}'**
  String mealPickWithSize(String name, String size);

  /// Meal page: joins the picked items in the line under the meal name, one pair at a time: «صاروخ فراخ + باكيت بطاطس + صوص رانش».
  ///
  /// In ar, this message translates to:
  /// **'{first} + {next}'**
  String mealPicksJoin(String first, String next);

  /// Meal page: a default component is sold out, so another free one was picked in its place.
  ///
  /// In ar, this message translates to:
  /// **'نفد {out} فاخترنا {picked} بدلا منه'**
  String mealSwapNotice(String out, String picked);

  /// Meal page: title of the list of the meal components.
  ///
  /// In ar, this message translates to:
  /// **'مكونات الوجبة'**
  String get mealSlotsTitle;

  /// Meal page: action on a component row that opens the other choices. Also in the warning under a cart line, when the name of the sold-out component is not known.
  ///
  /// In ar, this message translates to:
  /// **'تغيير'**
  String get mealSlotChange;

  /// Meal page: screen reader label of the change action, with the component name. Also the text button in the warning under a cart line whose component is sold out.
  ///
  /// In ar, this message translates to:
  /// **'تغيير {slot}'**
  String mealSlotChangeLabel(String slot);

  /// Meal page: sub label of a component that can not be changed.
  ///
  /// In ar, this message translates to:
  /// **'ثابتة في الوجبة'**
  String get mealSlotFixed;

  /// Meal swap sheet: title, with the component name.
  ///
  /// In ar, this message translates to:
  /// **'اختيار {slot}'**
  String mealSwapTitle(String slot);

  /// Meal swap sheet: line under the title; a cheaper choice keeps the meal price.
  ///
  /// In ar, this message translates to:
  /// **'اختيار صنف أرخص لا يغير السعر'**
  String get mealSwapSubtitle;

  /// Meal swap sheet: sub label of a choice that does not change the meal price.
  ///
  /// In ar, this message translates to:
  /// **'بدون فرق في السعر'**
  String get mealSwapNoExtra;

  /// Meal swap sheet: sub label of a choice that adds to the meal price. price is a formatted amount (moneyAmount).
  ///
  /// In ar, this message translates to:
  /// **'+{price}'**
  String mealSwapExtra(String price);

  /// Meal page, meal out: status line under the price; the meal is back tomorrow.
  ///
  /// In ar, this message translates to:
  /// **'نفدت اليوم وتعود غدا'**
  String get mealSoldOutLine;

  /// Meal page, meal out: title of the row of up to 3 other available meals.
  ///
  /// In ar, this message translates to:
  /// **'وجبات أخرى'**
  String get mealOthersTitle;

  /// Screen reader label of the search button in the Menu header, and the placeholder and label of the field on the Search page.
  ///
  /// In ar, this message translates to:
  /// **'البحث في القائمة'**
  String get searchInMenu;

  /// Search page, before typing: title of the recent searches chips.
  ///
  /// In ar, this message translates to:
  /// **'عمليات البحث الأخيرة'**
  String get searchRecentTitle;

  /// Search page, before typing: button that removes every recent search.
  ///
  /// In ar, this message translates to:
  /// **'مسح الكل'**
  String get searchRecentClearAll;

  /// Screen reader label of the remove button on one recent search chip.
  ///
  /// In ar, this message translates to:
  /// **'حذف {query} من عمليات البحث'**
  String searchRecentRemove(String query);

  /// Search page, before typing: title of the row of category circles.
  ///
  /// In ar, this message translates to:
  /// **'الأقسام'**
  String get searchCategoriesTitle;

  /// Search results: the row that opens a whole category whose name matches. The name must stay at the end: the match highlight is placed from the end of the text.
  ///
  /// In ar, this message translates to:
  /// **'كل أصناف {name}'**
  String searchCategoryAll(String name);

  /// Search page: title when the typed text matches nothing in the menu.
  ///
  /// In ar, this message translates to:
  /// **'لم نجد {query} في القائمة'**
  String searchNoResultsTitle(String query);

  /// Search page: line under the no results title, over the best sellers.
  ///
  /// In ar, this message translates to:
  /// **'جرب كلمة أخرى أو اختر من الأكثر طلبا'**
  String get searchNoResultsMessage;

  /// Search page, no results: button that opens the Menu tab.
  ///
  /// In ar, this message translates to:
  /// **'عرض القائمة كاملة'**
  String get searchShowFullMenu;

  /// Code ticket: what the promo code works on.
  ///
  /// In ar, this message translates to:
  /// **'على كل الطلب'**
  String get offerWholeOrder;

  /// Code ticket: a fixed discount. amount is already formatted with money().
  ///
  /// In ar, this message translates to:
  /// **'خصم {amount}'**
  String offerAmountOff(String amount);

  /// Code ticket: the most a percent code takes off. amount is already formatted with money().
  ///
  /// In ar, this message translates to:
  /// **'خصم حتى {amount}'**
  String offerMaxDiscount(String amount);

  /// Code ticket: the lowest order the code works on. amount is already formatted with money().
  ///
  /// In ar, this message translates to:
  /// **'للطلبات من {amount}'**
  String offerMinOrder(String amount);

  /// Red side of a ticket: small line under a percent.
  ///
  /// In ar, this message translates to:
  /// **'خصم'**
  String get offerStubDiscount;

  /// Red side of a ticket: small line under a fixed amount.
  ///
  /// In ar, this message translates to:
  /// **'ج.م'**
  String get offerStubPounds;

  /// Ticket: last day of an offer with more than 3 days left. date is already formatted with dayMonth().
  ///
  /// In ar, this message translates to:
  /// **'حتى {date}'**
  String offerUntil(String date);

  /// Ticket: calendar days left of an offer that ends soon (0 to 3).
  ///
  /// In ar, this message translates to:
  /// **'{days, plural, =0{ينتهي اليوم} =1{ينتهي غدا} =2{ينتهي خلال يومين} other{ينتهي خلال {days} أيام}}'**
  String offerEndsSoon(int days);

  /// Code ticket: button that puts the code in the cart.
  ///
  /// In ar, this message translates to:
  /// **'استخدام'**
  String get offerUse;

  /// Screen reader text for the use button of a code ticket.
  ///
  /// In ar, this message translates to:
  /// **'استخدام الكود {code}'**
  String offerUseCode(String code);

  /// Code ticket: status when this code is the one in the cart.
  ///
  /// In ar, this message translates to:
  /// **'سيطبق في السلة'**
  String get offerCodeInCart;

  /// Screen reader text for a code ticket: the code and its discount. discount is a full phrase (خصم 20%).
  ///
  /// In ar, this message translates to:
  /// **'كود {code} {discount}'**
  String offerCodeTicket(String code, String discount);

  /// Item ticket: button on an item with sizes or flavors to pick; it opens the item page. Screen readers hear menuChooseSize or menuChooseFlavors.
  ///
  /// In ar, this message translates to:
  /// **'اطلبه'**
  String get offerOrder;

  /// Item ticket: button on a simple item; it adds one to the cart. Screen readers hear menuAddItem.
  ///
  /// In ar, this message translates to:
  /// **'إضافة'**
  String get offerAdd;

  /// Offers page title. Also the dev-only button on the Home placeholder that opens it.
  ///
  /// In ar, this message translates to:
  /// **'العروض'**
  String get offersTitle;

  /// Offers page: screen reader label of the filter chips group.
  ///
  /// In ar, this message translates to:
  /// **'تصفية العروض'**
  String get offersFilterLabel;

  /// Offers page: filter chip that shows codes and items.
  ///
  /// In ar, this message translates to:
  /// **'الكل'**
  String get offersFilterAll;

  /// Offers page: filter chip that shows promo codes only.
  ///
  /// In ar, this message translates to:
  /// **'أكواد'**
  String get offersFilterCodes;

  /// Offers page: filter chip that shows discounted items only.
  ///
  /// In ar, this message translates to:
  /// **'أصناف'**
  String get offersFilterItems;

  /// Offers page: strip over the list. amount is already formatted with money().
  ///
  /// In ar, this message translates to:
  /// **'توصيل مجاني للطلبات من {amount}'**
  String offersFreeDelivery(String amount);

  /// Offers page: title of the group of offers with 0 to 3 days left.
  ///
  /// In ar, this message translates to:
  /// **'ينتهي قريبا'**
  String get offersEndingSoon;

  /// Offers page: title of the group with the rest of the offers.
  ///
  /// In ar, this message translates to:
  /// **'كل العروض'**
  String get offersAll;

  /// Offers page: what screen readers hear while the first offers load.
  ///
  /// In ar, this message translates to:
  /// **'جار تحميل العروض'**
  String get offersLoadingLabel;

  /// Title of the Offers page when there is no offer at all.
  ///
  /// In ar, this message translates to:
  /// **'لا توجد عروض اليوم'**
  String get offersEmptyTitle;

  /// Line under the empty Offers title.
  ///
  /// In ar, this message translates to:
  /// **'تظهر العروض الجديدة هنا ويصلك إشعار بها'**
  String get offersEmptyMessage;

  /// Button on the empty Offers page; opens the Menu tab.
  ///
  /// In ar, this message translates to:
  /// **'تصفح القائمة'**
  String get offersEmptyAction;

  /// Title of the Offers page when no offer could be loaded for a server reason.
  ///
  /// In ar, this message translates to:
  /// **'تعذر تحميل العروض'**
  String get offersErrorTitle;

  /// Line under the Offers error title, above the retry button.
  ///
  /// In ar, this message translates to:
  /// **'نعمل على حل المشكلة'**
  String get offersErrorMessage;

  /// Line under the no internet title on the Offers page when no offer is saved yet.
  ///
  /// In ar, this message translates to:
  /// **'ستظهر العروض عند عودة الاتصال'**
  String get offersOfflineMessage;

  /// Offers page: error block over the list when only the codes or only the items could not be loaded.
  ///
  /// In ar, this message translates to:
  /// **'تعذر تحميل باقي العروض'**
  String get offersPartialError;

  /// Offers page: the codes filter has nothing to show while there are discounted items.
  ///
  /// In ar, this message translates to:
  /// **'لا توجد أكواد خصم الآن'**
  String get offersNoCodes;

  /// Offers page: the items filter has nothing to show while there are codes.
  ///
  /// In ar, this message translates to:
  /// **'لا توجد أصناف بخصم الآن'**
  String get offersNoItems;

  /// Offers page: button under offersNoCodes and offersNoItems; goes back to the filter that shows everything.
  ///
  /// In ar, this message translates to:
  /// **'عرض كل العروض'**
  String get offersShowAll;

  /// Title of the sheet that picks the delivery area.
  ///
  /// In ar, this message translates to:
  /// **'إلى أين التوصيل'**
  String get areasTitle;

  /// Areas sheet: line under its title, why the area is asked for.
  ///
  /// In ar, this message translates to:
  /// **'لحساب رسوم التوصيل'**
  String get areasSubtitle;

  /// Areas sheet: placeholder and screen-reader label of the search field.
  ///
  /// In ar, this message translates to:
  /// **'البحث باسم المنطقة'**
  String get areasSearch;

  /// Screen-reader label of the group of areas in the areas sheet.
  ///
  /// In ar, this message translates to:
  /// **'المناطق'**
  String get areasLabel;

  /// Screen-reader text of the skeleton of the areas sheet.
  ///
  /// In ar, this message translates to:
  /// **'جار تحميل المناطق'**
  String get areasLoading;

  /// Areas sheet: title over the areas inside the city.
  ///
  /// In ar, this message translates to:
  /// **'داخل المدينة'**
  String get areasCity;

  /// Areas sheet: title over the villages.
  ///
  /// In ar, this message translates to:
  /// **'القرى'**
  String get areasVillages;

  /// About how long the delivery to an area takes.
  ///
  /// In ar, this message translates to:
  /// **'{count, plural, one{دقيقة واحدة} two{دقيقتان} few{{count} دقائق} many{{count} دقيقة} other{{count} دقيقة}}'**
  String areaMinutes(int count);

  /// In place of the delivery fee of an area: the restaurant tells it by phone.
  ///
  /// In ar, this message translates to:
  /// **'يحددها المطعم'**
  String get areaFeeByPhone;

  /// Under the name of an area the restaurant does not deliver to now.
  ///
  /// In ar, this message translates to:
  /// **'التوصيل غير متاح الآن'**
  String get areaClosed;

  /// Areas sheet: button under the areas, and under no results, for a customer whose area is not there.
  ///
  /// In ar, this message translates to:
  /// **'منطقتي غير موجودة'**
  String get areasNotListed;

  /// Areas sheet: title when the typed text matches no area.
  ///
  /// In ar, this message translates to:
  /// **'لا توجد منطقة بهذا الاسم'**
  String get areasNoResults;

  /// Line under areasNoResults.
  ///
  /// In ar, this message translates to:
  /// **'قد يكون الاسم مكتوبا بطريقة أخرى أو المنطقة غير مضافة بعد'**
  String get areasNoResultsMessage;

  /// Areas sheet: line under the no internet title when no area is saved yet.
  ///
  /// In ar, this message translates to:
  /// **'ستظهر المناطق عند عودة الاتصال'**
  String get areasOfflineMessage;

  /// Areas sheet: title when the areas could not be loaded for a server reason.
  ///
  /// In ar, this message translates to:
  /// **'تعذر تحميل المناطق'**
  String get areasLoadFailed;

  /// Line under areasLoadFailed, above the retry button.
  ///
  /// In ar, this message translates to:
  /// **'يمكن المحاولة مرة أخرى بعد لحظات'**
  String get areasLoadFailedMessage;

  /// Title of the sheet after areasNotListed.
  ///
  /// In ar, this message translates to:
  /// **'منطقتك غير موجودة في القائمة'**
  String get areaNotFoundTitle;

  /// Line under areaNotFoundTitle, above the call and pickup buttons.
  ///
  /// In ar, this message translates to:
  /// **'يمكن الاتصال بالمطعم أو الاستلام من الفرع وستبقى السلة كما هي'**
  String get areaNotFoundMessage;

  /// Line under areaNotFoundTitle when the restaurant phone is not known, so there is no call button.
  ///
  /// In ar, this message translates to:
  /// **'يمكن الاستلام من الفرع وستبقى السلة كما هي'**
  String get areaNotFoundMessageNoPhone;

  /// Button that takes the order from the branch instead of a delivery.
  ///
  /// In ar, this message translates to:
  /// **'استلام من الفرع'**
  String get areaPickup;

  /// Text button that goes back to the areas sheet.
  ///
  /// In ar, this message translates to:
  /// **'الرجوع إلى المناطق'**
  String get areasBack;

  /// Address form: button that saves where the phone is now with the address.
  ///
  /// In ar, this message translates to:
  /// **'أنا في هذا العنوان الآن'**
  String get addressLocate;

  /// In place of addressLocate while the phone looks for its location.
  ///
  /// In ar, this message translates to:
  /// **'جار تحديد الموقع'**
  String get addressLocating;

  /// Line under addressLocate: why to share the location.
  ///
  /// In ar, this message translates to:
  /// **'يساعد المندوب على الوصول إليك'**
  String get addressLocateReason;

  /// Line under addressLocateReason: where the location is kept.
  ///
  /// In ar, this message translates to:
  /// **'يحفظ الموقع مع العنوان فقط'**
  String get addressLocatePrivacy;

  /// Address form: title of the card when the address has a location.
  ///
  /// In ar, this message translates to:
  /// **'تم تحديد الموقع'**
  String get addressLocated;

  /// Button of the addressLocated card that reads the location again.
  ///
  /// In ar, this message translates to:
  /// **'تحديث'**
  String get addressLocationUpdate;

  /// Screen reader name of the addressLocationUpdate button.
  ///
  /// In ar, this message translates to:
  /// **'تحديث الموقع'**
  String get addressLocationUpdateLabel;

  /// Button of the addressLocated card that removes the location from the address.
  ///
  /// In ar, this message translates to:
  /// **'إزالة'**
  String get addressLocationRemove;

  /// Screen reader name of the addressLocationRemove button.
  ///
  /// In ar, this message translates to:
  /// **'إزالة الموقع'**
  String get addressLocationRemoveLabel;

  /// Address form: title when the app is not allowed to read the location and cannot ask again.
  ///
  /// In ar, this message translates to:
  /// **'إذن الموقع غير مفعل'**
  String get addressDenied;

  /// Line under addressDenied: the address can be saved without a location.
  ///
  /// In ar, this message translates to:
  /// **'الوصف وحده كاف'**
  String get addressDeniedMessage;

  /// Button under addressDeniedMessage that opens the app settings.
  ///
  /// In ar, this message translates to:
  /// **'تفعيل الموقع من الإعدادات'**
  String get addressDeniedAction;

  /// Address form: title when the app may read only the approximate location.
  ///
  /// In ar, this message translates to:
  /// **'الموقع تقريبي ولا يكفي ليصل المندوب'**
  String get addressApprox;

  /// Button under addressApprox that opens the app settings.
  ///
  /// In ar, this message translates to:
  /// **'تفعيل الموقع الدقيق'**
  String get addressApproxAction;

  /// Address form: title when the location service of the phone is off.
  ///
  /// In ar, this message translates to:
  /// **'خدمة الموقع مغلقة على الهاتف'**
  String get addressGpsOff;

  /// Button under addressGpsOff that opens the location settings of the phone.
  ///
  /// In ar, this message translates to:
  /// **'تشغيل الموقع'**
  String get addressGpsOffAction;

  /// Address form: title when the phone did not find its location.
  ///
  /// In ar, this message translates to:
  /// **'تعذر تحديد الموقع'**
  String get addressLocateFailed;

  /// Line under addressLocateFailed, above the retry button.
  ///
  /// In ar, this message translates to:
  /// **'الوصف كاف وسيتصل المندوب عند الحاجة'**
  String get addressLocateFailedMessage;

  /// Address form: label of the field that opens the areas.
  ///
  /// In ar, this message translates to:
  /// **'المنطقة'**
  String get addressArea;

  /// Address form, after cartPlaceFee under the area: about how long the delivery takes.
  ///
  /// In ar, this message translates to:
  /// **'{count, plural, one{حوالي دقيقة} two{حوالي دقيقتين} few{حوالي {count} دقائق} many{حوالي {count} دقيقة} other{حوالي {count} دقيقة}}'**
  String addressMinutes(int count);

  /// Address form: line under the area when the app chose it from the location.
  ///
  /// In ar, this message translates to:
  /// **'اخترنا أقرب منطقة لموقعك ويمكن تغييرها'**
  String get addressAreaFilled;

  /// Address form: in place of the fee and the time when the restaurant tells the fee of the area by phone.
  ///
  /// In ar, this message translates to:
  /// **'رسوم التوصيل إلى {area} يحددها المطعم عند التواصل والدفع نقدا فقط'**
  String addressAreaByPhone(String area);

  /// Address form: in place of the fee and the time when the area is closed, and the error of the field when the address cannot be saved with it.
  ///
  /// In ar, this message translates to:
  /// **'التوصيل إلى هذه المنطقة غير متاح الآن'**
  String get addressAreaClosed;

  /// Address form: warning under the area when the location is far from it.
  ///
  /// In ar, this message translates to:
  /// **'الموقع بعيد عن {area}'**
  String addressFar(String area);

  /// Line under addressFar. The address can still be saved.
  ///
  /// In ar, this message translates to:
  /// **'تأكد من المنطقة أو الموقع'**
  String get addressFarMessage;

  /// Error of the area field when no area is chosen, or the chosen one is gone.
  ///
  /// In ar, this message translates to:
  /// **'اختر المنطقة'**
  String get addressAreaMissing;

  /// Address form: title of the names to choose from, the name of their group for screen readers, and the label of the field of a typed name.
  ///
  /// In ar, this message translates to:
  /// **'اسم العنوان'**
  String get addressName;

  /// Address form: the choice that opens a field to type a name.
  ///
  /// In ar, this message translates to:
  /// **'آخر'**
  String get addressOther;

  /// Example of a name, shown while the field of a typed name is open and empty.
  ///
  /// In ar, this message translates to:
  /// **'بيت العائلة'**
  String get addressNameExample;

  /// Error under the names when none is chosen.
  ///
  /// In ar, this message translates to:
  /// **'اختر اسم العنوان'**
  String get addressNameMissing;

  /// Error of the field of a typed name when it is empty.
  ///
  /// In ar, this message translates to:
  /// **'اكتب اسم العنوان'**
  String get addressNameEmpty;

  /// Error of the name when another address of the customer has it.
  ///
  /// In ar, this message translates to:
  /// **'هذا الاسم مستخدم لعنوان آخر'**
  String get addressNameTaken;

  /// Title of the address form for a new address.
  ///
  /// In ar, this message translates to:
  /// **'عنوان جديد'**
  String get addressNew;

  /// Title of the address form for a saved address.
  ///
  /// In ar, this message translates to:
  /// **'تعديل العنوان'**
  String get addressEdit;

  /// Address form: fixed button for a new address.
  ///
  /// In ar, this message translates to:
  /// **'حفظ العنوان'**
  String get addressSave;

  /// Address form: fixed button for a saved address.
  ///
  /// In ar, this message translates to:
  /// **'حفظ التعديل'**
  String get addressSaveEdit;

  /// In place of addressSave and addressSaveEdit while the address is being saved.
  ///
  /// In ar, this message translates to:
  /// **'جار الحفظ'**
  String get addressSaving;

  /// Address form: label of the field that describes the place.
  ///
  /// In ar, this message translates to:
  /// **'وصف المكان'**
  String get addressDescription;

  /// Example of a description, shown while the field is open and empty.
  ///
  /// In ar, this message translates to:
  /// **'بجوار البنك الزراعي'**
  String get addressDescriptionExample;

  /// Line under the description field: what to write.
  ///
  /// In ar, this message translates to:
  /// **'اكتب علامة مميزة قريبة وأي ملاحظة للمندوب'**
  String get addressDescriptionHint;

  /// Error of the description field when it is empty.
  ///
  /// In ar, this message translates to:
  /// **'اكتب وصف المكان'**
  String get addressDescriptionMissing;

  /// Error of the description field when the text is too short.
  ///
  /// In ar, this message translates to:
  /// **'الوصف يحتاج إلى تفاصيل أكثر ليصل المندوب'**
  String get addressDescriptionShort;

  /// Snackbar of the address form when the save failed, with a retry.
  ///
  /// In ar, this message translates to:
  /// **'تعذر حفظ العنوان'**
  String get addressSaveFailed;

  /// Snackbar of the address form when the customer already has the most addresses allowed. count is that number.
  ///
  /// In ar, this message translates to:
  /// **'{count, plural, one{الحد الأقصى عنوان واحد ويمكن حذف عنوان قديم لإضافة جديد} two{الحد الأقصى عنوانان ويمكن حذف عنوان قديم لإضافة جديد} few{الحد الأقصى {count} عناوين ويمكن حذف عنوان قديم لإضافة جديد} many{الحد الأقصى {count} عنوانا ويمكن حذف عنوان قديم لإضافة جديد} other{الحد الأقصى {count} عنوان ويمكن حذف عنوان قديم لإضافة جديد}}'**
  String addressLimit(int count);

  /// Snackbar when the phone settings could not be opened.
  ///
  /// In ar, this message translates to:
  /// **'تعذر فتح الإعدادات'**
  String get settingsOpenFailed;

  /// Title of the question when the customer leaves the address form with changes.
  ///
  /// In ar, this message translates to:
  /// **'الخروج بدون حفظ'**
  String get addressLeaveTitle;

  /// Line under addressLeaveTitle.
  ///
  /// In ar, this message translates to:
  /// **'لن تحفظ البيانات المكتوبة'**
  String get addressLeaveMessage;

  /// Main button of addressLeaveTitle: back to the form.
  ///
  /// In ar, this message translates to:
  /// **'متابعة الكتابة'**
  String get addressLeaveStay;

  /// Second button of addressLeaveTitle: leaves without saving.
  ///
  /// In ar, this message translates to:
  /// **'خروج'**
  String get addressLeaveExit;

  /// Badge on the card of the saved address the order goes to.
  ///
  /// In ar, this message translates to:
  /// **'الحالي'**
  String get addressCurrent;

  /// Button on the card of a saved address with no location: opens the address form.
  ///
  /// In ar, this message translates to:
  /// **'إضافة الموقع'**
  String get addressAddLocation;

  /// Screen reader name of the addressAddLocation button. name is the name of the address (addressHome, addressWork or a typed one).
  ///
  /// In ar, this message translates to:
  /// **'إضافة الموقع إلى {name}'**
  String addressAddLocationLabel(String name);

  /// Screen reader name of the menu button on the card of a saved address, and of its menu. name is the name of the address (addressHome, addressWork or a typed one).
  ///
  /// In ar, this message translates to:
  /// **'خيارات {name}'**
  String addressOptions(String name);

  /// In the menu of a saved address: opens the address form.
  ///
  /// In ar, this message translates to:
  /// **'تعديل'**
  String get addressMenuEdit;

  /// In the menu of a saved address: deletes it with no question, a snackbar offers to bring it back.
  ///
  /// In ar, this message translates to:
  /// **'حذف'**
  String get addressMenuDelete;

  /// Snackbar after a saved address is deleted, with an undo.
  ///
  /// In ar, this message translates to:
  /// **'تم حذف العنوان'**
  String get addressDeleted;

  /// Snackbar when a saved address could not be deleted and is back in the list, with a retry.
  ///
  /// In ar, this message translates to:
  /// **'تعذر حذف العنوان'**
  String get addressDeleteFailed;

  /// Snackbar when the undo of a delete failed: the address stays deleted. It has a retry, except when the customer has the most addresses allowed.
  ///
  /// In ar, this message translates to:
  /// **'تعذر استرجاع العنوان'**
  String get addressRestoreFailed;

  /// Screen reader text of the skeleton of the saved addresses.
  ///
  /// In ar, this message translates to:
  /// **'جار تحميل العناوين'**
  String get addressesLoading;

  /// Title of the page of the saved addresses, and the name of their group for screen readers.
  ///
  /// In ar, this message translates to:
  /// **'عناويني'**
  String get addressesTitle;

  /// Saved addresses page: fixed button under the list, and the button of the empty view. Opens the address form.
  ///
  /// In ar, this message translates to:
  /// **'إضافة عنوان'**
  String get addressAdd;

  /// Saved addresses page: title when there are none.
  ///
  /// In ar, this message translates to:
  /// **'لا توجد عناوين محفوظة'**
  String get addressesEmpty;

  /// Line under addressesEmpty.
  ///
  /// In ar, this message translates to:
  /// **'العناوين المحفوظة تجعل الطلب أسرع'**
  String get addressesEmptyMessage;

  /// Saved addresses page: title when they could not be loaded for a server reason, over areasLoadFailedMessage.
  ///
  /// In ar, this message translates to:
  /// **'تعذر تحميل العناوين'**
  String get addressesLoadFailed;

  /// Saved addresses page: line under the no internet title when none are saved on the phone yet.
  ///
  /// In ar, this message translates to:
  /// **'ستظهر العناوين عند عودة الاتصال'**
  String get addressesOfflineMessage;

  /// Title of the cart sheet that picks a saved address to deliver to, and the name of the group of its cards for screen readers.
  ///
  /// In ar, this message translates to:
  /// **'التوصيل إلى'**
  String get placeTitle;

  /// Fixed button of the placeTitle sheet: opens the address form.
  ///
  /// In ar, this message translates to:
  /// **'إضافة عنوان جديد'**
  String get placeAddNew;

  /// Fixed button of the placeTitle sheet, under placeAddNew: opens the areas, to order with no saved address.
  ///
  /// In ar, this message translates to:
  /// **'اختيار المنطقة فقط'**
  String get placeAreaOnly;

  /// Line over the disabled placeAddNew when the customer has the most addresses allowed. count is that number.
  ///
  /// In ar, this message translates to:
  /// **'{count, plural, one{الحد الأقصى عنوان واحد} two{الحد الأقصى عنوانان} few{الحد الأقصى {count} عناوين} many{الحد الأقصى {count} عنوانا} other{الحد الأقصى {count} عنوان}}'**
  String placeLimit(int count);

  /// Title of the address part of the checkout page.
  ///
  /// In ar, this message translates to:
  /// **'العنوان'**
  String get checkoutAddress;

  /// Title of the checkout address card when the customer has no saved address. Tapping it opens the address form.
  ///
  /// In ar, this message translates to:
  /// **'إضافة عنوان التوصيل'**
  String get checkoutAddressAdd;

  /// Line under checkoutAddressAdd and checkoutAddressChoose.
  ///
  /// In ar, this message translates to:
  /// **'لتوصيل الطلب إلى المكان الصحيح'**
  String get checkoutAddressAddHint;

  /// Title of the checkout address card when the customer has saved addresses but none is chosen. Tapping it opens the place sheet.
  ///
  /// In ar, this message translates to:
  /// **'اختيار عنوان التوصيل'**
  String get checkoutAddressChoose;

  /// Red line under the checkout address card after the confirm button was tapped with no address.
  ///
  /// In ar, this message translates to:
  /// **'أضف عنوان التوصيل'**
  String get checkoutAddressMissing;

  /// Button of the checkout address card when only an area is chosen. Opens the address form with that area.
  ///
  /// In ar, this message translates to:
  /// **'إكمال العنوان'**
  String get checkoutAddressComplete;

  /// Screen reader label of the «تغيير» button of the checkout address card.
  ///
  /// In ar, this message translates to:
  /// **'تغيير عنوان التوصيل'**
  String get checkoutAddressChangeLabel;

  /// First action of the alert over the checkout address card when delivery to its area stopped. Opens the place sheet.
  ///
  /// In ar, this message translates to:
  /// **'تغيير العنوان'**
  String get checkoutAddressChange;

  /// Title of the branch part of the checkout page, on a pickup order.
  ///
  /// In ar, this message translates to:
  /// **'الفرع'**
  String get checkoutBranch;

  /// Name on the checkout branch card when the config has no branch.
  ///
  /// In ar, this message translates to:
  /// **'فرع هيكا'**
  String get checkoutBranchName;

  /// Opening hours line of the checkout branch card. Both times are already formatted with their period (e.g. 11:00 ص, 3:00 ص).
  ///
  /// In ar, this message translates to:
  /// **'يوميا من {opens} حتى {closes}'**
  String checkoutBranchHours(String opens, String closes);

  /// Button of the checkout branch card that opens the branch in a maps app. Not shown when the config has no branch.
  ///
  /// In ar, this message translates to:
  /// **'فتح في الخرائط'**
  String get checkoutBranchMap;

  /// Button of the checkout branch card that calls the restaurant phone. Not shown when the config has no phone.
  ///
  /// In ar, this message translates to:
  /// **'الاتصال بالفرع'**
  String get checkoutBranchCall;

  /// Title of the checkout time part on delivery.
  ///
  /// In ar, this message translates to:
  /// **'وقت التوصيل'**
  String get checkoutTimeDelivery;

  /// Title of the checkout time part on pickup.
  ///
  /// In ar, this message translates to:
  /// **'وقت الاستلام'**
  String get checkoutTimePickup;

  /// First radio row of the checkout time part: the order goes out as soon as possible.
  ///
  /// In ar, this message translates to:
  /// **'في أقرب وقت'**
  String get checkoutAsap;

  /// Second radio row of the checkout time part: a set time, chosen in the time sheet.
  ///
  /// In ar, this message translates to:
  /// **'وقت محدد'**
  String get checkoutSlot;

  /// Line under «في أقرب وقت» while the restaurant is closed. time is already formatted with its period (e.g. 11:00 ص). Replaced by menuClosedTitle when the owner closed by hand.
  ///
  /// In ar, this message translates to:
  /// **'مغلق الآن ونفتح الساعة {time}'**
  String checkoutClosedUntil(String time);

  /// The only line of the checkout time part for an area whose fee and time are told by phone, while the restaurant is open.
  ///
  /// In ar, this message translates to:
  /// **'يحدد المطعم وقت الوصول عند التواصل'**
  String get checkoutTimeByPhone;

  /// Second line of the checkout time part for a by-phone area while the restaurant is closed, under the closed line: the order can be sent now and the restaurant calls after the opening. The same when the owner closed by hand, so it names no hour.
  ///
  /// In ar, this message translates to:
  /// **'يمكن إرسال الطلب الآن ويتصل بك المطعم بعد الفتح لتحديد رسوم التوصيل ووقت الوصول'**
  String get checkoutByPhoneClosed;

  /// Alert over the checkout time part when the chosen «في أقرب وقت» is not possible any more (ended or closed).
  ///
  /// In ar, this message translates to:
  /// **'انتهى استقبال الطلبات الفورية اليوم'**
  String get checkoutAsapEnded;

  /// Action of the checkoutAsapEnded alert: opens the time sheet.
  ///
  /// In ar, this message translates to:
  /// **'اختيار وقت محدد'**
  String get checkoutPickSlot;

  /// Alert over the checkout time part when the chosen set time is not there any more.
  ///
  /// In ar, this message translates to:
  /// **'لم يعد الوقت المختار متاحا'**
  String get checkoutSlotGone;

  /// Action of the checkoutSlotGone alert: opens the time sheet.
  ///
  /// In ar, this message translates to:
  /// **'اختيار وقت آخر'**
  String get checkoutPickOther;

  /// Screen reader label of «تغيير» next to the chosen set time on delivery.
  ///
  /// In ar, this message translates to:
  /// **'تغيير وقت التوصيل'**
  String get checkoutTimeChangeLabel;

  /// Screen reader label of «تغيير» next to the chosen set time on pickup.
  ///
  /// In ar, this message translates to:
  /// **'تغيير وقت الاستلام'**
  String get checkoutTimeChangeLabelPickup;

  /// Screen reader label of the gray bars of the checkout time part while the times load.
  ///
  /// In ar, this message translates to:
  /// **'جار تحميل الأوقات'**
  String get checkoutTimesLoading;

  /// Error box in the checkout time part when the times could not be loaded, with «إعادة المحاولة».
  ///
  /// In ar, this message translates to:
  /// **'تعذر تحميل الأوقات المتاحة'**
  String get checkoutTimesFailed;

  /// Name of the working day that began yesterday and goes on after midnight, in the checkout time part and the time sheet tabs.
  ///
  /// In ar, this message translates to:
  /// **'الليلة'**
  String get slotTonight;

  /// Name of today's working day, in the checkout time part and the time sheet tabs.
  ///
  /// In ar, this message translates to:
  /// **'اليوم'**
  String get slotToday;

  /// Name of tomorrow's working day, in the checkout time part and the time sheet tabs.
  ///
  /// In ar, this message translates to:
  /// **'غدا'**
  String get slotTomorrow;

  /// Under the «الليلة» tab of the time sheet after midnight: when the night's last slot ends. time is already formatted with its period (e.g. 3:00 ص).
  ///
  /// In ar, this message translates to:
  /// **'حتى {time}'**
  String slotUntil(String time);

  /// Under the «اليوم» tab of the time sheet after midnight: when the day's first slot starts. time is already formatted with its period (e.g. 12:00 م).
  ///
  /// In ar, this message translates to:
  /// **'من {time}'**
  String slotFrom(String time);

  /// Title of the time sheet part with the slots before 5:00 م.
  ///
  /// In ar, this message translates to:
  /// **'الظهر'**
  String get slotNoon;

  /// Title of the time sheet part with the slots from 5:00 م to midnight.
  ///
  /// In ar, this message translates to:
  /// **'المساء'**
  String get slotEvening;

  /// Title of the time sheet part with the slots after midnight.
  ///
  /// In ar, this message translates to:
  /// **'بعد منتصف الليل'**
  String get slotAfterMidnight;

  /// Fixed button of the time sheet: keeps the picked slot and closes the sheet. Off until a slot is picked.
  ///
  /// In ar, this message translates to:
  /// **'تأكيد الوقت'**
  String get slotConfirm;

  /// Alert at the top of the time sheet list when the picked slot went while the sheet was open.
  ///
  /// In ar, this message translates to:
  /// **'لم تعد هذه الفترة متاحة وتوجد فترات أقرب بالأسفل'**
  String get slotPassed;

  /// Empty «اليوم» tab of the time sheet: every slot of today passed.
  ///
  /// In ar, this message translates to:
  /// **'انتهت فترات اليوم وتتوفر فترات غدا'**
  String get slotsTodayOver;

  /// Button under slotsTodayOver and slotsClosedTomorrow: opens the «غدا» tab.
  ///
  /// In ar, this message translates to:
  /// **'عرض فترات الغد'**
  String get slotsShowTomorrow;

  /// Empty «الليلة» tab of the time sheet after midnight: every slot of the night passed.
  ///
  /// In ar, this message translates to:
  /// **'انتهت فترات الليلة وتتوفر فترات اليوم'**
  String get slotsTonightOver;

  /// Button under slotsTonightOver and slotsClosedToday: opens the «اليوم» tab.
  ///
  /// In ar, this message translates to:
  /// **'عرض فترات اليوم'**
  String get slotsShowToday;

  /// Empty first tab of the time sheet while the owner closed the restaurant by hand, before midnight.
  ///
  /// In ar, this message translates to:
  /// **'مغلق الآن وتتوفر فترات غدا'**
  String get slotsClosedTomorrow;

  /// Empty «الليلة» tab of the time sheet while the owner closed the restaurant by hand, after midnight.
  ///
  /// In ar, this message translates to:
  /// **'مغلق الآن وتتوفر فترات اليوم'**
  String get slotsClosedToday;

  /// A time sheet tab with no slots that is not the first one (should not happen).
  ///
  /// In ar, this message translates to:
  /// **'لا توجد فترات متاحة'**
  String get slotsNone;

  /// Title of the phone part of the checkout page.
  ///
  /// In ar, this message translates to:
  /// **'رقم التواصل'**
  String get checkoutPhone;

  /// Screen reader label of «تغيير» on the phone card of the checkout page.
  ///
  /// In ar, this message translates to:
  /// **'تغيير رقم التواصل'**
  String get checkoutPhoneChangeLabel;

  /// Line under the phone card of the checkout page for a delivery order.
  ///
  /// In ar, this message translates to:
  /// **'يتصل المندوب بهذا الرقم عند الحاجة'**
  String get checkoutPhoneCourier;

  /// Line under the phone card of the checkout page for a pickup order.
  ///
  /// In ar, this message translates to:
  /// **'يتصل المطعم بهذا الرقم عند الحاجة'**
  String get checkoutPhoneBranch;

  /// Title of the phone sheet of the checkout page.
  ///
  /// In ar, this message translates to:
  /// **'رقم التواصل لهذا الطلب'**
  String get checkoutPhoneTitle;

  /// Note under the title of the phone sheet: the account phone stays as it is.
  ///
  /// In ar, this message translates to:
  /// **'رقم الحساب لن يتغير'**
  String get checkoutPhoneKept;

  /// Error under the phone field of the phone sheet when the number is not an Egyptian mobile number.
  ///
  /// In ar, this message translates to:
  /// **'اكتب رقم موبايل صحيح'**
  String get checkoutPhoneInvalid;

  /// Button of the phone sheet that keeps the typed number for this order.
  ///
  /// In ar, this message translates to:
  /// **'حفظ'**
  String get checkoutPhoneSave;

  /// Text button of the phone sheet that puts the account phone back.
  ///
  /// In ar, this message translates to:
  /// **'استخدام رقم الحساب'**
  String get checkoutPhoneAccount;

  /// Phone card of the checkout page when the account phone could not be read (P4).
  ///
  /// In ar, this message translates to:
  /// **'أضف رقم التواصل'**
  String get checkoutPhoneAdd;

  /// Link at the end of the phone card of the checkout page when the account phone could not be read (P4).
  ///
  /// In ar, this message translates to:
  /// **'إضافة'**
  String get checkoutPhoneAddAction;

  /// Title of the payment part of the checkout page, also the label of its radio group.
  ///
  /// In ar, this message translates to:
  /// **'طريقة الدفع'**
  String get checkoutPayment;

  /// Payment card of the checkout page: cash.
  ///
  /// In ar, this message translates to:
  /// **'الدفع نقدا'**
  String get payCash;

  /// Line under the cash card of the checkout page on delivery.
  ///
  /// In ar, this message translates to:
  /// **'للمندوب عند الاستلام'**
  String get payCashCourier;

  /// Line under the cash card of the checkout page on pickup.
  ///
  /// In ar, this message translates to:
  /// **'في الفرع عند الاستلام'**
  String get payCashBranch;

  /// Payment card of the checkout page: Vodafone Cash transfer.
  ///
  /// In ar, this message translates to:
  /// **'Vodafone Cash'**
  String get payVodafone;

  /// Payment card of the checkout page: InstaPay transfer.
  ///
  /// In ar, this message translates to:
  /// **'InstaPay'**
  String get payInstapay;

  /// Line under the Vodafone Cash and InstaPay cards of the checkout page.
  ///
  /// In ar, this message translates to:
  /// **'التحويل ثم رفع صورة الإيصال'**
  String get payTransferHint;

  /// Reason under the transfer cards of the checkout page when they are off because the chosen time is too close (transferoff).
  ///
  /// In ar, this message translates to:
  /// **'الدفع نقدا فقط لضيق الوقت'**
  String get payCashOnlyTime;

  /// Reason under the transfer cards of the checkout page when they are off because the area's fee is told by phone (outrangepay).
  ///
  /// In ar, this message translates to:
  /// **'الدفع نقدا فقط لهذه المنطقة'**
  String get payCashOnlyArea;

  /// Title over the summary card of the checkout page.
  ///
  /// In ar, this message translates to:
  /// **'ملخص الطلب'**
  String get checkoutSummary;

  /// Row that opens the items of the order in the summary card of the checkout page: how many billed lines the order has (Q23).
  ///
  /// In ar, this message translates to:
  /// **'{count, plural, one{صنف واحد} two{صنفان} few{{count} أصناف} many{{count} صنفا} other{{count} صنف}}'**
  String checkoutItems(int count);

  /// Last line of the summary card of the checkout page on pickup: the loyalty points this order earns. count picks the plural, points is the same number already formatted, value is their worth formatted with money(). Delivery uses cartPoints.
  ///
  /// In ar, this message translates to:
  /// **'{count, plural, one{ستكسب نقطة واحدة بقيمة {value} بعد الاستلام} two{ستكسب نقطتين بقيمة {value} بعد الاستلام} few{ستكسب {points} نقاط بقيمة {value} بعد الاستلام} many{ستكسب {points} نقطة بقيمة {value} بعد الاستلام} other{ستكسب {points} نقطة بقيمة {value} بعد الاستلام}}'**
  String checkoutPointsPickup(int count, String points, String value);

  /// Alert that takes the place of the summary card of the checkout page when every item of the order is sold out (callout, Q28).
  ///
  /// In ar, this message translates to:
  /// **'نفدت كل الأصناف في طلبك اليوم'**
  String get checkoutAllOut;

  /// Value of the delivery fee row of the checkout summary while there is no address and no area yet (P4).
  ///
  /// In ar, this message translates to:
  /// **'تحدد بعد إضافة العنوان'**
  String get checkoutFeeLater;

  /// Fixed button of the checkout page when the order is paid in cash; the total follows it.
  ///
  /// In ar, this message translates to:
  /// **'تأكيد الطلب'**
  String get checkoutConfirm;

  /// Fixed button of the checkout page when the order is paid by a transfer; the total follows it.
  ///
  /// In ar, this message translates to:
  /// **'متابعة إلى التحويل'**
  String get checkoutToTransfer;

  /// Fixed button of the checkout page when every item of the order is sold out (callout).
  ///
  /// In ar, this message translates to:
  /// **'العودة إلى السلة'**
  String get checkoutBackToCart;

  /// Link under the summary card of the checkout page that opens the cart.
  ///
  /// In ar, this message translates to:
  /// **'تعديل السلة'**
  String get checkoutEditCart;

  /// Title over the delivery / pickup switch at the top of the checkout page.
  ///
  /// In ar, this message translates to:
  /// **'طريقة الاستلام'**
  String get checkoutMethod;

  /// Delivery segment of the method switch of the checkout page. The other segment is areaPickup.
  ///
  /// In ar, this message translates to:
  /// **'توصيل'**
  String get checkoutDelivery;

  /// Snackbar when the maps link of the branch cannot be opened.
  ///
  /// In ar, this message translates to:
  /// **'تعذر فتح الخرائط'**
  String get mapsOpenFailed;

  /// The booked time of an order, after its day word (e.g. غدا بين 10:00 و 10:30 م). to is formatted with its period; from has its own period only when it differs from the one of to (e.g. بين 11:30 م و 12:00 ص).
  ///
  /// In ar, this message translates to:
  /// **'بين {from} و {to}'**
  String placedBetween(String from, String to);

  /// Title of the confirmation page under the stamp, for an order with an expected time or one told by phone.
  ///
  /// In ar, this message translates to:
  /// **'تم تسجيل طلبك'**
  String get placedTitle;

  /// Title of the confirmation page under the stamp, for an order booked for a set time (delivery or pickup).
  ///
  /// In ar, this message translates to:
  /// **'تم حجز طلبك'**
  String get placedTitleSlot;

  /// Line under the title of the confirmation page: a delivery as soon as possible. time is the server's expected time, formatted with time().
  ///
  /// In ar, this message translates to:
  /// **'جار التحضير والوصول المتوقع {time}'**
  String placedAsap(String time);

  /// Line under the title of the confirmation page: a pickup as soon as possible. time is the server's expected time, formatted with time().
  ///
  /// In ar, this message translates to:
  /// **'سيكون جاهزا حوالي {time} وسيصلك إشعار عند تجهيزه'**
  String placedPickup(String time);

  /// Line under the title of the confirmation page: a delivery to an area whose fee and time the restaurant tells by phone.
  ///
  /// In ar, this message translates to:
  /// **'يتواصل المطعم معك لتحديد رسوم التوصيل ووقت الوصول'**
  String get placedByPhone;

  /// Replaces placedByPhone for an order sent while the restaurant was closed. time is the next opening, formatted with time(). Stays true after the opening.
  ///
  /// In ar, this message translates to:
  /// **'يتصل بك المطعم بعد الساعة {time} لتحديد رسوم التوصيل ووقت الوصول'**
  String placedByPhoneAfter(String time);

  /// Replaces placedByPhoneAfter when the owner closed by hand, so no opening time is known.
  ///
  /// In ar, this message translates to:
  /// **'يتصل بك المطعم بعد الفتح لتحديد رسوم التوصيل ووقت الوصول'**
  String get placedByPhoneAfterOpening;

  /// Line under the title of the confirmation page: a delivery booked for a set time. day is the day word (غدا) or a date, between is placedBetween.
  ///
  /// In ar, this message translates to:
  /// **'موعد الوصول {day} {between}'**
  String placedSlot(String day, String between);

  /// Line under the title of the confirmation page: a pickup booked for a set time. day is the day word (غدا) or a date, between is placedBetween.
  ///
  /// In ar, this message translates to:
  /// **'موعد الاستلام {day} {between}'**
  String placedSlotPickup(String day, String between);

  /// Row of the confirmation card: the expected time of a delivery as soon as possible.
  ///
  /// In ar, this message translates to:
  /// **'وقت الوصول المتوقع'**
  String get placedArrival;

  /// Row of the confirmation card: the expected time of a pickup as soon as possible.
  ///
  /// In ar, this message translates to:
  /// **'وقت الاستلام المتوقع'**
  String get placedPickupTime;

  /// Row of the confirmation card: the booked time of a delivery.
  ///
  /// In ar, this message translates to:
  /// **'موعد الوصول'**
  String get placedArrivalSlot;

  /// Row of the confirmation card: the booked time of a pickup.
  ///
  /// In ar, this message translates to:
  /// **'موعد الاستلام'**
  String get placedPickupSlot;

  /// Row of the confirmation card: how many lines the order has.
  ///
  /// In ar, this message translates to:
  /// **'الأصناف'**
  String get placedItems;

  /// Payment row of the confirmation card: a pickup paid in cash at the branch.
  ///
  /// In ar, this message translates to:
  /// **'نقدا في الفرع'**
  String get placedCashBranch;

  /// Main button of the confirmation page: opens the tracking of the order.
  ///
  /// In ar, this message translates to:
  /// **'تتبع الطلب'**
  String get placedTrack;

  /// Second button of the confirmation page: goes home, never back to the checkout.
  ///
  /// In ar, this message translates to:
  /// **'العودة إلى الرئيسية'**
  String get placedHome;

  /// Box of the confirmation page, with a retry: the stored order could not be read (no connection or another failure). The stamp and the buttons stay.
  ///
  /// In ar, this message translates to:
  /// **'تعذر تحميل تفاصيل الطلب'**
  String get placedLoadFailed;

  /// Title of the confirmation page under the blue stamp, for a transfer order whose receipt was sent (design M5-19-Transfer).
  ///
  /// In ar, this message translates to:
  /// **'تم استلام الإيصال'**
  String get placedReceipt;

  /// Line under the title of the confirmation page for a transfer order. minutes is how long the review of a receipt takes, from the order.
  ///
  /// In ar, this message translates to:
  /// **'نراجع الدفع خلال {minutes, plural, one{دقيقة} two{دقيقتين} few{{minutes} دقائق} other{{minutes} دقيقة}} عادة وسيصلك إشعار عند التأكيد'**
  String placedReview(int minutes);

  /// Time row of the confirmation card for a transfer as soon as possible, delivery or pickup: the time is known once the payment is confirmed.
  ///
  /// In ar, this message translates to:
  /// **'بعد تأكيد الدفع'**
  String get placedAfterPayment;

  /// Payment row of the confirmation card for a transfer, in blue after the method name: the receipt is under review.
  ///
  /// In ar, this message translates to:
  /// **'قيد المراجعة'**
  String get placedUnderReview;

  /// Checkout alert over the bill (cout): an item was sold out when the order was confirmed and left out. item has its size name when it has more than one.
  ///
  /// In ar, this message translates to:
  /// **'نفد {item} اليوم وأزيل من الطلب'**
  String changeItemOut(String item);

  /// Checkout alert over the bill: a whole meal was sold out when the order was confirmed and left out.
  ///
  /// In ar, this message translates to:
  /// **'نفدت {meal} اليوم وأزيلت من الطلب'**
  String changeMealOut(String meal);

  /// Checkout alert over the bill: one item picked for a meal was sold out when the order was confirmed, so the meal was left out.
  ///
  /// In ar, this message translates to:
  /// **'نفد {item} اليوم وأزيلت {meal} من الطلب'**
  String changeMealPartOut(String item, String meal);

  /// Same as changeMealPartOut when the menu does not know the name of the sold out item.
  ///
  /// In ar, this message translates to:
  /// **'نفد صنف من {meal} اليوم وأزيلت من الطلب'**
  String changeMealPartOutUnknown(String meal);

  /// Checkout alert over the bill: an item left the menu before the order was confirmed and was left out. item has its size name when it has more than one.
  ///
  /// In ar, this message translates to:
  /// **'لم يعد {item} متاحا وأزيل من الطلب'**
  String changeItemGone(String item);

  /// Checkout alert over the bill: a meal left the menu before the order was confirmed and was left out.
  ///
  /// In ar, this message translates to:
  /// **'لم تعد {meal} متاحة وأزيلت من الطلب'**
  String changeMealGone(String meal);

  /// Checkout alert over the bill (cfee): the delivery fee of the area changed when the order was confirmed. fee is formatted with money().
  ///
  /// In ar, this message translates to:
  /// **'أصبحت رسوم التوصيل إلى {area} {fee}'**
  String changeFee(String area, String fee);

  /// Checkout alert over the bill: the delivery to the area became free when the order was confirmed.
  ///
  /// In ar, this message translates to:
  /// **'أصبح التوصيل إلى {area} مجانيا'**
  String changeFeeFree(String area);

  /// Checkout alert over the bill (ccode): the promo code no longer applies and was taken off the order.
  ///
  /// In ar, this message translates to:
  /// **'لم يعد الكود {code} متاحا وأزيل من الطلب'**
  String changeCodeLost(String code);

  /// Checkout alert over the bill: the same promo code now takes off another amount. amount is formatted with money().
  ///
  /// In ar, this message translates to:
  /// **'أصبح خصم الكود {amount}'**
  String changeDiscount(String amount);

  /// Checkout alert over the bill: the balance is lower but can still be used. amount is formatted with money().
  ///
  /// In ar, this message translates to:
  /// **'رصيدك الآن {amount}'**
  String changeBalance(String amount);

  /// Checkout alert over the bill (cbalance): the balance is now below the least that can be used. Both amounts are formatted with money().
  ///
  /// In ar, this message translates to:
  /// **'رصيدك الآن {amount} ويستخدم الرصيد بدءا من {minUse}'**
  String changeBalanceLow(String amount, String minUse);

  /// Checkout alert over the bill: the customer has no balance any more.
  ///
  /// In ar, this message translates to:
  /// **'لم يعد لديك رصيد متاح'**
  String get changeBalanceNone;

  /// Checkout alert over the payment cards: no time is left for the chosen transfer, so cash is chosen now.
  ///
  /// In ar, this message translates to:
  /// **'لم يعد الوقت يكفي للتحويل وأصبح الدفع نقدا'**
  String get changeTransferTime;

  /// Checkout alert over the payment cards: the restaurant switched off the chosen transfer method, so cash is chosen now. method is payVodafone or payInstapay.
  ///
  /// In ar, this message translates to:
  /// **'لم يعد الدفع عبر {method} متاحا وأصبح الدفع نقدا'**
  String changeTransferOff(String method);

  /// Checkout button next to its spinner while the order is on its way (design M5-16 sending). Also read by screen readers.
  ///
  /// In ar, this message translates to:
  /// **'جار إرسال الطلب'**
  String get orderSending;

  /// Checkout button next to its spinner while the app asks whether a late order arrived (design M5-16 cnetcheck).
  ///
  /// In ar, this message translates to:
  /// **'جار التأكد'**
  String get orderChecking;

  /// Gray alert over the checkout bill while the app asks whether a late order arrived (design M5-16 cnetcheck).
  ///
  /// In ar, this message translates to:
  /// **'جار التأكد من وصول طلبك'**
  String get orderCheckingTitle;

  /// Red alert title over the checkout bill: the server says the sent order is not there (design M5-16 cnetfail).
  ///
  /// In ar, this message translates to:
  /// **'لم يصل الطلب'**
  String get orderMissingTitle;

  /// Second line of the red alert over the checkout bill under orderMissingTitle (design M5-16 cnetfail).
  ///
  /// In ar, this message translates to:
  /// **'لم يسجل الطلب ولم يخصم أي مبلغ'**
  String get orderMissingMessage;

  /// Second line of the gray alert over the checkout bill, under offlineTitle: the order was sent and the connection went away, the app checks when it is back (plan 07 P3).
  ///
  /// In ar, this message translates to:
  /// **'سنتأكد من وصول طلبك عند عودة الاتصال'**
  String get orderUnknownMessage;

  /// Checkout snackbar with retry: the order was surely not made (design M5-16 senderror, plan 07 Z2).
  ///
  /// In ar, this message translates to:
  /// **'تعذر إرسال الطلب'**
  String get orderSendFailed;

  /// Checkout snackbar: the saved address of the order was deleted from another phone, the place sheet opens after it (plan 07 Z21).
  ///
  /// In ar, this message translates to:
  /// **'لم يعد هذا العنوان موجودا'**
  String get addressGone;

  /// Shell snackbar with orderArrivedShow: an order was found after its page was left, at app start, or while the cart has other items (plan 07 P4, Z8, Z9).
  ///
  /// In ar, this message translates to:
  /// **'وصل طلبك إلى المطعم'**
  String get orderArrived;

  /// Action of the orderArrived snackbar: opens the confirmation page of the order (plan 07 P4).
  ///
  /// In ar, this message translates to:
  /// **'عرض الطلب'**
  String get orderArrivedShow;

  /// Shell snackbar: the checkout was left while the app checked, and the server says the order is not there (plan 07 P4).
  ///
  /// In ar, this message translates to:
  /// **'لم يصل طلبك ويمكن إرساله من السلة'**
  String get orderLeftMissing;

  /// Top strip of the transfer page (design M5-18-Transfer): the order number.
  ///
  /// In ar, this message translates to:
  /// **'طلب #{number}'**
  String transferOrder(int number);

  /// Top strip of the transfer page: when the hold on the order ends. time is formatted with time() (e.g. 10:05 م).
  ///
  /// In ar, this message translates to:
  /// **'محجوز حتى {time}'**
  String transferHeldUntil(String time);

  /// Screen reader label of the hold countdown in the last 10 minutes (design M5-18-Expiring, M3-08-OrderHoldSoon), read in place of 04:12. Not announced on each second.
  ///
  /// In ar, this message translates to:
  /// **'{seconds, plural, =0{باقي {minutes, plural, =0{0 ثانية} one{دقيقة واحدة} two{دقيقتان} few{{minutes} دقائق} other{{minutes} دقيقة}}} other{باقي {minutes, plural, =0{} one{دقيقة واحدة و} two{دقيقتان و} few{{minutes} دقائق و} other{{minutes} دقيقة و}}{seconds, plural, one{ثانية واحدة} two{ثانيتان} few{{seconds} ثوان} other{{seconds} ثانية}}}}'**
  String transferLeftLabel(int minutes, int seconds);

  /// Top strip of the transfer page while the receipt uploads in a hold the restaurant extended (design M5-18-HoldExtended, plan 08 X18).
  ///
  /// In ar, this message translates to:
  /// **'جار رفع الإيصال ويبقى الطلب محجوزا حتى ينتهي الرفع'**
  String get transferExtended;

  /// Transfer page, title of step 1 (design M5-18-Transfer).
  ///
  /// In ar, this message translates to:
  /// **'التحويل'**
  String get transferStep;

  /// Transfer page, step 1: label over the amount to transfer.
  ///
  /// In ar, this message translates to:
  /// **'المبلغ المطلوب تحويله'**
  String get transferAmount;

  /// Transfer page, step 1: label over the Vodafone Cash wallet number.
  ///
  /// In ar, this message translates to:
  /// **'رقم المحفظة'**
  String get transferWallet;

  /// Transfer page, step 1: label over the InstaPay address (design M5-18-InstaPay).
  ///
  /// In ar, this message translates to:
  /// **'عنوان InstaPay'**
  String get transferInstapay;

  /// Transfer page, step 1: the name the account is under, under the number or the address.
  ///
  /// In ar, this message translates to:
  /// **'باسم {name}'**
  String transferOwner(String name);

  /// Copy button next to a value (design M1-Payment, M5-18-Transfer).
  ///
  /// In ar, this message translates to:
  /// **'نسخ'**
  String get copy;

  /// The copy button for 2 seconds after a copy, read by screen readers when it appears (design M1-Payment, plan 08 X7).
  ///
  /// In ar, this message translates to:
  /// **'تم النسخ'**
  String get copied;

  /// Screen reader label of the copy button of the amount, read in place of «نسخ».
  ///
  /// In ar, this message translates to:
  /// **'نسخ المبلغ'**
  String get transferCopyAmountLabel;

  /// Screen reader label of the copy button of the wallet number, read in place of «نسخ».
  ///
  /// In ar, this message translates to:
  /// **'نسخ رقم المحفظة'**
  String get transferCopyWalletLabel;

  /// Screen reader label of the copy button of the InstaPay address, read in place of «نسخ».
  ///
  /// In ar, this message translates to:
  /// **'نسخ عنوان InstaPay'**
  String get transferCopyInstapayLabel;

  /// Transfer page, step 1: the hint under the account.
  ///
  /// In ar, this message translates to:
  /// **'التحويل بالمبلغ نفسه يسرع المراجعة'**
  String get transferSameAmount;

  /// Transfer page, step 1: opens the InstaPay link of the order outside the app. Shown only when there is a link (plan 08 X8).
  ///
  /// In ar, this message translates to:
  /// **'فتح InstaPay'**
  String get transferOpenInstapay;

  /// Transfer page: the title of step 2 (design M5-18-Transfer).
  ///
  /// In ar, this message translates to:
  /// **'صورة الإيصال'**
  String get receiptStep;

  /// Transfer page, step 2: the line in the empty box of the picture (design M5-18-Empty).
  ///
  /// In ar, this message translates to:
  /// **'رفع صورة الإيصال'**
  String get receiptUpload;

  /// Transfer page, step 2: chooses the picture from the gallery (designs M5-18-Empty, M5-18-Denied).
  ///
  /// In ar, this message translates to:
  /// **'من المعرض'**
  String get receiptGallery;

  /// Transfer page, step 2: takes the picture with the camera (design M5-18-Empty).
  ///
  /// In ar, this message translates to:
  /// **'الكاميرا'**
  String get receiptCamera;

  /// Transfer page, step 2: the line under the box of the picture, in every state.
  ///
  /// In ar, this message translates to:
  /// **'صورة الشاشة التي تظهر المبلغ ورقم العملية والتاريخ'**
  String get receiptHint;

  /// Transfer page, step 2: the picture is uploading, next to its percent (design M5-18-Uploading). Read when it appears.
  ///
  /// In ar, this message translates to:
  /// **'جار الرفع'**
  String get receiptUploading;

  /// Transfer page, step 2: how much of the picture was uploaded, shown and read by screen readers as the value of the progress bar.
  ///
  /// In ar, this message translates to:
  /// **'{percent}%'**
  String receiptPercent(int percent);

  /// Transfer page, step 2: the picture was uploaded (design M5-18-Uploaded). Read when it appears.
  ///
  /// In ar, this message translates to:
  /// **'تم رفع الصورة'**
  String get receiptUploaded;

  /// Transfer page, step 2: chooses another picture in place of the uploaded one (design M5-18-Uploaded, plan 08 X13).
  ///
  /// In ar, this message translates to:
  /// **'تغيير الصورة'**
  String get receiptChange;

  /// Transfer page, step 2: the upload did not end, with «إعادة المحاولة» (design M5-18-Failed, plan 08 X14). Read when it appears.
  ///
  /// In ar, this message translates to:
  /// **'لم يكتمل الرفع وقد يكون الاتصال ضعيفا'**
  String get receiptFailed;

  /// Transfer page, step 2: the chosen file is not a picture the server takes (design M5-18-BadFile, plan 08 X10). Read when it appears.
  ///
  /// In ar, this message translates to:
  /// **'تعذر فتح هذه الصورة'**
  String get receiptBad;

  /// Transfer page, step 2: chooses another picture after a bad one (design M5-18-BadFile).
  ///
  /// In ar, this message translates to:
  /// **'اختيار صورة أخرى'**
  String get receiptOther;

  /// Transfer page, step 2: the camera is not allowed (design M5-18-Denied, plan 08 X17). Read when it appears, with its hint.
  ///
  /// In ar, this message translates to:
  /// **'الوصول إلى الكاميرا غير مسموح'**
  String get receiptDenied;

  /// Transfer page, step 2: the line under «الوصول إلى الكاميرا غير مسموح» (design M5-18-Denied).
  ///
  /// In ar, this message translates to:
  /// **'يمكن تفعيل الإذن من إعدادات الهاتف أو اختيار الصورة من المعرض'**
  String get receiptDeniedHint;

  /// Opens the settings of the app on the phone, here to allow the camera (design M5-18-Denied, plan 08 X17: iOS only).
  ///
  /// In ar, this message translates to:
  /// **'فتح الإعدادات'**
  String get openSettings;

  /// Transfer page, Vodafone Cash: the title and label of the field of the number the money came from (design M5-18-Empty, plan 08 X20).
  ///
  /// In ar, this message translates to:
  /// **'الرقم المحول منه'**
  String get senderNumber;

  /// Transfer page, Vodafone Cash: puts the account phone in the sender field, next to its title (design M5-18-Empty, plan 08 X21).
  ///
  /// In ar, this message translates to:
  /// **'استخدام رقمي'**
  String get senderUseMine;

  /// Transfer page, Vodafone Cash: the error under an empty sender field after «إرسال الإيصال» (design M5-18-SenderMissing, plan 08 X20).
  ///
  /// In ar, this message translates to:
  /// **'اكتب الرقم المحول منه'**
  String get senderMissing;

  /// Transfer page, InstaPay: the title and label of the field of the name or InstaPay address the money came from (design M5-18-InstaPay).
  ///
  /// In ar, this message translates to:
  /// **'اسم المحول أو عنوانه'**
  String get senderName;

  /// Transfer page, InstaPay: the small text after «اسم المحول أو عنوانه» (design M5-18-InstaPay).
  ///
  /// In ar, this message translates to:
  /// **'اختياري'**
  String get senderOptional;

  /// Transfer page: the fixed button that sends the receipt, with the amount at its end (design M5-18-Uploaded).
  ///
  /// In ar, this message translates to:
  /// **'إرسال الإيصال'**
  String get receiptSend;

  /// Transfer page: the fixed button while the receipt is being sent, with a spinner and no amount (design M5-18-Sending, plan 08 X22).
  ///
  /// In ar, this message translates to:
  /// **'جار إرسال الإيصال'**
  String get receiptSending;

  /// Transfer page: the line under «إرسال الإيصال» while it is off, until the picture is uploaded (design M5-18-Empty, plan 08 X19).
  ///
  /// In ar, this message translates to:
  /// **'يرجى رفع صورة الإيصال أولا'**
  String get receiptFirst;

  /// Back sheet of the transfer page (design M5-18-Back) and the line of the Home card: when the hold on the order ends. time is formatted with time() (e.g. 10:05 م).
  ///
  /// In ar, this message translates to:
  /// **'الطلب محجوز حتى {time}'**
  String transferBackTitle(String time);

  /// Back sheet of the transfer page, no picture uploading or uploaded: the way back is on Home (design M5-18-Back, plan 08 X26).
  ///
  /// In ar, this message translates to:
  /// **'يمكن رفع الإيصال لاحقا من الرئيسية'**
  String get transferBackLater;

  /// Back sheet of the transfer page while the picture uploads or after it was uploaded: the receipt can be sent from Home (plan 08 P4).
  ///
  /// In ar, this message translates to:
  /// **'يمكن إرسال الإيصال لاحقا من الرئيسية'**
  String get transferBackSendLater;

  /// Back sheet of the transfer page and the sheet of an order that waits for its transfer: stays with, or opens, the waiting order (designs M5-18-Back, M5-16-TransferWaiting).
  ///
  /// In ar, this message translates to:
  /// **'متابعة الدفع'**
  String get transferContinue;

  /// Title of the sheet that changes the payment method of a waiting transfer order (design M5-18-Method).
  ///
  /// In ar, this message translates to:
  /// **'تغيير طريقة الدفع'**
  String get transferChangeMethod;

  /// Method sheet: the line under the title (design M5-18-Method).
  ///
  /// In ar, this message translates to:
  /// **'رقم الطلب ووقت الحجز لن يتغيرا'**
  String get transferChangeHint;

  /// Method sheet: the button that changes the payment method, off until one is chosen (design M5-18-Method).
  ///
  /// In ar, this message translates to:
  /// **'تأكيد التغيير'**
  String get transferChangeConfirm;

  /// Method sheet: the change did not succeed, the sheet stays (plan 08 P4).
  ///
  /// In ar, this message translates to:
  /// **'تعذر تغيير طريقة الدفع'**
  String get transferChangeFailed;

  /// Method sheet: the restaurant switched the chosen transfer method off, it goes from the sheet (plan 08 P4). method is payVodafone or payInstapay.
  ///
  /// In ar, this message translates to:
  /// **'الدفع عبر {method} غير متاح الآن'**
  String transferMethodOff(String method);

  /// Checkout sheet: a transfer order is sent while an earlier one still waits for its transfer (design M5-16-TransferWaiting, plan 08 X30).
  ///
  /// In ar, this message translates to:
  /// **'يوجد طلب في انتظار التحويل'**
  String get transferWaitingTitle;

  /// Waiting order sheet: the line under the title (design M5-16-TransferWaiting).
  ///
  /// In ar, this message translates to:
  /// **'يمكن إرسال طلب واحد بالتحويل في المرة الواحدة'**
  String get transferWaitingHint;

  /// Waiting order sheet: cancels the earlier order that waits for its transfer (design M5-16-TransferWaiting, plan 08 X31).
  ///
  /// In ar, this message translates to:
  /// **'إلغاء الطلب السابق'**
  String get transferCancelOld;

  /// Waiting order sheet: the earlier order could not be cancelled, the sheet stays (plan 08 P4).
  ///
  /// In ar, this message translates to:
  /// **'تعذر إلغاء الطلب السابق'**
  String get transferCancelOldFailed;

  /// Checkout snackbar: the earlier order that waited for its transfer was cancelled, the bill is priced again and the customer taps once more (plan 08 P4, X31).
  ///
  /// In ar, this message translates to:
  /// **'ألغي الطلب السابق'**
  String get transferCancelOldDone;

  /// Transfer page, hold over: the title (designs M5-18-Expired, M5-18-ExpiredCart).
  ///
  /// In ar, this message translates to:
  /// **'انتهت مدة الحجز'**
  String get holdOverTitle;

  /// Transfer page, hold over: the items of the order went back to the empty cart (design M5-18-Expired, plan 08 X27).
  ///
  /// In ar, this message translates to:
  /// **'ألغي الطلب لعدم وصول صورة الإيصال وأعيدت الأصناف إلى السلة'**
  String get holdOverReturned;

  /// Transfer page, hold over: the cart had other items and was not touched (design M5-18-ExpiredCart, plan 08 X28).
  ///
  /// In ar, this message translates to:
  /// **'ألغي الطلب لعدم وصول صورة الإيصال والسلة فيها أصناف أخرى'**
  String get holdOverCart;

  /// Transfer page, hold over: the items are still on their way back, or could not be put back (plan 08 P4).
  ///
  /// In ar, this message translates to:
  /// **'ألغي الطلب لعدم وصول صورة الإيصال'**
  String get holdOverFailed;

  /// Transfer page, hold over: joins the items of the order to the cart and opens it (design M5-18-ExpiredCart, plan 08 X28).
  ///
  /// In ar, this message translates to:
  /// **'إضافة الأصناف إلى السلة'**
  String get holdOverAdd;

  /// Transfer page, hold over: the line above the call button, for a customer who paid with no receipt sent (plan 08 P1).
  ///
  /// In ar, this message translates to:
  /// **'إذا تم التحويل بالفعل اتصل بالمطعم'**
  String get holdOverPaid;

  /// Snackbar of the app shell: the hold of the transfer order ended while its page was not shown, and its items went back to the empty cart (plan 08 P4, X27).
  ///
  /// In ar, this message translates to:
  /// **'انتهت مدة الحجز وأعيدت الأصناف إلى السلة'**
  String get holdOverEndedReturned;

  /// Snackbar of the app shell: the hold of the transfer order ended while its page was not shown, and the cart had other items, so it was not touched (plan 08 P4, X28).
  ///
  /// In ar, this message translates to:
  /// **'انتهت مدة الحجز وألغي الطلب'**
  String get holdOverEndedCancelled;

  /// Action of the hold over snackbars of the app shell: opens the transfer page of the order, on its hold over view (plan 08 P1, X29).
  ///
  /// In ar, this message translates to:
  /// **'عرض التفاصيل'**
  String get holdOverDetails;

  /// Transfer page: the title of the app bar (design M5-18-Transfer). method is payVodafone or payInstapay.
  ///
  /// In ar, this message translates to:
  /// **'الدفع عبر {method}'**
  String transferTitle(String method);

  /// Transfer page: the order could not be read, a box with the retry link (plan 08 P4).
  ///
  /// In ar, this message translates to:
  /// **'تعذر تحميل الطلب'**
  String get transferLoadFailed;

  /// Transfer page: snackbar with the retry action, the receipt was not sent (plan 08 P4).
  ///
  /// In ar, this message translates to:
  /// **'تعذر إرسال الإيصال'**
  String get transferSendFailed;

  /// Transfer page: snackbar, the InstaPay link did not open (plan 08 P4).
  ///
  /// In ar, this message translates to:
  /// **'تعذر فتح InstaPay'**
  String get transferInstapayFailed;

  /// Transfer page: snackbar, the camera did not open (plan 08 P4).
  ///
  /// In ar, this message translates to:
  /// **'تعذر فتح الكاميرا'**
  String get receiptCameraFailed;

  /// Transfer page: snackbar, the gallery did not open (plan 08 P4).
  ///
  /// In ar, this message translates to:
  /// **'تعذر فتح المعرض'**
  String get receiptGalleryFailed;

  /// Home card of an order that waits for its transfer (design M3-08-OrderHold): no picture yet, or its upload failed (plan 08 X33).
  ///
  /// In ar, this message translates to:
  /// **'بانتظار صورة الإيصال'**
  String get homeHoldTitle;

  /// Home card of an order that waits for its transfer (design M3-08-OrderHoldUploading): the picture uploads.
  ///
  /// In ar, this message translates to:
  /// **'جار رفع صورة الإيصال'**
  String get homeHoldUploading;

  /// Home card of an order that waits for its transfer (design M3-08-OrderHoldReady): the picture was uploaded, the receipt is not sent yet.
  ///
  /// In ar, this message translates to:
  /// **'الصورة جاهزة للإرسال'**
  String get homeHoldReady;

  /// Home card of an order that waits for its transfer: the order number, with no #.
  ///
  /// In ar, this message translates to:
  /// **'طلب {number}'**
  String homeHoldOrder(int number);

  /// Home card of an order that waits for its transfer: the button that opens the transfer page when there is no picture yet.
  ///
  /// In ar, this message translates to:
  /// **'رفع الإيصال'**
  String get homeHoldUpload;

  /// Notification sheet over the confirmation page: title for a delivery or pickup order (design M5-19-PermCash).
  ///
  /// In ar, this message translates to:
  /// **'إشعارات بكل خطوة في طلبك'**
  String get pushTitle;

  /// Notification sheet: line under pushTitle for a delivery order (design M5-19-PermCash).
  ///
  /// In ar, this message translates to:
  /// **'تصلك الإشعارات عند تأكيد الطلب وخروجه للتوصيل'**
  String get pushLine;

  /// Notification sheet: line under pushTitle for a pickup order (plan 09 P3).
  ///
  /// In ar, this message translates to:
  /// **'تصلك الإشعارات عند تأكيد الطلب وتجهيزه'**
  String get pushLinePickup;

  /// Notification sheet: title for a transfer under review (design M5-19-PermTransfer).
  ///
  /// In ar, this message translates to:
  /// **'إشعار فوري عند تأكيد الدفع'**
  String get pushTitleTransfer;

  /// Notification sheet: line under pushTitleTransfer (design M5-19-PermTransfer).
  ///
  /// In ar, this message translates to:
  /// **'يصلك إشعار لحظة تأكيد الدفع ثم مع كل خطوة في الطلب'**
  String get pushLineTransfer;

  /// Notification sheet: main button, opens the permission dialog of the phone.
  ///
  /// In ar, this message translates to:
  /// **'تفعيل الإشعارات'**
  String get pushAllow;

  /// Notification sheet: text button that closes it.
  ///
  /// In ar, this message translates to:
  /// **'ليس الآن'**
  String get pushLater;

  /// Snackbar after the notification sheet: the permission dialog or the phone settings could not be opened (plan 09 P3).
  ///
  /// In ar, this message translates to:
  /// **'تعذر تفعيل الإشعارات'**
  String get pushFailed;

  /// Notification sheet: title of the back sample card for a delivery or pickup order.
  ///
  /// In ar, this message translates to:
  /// **'تم تأكيد طلبك'**
  String get pushSampleConfirmed;

  /// Notification sheet: line of a sample card, under pushSampleConfirmed or pushSamplePaid.
  ///
  /// In ar, this message translates to:
  /// **'المطعم بدأ تحضير الطلب'**
  String get pushSampleCooking;

  /// Notification sheet: title of the front sample card for a delivery order.
  ///
  /// In ar, this message translates to:
  /// **'طلبك في الطريق'**
  String get pushSampleOnWay;

  /// Notification sheet: line under pushSampleOnWay.
  ///
  /// In ar, this message translates to:
  /// **'المندوب خرج بالطلب الآن'**
  String get pushSampleOnWayLine;

  /// Notification sheet: title of the front sample card for a pickup order (plan 09 P3).
  ///
  /// In ar, this message translates to:
  /// **'طلبك جاهز'**
  String get pushSampleReady;

  /// Notification sheet: line under pushSampleReady (plan 09 P3).
  ///
  /// In ar, this message translates to:
  /// **'يمكن استلامه من الفرع الآن'**
  String get pushSampleReadyLine;

  /// Notification sheet: title of the front sample card for a transfer.
  ///
  /// In ar, this message translates to:
  /// **'تم تأكيد الدفع'**
  String get pushSamplePaid;

  /// Notification sheet: line of the back sample card for a transfer, under placedReceipt.
  ///
  /// In ar, this message translates to:
  /// **'المطعم يراجع الدفع'**
  String get pushSampleReview;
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
