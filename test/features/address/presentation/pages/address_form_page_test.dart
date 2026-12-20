import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:hika_app/core/error/failure.dart';
import 'package:hika_app/core/l10n/generated/app_localizations.dart';
import 'package:hika_app/core/launcher/url_launcher_service.dart';
import 'package:hika_app/core/result/api_result.dart';
import 'package:hika_app/core/router/app_routes.dart';
import 'package:hika_app/core/theme/hika_theme.dart';
import 'package:hika_app/core/widgets/hika_app_bar.dart';
import 'package:hika_app/core/widgets/hika_button.dart';
import 'package:hika_app/core/widgets/hika_dropdown_field.dart';
import 'package:hika_app/core/widgets/hika_link_button.dart';
import 'package:hika_app/core/widgets/hika_multiline_field.dart';
import 'package:hika_app/core/widgets/hika_text_field.dart';
import 'package:hika_app/core/widgets/hika_toggle_chip.dart';
import 'package:hika_app/features/address/domain/entities/address.dart';
import 'package:hika_app/features/address/domain/entities/delivery_area.dart';
import 'package:hika_app/features/address/domain/entities/delivery_place.dart';
import 'package:hika_app/features/address/domain/entities/geo_location.dart';
import 'package:hika_app/features/address/domain/entities/location_reading.dart';
import 'package:hika_app/features/address/domain/usecases/new_address_id.dart';
import 'package:hika_app/features/address/domain/usecases/open_location_settings.dart';
import 'package:hika_app/features/address/domain/usecases/read_location.dart';
import 'package:hika_app/features/address/domain/usecases/save_address.dart';
import 'package:hika_app/features/address/domain/usecases/start_areas_sync.dart';
import 'package:hika_app/features/address/domain/usecases/watch_addresses.dart';
import 'package:hika_app/features/address/domain/usecases/watch_delivery_areas.dart';
import 'package:hika_app/features/address/presentation/bloc/address_form_bloc.dart';
import 'package:hika_app/features/address/presentation/bloc/areas_bloc.dart';
import 'package:hika_app/features/address/presentation/bloc/delivery_place_bloc.dart';
import 'package:hika_app/features/address/presentation/pages/address_form_page.dart';
import 'package:hika_app/features/address/presentation/widgets/area_row.dart';
import 'package:hika_app/features/app_config/domain/entities/app_config.dart';
import 'package:hika_app/features/app_config/presentation/bloc/app_config_bloc.dart';
import 'package:hika_app/features/auth/domain/entities/app_user.dart';
import 'package:hika_app/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:mocktail/mocktail.dart';

import '../../../../helpers/mock_app_config_bloc.dart';
import '../../../../helpers/mock_delivery_place_bloc.dart';

class _MockNewAddressId extends Mock implements NewAddressId {}

class _MockWatchDeliveryAreas extends Mock implements WatchDeliveryAreas {}

class _MockWatchAddresses extends Mock implements WatchAddresses {}

class _MockReadLocation extends Mock implements ReadLocation {}

class _MockOpenLocationSettings extends Mock implements OpenLocationSettings {}

class _MockSaveAddress extends Mock implements SaveAddress {}

class _MockStartAreasSync extends Mock implements StartAreasSync {}

class _MockUrlLauncherService extends Mock implements UrlLauncherService {}

class _MockAuthBloc extends MockBloc<AuthEvent, AuthState>
    implements AuthBloc {}

const _newTitle = 'عنوان جديد';
const _editTitle = 'تعديل العنوان';
const _save = 'حفظ العنوان';
const _saveEdit = 'حفظ التعديل';
const _saving = 'جار الحفظ';
const _locate = 'أنا في هذا العنوان الآن';
const _locating = 'جار تحديد الموقع';
const _located = 'تم تحديد الموقع';
const _update = 'تحديث';
const _remove = 'إزالة';
const _denied = 'إذن الموقع غير مفعل';
const _deniedAction = 'تفعيل الموقع من الإعدادات';
const _approx = 'الموقع تقريبي ولا يكفي ليصل المندوب';
const _approxAction = 'تفعيل الموقع الدقيق';
const _gpsOff = 'خدمة الموقع مغلقة على الهاتف';
const _gpsOffAction = 'تشغيل الموقع';
const _locateFailed = 'تعذر تحديد الموقع';
const _areaLabel = 'المنطقة';
const _areaFilled = 'اخترنا أقرب منطقة لموقعك ويمكن تغييرها';
const _minutes = 'حوالي 45 دقيقة';
const _byPhone =
    'رسوم التوصيل إلى العزبة يحددها المطعم عند التواصل والدفع نقدا فقط';
const _far = 'الموقع بعيد عن المحطة';
const _areaMissing = 'اختر المنطقة';
const _descriptionLabel = 'وصف المكان';
const _descriptionExample = 'بجوار مسجد النور والبوابة الخضراء';
const _descriptionHint = 'اكتب علامة مميزة قريبة وأي ملاحظة للمندوب';
const _descriptionMissing = 'اكتب وصف المكان';
const _descriptionShort = 'الوصف يحتاج إلى تفاصيل أكثر ليصل المندوب';
const _nameLabel = 'اسم العنوان';
const _home = 'البيت';
const _work = 'العمل';
const _other = 'آخر';
const _nameMissing = 'اختر اسم العنوان';
const _nameTaken = 'هذا الاسم مستخدم لعنوان آخر';
const _offline = 'لا يوجد اتصال بالإنترنت';
const _saveFailed = 'تعذر حفظ العنوان';
const _limit5 = 'الحد الأقصى 5 عناوين ويمكن حذف عنوان قديم لإضافة جديد';
const _settingsFailed = 'تعذر فتح الإعدادات';
const _retry = 'إعادة المحاولة';
const _leaveTitle = 'الخروج بدون حفظ';
const _leaveMessage = 'لن تحفظ البيانات المكتوبة';
const _stay = 'متابعة الكتابة';
const _exit = 'خروج';
const _areasTitle = 'إلى أين التوصيل';
const _notListed = 'منطقتي غير موجودة';
const _call = 'الاتصال بالمطعم';
const _pickup = 'استلام من الفرع';
const _callFailed = 'تعذر فتح الاتصال';

const _signedIn = AuthSignedIn(AppUser(uid: _uid, hasProfile: true));
const _needsPhone = AuthNeedsPhone(AppUser(uid: _uid, hasProfile: false));
const _otherSignedIn = AuthSignedIn(AppUser(uid: 'u2', hasProfile: true));

const _uid = 'u1';
const _newId = 'new1';
const _phone = '+201000000000';
const _openKey = Key('open the form');
const _gateKey = Key('sign in');
const _text = 'خلف مدرسة الشهيد بيت من دورين لونه أصفر وأمامه شجرة كبيرة';
const _typedName = 'بيت العائلة';

DeliveryArea _area(
  String id,
  String name, {
  required double lat,
  AreaFee fee = const FixedFee(amount: 25, minutes: 45),
}) => DeliveryArea(
  id: id,
  name: name,
  group: AreaGroup.city,
  fee: fee,
  isOpen: true,
  center: GeoLocation(lat: lat, lng: 31),
  limitKm: 1,
);

// The areas are about 11 km apart, with a limit of 1 km.
final _market = _area('market', 'السوق', lat: 30);
final _station = _area('station', 'المحطة', lat: 30.1);
final _village = _area(
  'village',
  'العزبة',
  lat: 30.2,
  fee: const FeeByPhone(minutes: 60),
);
const _nearMarket = GeoLocation(lat: 30.001, lng: 31);
const _nearStation = GeoLocation(lat: 30.101, lng: 31);

Address _address(String id, AddressLabel label) => Address(
  id: id,
  label: label,
  areaId: 'market',
  description: _text,
  location: null,
  createdAt: DateTime.utc(2026, 12),
);

/// What `fill` enters.
const _draft = AddressDraft(
  id: _newId,
  label: HomeLabel(),
  areaId: 'market',
  description: _text,
  location: null,
);

void main() {
  setUpAll(() {
    registerFallbackValue((ask: true));
    registerFallbackValue(LocationSettingsPage.app);
    registerFallbackValue((draft: _draft, restoreCreatedAt: null));
    registerFallbackValue(const DeliveryPlaceUserChanged(null));
  });

  late _MockReadLocation readLocation;
  late _MockOpenLocationSettings openSettings;
  late _MockSaveAddress saveAddress;
  late _MockUrlLauncherService launcher;
  late MockDeliveryPlaceBloc placeBloc;
  late _MockAuthBloc authBloc;
  late StreamController<ApiResult<AddressList>> addresses;
  late GlobalKey<NavigatorState> navigator;
  late GoRouter router;

  /// What the page returned, once per time it closed.
  late List<Object?> results;

  setUp(() {
    readLocation = _MockReadLocation();
    openSettings = _MockOpenLocationSettings();
    saveAddress = _MockSaveAddress();
    launcher = _MockUrlLauncherService();
    when(() => saveAddress(any()))
        .thenAnswer((_) async => const ApiSuccess(null));
    navigator = GlobalKey();
    results = [];
  });

  void phoneAnswers(LocationReading reading) =>
      when(() => readLocation(any()))
          .thenAnswer((_) async => ApiSuccess(reading));

  /// The phone answers when the completer completes.
  Completer<ApiResult<LocationReading>> phoneWaits() {
    final reading = Completer<ApiResult<LocationReading>>();
    when(() => readLocation(any())).thenAnswer((_) => reading.future);
    return reading;
  }

  void saveFails(Failure failure) =>
      when(() => saveAddress(any()))
          .thenAnswer((_) async => ApiFailure(failure));

  /// The server answers when the completer completes.
  Completer<ApiResult<void>> saveWaits() {
    final saved = Completer<ApiResult<void>>();
    when(() => saveAddress(any())).thenAnswer((_) => saved.future);
    return saved;
  }

  List<AddressDraft> sentDrafts() => [
    for (final params in verify(() => saveAddress(captureAny())).captured)
      (params as ({AddressDraft draft, DateTime? restoreCreatedAt})).draft,
  ];

  /// Opens the form over another page, with its real blocs.
  Future<void> open(
    WidgetTester tester, {
    Address? address,
    List<Address> saved = const [],
    DeliveryPlace place = const NoPlace(),
    AppConfigState config = const AppConfigLoaded(
      AppConfig(
        minSupportedVersion: '1.0.0',
        latestVersion: '1.0.0',
        isUnderMaintenance: false,
        restaurantPhone: _phone,
        maxAddresses: 5,
      ),
    ),
    Size size = const Size(360, 1200),
    double textScale = 1,
  }) async {
    tester.view
      ..physicalSize = size
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    tester.platformDispatcher.textScaleFactorTestValue = textScale;
    addTearDown(tester.platformDispatcher.clearAllTestValues);

    final newAddressId = _MockNewAddressId();
    when(() => newAddressId(_uid)).thenReturn(_newId);
    final watchAreas = _MockWatchDeliveryAreas();
    when(watchAreas.call).thenAnswer(
      (_) => Stream.value(ApiSuccess([_market, _station, _village])),
    );
    final watchAddresses = _MockWatchAddresses();
    addresses = StreamController()
      ..add(ApiSuccess(AddressList(addresses: saved, isFromServer: true)));
    addTearDown(() => unawaited(addresses.close()));
    when(() => watchAddresses(_uid)).thenAnswer((_) => addresses.stream);
    placeBloc = mockDeliveryPlaceBloc(
      initial: DeliveryPlaceState(uid: _uid, isReady: true, place: place),
    );
    authBloc = _MockAuthBloc();
    whenListen(
      authBloc,
      const Stream<AuthState>.empty(),
      initialState: _signedIn,
    );

    Widget form(BuildContext context) => MultiBlocProvider(
      providers: [
        BlocProvider(
          create: (_) => AddressFormBloc(
            newAddressId,
            watchAreas,
            watchAddresses,
            readLocation,
            openSettings,
            saveAddress,
            _MockStartAreasSync(),
          )..add(AddressFormStarted(uid: _uid, address: address)),
        ),
        BlocProvider(
          create: (_) =>
              AreasBloc(watchAreas, _MockStartAreasSync())
                ..add(const AreasStarted()),
        ),
      ],
      child: AddressFormPage(uid: _uid, launcher: launcher),
    );

    Widget gate(BuildContext _, GoRouterState _) =>
        const Scaffold(key: _gateKey);
    router = GoRouter(
      navigatorKey: navigator,
      routes: [
        GoRoute(
          path: '/',
          builder: (context, _) => Scaffold(
            body: Center(
              child: TextButton(
                key: _openKey,
                onPressed: () async =>
                    results.add(await context.push<bool>(AppRoutes.address)),
                child: const SizedBox.square(dimension: 48),
              ),
            ),
          ),
        ),
        // As in the app.
        GoRoute(
          path: AppRoutes.address,
          pageBuilder: (context, state) =>
              MaterialPage(key: state.pageKey, child: form(context)),
        ),
        GoRoute(path: AppRoutes.auth, builder: gate),
        GoRoute(path: AppRoutes.phone, builder: gate),
      ],
    );
    addTearDown(router.dispose);

    await tester.pumpWidget(
      MultiBlocProvider(
        providers: [
          BlocProvider<AuthBloc>.value(value: authBloc),
          BlocProvider<DeliveryPlaceBloc>.value(value: placeBloc),
          BlocProvider<AppConfigBloc>.value(
            value: mockAppConfigBloc(initial: config),
          ),
        ],
        child: MaterialApp.router(
          routerConfig: router,
          theme: HikaTheme.light(),
          locale: const Locale('ar'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
        ),
      ),
    );
    await tester.tap(find.byKey(_openKey));
    await tester.pumpAndSettle();
  }

  Finder page() => find.byType(AddressFormPage);

  Finder formScroll() => find
      .descendant(of: page(), matching: find.byType(SingleChildScrollView))
      .first;

  Finder description() => find.descendant(
    of: find.byType(HikaMultilineField),
    matching: find.byType(TextField),
  );

  Finder otherName() => find.descendant(
    of: find.byType(HikaTextField),
    matching: find.byType(TextField),
  );

  /// Under a spinner nothing ever settles.
  Future<void> pumpBusy(WidgetTester tester) async {
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
  }

  Future<void> tapText(
    WidgetTester tester,
    String text, {
    bool isBusy = false,
  }) async {
    await tester.ensureVisible(find.text(text));
    await tester.pump();
    await tester.tap(find.text(text));
    await (isBusy ? pumpBusy(tester) : tester.pumpAndSettle());
  }

  Future<void> openAreas(WidgetTester tester) async {
    await tester.ensureVisible(find.byType(HikaDropdownField));
    await tester.pump();
    await tester.tap(find.byType(HikaDropdownField));
    await tester.pumpAndSettle();
  }

  Future<void> pickArea(WidgetTester tester, String name) async {
    await openAreas(tester);
    await tester.tap(find.widgetWithText(AreaRow, name));
    await tester.pumpAndSettle();
  }

  Future<void> type(WidgetTester tester, Finder field, String text) async {
    await tester.enterText(field, text);
    await tester.pumpAndSettle();
  }

  /// Everything that a save needs, as in [_draft].
  Future<void> fill(WidgetTester tester) async {
    await pickArea(tester, _market.name);
    await type(tester, description(), _text);
    await tapText(tester, _home);
  }

  Future<void> systemBack(WidgetTester tester) async {
    await tester.binding.handlePopRoute();
    await tester.pump();
  }

  Future<void> arrow(WidgetTester tester) async {
    await tester.tap(
      find.descendant(
        of: find.byType(HikaAppBar),
        matching: find.bySemanticsLabel('رجوع'),
      ),
    );
    await tester.pump();
  }

  Future<void> scroll(WidgetTester tester, {required bool toEnd}) async {
    await tester.drag(formScroll(), Offset(0, toEnd ? -2000 : 2000));
    await pumpBusy(tester);
  }

  /// Under the app bar and over [bottom], the top of the save bar by default.
  void expectOnScreen(WidgetTester tester, Finder finder, {double? bottom}) {
    final rect = tester.getRect(finder);
    expect(
      rect.top,
      greaterThanOrEqualTo(tester.getRect(find.byType(HikaAppBar)).bottom),
    );
    expect(
      rect.bottom,
      lessThanOrEqualTo(
        bottom ?? tester.getRect(find.widgetWithText(HikaButton, _save)).top,
      ),
    );
  }

  void expectTexts(List<String> texts) {
    for (final text in texts) {
      expect(find.text(text), findsOneWidget, reason: text);
    }
  }

  group('AddressFormPage', () {
    group('design variants', () {
      testWidgets('should show the four parts when empty', (tester) async {
        await open(tester);

        expectTexts([
          _newTitle,
          _locate,
          _areaLabel,
          _descriptionLabel,
          _descriptionHint,
          _nameLabel,
          _home,
          _work,
          _other,
          _save,
        ]);
      });

      testWidgets('should show the busy button when locating', (tester) async {
        phoneWaits();
        await open(tester);

        await tapText(tester, _locate, isBusy: true);

        expectTexts([_locating]);
      });

      testWidgets('should show the card and the nearest area when the phone is '
          'found', (tester) async {
        phoneAnswers(const LocationFound(_nearMarket));
        await open(tester);

        await tapText(tester, _locate);

        expectTexts([_located, _market.name, _minutes, _areaFilled]);
      });

      testWidgets('should open the field of the name when «آخر» is chosen', (
        tester,
      ) async {
        await open(tester);

        await tapText(tester, _other);

        expect(otherName(), findsOneWidget);
      });

      testWidgets('should say that the name is taken when another address has '
          'it', (tester) async {
        await open(
          tester,
          saved: [_address('a1', const OtherLabel(_typedName))],
        );
        await pickArea(tester, _market.name);
        await type(tester, description(), _text);
        await tapText(tester, _other);
        await type(tester, otherName(), _typedName);

        await tapText(tester, _save);

        expectTexts([_nameTaken]);
      });

      testWidgets('should show the three errors when an empty form is saved', (
        tester,
      ) async {
        await open(tester);

        await tapText(tester, _save);

        expectTexts([_areaMissing, _descriptionMissing, _nameMissing]);
      });

      testWidgets('should ask for more details when the description is short', (
        tester,
      ) async {
        await open(tester);
        await fill(tester);
        await type(tester, description(), 'البنك');

        await tapText(tester, _save);

        expectTexts([_descriptionShort]);
        expect(find.text(_descriptionHint), findsNothing);
      });

      testWidgets('should say that the restaurant tells the fee when the area '
          'is by phone', (tester) async {
        await open(tester);

        await pickArea(tester, _village.name);

        expectTexts([_village.name, _byPhone]);
      });

      testWidgets('should warn when the location is far from the area', (
        tester,
      ) async {
        phoneAnswers(const LocationFound(_nearMarket));
        await open(tester);
        await tapText(tester, _locate);

        await pickArea(tester, _station.name);

        expectTexts([_station.name, _far]);
      });

      for (final (name, reading, title, action, settingsPage) in const [
        (
          'denied',
          LocationDeniedForever(),
          _denied,
          _deniedAction,
          LocationSettingsPage.app,
        ),
        (
          'approximate',
          LocationApproximate(),
          _approx,
          _approxAction,
          LocationSettingsPage.app,
        ),
        (
          'off',
          LocationServiceOff(),
          _gpsOff,
          _gpsOffAction,
          LocationSettingsPage.service,
        ),
      ]) {
        testWidgets('should show the note and open its settings when the '
            'location is $name', (tester) async {
          phoneAnswers(reading);
          when(() => openSettings(any()))
              .thenAnswer((_) async => const ApiSuccess(null));
          await open(tester);
          await tapText(tester, _locate);

          await tapText(tester, action);

          expectTexts([title]);
          verify(() => openSettings(settingsPage)).called(1);
        });
      }

      testWidgets('should read again when the retry of a failed location is '
          'tapped', (tester) async {
        when(() => readLocation(any()))
            .thenAnswer((_) async => const ApiFailure(ServerFailure()));
        await open(tester);
        await tapText(tester, _locate);
        expectTexts([_locateFailed]);
        phoneAnswers(const LocationFound(_nearMarket));

        await tapText(tester, _retry);

        expectTexts([_located]);
      });

      testWidgets('should show the busy button when saving', (tester) async {
        saveWaits();
        await open(tester);
        await fill(tester);

        await tapText(tester, _save, isBusy: true);

        expectTexts([_saving]);
      });

      for (final (failure, message) in const [
        (NetworkFailure(), _offline),
        (ServerFailure(), _saveFailed),
      ]) {
        testWidgets('should say «$message» with a retry when the save ends '
            'with ${failure.runtimeType}', (tester) async {
          saveFails(failure);
          await open(tester);
          await fill(tester);

          await tapText(tester, _save);

          expectTexts([message, _retry]);
        });
      }

      testWidgets('should open filled when it edits an address', (
        tester,
      ) async {
        final address = _address('a1', const OtherLabel(_typedName));

        await open(tester, address: address, saved: [address]);

        expectTexts([_editTitle, _market.name, _text, _saveEdit]);
        // The example of the field has the same text.
        expect(
          tester.widget<TextField>(otherName()).controller!.text,
          _typedName,
        );
        expect(find.text(_newTitle), findsNothing);
        expect(find.text(_save), findsNothing);
      });

      testWidgets('should ask when a changed form is left', (tester) async {
        await open(tester);
        await tapText(tester, _home);

        await systemBack(tester);
        await tester.pumpAndSettle();

        expectTexts([_leaveTitle, _leaveMessage, _stay, _exit]);
      });

      testWidgets('should not overflow at 130 % on a 360 wide screen when '
          'every error shows', (tester) async {
        await open(tester, size: const Size(360, 640), textScale: 1.3);

        await tapText(tester, _save);

        expect(tester.takeException(), isNull);
      });

      testWidgets('should not overflow at 130 % on a 360 wide screen when '
          'filled', (tester) async {
        phoneAnswers(const LocationFound(_nearMarket));
        await open(
          tester,
          address: _address('a1', const OtherLabel(_typedName)),
          size: const Size(360, 640),
          textScale: 1.3,
        );

        await tapText(tester, _locate);

        expect(tester.takeException(), isNull);
      });
    });

    group('fields', () {
      testWidgets('should save what was picked, typed and chosen', (
        tester,
      ) async {
        await open(tester);
        await pickArea(tester, _station.name);
        await type(tester, description(), _text);
        await tapText(tester, _other);
        await type(tester, otherName(), _typedName);

        await tapText(tester, _save);

        expect(sentDrafts(), const [
          AddressDraft(
            id: _newId,
            label: OtherLabel(_typedName),
            areaId: 'station',
            description: _text,
            location: null,
          ),
        ]);
      });

      testWidgets('should read the location again when «تحديث» is tapped', (
        tester,
      ) async {
        phoneAnswers(const LocationFound(_nearMarket));
        await open(tester);
        await tapText(tester, _locate);
        phoneAnswers(const LocationFound(_nearStation));

        await tapText(tester, _update);

        expectTexts([_station.name]);
      });

      testWidgets('should remove the location when «إزالة» is tapped', (
        tester,
      ) async {
        phoneAnswers(const LocationFound(_nearMarket));
        await open(tester);
        await tapText(tester, _locate);

        await tapText(tester, _remove);

        expectTexts([_locate]);
        expect(find.text(_located), findsNothing);
      });

      testWidgets('should leave out the name of another address when it comes '
          'later', (tester) async {
        await open(tester);

        addresses.add(
          ApiSuccess(
            AddressList(
              addresses: [_address('a1', const HomeLabel())],
              isFromServer: true,
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.widgetWithText(HikaToggleChip, _home), findsNothing);
      });

      testWidgets('should keep the cursor when the form changes while typing', (
        tester,
      ) async {
        await open(tester);
        await tester.showKeyboard(description());

        tester.testTextInput.updateEditingValue(
          const TextEditingValue(
            text: _text,
            selection: TextSelection.collapsed(offset: 3),
          ),
        );
        await tester.pumpAndSettle();

        final controller = tester.widget<TextField>(description()).controller!;
        expect(controller.text, _text);
        expect(controller.selection.baseOffset, 3);
      });

      testWidgets(
        'should show the example of the description when its field is '
        'open',
        (tester) async {
          await open(tester);

          await tester.tap(description());
          await tester.pumpAndSettle();

          expect(find.text(_descriptionExample), findsOneWidget);
        },
      );
    });

    group('mistakes', () {
      // Little room, so no two parts are whole on the screen.
      const tiny = Size(360, 380);

      testWidgets('should show the first one on a 360 × 640 screen when the '
          'form is empty', (tester) async {
        await open(tester, size: const Size(360, 640));
        await scroll(tester, toEnd: true);

        await tester.tap(find.text(_save));
        await tester.pumpAndSettle();

        expectOnScreen(tester, find.text(_areaMissing));
        expectOnScreen(tester, find.byType(HikaDropdownField));
      });

      testWidgets('should scroll back to the area when every part has one', (
        tester,
      ) async {
        await open(tester, size: tiny);
        await scroll(tester, toEnd: true);

        await tester.tap(find.text(_save));
        await tester.pumpAndSettle();

        expectOnScreen(tester, find.text(_areaMissing));
      });

      testWidgets('should scroll to the description when the area is good', (
        tester,
      ) async {
        await open(tester, size: tiny);
        await pickArea(tester, _market.name);
        await scroll(tester, toEnd: false);

        await tester.tap(find.text(_save));
        await tester.pumpAndSettle();

        expectOnScreen(tester, find.text(_descriptionMissing));
      });

      testWidgets('should scroll back to the description when the page is at '
          'its end', (tester) async {
        await open(tester, size: tiny);
        await pickArea(tester, _market.name);
        await scroll(tester, toEnd: true);

        await tester.tap(find.text(_save));
        await tester.pumpAndSettle();

        expectOnScreen(tester, find.byType(HikaMultilineField));
      });

      testWidgets('should scroll to the name when the rest is good', (
        tester,
      ) async {
        await open(tester, size: tiny);
        await pickArea(tester, _market.name);
        await type(tester, description(), _text);
        await scroll(tester, toEnd: false);

        await tester.tap(find.text(_save));
        await tester.pumpAndSettle();

        expectOnScreen(tester, find.text(_nameMissing));
      });

      testWidgets('should scroll to the note when the location that the save '
          'waits for is not found', (tester) async {
        final reading = phoneWaits();
        await open(tester, size: tiny);
        await fill(tester);
        await tapText(tester, _locate, isBusy: true);
        await scroll(tester, toEnd: true);
        await tester.tap(find.text(_save));
        await pumpBusy(tester);

        reading.complete(const ApiFailure(ServerFailure()));
        await tester.pumpAndSettle();

        expectOnScreen(tester, find.text(_locateFailed));
        verifyNever(() => saveAddress(any()));
      });

      testWidgets('should scroll to the location button when the save waits '
          'and the location is refused', (tester) async {
        final reading = phoneWaits();
        await open(tester, size: tiny);
        await fill(tester);
        await tapText(tester, _locate, isBusy: true);
        await scroll(tester, toEnd: true);
        await tester.tap(find.text(_save));
        await pumpBusy(tester);

        reading.complete(const ApiSuccess(LocationDenied()));
        await tester.pumpAndSettle();

        expectOnScreen(tester, find.text(_locate));
      });

      testWidgets('should scroll again when the same mistake is saved twice', (
        tester,
      ) async {
        await open(tester, size: tiny);
        await tapText(tester, _save);
        await scroll(tester, toEnd: true);

        await tester.tap(find.text(_save));
        await tester.pumpAndSettle();

        expectOnScreen(tester, find.text(_areaMissing));
      });
    });

    group('save that fails', () {
      testWidgets('should keep the text when there is no connection', (
        tester,
      ) async {
        saveFails(const NetworkFailure());
        await open(tester);
        await fill(tester);

        await tapText(tester, _save);

        expectTexts([_market.name, _text]);
      });

      for (final failure in const [NetworkFailure(), ServerFailure()]) {
        testWidgets('should save when the retry is tapped after a '
            '${failure.runtimeType}', (tester) async {
          saveFails(failure);
          await open(tester);
          await fill(tester);
          await tapText(tester, _save);
          when(() => saveAddress(any()))
              .thenAnswer((_) async => const ApiSuccess(null));

          await tester.tap(find.text(_retry));
          await tester.pumpAndSettle();

          expect(sentDrafts(), [_draft, _draft]);
          expect(results, [true]);
        });
      }

      testWidgets('should take the message away when the button saves after a '
          'failure', (tester) async {
        saveFails(const NetworkFailure());
        await open(tester);
        await fill(tester);
        await tapText(tester, _save);
        when(() => saveAddress(any()))
            .thenAnswer((_) async => const ApiSuccess(null));

        await tapText(tester, _save);

        expect(find.text(_offline), findsNothing);
      });

      testWidgets('should say it again when the retry fails too', (
        tester,
      ) async {
        saveFails(const NetworkFailure());
        await open(tester);
        await fill(tester);
        await tapText(tester, _save);

        await tester.tap(find.text(_retry));
        await tester.pumpAndSettle();

        expectTexts([_offline]);
      });

      testWidgets('should show the message over the save button', (
        tester,
      ) async {
        saveFails(const NetworkFailure());
        await open(tester, size: const Size(360, 640));
        await fill(tester);

        await tapText(tester, _save);

        expectOnScreen(tester, find.text(_offline));
      });

      testWidgets('should do nothing when the retry is tapped after the page '
          'closed', (tester) async {
        saveFails(const NetworkFailure());
        await open(tester);
        await fill(tester);
        await tapText(tester, _save);
        await systemBack(tester);
        await tester.pumpAndSettle();
        await tester.tap(find.text(_exit));
        await tester.pumpAndSettle();
        expect(page(), findsNothing);

        await tester.tap(find.text(_retry));
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(sentDrafts(), hasLength(1));
      });

      testWidgets('should do nothing when the retry is tapped while the page '
          'is closing', (tester) async {
        saveFails(const NetworkFailure());
        await open(tester);
        await fill(tester);
        await tapText(tester, _save);
        final retry = tester.widget<HikaLinkButton>(
          find.widgetWithText(HikaLinkButton, _retry),
        );
        await systemBack(tester);
        await tester.pumpAndSettle();
        await tester.tap(find.text(_exit));
        await tester.pump();
        expect(page(), findsOneWidget);

        retry.onPressed!();
        await tester.pumpAndSettle();

        expect(sentDrafts(), hasLength(1));
      });

      const limitReached = ValidationFailure({'addresses': 'limit'});

      testWidgets('should say the limit of the config when there are already '
          'too many', (tester) async {
        saveFails(limitReached);
        await open(tester);
        await fill(tester);

        await tapText(tester, _save);

        expectTexts([_limit5]);
      });

      testWidgets('should say that it is not saved when the config has no '
          'limit', (tester) async {
        saveFails(limitReached);
        await open(tester, config: const AppConfigInitial());
        await fill(tester);

        await tapText(tester, _save);

        expectTexts([_saveFailed]);
      });

      testWidgets('should say that the settings did not open when they fail', (
        tester,
      ) async {
        phoneAnswers(const LocationDeniedForever());
        when(() => openSettings(any()))
            .thenAnswer((_) async => const ApiFailure(LaunchFailure()));
        await open(tester);
        await tapText(tester, _locate);

        await tapText(tester, _deniedAction);

        expectTexts([_settingsFailed]);
      });
    });

    group('saved', () {
      /// Moves the address of [_market] to [_station] while [place] is the
      /// delivery place.
      Future<void> saveEdit(
        WidgetTester tester, {
        required DeliveryPlace place,
      }) async {
        final address = _address('a1', const HomeLabel());
        await open(tester, address: address, saved: [address], place: place);
        await pickArea(tester, _station.name);
        await tapText(tester, _saveEdit);
      }

      testWidgets('should close with true and no question', (tester) async {
        await open(tester);
        await fill(tester);

        await tapText(tester, _save);

        expect(results, [true]);
        expect(page(), findsNothing);
        expect(find.text(_leaveTitle), findsNothing);
      });

      testWidgets('should become the delivery place when it is new', (
        tester,
      ) async {
        await open(
          tester,
          place: const AddressPlace(addressId: 'a1', areaId: 'station'),
        );
        await fill(tester);

        await tapText(tester, _save);

        verify(
          () => placeBloc.add(
            const DeliveryPlaceChosen(
              AddressPlace(addressId: _newId, areaId: 'market'),
            ),
          ),
        ).called(1);
      });

      testWidgets('should tell the place its new area when it was the place', (
        tester,
      ) async {
        await saveEdit(
          tester,
          place: const AddressPlace(addressId: 'a1', areaId: 'market'),
        );

        verify(
          () => placeBloc.add(
            const DeliveryPlaceChosen(
              AddressPlace(addressId: 'a1', areaId: 'station'),
            ),
          ),
        ).called(1);
      });

      for (final (name, place) in const [
        ('another address', AddressPlace(addressId: 'a2', areaId: 'market')),
        ('an area', AreaPlace('market')),
      ]) {
        testWidgets('should leave the place when it is $name and an address is '
            'edited', (tester) async {
          await saveEdit(tester, place: place);

          expect(results, [true]);
          verifyNever(() => placeBloc.add(any()));
        });
      }

      for (final (name, auth) in const [
        ('changes', _otherSignedIn),
        ('signs out', AuthGuest()),
      ]) {
        testWidgets('should leave the place when the account $name while '
            'saving', (tester) async {
          final saved = saveWaits();
          await open(tester);
          await fill(tester);
          await tapText(tester, _save, isBusy: true);
          when(() => authBloc.state).thenReturn(auth);

          saved.complete(const ApiSuccess(null));
          await tester.pumpAndSettle();

          expect(results, [true]);
          verifyNever(() => placeBloc.add(any()));
        });
      }

      testWidgets('should close with true when a sheet came over the page', (
        tester,
      ) async {
        final saved = saveWaits();
        await open(tester);
        await fill(tester);
        await tapText(tester, _save, isBusy: true);
        final sheet = showModalBottomSheet<bool>(
          context: navigator.currentContext!,
          builder: (_) => const Text('sheet'),
        );
        await pumpBusy(tester);
        expect(find.text('sheet'), findsOneWidget);

        saved.complete(const ApiSuccess(null));
        await tester.pumpAndSettle();

        expect(results, [true]);
        expect(page(), findsNothing);
        expect(await sheet, isNull);
      });
    });

    group('account', () {
      Finder gate() => find.byKey(_gateKey, skipOffstage: false);

      /// The form is filled, then the account is [auth].
      Future<void> openAs(WidgetTester tester, AuthState auth) async {
        await open(tester);
        await fill(tester);
        when(() => authBloc.state).thenReturn(auth);
      }

      /// The sign in closes with [result], the account is [auth] then.
      Future<void> closeGate(
        WidgetTester tester, {
        required bool result,
        required AuthState auth,
      }) async {
        when(() => authBloc.state).thenReturn(auth);
        navigator.currentState!.pop(result);
        await tester.pumpAndSettle();
      }

      void expectClosedNotSaved() {
        expect(page(), findsNothing);
        expect(find.byKey(_openKey), findsOneWidget);
        expect(results, [null]);
        expectTexts([_saveFailed]);
        expect(find.text(_retry), findsNothing);
        expect(find.text(_leaveTitle), findsNothing);
        verifyNever(() => saveAddress(any()));
      }

      testWidgets('should save with no sign in when it is the one of the '
          'form', (tester) async {
        saveWaits();
        await openAs(tester, _signedIn);

        await tapText(tester, _save, isBusy: true);

        expect(gate(), findsNothing);
        expect(sentDrafts(), [_draft]);
      });

      for (final (name, auth) in const [
        ('is signed out', AuthGuest()),
        ('needs a phone', _needsPhone),
      ]) {
        testWidgets('should ask for the sign in and send nothing when it '
            '$name', (tester) async {
          await openAs(tester, auth);

          await tapText(tester, _save);

          expect(gate(), findsOneWidget);
          verifyNever(() => saveAddress(any()));
        });
      }

      testWidgets('should stay and send nothing when it is not known', (
        tester,
      ) async {
        await openAs(tester, const AuthUnknown());

        await tapText(tester, _save);

        expect(gate(), findsNothing);
        expectTexts([_save, _text]);
        verifyNever(() => saveAddress(any()));
      });

      testWidgets('should save when the same one signs in', (tester) async {
        await openAs(tester, const AuthGuest());
        await tapText(tester, _save);

        await closeGate(tester, result: true, auth: _signedIn);

        expect(sentDrafts(), [_draft]);
        expect(results, [true]);
      });

      testWidgets('should save when the phone step closes before the state '
          'says it is done', (tester) async {
        await openAs(tester, _needsPhone);
        await tapText(tester, _save);

        await closeGate(tester, result: true, auth: _needsPhone);

        expect(sentDrafts(), [_draft]);
      });

      for (final (name, result, auth) in const [
        ('sign in is closed', false, AuthGuest()),
        ('phone step is closed', false, _needsPhone),
        ('session is lost again', true, AuthGuest()),
      ]) {
        testWidgets('should stay with the text when the $name', (tester) async {
          await openAs(tester, const AuthGuest());
          await tapText(tester, _save);

          await closeGate(tester, result: result, auth: auth);

          expectTexts([_save, _market.name, _text]);
          expect(results, isEmpty);
          verifyNever(() => saveAddress(any()));
        });
      }

      testWidgets('should close not saved when another one signs in', (
        tester,
      ) async {
        await openAs(tester, const AuthGuest());
        await tapText(tester, _save);

        await closeGate(tester, result: true, auth: _otherSignedIn);

        expectClosedNotSaved();
      });

      testWidgets('should close not saved when another one is signed in', (
        tester,
      ) async {
        await openAs(tester, _otherSignedIn);

        await tapText(tester, _save);

        expect(gate(), findsNothing);
        expectClosedNotSaved();
      });

      testWidgets('should ask for the sign in when the retry is tapped', (
        tester,
      ) async {
        saveFails(const NetworkFailure());
        await openAs(tester, _signedIn);
        await tapText(tester, _save);
        when(() => authBloc.state).thenReturn(const AuthGuest());

        await tester.tap(find.text(_retry));
        await tester.pumpAndSettle();

        expect(gate(), findsOneWidget);
        expect(sentDrafts(), hasLength(1));
      });

      testWidgets('should ask for one sign in when the button is tapped '
          'twice', (tester) async {
        await openAs(tester, const AuthGuest());

        await tester.tap(find.text(_save));
        await tester.tap(find.text(_save));
        await tester.pumpAndSettle();

        expect(gate(), findsOneWidget);
      });

      testWidgets('should close only the form when the button is tapped twice '
          'and another one signs in', (tester) async {
        await openAs(tester, const AuthGuest());
        await tester.tap(find.text(_save));
        await tester.tap(find.text(_save));
        await tester.pumpAndSettle();

        await closeGate(tester, result: true, auth: _otherSignedIn);

        expect(tester.takeException(), isNull);
        expectClosedNotSaved();
      });

      testWidgets('should leave the keyboard closed when the sign in is '
          'closed', (tester) async {
        await openAs(tester, const AuthGuest());
        await tester.showKeyboard(description());
        await tester.pump();

        // Not a tap, which would be one outside the field.
        tester
            .widget<HikaButton>(find.widgetWithText(HikaButton, _save))
            .onPressed!();
        await tester.pumpAndSettle();
        await closeGate(tester, result: false, auth: const AuthGuest());

        expect(page(), findsOneWidget);
        expect(tester.testTextInput.hasAnyClients, isFalse);
      });

      testWidgets('should not fail when the page goes while the sign in is '
          'open', (tester) async {
        await openAs(tester, const AuthGuest());
        await tapText(tester, _save);
        when(() => authBloc.state).thenReturn(_signedIn);

        final signIn =
            router.routerDelegate.currentConfiguration.last
                as ImperativeRouteMatch;
        router.go('/');
        await tester.pumpAndSettle();
        expect(find.byType(AddressFormPage, skipOffstage: false), findsNothing);
        signIn.complete(true);
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(page(), findsNothing);
        verifyNever(() => saveAddress(any()));
      });
    });

    group('back', () {
      for (final (name, back) in [
        ('system back', systemBack),
        ('the arrow', arrow),
      ]) {
        group(name, () {
          testWidgets('should close when nothing changed', (tester) async {
            await open(tester);

            await back(tester);
            await tester.pumpAndSettle();

            expect(results, [null]);
            expect(find.text(_leaveTitle), findsNothing);
          });

          testWidgets('should close when an edit changed nothing', (
            tester,
          ) async {
            await open(tester, address: _address('a1', const HomeLabel()));

            await back(tester);
            await tester.pumpAndSettle();

            expect(results, [null]);
          });

          testWidgets('should ask when something changed', (tester) async {
            await open(tester);
            await type(tester, description(), 'بجوار');

            await back(tester);
            await tester.pumpAndSettle();

            expectTexts([_leaveTitle]);
            expect(results, isEmpty);
          });

          testWidgets('should do nothing when saving', (tester) async {
            // Not changed, so only the save keeps the page open.
            saveWaits();
            await open(tester, address: _address('a1', const HomeLabel()));
            await tapText(tester, _saveEdit, isBusy: true);

            await back(tester);
            await pumpBusy(tester);

            expect(page(), findsOneWidget);
            expect(find.text(_leaveTitle), findsNothing);
          });
        });
      }

      for (final (name, back) in [
        ('system back', systemBack),
        ('the arrow', arrow),
      ]) {
        group('$name while the save waits for the location', () {
          late Completer<ApiResult<LocationReading>> reading;

          Future<void> saveAndGoBack(WidgetTester tester) async {
            reading = phoneWaits();
            await open(tester);
            await fill(tester);
            await tapText(tester, _locate, isBusy: true);
            await tapText(tester, _save, isBusy: true);
            expectTexts([_saving]);
            await back(tester);
            await pumpBusy(tester);
          }

          testWidgets('should end the save only', (tester) async {
            await saveAndGoBack(tester);

            expectTexts([_save, _locating, _text]);
            expect(find.text(_saving), findsNothing);
            expect(find.text(_leaveTitle), findsNothing);
            expect(find.byType(SnackBar), findsNothing);
            verifyNever(() => saveAddress(any()));
          });

          testWidgets('should take changes again', (tester) async {
            const changed = 'بجوار مسجد النور';
            await saveAndGoBack(tester);

            await tester.tap(description());
            await tester.pump();
            tester.testTextInput.enterText(changed);
            await pumpBusy(tester);

            expectTexts([changed]);
          });

          testWidgets('should ask when back is used again', (tester) async {
            await saveAndGoBack(tester);

            await back(tester);
            await pumpBusy(tester);

            expectTexts([_leaveTitle]);
          });

          testWidgets('should save with the location when saved again', (
            tester,
          ) async {
            await saveAndGoBack(tester);

            await tapText(tester, _save, isBusy: true);
            reading.complete(const ApiSuccess(LocationFound(_nearMarket)));
            await tester.pumpAndSettle();

            expect(sentDrafts().single.location, _nearMarket);
            expect(results, [true]);
          });
        });
      }

      /// Changes the form, then goes back.
      Future<void> ask(WidgetTester tester) async {
        await tapText(tester, _home);
        await systemBack(tester);
        await tester.pumpAndSettle();
      }

      testWidgets('should stay with the same form when «متابعة الكتابة» is '
          'tapped', (tester) async {
        await open(tester);
        await type(tester, description(), _text);
        await ask(tester);

        await tester.tap(find.text(_stay));
        await tester.pumpAndSettle();

        expect(find.text(_leaveTitle), findsNothing);
        expectTexts([_text]);
        expect(results, isEmpty);
      });

      testWidgets(
        'should go on typing when «متابعة الكتابة» is tapped with the '
        'keyboard open',
        (tester) async {
          await open(tester);
          await type(tester, description(), _text);
          await systemBack(tester);
          await tester.pumpAndSettle();
          expect(tester.testTextInput.hasAnyClients, isFalse);

          await tester.tap(find.text(_stay));
          await tester.pumpAndSettle();

          expect(tester.testTextInput.hasAnyClients, isTrue);
        },
      );

      testWidgets('should close with nothing when «خروج» is tapped', (
        tester,
      ) async {
        await open(tester);
        await ask(tester);

        await tester.tap(find.text(_exit));
        await tester.pumpAndSettle();

        expect(results, [null]);
        expect(page(), findsNothing);
      });

      testWidgets('should stay when back is used on the question', (
        tester,
      ) async {
        await open(tester);
        await ask(tester);

        await systemBack(tester);
        await tester.pumpAndSettle();

        expect(find.text(_leaveTitle), findsNothing);
        expect(page(), findsOneWidget);
      });

      testWidgets('should ask once when back is used twice at once', (
        tester,
      ) async {
        await open(tester);
        await tapText(tester, _home);

        unawaited(tester.binding.handlePopRoute());
        unawaited(tester.binding.handlePopRoute());
        await tester.pumpAndSettle();

        expectTexts([_leaveTitle]);
      });

      testWidgets('should keep the question when the location and the '
          'addresses come under it', (tester) async {
        final reading = phoneWaits();
        await open(tester);
        await tapText(tester, _locate, isBusy: true);
        await tapText(tester, _home, isBusy: true);
        await systemBack(tester);
        await pumpBusy(tester);

        reading.complete(const ApiSuccess(LocationFound(_nearMarket)));
        addresses.add(
          ApiSuccess(
            AddressList(
              addresses: [_address('a1', const WorkLabel())],
              isFromServer: true,
            ),
          ),
        );
        await tester.pumpAndSettle();

        expectTexts([_leaveTitle, _located]);
        expect(find.text(_work), findsNothing);
      });
    });

    group('locked while saving', () {
      testWidgets('should ignore the form when it is tapped', (tester) async {
        saveWaits();
        await open(tester);
        await fill(tester);
        await tapText(tester, _save, isBusy: true);

        for (final finder in [
          find.text(_work),
          find.byType(HikaDropdownField),
          find.text(_locate),
          description(),
        ]) {
          await tester.tap(finder, warnIfMissed: false);
        }
        await pumpBusy(tester);

        expect(find.text(_areasTitle), findsNothing);
        expect(tester.testTextInput.hasAnyClients, isFalse);
        verifyNever(() => readLocation(any()));
      });

      testWidgets('should close the keyboard when the retry is tapped while '
          'typing', (tester) async {
        saveFails(const NetworkFailure());
        await open(tester);
        await fill(tester);
        await tapText(tester, _save);
        await tester.showKeyboard(description());
        await tester.pump();
        saveWaits();
        final retry = tester.widget<HikaLinkButton>(
          find.widgetWithText(HikaLinkButton, _retry),
        );

        // Not a tap, which would be one outside the field.
        retry.onPressed!();
        await pumpBusy(tester);

        expect(tester.testTextInput.hasAnyClients, isFalse);
      });

      testWidgets('should take changes again when the save failed', (
        tester,
      ) async {
        const changed = 'بجوار مسجد النور';
        saveFails(const ServerFailure());
        await open(tester);
        await fill(tester);
        await tapText(tester, _save);

        await type(tester, description(), changed);
        await tester.tap(find.text(_save));
        await tester.pumpAndSettle();

        expect(sentDrafts().last.description, changed);
      });

      testWidgets('should save once when the button is tapped again', (
        tester,
      ) async {
        saveWaits();
        await open(tester);
        await fill(tester);
        await tapText(tester, _save, isBusy: true);

        await tester.tap(find.text(_saving));
        await pumpBusy(tester);

        expect(sentDrafts(), hasLength(1));
      });
    });

    group('app in front again', () {
      Future<void> resume(WidgetTester tester) async {
        tester.binding
          ..handleAppLifecycleStateChanged(AppLifecycleState.inactive)
          ..handleAppLifecycleStateChanged(AppLifecycleState.resumed);
        await tester.pumpAndSettle();
      }

      testWidgets('should read the location once with no alert when the note '
          'asks for the settings', (tester) async {
        phoneAnswers(const LocationDeniedForever());
        await open(tester);
        await tapText(tester, _locate);
        phoneAnswers(const LocationFound(_nearMarket));

        await resume(tester);

        verify(() => readLocation((ask: false))).called(1);
        expectTexts([_located]);
      });

      testWidgets('should do nothing when the page is closed', (tester) async {
        phoneAnswers(const LocationDeniedForever());
        await open(tester);
        await tapText(tester, _locate);
        await systemBack(tester);
        await tester.pumpAndSettle();

        await resume(tester);

        expect(tester.takeException(), isNull);
      });
    });

    group('areas', () {
      Future<void> openNotListed(WidgetTester tester) async {
        await openAreas(tester);
        await tapText(tester, _notListed);
      }

      testWidgets('should offer the call and no pickup when the area is not '
          'there', (tester) async {
        await open(tester);

        await openNotListed(tester);

        expectTexts([_call]);
        expect(find.text(_pickup), findsNothing);
      });

      testWidgets('should call the restaurant when the call is chosen', (
        tester,
      ) async {
        when(() => launcher.dial(any()))
            .thenAnswer((_) async => const ApiSuccess(null));
        await open(tester);
        await openNotListed(tester);

        await tapText(tester, _call);

        verify(() => launcher.dial(_phone)).called(1);
        expect(page(), findsOneWidget);
      });

      testWidgets('should say it when the call did not open', (tester) async {
        when(() => launcher.dial(any()))
            .thenAnswer((_) async => const ApiFailure(LaunchFailure()));
        await open(tester);
        await openNotListed(tester);

        await tapText(tester, _call);

        expectTexts([_callFailed]);
      });

      testWidgets('should offer no call when the config has no phone', (
        tester,
      ) async {
        await open(tester, config: const AppConfigInitial());

        await openNotListed(tester);

        expect(find.text(_call), findsNothing);
      });

      testWidgets('should keep the area when the areas are closed', (
        tester,
      ) async {
        await open(tester);
        await pickArea(tester, _station.name);
        await openAreas(tester);

        await systemBack(tester);
        await tester.pumpAndSettle();

        expect(find.text(_areasTitle), findsNothing);
        expectTexts([_station.name]);
      });

      testWidgets('should leave the keyboard closed when a screen reader opens '
          'the areas from the description', (tester) async {
        await open(tester);
        await tester.showKeyboard(description());
        await tester.pump();

        // Not a tap, which would be one outside the description.
        tester
            .widget<HikaDropdownField>(find.byType(HikaDropdownField))
            .onTap!();
        await tester.pumpAndSettle();
        await systemBack(tester);
        await tester.pumpAndSettle();

        expect(find.text(_areasTitle), findsNothing);
        expect(tester.testTextInput.hasAnyClients, isFalse);
      });

      testWidgets('should not fail when the page goes while the areas are '
          'open', (tester) async {
        await open(tester);
        await openAreas(tester);

        navigator.currentState!.popUntil((route) => route.isFirst);
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(page(), findsNothing);
      });
    });

    group('keyboard', () {
      const keyboardTop = 340.0;

      /// The keyboard covers the last 300 of a 640 high screen.
      Future<void> openKeyboard(WidgetTester tester, Finder field) async {
        await tester.ensureVisible(field);
        await tester.pump();
        await tester.tap(field);
        tester.view.viewInsets = const FakeViewPadding(bottom: 300);
        await tester.pumpAndSettle();
      }

      testWidgets('should show the description while typing in it', (
        tester,
      ) async {
        await open(tester, size: const Size(360, 640));

        await openKeyboard(tester, description());

        expectOnScreen(tester, description(), bottom: keyboardTop);
      });

      testWidgets('should show the typed name while typing in it', (
        tester,
      ) async {
        await open(tester, size: const Size(360, 640));
        await tapText(tester, _other);

        await openKeyboard(tester, otherName());

        expectOnScreen(tester, otherName(), bottom: keyboardTop);
      });

      testWidgets('should cover the save button', (tester) async {
        await open(tester, size: const Size(360, 640));

        await openKeyboard(tester, description());

        expect(tester.getRect(find.text(_save)).top, greaterThan(keyboardTop));
      });

      testWidgets('should close when a name is tapped', (tester) async {
        await open(tester);
        await tester.showKeyboard(description());
        await tester.pump();

        await tester.tap(find.text(_home));
        await tester.pump();

        expect(tester.testTextInput.hasAnyClients, isFalse);
      });

      testWidgets('should stay when the other field is tapped', (tester) async {
        await open(tester);
        await tapText(tester, _other);
        await tester.showKeyboard(description());
        await tester.pump();

        await tester.tap(otherName());
        await tester.pump();

        expect(tester.testTextInput.hasAnyClients, isTrue);
      });

      testWidgets('should close when the form is scrolled', (tester) async {
        await open(tester, size: const Size(360, 400));
        await tester.ensureVisible(description());
        await tester.pump();
        await tester.showKeyboard(description());
        await tester.pump();

        // From inside the field, so it is not a tap outside.
        await tester.drag(description(), const Offset(0, 60));
        await tester.pump();

        expect(tester.testTextInput.hasAnyClients, isFalse);
      });
    });

    testWidgets('should be read from the location to the save button', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      await open(tester);

      final labels = [
        for (final node in tester.semantics.simulatedAccessibilityTraversal())
          node.label,
      ];
      final order = [
        for (final text in [
          _locate,
          _areaLabel,
          _descriptionLabel,
          _home,
          _save,
        ])
          labels.indexWhere((label) => label.startsWith(text)),
      ];

      expect(order, everyElement(isNonNegative), reason: '$labels');
      expect(order, [...order]..sort());
      semantics.dispose();
    });
  });
}
