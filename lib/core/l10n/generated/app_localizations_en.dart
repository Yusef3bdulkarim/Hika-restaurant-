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
  String dayAndMonth(int day, DateTime month) {
    final intl.DateFormat monthDateFormat = intl.DateFormat.MMMM(localeName);
    final String monthString = monthDateFormat.format(month);

    return '$day $monthString';
  }

  @override
  String weekdayDayAndMonth(DateTime weekday, int day, DateTime month) {
    final intl.DateFormat weekdayDateFormat = intl.DateFormat.EEEE(localeName);
    final String weekdayString = weekdayDateFormat.format(weekday);
    final intl.DateFormat monthDateFormat = intl.DateFormat.MMMM(localeName);
    final String monthString = monthDateFormat.format(month);

    return '$weekdayString $day $monthString';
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
      many: 'السلة $count قطعة',
      few: 'السلة $count قطع',
      two: 'السلة قطعتان',
      one: 'السلة قطعة واحدة',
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
  String get welcomeGuest => 'يلا نطلب';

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
  String get authTitle => 'سجل دخولك';

  @override
  String get authSubtitleGeneral => 'سجل دخولك عشان تستمتع بكل مميزات هيكا';

  @override
  String get authSubtitleCheckout => 'سجل دخولك عشان تكمل طلبك';

  @override
  String get authSubtitleFavorites => 'سجل دخولك عشان تحفظ أكلاتك المفضلة';

  @override
  String get authSubtitleOrders => 'سجل دخولك عشان تتابع طلباتك';

  @override
  String get authSubtitleLoyalty => 'سجل دخولك عشان تجمع نقاطك';

  @override
  String get authGoogleButton => 'المتابعة باستخدام Google';

  @override
  String get authSigningIn => 'جار تسجيل الدخول';

  @override
  String get authTermsPrefix => 'بالمتابعة أنت توافق على';

  @override
  String get authTermsLink => 'الشروط والأحكام';

  @override
  String get authTermsJoin => 'و';

  @override
  String get authPrivacyLink => 'سياسة الخصوصية';

  @override
  String get authSecure => 'تسجيل الدخول آمن';

  @override
  String get authLinkOpenFailed => 'تعذر فتح الصفحة';

  @override
  String get authOffline => 'مفيش انترنت جرب تاني';

  @override
  String get authError => 'حصلت مشكلة جرب تاني';

  @override
  String get phoneTitle => 'رقم موبايلك';

  @override
  String get phoneSubtitle =>
      'هنستخدم الرقم ده عشان المندوب يكلمك لما يوصل طلبك';

  @override
  String get phoneLabel => 'رقم الموبايل';

  @override
  String get phoneSave => 'حفظ ومتابعة';

  @override
  String get phoneInvalid => 'الرقم لازم يبدأ بـ 01 ويكون 11 رقم';

  @override
  String get phoneTaken => 'الرقم ده مسجل بحساب تاني';

  @override
  String get phoneDone => 'حسابك جاهز تبدأ نقاطك مع أول طلب';

  @override
  String get sessionLostTitle => 'يلزم تسجيل الدخول مرة أخرى';

  @override
  String get sessionLostBody => 'السلة كما هي وبعد الدخول تكمل من نفس المكان';

  @override
  String get sessionLostSignIn => 'تسجيل الدخول';

  @override
  String get sessionLostLater => 'لاحقا';

  @override
  String cartQtyCapped(int max) {
    return 'الحد الأقصى $max قطعة';
  }

  @override
  String get cartLineMerged => 'تم دمج الصنف مع صنف مماثل';

  @override
  String get cartCleared => 'تم إفراغ السلة';

  @override
  String get cartPromoReplaced => 'تم استبدال الكود السابق';

  @override
  String get cartSaveFailed => 'تعذر تحديث السلة';

  @override
  String get cartClear => 'إفراغ السلة';

  @override
  String get cartYourOrder => 'أصنافك';

  @override
  String get cartAddMore => 'إضافة أصناف أخرى';

  @override
  String get cartCrossSell => 'أضف إلى طلبك';

  @override
  String get cartBill => 'الفاتورة';

  @override
  String get cartLoadFailed => 'تعذر تحميل السلة';

  @override
  String get cartLoadFailedMessage => 'حاول مرة أخرى';

  @override
  String get cartItemSoldOut => 'نفد هذا الصنف اليوم ولن يحسب في الطلب';

  @override
  String get cartMealSoldOut => 'نفدت هذه الوجبة اليوم ولن تحسب في الطلب';

  @override
  String cartMealPartOut(String item) {
    return 'نفد $item اليوم ولن تحسب الوجبة في الطلب';
  }

  @override
  String get cartMealPartOutUnknown =>
      'نفد صنف من هذه الوجبة اليوم ولن تحسب في الطلب';

  @override
  String get cartLineGone => 'لم يعد هذا الاختيار متاحا ولن يحسب في الطلب';

  @override
  String get cartRemoveLine => 'إزالة';

  @override
  String get cartLineDetails => 'عرض التفاصيل';

  @override
  String cartLineDetailsLabel(String name) {
    return 'عرض تفاصيل $name';
  }

  @override
  String cartDetailsSize(String size) {
    return 'الحجم $size';
  }

  @override
  String get cartDetailsNoExtras => 'بدون إضافات';

  @override
  String get cartDetailsNote => 'ملاحظة';

  @override
  String get cartEditLine => 'تعديل';

  @override
  String get cartDetailsClose => 'إغلاق';

  @override
  String get cartChangeSize => 'تغيير الحجم';

  @override
  String cartSizeOut(String size) {
    String _temp0 = intl.Intl.selectLogic(size, {
      'small': 'الصغير',
      'medium': 'المتوسط',
      'other': 'الكبير',
    });
    return 'نفد الحجم $_temp0 اليوم ولن يحسب الصنف في الطلب';
  }

  @override
  String cartPriceChanged(String name, String price, String oldPrice) {
    return 'أصبح سعر $name $price بدلا من $oldPrice';
  }

  @override
  String cartPriceWas(String price) {
    return 'كان $price';
  }

  @override
  String cartPricesChanged(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'تغيرت أسعار $count صنف في السلة',
      many: 'تغيرت أسعار $count صنفا في السلة',
      few: 'تغيرت أسعار $count أصناف في السلة',
      two: 'تغيرت أسعار صنفين في السلة',
    );
    return '$_temp0';
  }

  @override
  String get cartPriceErrorTitle => 'تعذر تحديث الأسعار';

  @override
  String get cartPriceErrorMessage =>
      'الأسعار المعروضة من آخر تحديث وقد تتغير عند إتمام الطلب';

  @override
  String get cartLoadingLabel => 'جار تحميل السلة';

  @override
  String get cartSubtotal => 'المجموع';

  @override
  String get cartCodeDiscount => 'خصم الكود';

  @override
  String get cartDeliveryFee => 'رسوم التوصيل';

  @override
  String get cartDeliveryFeeLater => 'تحدد بعد اختيار المنطقة';

  @override
  String get cartDeliveryFeeByPhone => 'يحددها المطعم عند التواصل';

  @override
  String get cartDeliveryFeeOffline => 'تحدد عند عودة الاتصال';

  @override
  String get cartDeliveryFree => 'مجانا';

  @override
  String get cartTotal => 'الإجمالي';

  @override
  String cartPoints(int count, String points, String value) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'ستكسب $points نقطة بقيمة $value بعد التوصيل',
      many: 'ستكسب $points نقطة بقيمة $value بعد التوصيل',
      few: 'ستكسب $points نقاط بقيمة $value بعد التوصيل',
      two: 'ستكسب نقطتين بقيمة $value بعد التوصيل',
      one: 'ستكسب نقطة واحدة بقيمة $value بعد التوصيل',
    );
    return '$_temp0';
  }

  @override
  String cartFreeDeliveryLeft(String amount) {
    return 'تبقى $amount للتوصيل المجاني';
  }

  @override
  String get cartFreeDeliveryReached => 'التوصيل مجاني لهذا الطلب';

  @override
  String get cartCheckout => 'إتمام الطلب';

  @override
  String get cartNothingToOrder => 'لا توجد أصناف متاحة في السلة';

  @override
  String get cartEmptyTitle => 'السلة فارغة';

  @override
  String get cartEmptyMessage => 'اختر من القائمة وابدأ طلبك';

  @override
  String get cartEmptySuggest => 'ابدأ طلبك من القائمة أو من الأصناف التالية';

  @override
  String get cartEmptyAction => 'تصفح القائمة';

  @override
  String get cartEmptyOffersTitle => 'عروض وأكواد';

  @override
  String get cartEmptyOffersAll => 'كل العروض';

  @override
  String cartCodeRemove(String code) {
    return 'إزالة الكود $code';
  }

  @override
  String cartCodeBelowMin(String code, String amount) {
    return 'يطبق $code على الطلبات من $amount';
  }

  @override
  String cartCodeLeft(String amount) {
    return 'تبقى $amount';
  }

  @override
  String get cartDiscounts => 'الخصومات';

  @override
  String get cartCodeLabel => 'كود الخصم';

  @override
  String get cartCodeHint => 'أدخل كود الخصم';

  @override
  String get cartCodeApply => 'تطبيق';

  @override
  String get cartCodeNotFound => 'هذا الكود غير موجود';

  @override
  String cartCodeExpired(String day) {
    return 'انتهت صلاحية هذا الكود يوم $day';
  }

  @override
  String get cartCodeUsed => 'سبق استخدام هذا الكود على حسابك';

  @override
  String get cartUseBalance => 'استخدام الرصيد';

  @override
  String cartBalanceYours(String amount) {
    return 'رصيدك $amount';
  }

  @override
  String cartBalanceMin(String amount) {
    return 'يستخدم الرصيد بدءا من $amount';
  }

  @override
  String cartBalanceOff(String amount) {
    return 'سيخصم $amount من الإجمالي';
  }

  @override
  String cartBalancePart(String amount, String left) {
    return 'سيخصم $amount ويتبقى $left';
  }

  @override
  String get cartBalanceRow => 'الرصيد';

  @override
  String get cartPlaceChoose => 'اختيار منطقة التوصيل';

  @override
  String get cartPlacePick => 'اختيار';

  @override
  String get cartPlaceChange => 'تغيير';

  @override
  String cartPlaceTo(String name) {
    return 'التوصيل إلى $name';
  }

  @override
  String get addressHome => 'البيت';

  @override
  String get addressWork => 'العمل';

  @override
  String cartPlaceFee(String fee) {
    return 'رسوم التوصيل $fee';
  }

  @override
  String get cartPlaceFeeByPhone => 'رسوم التوصيل يحددها المطعم عند التواصل';

  @override
  String cartAreaClosed(String area) {
    return 'توقف التوصيل إلى $area الآن';
  }

  @override
  String get cartAreaClosedMessage =>
      'يمكن اختيار منطقة أخرى أو الاستلام من الفرع';

  @override
  String get cartAreaChange => 'تغيير المنطقة';

  @override
  String cartFeeChanged(String fee) {
    return 'تغيرت رسوم التوصيل إلى $fee';
  }

  @override
  String get placeSaveFailed => 'تم اختيار المنطقة لكن تعذر حفظها على الهاتف';

  @override
  String get placeAddressSaveFailed =>
      'تم اختيار العنوان لكن تعذر حفظه على الهاتف';

  @override
  String menuStartsFrom(String price) {
    return 'يبدأ من $price';
  }

  @override
  String menuOldPriceLabel(String price) {
    return 'بدلا من $price';
  }

  @override
  String get menuSoldOutToday => 'نفد اليوم';

  @override
  String menuBadgeDiscount(int percent) {
    return 'خصم $percent%';
  }

  @override
  String get menuBadgeNew => 'جديد';

  @override
  String get menuBadgeBestSeller => 'الأكثر طلبا';

  @override
  String menuMealSaving(String price) {
    return 'توفير $price';
  }

  @override
  String get menuMealSoldOutToday => 'نفدت اليوم';

  @override
  String menuMealComponentsJoin(String first, String next) {
    return '$first و$next';
  }

  @override
  String get menuSectionMeals => 'الوجبات';

  @override
  String get menuSectionBestSellers => 'الأكثر طلبا';

  @override
  String menuMealsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count وجبة',
      many: '$count وجبة',
      few: '$count وجبات',
      two: 'وجبتان',
      one: 'وجبة واحدة',
    );
    return '$_temp0';
  }

  @override
  String menuItemsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count صنف',
      many: '$count صنفا',
      few: '$count أصناف',
      two: 'صنفان',
      one: 'صنف واحد',
    );
    return '$_temp0';
  }

  @override
  String get menuCategorySoldOut => 'نفدت أصناف هذا القسم اليوم';

  @override
  String get menuErrorTitle => 'تعذر تحميل القائمة';

  @override
  String get menuErrorMessage => 'نعمل على حل المشكلة';

  @override
  String get menuOfflineMessage => 'ستظهر القائمة عند عودة الاتصال';

  @override
  String get menuEmptyTitle => 'لا توجد أصناف الآن';

  @override
  String get menuEmptyMessage => 'ستظهر الأصناف هنا عند إضافتها';

  @override
  String menuChooseSize(String name) {
    return 'اختيار حجم $name';
  }

  @override
  String menuChooseFlavors(String name) {
    return 'اختيار نكهات $name';
  }

  @override
  String menuChooseMealParts(String name) {
    return 'اختيار مكونات $name';
  }

  @override
  String menuAddItem(String name) {
    return 'إضافة $name';
  }

  @override
  String menuQtyInCart(String name) {
    return 'كمية $name في السلة';
  }

  @override
  String get menuClosedTitle => 'مغلق الآن';

  @override
  String menuClosedOpensAt(String time) {
    return 'نفتح $time';
  }

  @override
  String get menuClosedOrderLater => 'يمكن الطلب لوقت لاحق';

  @override
  String get homeGreetingGuest => 'أهلا بك';

  @override
  String get homeGreetingMorning => 'صباح الخير';

  @override
  String homeGreetingMorningName(String name) {
    return 'صباح الخير $name';
  }

  @override
  String get homeGreetingEvening => 'مساء الخير';

  @override
  String homeGreetingEveningName(String name) {
    return 'مساء الخير $name';
  }

  @override
  String homeLastCall(String time) {
    return 'آخر طلب اليوم الساعة $time';
  }

  @override
  String get homeKitchenBusy =>
      'الطلبات كثيرة الآن وقد يستغرق التوصيل وقتا أطول';

  @override
  String get homeAllMenu => 'كل القائمة';

  @override
  String get homeBannerOrder => 'اطلب الآن';

  @override
  String get homeBannerStartsFrom => 'يبدأ من';

  @override
  String homeBannerPosition(String name, int index, int count) {
    return '$name $index من $count';
  }

  @override
  String get homeOffersShowAll => 'عرض الكل';

  @override
  String get homeNewItemsTitle => 'جديد';

  @override
  String get homePointsGuest => 'مع الحساب يمنحك كل طلب نقاطا تتحول إلى رصيد';

  @override
  String get homePointsCreateAccount => 'إنشاء حساب';

  @override
  String get homePointsTitle => 'نقاطك';

  @override
  String get homePointsTierBronze => 'برونزي';

  @override
  String get homePointsZero => '0 نقطة';

  @override
  String get homePointsFirstOrder => 'تبدأ نقاطك مع أول طلب';

  @override
  String get homePointsFirstTimeLabel =>
      '0 نقطة المستوى البرونزي تبدأ نقاطك مع أول طلب';

  @override
  String get itemLoadingLabel => 'جار تحميل الصنف';

  @override
  String get itemErrorTitle => 'تعذر تحميل الصنف';

  @override
  String get itemErrorMessage => 'نعمل على حل المشكلة';

  @override
  String get itemOfflineMessage => 'سيظهر الصنف عند عودة الاتصال';

  @override
  String get itemRemovedTitle => 'هذا الصنف لم يعد متاحا في القائمة';

  @override
  String get itemRemovedMessage => 'يمكن اختيار صنف آخر من القائمة';

  @override
  String get itemRemovedAction => 'عرض القائمة كاملة';

  @override
  String get itemRequired => 'مطلوب';

  @override
  String get itemSizeTitle => 'الحجم';

  @override
  String itemSizeGroupLabel(String name) {
    return 'حجم $name';
  }

  @override
  String get itemSizeSmall => 'صغير';

  @override
  String get itemSizeMedium => 'متوسط';

  @override
  String get itemSizeLarge => 'كبير';

  @override
  String get itemOptional => 'اختياري';

  @override
  String itemSizeSwapNotice(String out, String picked) {
    String _temp0 = intl.Intl.selectLogic(out, {
      'small': 'الصغير',
      'medium': 'المتوسط',
      'other': 'الكبير',
    });
    String _temp1 = intl.Intl.selectLogic(picked, {
      'small': 'الصغير',
      'medium': 'المتوسط',
      'other': 'الكبير',
    });
    return 'نفد الحجم $_temp0 فاخترنا الحجم $_temp1 بدلا منه';
  }

  @override
  String get itemAddonsTitle => 'إضافات';

  @override
  String itemAddonPrice(String price) {
    return '+$price';
  }

  @override
  String itemAddonsMore(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count إضافة أخرى',
      many: '$count إضافة أخرى',
      few: '$count إضافات أخرى',
      two: 'إضافتان أخريان',
      one: 'إضافة أخرى',
    );
    return '$_temp0';
  }

  @override
  String get itemFlavorsTitle => 'النكهات';

  @override
  String itemFlavorsPick(int count) {
    return 'اختيار $count';
  }

  @override
  String itemFlavorsProgress(int picked, int count) {
    return '$picked من $count';
  }

  @override
  String itemFlavorsMissing(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'يتبقى اختيار $count نكهة',
      many: 'يتبقى اختيار $count نكهة',
      few: 'يتبقى اختيار $count نكهات',
      two: 'يتبقى اختيار نكهتين',
      one: 'يتبقى اختيار نكهة واحدة',
    );
    return '$_temp0';
  }

  @override
  String get itemFlavorsRepeat => 'يمكن اختيار النكهة نفسها أكثر من مرة';

  @override
  String itemFlavorIncrease(String name) {
    return 'زيادة $name';
  }

  @override
  String itemFlavorDecrease(String name) {
    return 'تقليل $name';
  }

  @override
  String itemFlavorCount(String name, int count) {
    return '$name $count';
  }

  @override
  String itemFlavorsMax(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'الحد الأقصى $count نكهة',
      many: 'الحد الأقصى $count نكهة',
      few: 'الحد الأقصى $count نكهات',
      two: 'الحد الأقصى نكهتان',
      one: 'الحد الأقصى نكهة واحدة',
    );
    return '$_temp0';
  }

  @override
  String get itemNotesTitle => 'ملاحظات للمطبخ';

  @override
  String get itemNotesFieldLabel => 'اكتب ملاحظتك';

  @override
  String get itemAddToCart => 'إضافة إلى السلة';

  @override
  String get itemSaveEdit => 'حفظ التعديل';

  @override
  String itemAddMissing(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'اختيار $count نكهة إضافية',
      many: 'اختيار $count نكهة إضافية',
      few: 'اختيار $count نكهات إضافية',
      two: 'اختيار نكهتين إضافيتين',
      one: 'اختيار نكهة إضافية',
    );
    return '$_temp0';
  }

  @override
  String get itemSoldOutLine => 'نفد اليوم ويعود غدا';

  @override
  String get itemSimilarTitle => 'أصناف مشابهة';

  @override
  String get itemFavoriteAdd => 'إضافة إلى المفضلة';

  @override
  String get itemFavoriteRemove => 'إزالة من المفضلة';

  @override
  String get itemFavoriteFailed => 'تعذر تحديث المفضلة';

  @override
  String get mealErrorTitle => 'تعذر تحميل الوجبة';

  @override
  String get mealErrorMessage => 'نعمل على حل المشكلة';

  @override
  String get mealOfflineMessage => 'ستظهر الوجبة عند عودة الاتصال';

  @override
  String get mealRemovedTitle => 'هذه الوجبة لم تعد متاحة في القائمة';

  @override
  String get mealRemovedMessage => 'يمكن اختيار وجبة أخرى من القائمة';

  @override
  String get mealRemovedAction => 'عرض القائمة كاملة';

  @override
  String mealPickWithSize(String name, String size) {
    return '$name $size';
  }

  @override
  String mealPicksJoin(String first, String next) {
    return '$first + $next';
  }

  @override
  String mealSwapNotice(String out, String picked) {
    return 'نفد $out فاخترنا $picked بدلا منه';
  }

  @override
  String get mealSlotsTitle => 'مكونات الوجبة';

  @override
  String get mealSlotChange => 'تغيير';

  @override
  String mealSlotChangeLabel(String slot) {
    return 'تغيير $slot';
  }

  @override
  String get mealSlotFixed => 'ثابتة في الوجبة';

  @override
  String mealSwapTitle(String slot) {
    return 'اختيار $slot';
  }

  @override
  String get mealSwapSubtitle => 'اختيار صنف أرخص لا يغير السعر';

  @override
  String get mealSwapNoExtra => 'بدون فرق في السعر';

  @override
  String mealSwapExtra(String price) {
    return '+$price';
  }

  @override
  String get mealSoldOutLine => 'نفدت اليوم وتعود غدا';

  @override
  String get mealOthersTitle => 'وجبات أخرى';

  @override
  String get searchInMenu => 'البحث في القائمة';

  @override
  String get searchRecentTitle => 'عمليات البحث الأخيرة';

  @override
  String get searchRecentClearAll => 'مسح الكل';

  @override
  String searchRecentRemove(String query) {
    return 'حذف $query من عمليات البحث';
  }

  @override
  String get searchCategoriesTitle => 'الأقسام';

  @override
  String searchCategoryAll(String name) {
    return 'كل أصناف $name';
  }

  @override
  String searchNoResultsTitle(String query) {
    return 'لم نجد $query في القائمة';
  }

  @override
  String get searchNoResultsMessage => 'جرب كلمة أخرى أو اختر من الأكثر طلبا';

  @override
  String get searchShowFullMenu => 'عرض القائمة كاملة';

  @override
  String get offerWholeOrder => 'على كل الطلب';

  @override
  String offerAmountOff(String amount) {
    return 'خصم $amount';
  }

  @override
  String offerMaxDiscount(String amount) {
    return 'خصم حتى $amount';
  }

  @override
  String offerMinOrder(String amount) {
    return 'للطلبات من $amount';
  }

  @override
  String get offerStubDiscount => 'خصم';

  @override
  String get offerStubPounds => 'ج.م';

  @override
  String offerUntil(String date) {
    return 'حتى $date';
  }

  @override
  String offerEndsSoon(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'ينتهي خلال $days أيام',
      two: 'ينتهي خلال يومين',
      one: 'ينتهي غدا',
      zero: 'ينتهي اليوم',
    );
    return '$_temp0';
  }

  @override
  String get offerUse => 'استخدام';

  @override
  String offerUseCode(String code) {
    return 'استخدام الكود $code';
  }

  @override
  String get offerCodeInCart => 'سيطبق في السلة';

  @override
  String offerCodeTicket(String code, String discount) {
    return 'كود $code $discount';
  }

  @override
  String get offerOrder => 'اطلبه';

  @override
  String get offerAdd => 'إضافة';

  @override
  String get offersTitle => 'العروض';

  @override
  String get offersFilterLabel => 'تصفية العروض';

  @override
  String get offersFilterAll => 'الكل';

  @override
  String get offersFilterCodes => 'أكواد';

  @override
  String get offersFilterItems => 'أصناف';

  @override
  String offersFreeDelivery(String amount) {
    return 'توصيل مجاني للطلبات من $amount';
  }

  @override
  String get offersEndingSoon => 'ينتهي قريبا';

  @override
  String get offersAll => 'كل العروض';

  @override
  String get offersLoadingLabel => 'جار تحميل العروض';

  @override
  String get offersEmptyTitle => 'لا توجد عروض اليوم';

  @override
  String get offersEmptyMessage => 'تظهر العروض الجديدة هنا ويصلك إشعار بها';

  @override
  String get offersEmptyAction => 'تصفح القائمة';

  @override
  String get offersErrorTitle => 'تعذر تحميل العروض';

  @override
  String get offersErrorMessage => 'نعمل على حل المشكلة';

  @override
  String get offersOfflineMessage => 'ستظهر العروض عند عودة الاتصال';

  @override
  String get offersPartialError => 'تعذر تحميل باقي العروض';

  @override
  String get offersNoCodes => 'لا توجد أكواد خصم الآن';

  @override
  String get offersNoItems => 'لا توجد أصناف بخصم الآن';

  @override
  String get offersShowAll => 'عرض كل العروض';

  @override
  String get areasTitle => 'إلى أين التوصيل';

  @override
  String get areasSubtitle => 'لحساب رسوم التوصيل';

  @override
  String get areasSearch => 'البحث باسم المنطقة';

  @override
  String get areasLabel => 'المناطق';

  @override
  String get areasLoading => 'جار تحميل المناطق';

  @override
  String get areasCity => 'داخل المدينة';

  @override
  String get areasVillages => 'القرى';

  @override
  String areaMinutes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count دقيقة',
      many: '$count دقيقة',
      few: '$count دقائق',
      two: 'دقيقتان',
      one: 'دقيقة واحدة',
    );
    return '$_temp0';
  }

  @override
  String get areaFeeByPhone => 'يحددها المطعم';

  @override
  String get areaClosed => 'التوصيل غير متاح الآن';

  @override
  String get areasNotListed => 'منطقتي غير موجودة';

  @override
  String get areasNoResults => 'لا توجد منطقة بهذا الاسم';

  @override
  String get areasNoResultsMessage =>
      'قد يكون الاسم مكتوبا بطريقة أخرى أو المنطقة غير مضافة بعد';

  @override
  String get areasOfflineMessage => 'ستظهر المناطق عند عودة الاتصال';

  @override
  String get areasLoadFailed => 'تعذر تحميل المناطق';

  @override
  String get areasLoadFailedMessage => 'يمكن المحاولة مرة أخرى بعد لحظات';

  @override
  String get areaNotFoundTitle => 'منطقتك غير موجودة في القائمة';

  @override
  String get areaNotFoundMessage =>
      'يمكن الاتصال بالمطعم أو الاستلام من الفرع وستبقى السلة كما هي';

  @override
  String get areaNotFoundMessageNoPhone =>
      'يمكن الاستلام من الفرع وستبقى السلة كما هي';

  @override
  String get areaPickup => 'استلام من الفرع';

  @override
  String get areasBack => 'الرجوع إلى المناطق';

  @override
  String get addressLocate => 'أنا في هذا العنوان الآن';

  @override
  String get addressLocating => 'جار تحديد الموقع';

  @override
  String get addressLocateReason => 'يساعد المندوب على الوصول إليك';

  @override
  String get addressLocatePrivacy => 'يحفظ الموقع مع العنوان فقط';

  @override
  String get addressLocated => 'تم تحديد الموقع';

  @override
  String get addressLocationUpdate => 'تحديث';

  @override
  String get addressLocationUpdateLabel => 'تحديث الموقع';

  @override
  String get addressLocationRemove => 'إزالة';

  @override
  String get addressLocationRemoveLabel => 'إزالة الموقع';

  @override
  String get addressDenied => 'إذن الموقع غير مفعل';

  @override
  String get addressDeniedMessage => 'الوصف وحده كاف';

  @override
  String get addressDeniedAction => 'تفعيل الموقع من الإعدادات';

  @override
  String get addressApprox => 'الموقع تقريبي ولا يكفي ليصل المندوب';

  @override
  String get addressApproxAction => 'تفعيل الموقع الدقيق';

  @override
  String get addressGpsOff => 'خدمة الموقع مغلقة على الهاتف';

  @override
  String get addressGpsOffAction => 'تشغيل الموقع';

  @override
  String get addressLocateFailed => 'تعذر تحديد الموقع';

  @override
  String get addressLocateFailedMessage =>
      'الوصف كاف وسيتصل المندوب عند الحاجة';

  @override
  String get addressArea => 'المنطقة';

  @override
  String addressMinutes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'حوالي $count دقيقة',
      many: 'حوالي $count دقيقة',
      few: 'حوالي $count دقائق',
      two: 'حوالي دقيقتين',
      one: 'حوالي دقيقة',
    );
    return '$_temp0';
  }

  @override
  String get addressAreaFilled => 'اخترنا أقرب منطقة لموقعك ويمكن تغييرها';

  @override
  String addressAreaByPhone(String area) {
    return 'رسوم التوصيل إلى $area يحددها المطعم عند التواصل والدفع نقدا فقط';
  }

  @override
  String get addressAreaClosed => 'التوصيل إلى هذه المنطقة غير متاح الآن';

  @override
  String addressFar(String area) {
    return 'الموقع بعيد عن $area';
  }

  @override
  String get addressFarMessage => 'تأكد من المنطقة أو الموقع';

  @override
  String get addressAreaMissing => 'اختر المنطقة';

  @override
  String get addressName => 'اسم العنوان';

  @override
  String get addressOther => 'آخر';

  @override
  String get addressNameExample => 'بيت العائلة';

  @override
  String get addressNameMissing => 'اختر اسم العنوان';

  @override
  String get addressNameEmpty => 'اكتب اسم العنوان';

  @override
  String get addressNameTaken => 'هذا الاسم مستخدم لعنوان آخر';

  @override
  String get addressNew => 'عنوان جديد';

  @override
  String get addressEdit => 'تعديل العنوان';

  @override
  String get addressSave => 'حفظ العنوان';

  @override
  String get addressSaveEdit => 'حفظ التعديل';

  @override
  String get addressSaving => 'جار الحفظ';

  @override
  String get addressDescription => 'وصف المكان';

  @override
  String get addressDescriptionExample => 'بجوار البنك الزراعي';

  @override
  String get addressDescriptionHint =>
      'اكتب علامة مميزة قريبة وأي ملاحظة للمندوب';

  @override
  String get addressDescriptionMissing => 'اكتب وصف المكان';

  @override
  String get addressDescriptionShort =>
      'الوصف يحتاج إلى تفاصيل أكثر ليصل المندوب';

  @override
  String get addressSaveFailed => 'تعذر حفظ العنوان';

  @override
  String addressLimit(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'الحد الأقصى $count عنوان ويمكن حذف عنوان قديم لإضافة جديد',
      many: 'الحد الأقصى $count عنوانا ويمكن حذف عنوان قديم لإضافة جديد',
      few: 'الحد الأقصى $count عناوين ويمكن حذف عنوان قديم لإضافة جديد',
      two: 'الحد الأقصى عنوانان ويمكن حذف عنوان قديم لإضافة جديد',
      one: 'الحد الأقصى عنوان واحد ويمكن حذف عنوان قديم لإضافة جديد',
    );
    return '$_temp0';
  }

  @override
  String get settingsOpenFailed => 'تعذر فتح الإعدادات';

  @override
  String get addressLeaveTitle => 'الخروج بدون حفظ';

  @override
  String get addressLeaveMessage => 'لن تحفظ البيانات المكتوبة';

  @override
  String get addressLeaveStay => 'متابعة الكتابة';

  @override
  String get addressLeaveExit => 'خروج';

  @override
  String get addressCurrent => 'الحالي';

  @override
  String get addressAddLocation => 'إضافة الموقع';

  @override
  String addressAddLocationLabel(String name) {
    return 'إضافة الموقع إلى $name';
  }

  @override
  String addressOptions(String name) {
    return 'خيارات $name';
  }

  @override
  String get addressMenuEdit => 'تعديل';

  @override
  String get addressMenuDelete => 'حذف';

  @override
  String get addressDeleted => 'تم حذف العنوان';

  @override
  String get addressDeleteFailed => 'تعذر حذف العنوان';

  @override
  String get addressRestoreFailed => 'تعذر استرجاع العنوان';

  @override
  String get addressesLoading => 'جار تحميل العناوين';

  @override
  String get addressesTitle => 'عناويني';

  @override
  String get addressAdd => 'إضافة عنوان';

  @override
  String get addressesEmpty => 'لا توجد عناوين محفوظة';

  @override
  String get addressesEmptyMessage => 'العناوين المحفوظة تجعل الطلب أسرع';

  @override
  String get addressesLoadFailed => 'تعذر تحميل العناوين';

  @override
  String get addressesOfflineMessage => 'ستظهر العناوين عند عودة الاتصال';

  @override
  String get placeTitle => 'التوصيل إلى';

  @override
  String get placeAddNew => 'إضافة عنوان جديد';

  @override
  String get placeAreaOnly => 'اختيار المنطقة فقط';

  @override
  String placeLimit(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'الحد الأقصى $count عنوان',
      many: 'الحد الأقصى $count عنوانا',
      few: 'الحد الأقصى $count عناوين',
      two: 'الحد الأقصى عنوانان',
      one: 'الحد الأقصى عنوان واحد',
    );
    return '$_temp0';
  }

  @override
  String get checkoutAddress => 'العنوان';

  @override
  String get checkoutAddressAdd => 'إضافة عنوان التوصيل';

  @override
  String get checkoutAddressAddHint => 'لتوصيل الطلب إلى المكان الصحيح';

  @override
  String get checkoutAddressChoose => 'اختيار عنوان التوصيل';

  @override
  String get checkoutAddressMissing => 'أضف عنوان التوصيل';

  @override
  String get checkoutAddressComplete => 'إكمال العنوان';

  @override
  String get checkoutAddressChangeLabel => 'تغيير عنوان التوصيل';

  @override
  String get checkoutAddressChange => 'تغيير العنوان';

  @override
  String get checkoutBranch => 'الفرع';

  @override
  String get checkoutBranchName => 'فرع هيكا';

  @override
  String checkoutBranchHours(String opens, String closes) {
    return 'يوميا من $opens حتى $closes';
  }

  @override
  String get checkoutBranchMap => 'فتح في الخرائط';

  @override
  String get checkoutBranchCall => 'الاتصال بالفرع';

  @override
  String get checkoutTimeDelivery => 'وقت التوصيل';

  @override
  String get checkoutTimePickup => 'وقت الاستلام';

  @override
  String get checkoutAsap => 'في أقرب وقت';

  @override
  String get checkoutSlot => 'وقت محدد';

  @override
  String checkoutClosedUntil(String time) {
    return 'مغلق الآن ونفتح الساعة $time';
  }

  @override
  String get checkoutTimeByPhone => 'يحدد المطعم وقت الوصول عند التواصل';

  @override
  String get checkoutByPhoneClosed =>
      'يمكن إرسال الطلب الآن ويتصل بك المطعم بعد الفتح لتحديد رسوم التوصيل ووقت الوصول';

  @override
  String get checkoutAsapEnded => 'انتهى استقبال الطلبات الفورية اليوم';

  @override
  String get checkoutPickSlot => 'اختيار وقت محدد';

  @override
  String get checkoutSlotGone => 'لم يعد الوقت المختار متاحا';

  @override
  String get checkoutPickOther => 'اختيار وقت آخر';

  @override
  String get checkoutTimeChangeLabel => 'تغيير وقت التوصيل';

  @override
  String get checkoutTimeChangeLabelPickup => 'تغيير وقت الاستلام';

  @override
  String get checkoutTimesLoading => 'جار تحميل الأوقات';

  @override
  String get checkoutTimesFailed => 'تعذر تحميل الأوقات المتاحة';

  @override
  String get slotTonight => 'الليلة';

  @override
  String get slotToday => 'اليوم';

  @override
  String get slotTomorrow => 'غدا';

  @override
  String slotUntil(String time) {
    return 'حتى $time';
  }

  @override
  String slotFrom(String time) {
    return 'من $time';
  }

  @override
  String get slotNoon => 'الظهر';

  @override
  String get slotEvening => 'المساء';

  @override
  String get slotAfterMidnight => 'بعد منتصف الليل';

  @override
  String get slotConfirm => 'تأكيد الوقت';

  @override
  String get slotPassed => 'لم تعد هذه الفترة متاحة وتوجد فترات أقرب بالأسفل';

  @override
  String get slotsTodayOver => 'انتهت فترات اليوم وتتوفر فترات غدا';

  @override
  String get slotsShowTomorrow => 'عرض فترات الغد';

  @override
  String get slotsTonightOver => 'انتهت فترات الليلة وتتوفر فترات اليوم';

  @override
  String get slotsShowToday => 'عرض فترات اليوم';

  @override
  String get slotsClosedTomorrow => 'مغلق الآن وتتوفر فترات غدا';

  @override
  String get slotsClosedToday => 'مغلق الآن وتتوفر فترات اليوم';

  @override
  String get slotsNone => 'لا توجد فترات متاحة';

  @override
  String get checkoutPhone => 'رقم التواصل';

  @override
  String get checkoutPhoneChangeLabel => 'تغيير رقم التواصل';

  @override
  String get checkoutPhoneCourier => 'يتصل المندوب بهذا الرقم عند الحاجة';

  @override
  String get checkoutPhoneBranch => 'يتصل المطعم بهذا الرقم عند الحاجة';

  @override
  String get checkoutPhoneTitle => 'رقم التواصل لهذا الطلب';

  @override
  String get checkoutPhoneKept => 'رقم الحساب لن يتغير';

  @override
  String get checkoutPhoneInvalid => 'اكتب رقم موبايل صحيح';

  @override
  String get checkoutPhoneSave => 'حفظ';

  @override
  String get checkoutPhoneAccount => 'استخدام رقم الحساب';

  @override
  String get checkoutPhoneAdd => 'أضف رقم التواصل';

  @override
  String get checkoutPhoneAddAction => 'إضافة';

  @override
  String get checkoutPayment => 'طريقة الدفع';

  @override
  String get payCash => 'الدفع نقدا';

  @override
  String get payCashCourier => 'للمندوب عند الاستلام';

  @override
  String get payCashBranch => 'في الفرع عند الاستلام';

  @override
  String get payVodafone => 'Vodafone Cash';

  @override
  String get payInstapay => 'InstaPay';

  @override
  String get payTransferHint => 'التحويل ثم رفع صورة الإيصال';

  @override
  String get payCashOnlyTime => 'الدفع نقدا فقط لضيق الوقت';

  @override
  String get payCashOnlyArea => 'الدفع نقدا فقط لهذه المنطقة';

  @override
  String get checkoutSummary => 'ملخص الطلب';

  @override
  String checkoutItems(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count صنف',
      many: '$count صنفا',
      few: '$count أصناف',
      two: 'صنفان',
      one: 'صنف واحد',
    );
    return '$_temp0';
  }

  @override
  String checkoutPointsPickup(int count, String points, String value) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'ستكسب $points نقطة بقيمة $value بعد الاستلام',
      many: 'ستكسب $points نقطة بقيمة $value بعد الاستلام',
      few: 'ستكسب $points نقاط بقيمة $value بعد الاستلام',
      two: 'ستكسب نقطتين بقيمة $value بعد الاستلام',
      one: 'ستكسب نقطة واحدة بقيمة $value بعد الاستلام',
    );
    return '$_temp0';
  }

  @override
  String get checkoutAllOut => 'نفدت كل الأصناف في طلبك اليوم';

  @override
  String get checkoutFeeLater => 'تحدد بعد إضافة العنوان';

  @override
  String get checkoutConfirm => 'تأكيد الطلب';

  @override
  String get checkoutToTransfer => 'متابعة إلى التحويل';

  @override
  String get checkoutBackToCart => 'العودة إلى السلة';

  @override
  String get checkoutEditCart => 'تعديل السلة';

  @override
  String get checkoutMethod => 'طريقة الاستلام';

  @override
  String get checkoutDelivery => 'توصيل';

  @override
  String get mapsOpenFailed => 'تعذر فتح الخرائط';

  @override
  String placedBetween(String from, String to) {
    return 'بين $from و $to';
  }

  @override
  String get placedTitle => 'تم تسجيل طلبك';

  @override
  String get placedTitleSlot => 'تم حجز طلبك';

  @override
  String placedAsap(String time) {
    return 'جار التحضير والوصول المتوقع $time';
  }

  @override
  String placedPickup(String time) {
    return 'سيكون جاهزا حوالي $time وسيصلك إشعار عند تجهيزه';
  }

  @override
  String get placedByPhone =>
      'يتواصل المطعم معك لتحديد رسوم التوصيل ووقت الوصول';

  @override
  String placedByPhoneAfter(String time) {
    return 'يتصل بك المطعم بعد الساعة $time لتحديد رسوم التوصيل ووقت الوصول';
  }

  @override
  String get placedByPhoneAfterOpening =>
      'يتصل بك المطعم بعد الفتح لتحديد رسوم التوصيل ووقت الوصول';

  @override
  String placedSlot(String day, String between) {
    return 'موعد الوصول $day $between';
  }

  @override
  String placedSlotPickup(String day, String between) {
    return 'موعد الاستلام $day $between';
  }

  @override
  String get placedArrival => 'وقت الوصول المتوقع';

  @override
  String get placedPickupTime => 'وقت الاستلام المتوقع';

  @override
  String get placedArrivalSlot => 'موعد الوصول';

  @override
  String get placedPickupSlot => 'موعد الاستلام';

  @override
  String get placedItems => 'الأصناف';

  @override
  String get placedCashBranch => 'نقدا في الفرع';

  @override
  String get placedTrack => 'تتبع الطلب';

  @override
  String get placedHome => 'العودة إلى الرئيسية';

  @override
  String get placedLoadFailed => 'تعذر تحميل تفاصيل الطلب';

  @override
  String get placedReceipt => 'تم استلام الإيصال';

  @override
  String placedReview(int minutes) {
    String _temp0 = intl.Intl.pluralLogic(
      minutes,
      locale: localeName,
      other: '$minutes دقيقة',
      few: '$minutes دقائق',
      two: 'دقيقتين',
      one: 'دقيقة',
    );
    return 'نراجع الدفع خلال $_temp0 عادة وسيصلك إشعار عند التأكيد';
  }

  @override
  String get placedAfterPayment => 'بعد تأكيد الدفع';

  @override
  String get placedUnderReview => 'قيد المراجعة';

  @override
  String changeItemOut(String item) {
    return 'نفد $item اليوم وأزيل من الطلب';
  }

  @override
  String changeMealOut(String meal) {
    return 'نفدت $meal اليوم وأزيلت من الطلب';
  }

  @override
  String changeMealPartOut(String item, String meal) {
    return 'نفد $item اليوم وأزيلت $meal من الطلب';
  }

  @override
  String changeMealPartOutUnknown(String meal) {
    return 'نفد صنف من $meal اليوم وأزيلت من الطلب';
  }

  @override
  String changeItemGone(String item) {
    return 'لم يعد $item متاحا وأزيل من الطلب';
  }

  @override
  String changeMealGone(String meal) {
    return 'لم تعد $meal متاحة وأزيلت من الطلب';
  }

  @override
  String changeFee(String area, String fee) {
    return 'أصبحت رسوم التوصيل إلى $area $fee';
  }

  @override
  String changeFeeFree(String area) {
    return 'أصبح التوصيل إلى $area مجانيا';
  }

  @override
  String changeCodeLost(String code) {
    return 'لم يعد الكود $code متاحا وأزيل من الطلب';
  }

  @override
  String changeDiscount(String amount) {
    return 'أصبح خصم الكود $amount';
  }

  @override
  String changeBalance(String amount) {
    return 'رصيدك الآن $amount';
  }

  @override
  String changeBalanceLow(String amount, String minUse) {
    return 'رصيدك الآن $amount ويستخدم الرصيد بدءا من $minUse';
  }

  @override
  String get changeBalanceNone => 'لم يعد لديك رصيد متاح';

  @override
  String get changeTransferTime => 'لم يعد الوقت يكفي للتحويل وأصبح الدفع نقدا';

  @override
  String changeTransferOff(String method) {
    return 'لم يعد الدفع عبر $method متاحا وأصبح الدفع نقدا';
  }

  @override
  String get orderSending => 'جار إرسال الطلب';

  @override
  String get orderChecking => 'جار التأكد';

  @override
  String get orderCheckingTitle => 'جار التأكد من وصول طلبك';

  @override
  String get orderMissingTitle => 'لم يصل الطلب';

  @override
  String get orderMissingMessage => 'لم يسجل الطلب ولم يخصم أي مبلغ';

  @override
  String get orderUnknownMessage => 'سنتأكد من وصول طلبك عند عودة الاتصال';

  @override
  String get orderSendFailed => 'تعذر إرسال الطلب';

  @override
  String get addressGone => 'لم يعد هذا العنوان موجودا';

  @override
  String get orderArrived => 'وصل طلبك إلى المطعم';

  @override
  String get orderArrivedShow => 'عرض الطلب';

  @override
  String get orderLeftMissing => 'لم يصل طلبك ويمكن إرساله من السلة';

  @override
  String transferOrder(int number) {
    return 'طلب #$number';
  }

  @override
  String transferHeldUntil(String time) {
    return 'محجوز حتى $time';
  }

  @override
  String transferLeftLabel(int minutes, int seconds) {
    String _temp0 = intl.Intl.pluralLogic(
      minutes,
      locale: localeName,
      other: '$minutes دقيقة و',
      few: '$minutes دقائق و',
      two: 'دقيقتان و',
      one: 'دقيقة واحدة و',
      zero: '',
    );
    String _temp1 = intl.Intl.pluralLogic(
      seconds,
      locale: localeName,
      other: '$seconds ثانية',
      few: '$seconds ثوان',
      two: 'ثانيتان',
      one: 'ثانية واحدة',
    );
    String _temp2 = intl.Intl.pluralLogic(
      minutes,
      locale: localeName,
      other: '$minutes دقيقة',
      few: '$minutes دقائق',
      two: 'دقيقتان',
      one: 'دقيقة واحدة',
      zero: '0 ثانية',
    );
    String _temp3 = intl.Intl.pluralLogic(
      seconds,
      locale: localeName,
      other: 'باقي $_temp0$_temp1',
      zero: 'باقي $_temp2',
    );
    return '$_temp3';
  }

  @override
  String get transferExtended =>
      'جار رفع الإيصال ويبقى الطلب محجوزا حتى ينتهي الرفع';

  @override
  String get transferStep => 'التحويل';

  @override
  String get transferAmount => 'المبلغ المطلوب تحويله';

  @override
  String get transferWallet => 'رقم المحفظة';

  @override
  String get transferInstapay => 'عنوان InstaPay';

  @override
  String transferOwner(String name) {
    return 'باسم $name';
  }

  @override
  String get copy => 'نسخ';

  @override
  String get copied => 'تم النسخ';

  @override
  String get transferCopyAmountLabel => 'نسخ المبلغ';

  @override
  String get transferCopyWalletLabel => 'نسخ رقم المحفظة';

  @override
  String get transferCopyInstapayLabel => 'نسخ عنوان InstaPay';

  @override
  String get transferSameAmount => 'التحويل بالمبلغ نفسه يسرع المراجعة';

  @override
  String get transferOpenInstapay => 'فتح InstaPay';

  @override
  String get receiptStep => 'صورة الإيصال';

  @override
  String get receiptUpload => 'رفع صورة الإيصال';

  @override
  String get receiptGallery => 'من المعرض';

  @override
  String get receiptCamera => 'الكاميرا';

  @override
  String get receiptHint =>
      'صورة الشاشة التي تظهر المبلغ ورقم العملية والتاريخ';

  @override
  String get receiptUploading => 'جار الرفع';

  @override
  String receiptPercent(int percent) {
    return '$percent%';
  }

  @override
  String get receiptUploaded => 'تم رفع الصورة';

  @override
  String get receiptChange => 'تغيير الصورة';

  @override
  String get receiptFailed => 'لم يكتمل الرفع وقد يكون الاتصال ضعيفا';

  @override
  String get receiptBad => 'تعذر فتح هذه الصورة';

  @override
  String get receiptOther => 'اختيار صورة أخرى';

  @override
  String get receiptDenied => 'الوصول إلى الكاميرا غير مسموح';

  @override
  String get receiptDeniedHint =>
      'يمكن تفعيل الإذن من إعدادات الهاتف أو اختيار الصورة من المعرض';

  @override
  String get openSettings => 'فتح الإعدادات';

  @override
  String get senderNumber => 'الرقم المحول منه';

  @override
  String get senderUseMine => 'استخدام رقمي';

  @override
  String get senderMissing => 'اكتب الرقم المحول منه';

  @override
  String get senderName => 'اسم المحول أو عنوانه';

  @override
  String get senderOptional => 'اختياري';

  @override
  String get receiptSend => 'إرسال الإيصال';

  @override
  String get receiptSending => 'جار إرسال الإيصال';

  @override
  String get receiptFirst => 'يرجى رفع صورة الإيصال أولا';

  @override
  String transferBackTitle(String time) {
    return 'الطلب محجوز حتى $time';
  }

  @override
  String get transferBackLater => 'يمكن رفع الإيصال لاحقا من الرئيسية';

  @override
  String get transferBackSendLater => 'يمكن إرسال الإيصال لاحقا من الرئيسية';

  @override
  String get transferContinue => 'متابعة الدفع';

  @override
  String get transferChangeMethod => 'تغيير طريقة الدفع';

  @override
  String get transferChangeHint => 'رقم الطلب ووقت الحجز لن يتغيرا';

  @override
  String get transferChangeConfirm => 'تأكيد التغيير';

  @override
  String get transferChangeFailed => 'تعذر تغيير طريقة الدفع';

  @override
  String transferMethodOff(String method) {
    return 'الدفع عبر $method غير متاح الآن';
  }

  @override
  String get transferWaitingTitle => 'يوجد طلب في انتظار التحويل';

  @override
  String get transferWaitingHint =>
      'يمكن إرسال طلب واحد بالتحويل في المرة الواحدة';

  @override
  String get transferCancelOld => 'إلغاء الطلب السابق';

  @override
  String get transferCancelOldFailed => 'تعذر إلغاء الطلب السابق';

  @override
  String get transferCancelOldDone => 'ألغي الطلب السابق';

  @override
  String get holdOverTitle => 'انتهت مدة الحجز';

  @override
  String get holdOverReturned =>
      'ألغي الطلب لعدم وصول صورة الإيصال وأعيدت الأصناف إلى السلة';

  @override
  String get holdOverCart =>
      'ألغي الطلب لعدم وصول صورة الإيصال والسلة فيها أصناف أخرى';

  @override
  String get holdOverFailed => 'ألغي الطلب لعدم وصول صورة الإيصال';

  @override
  String get holdOverAdd => 'إضافة الأصناف إلى السلة';

  @override
  String get holdOverPaid => 'إذا تم التحويل بالفعل اتصل بالمطعم';

  @override
  String get holdOverEndedReturned =>
      'انتهت مدة الحجز وأعيدت الأصناف إلى السلة';

  @override
  String get holdOverEndedCancelled => 'انتهت مدة الحجز وألغي الطلب';

  @override
  String get holdOverDetails => 'عرض التفاصيل';

  @override
  String transferTitle(String method) {
    return 'الدفع عبر $method';
  }

  @override
  String get transferLoadFailed => 'تعذر تحميل الطلب';

  @override
  String get transferSendFailed => 'تعذر إرسال الإيصال';

  @override
  String get transferInstapayFailed => 'تعذر فتح InstaPay';

  @override
  String get receiptCameraFailed => 'تعذر فتح الكاميرا';

  @override
  String get receiptGalleryFailed => 'تعذر فتح المعرض';

  @override
  String get homeHoldTitle => 'بانتظار صورة الإيصال';

  @override
  String get homeHoldUploading => 'جار رفع صورة الإيصال';

  @override
  String get homeHoldReady => 'الصورة جاهزة للإرسال';

  @override
  String homeHoldOrder(int number) {
    return 'طلب $number';
  }

  @override
  String get homeHoldUpload => 'رفع الإيصال';

  @override
  String get pushTitle => 'إشعارات بكل خطوة في طلبك';

  @override
  String get pushLine => 'تصلك الإشعارات عند تأكيد الطلب وخروجه للتوصيل';

  @override
  String get pushLinePickup => 'تصلك الإشعارات عند تأكيد الطلب وتجهيزه';

  @override
  String get pushTitleTransfer => 'إشعار فوري عند تأكيد الدفع';

  @override
  String get pushLineTransfer =>
      'يصلك إشعار لحظة تأكيد الدفع ثم مع كل خطوة في الطلب';

  @override
  String get pushAllow => 'تفعيل الإشعارات';

  @override
  String get pushLater => 'ليس الآن';

  @override
  String get pushFailed => 'تعذر تفعيل الإشعارات';

  @override
  String get pushSampleConfirmed => 'تم تأكيد طلبك';

  @override
  String get pushSampleCooking => 'المطعم بدأ تحضير الطلب';

  @override
  String get pushSampleOnWay => 'طلبك في الطريق';

  @override
  String get pushSampleOnWayLine => 'المندوب خرج بالطلب الآن';

  @override
  String get pushSampleReady => 'طلبك جاهز';

  @override
  String get pushSampleReadyLine => 'يمكن استلامه من الفرع الآن';

  @override
  String get pushSamplePaid => 'تم تأكيد الدفع';

  @override
  String get pushSampleReview => 'المطعم يراجع الدفع';
}
