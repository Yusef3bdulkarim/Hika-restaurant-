import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/l10n/generated/app_localizations.dart';
import 'package:hika_app/core/presentation/view_status.dart';
import 'package:hika_app/core/theme/hika_theme.dart';
import 'package:hika_app/core/widgets/hika_badge.dart';
import 'package:hika_app/core/widgets/hika_button.dart';
import 'package:hika_app/core/widgets/hika_icon_button.dart';
import 'package:hika_app/features/address/domain/entities/address.dart';
import 'package:hika_app/features/address/domain/entities/delivery_area.dart';
import 'package:hika_app/features/address/domain/entities/delivery_place.dart';
import 'package:hika_app/features/address/domain/entities/geo_location.dart';
import 'package:hika_app/features/address/presentation/bloc/addresses_bloc.dart';
import 'package:hika_app/features/address/presentation/bloc/delivery_place_bloc.dart';
import 'package:hika_app/features/address/presentation/widgets/address_card.dart';
import 'package:hika_app/features/address/presentation/widgets/place_sheet.dart';
import 'package:hika_app/features/app_config/domain/entities/app_config.dart';
import 'package:hika_app/features/app_config/presentation/bloc/app_config_bloc.dart';
import 'package:mocktail/mocktail.dart';

import '../../../../helpers/mock_addresses_bloc.dart';
import '../../../../helpers/mock_app_config_bloc.dart';
import '../../../../helpers/mock_delivery_place_bloc.dart';

const _openText = 'فتح';
const _title = 'التوصيل إلى';
const _addNew = 'إضافة عنوان جديد';
const _areaOnly = 'اختيار المنطقة فقط';
const _limitPart = 'الحد الأقصى';
const _closedLine = 'التوصيل إلى هذه المنطقة غير متاح الآن';
const _byPhoneLine = 'رسوم التوصيل يحددها المطعم عند التواصل';
const _minutesPart = 'دقيقة';
const _addLocation = 'إضافة الموقع';

const _uid = 'u1';

DeliveryArea _area(
  String id, {
  bool isOpen = true,
  AreaFee fee = const FixedFee(amount: 25, minutes: 45),
}) => DeliveryArea(
  id: id,
  name: 'منطقة $id',
  group: AreaGroup.city,
  fee: fee,
  isOpen: isOpen,
  center: const GeoLocation(lat: 30, lng: 31),
  limitKm: 1,
);

// Each address has an area of its own.
Address _address(String id, AddressLabel label) => Address(
  id: id,
  label: label,
  areaId: 'area-$id',
  description: 'وصف $id',
  // None, so «إضافة الموقع» would show if the sheet asked for it.
  location: null,
  createdAt: DateTime.utc(2026, 12),
);

final _home = _address('home', const HomeLabel());
final _work = _address('work', const WorkLabel());
final _family = _address('family', const OtherLabel('بيت العائلة'));
final _sister = _address('sister', const OtherLabel('بيت أختي'));
final _grandpa = _address('grandpa', const OtherLabel('بيت جدي'));
final _three = [_home, _work, _family];
final _five = [..._three, _sister, _grandpa];

/// [areas] replaces the open area of an address, by its id.
AddressesState _list(
  List<Address> addresses, {
  Map<String, PlaceArea> areas = const {},
}) => AddressesState(
  uid: _uid,
  status: ViewStatus.success,
  addresses: [
    for (final address in addresses)
      SavedAddress(
        address: address,
        area: areas[address.id] ?? AreaFound(_area(address.areaId)),
      ),
  ],
);

AddressPlace _placeOf(Address address) =>
    AddressPlace(addressId: address.id, areaId: address.areaId);

DeliveryPlaceState _at(DeliveryPlace place) =>
    DeliveryPlaceState(uid: _uid, isReady: true, place: place);

AppConfigState _config({int? maxAddresses = 5}) => AppConfigLoaded(
  AppConfig(
    minSupportedVersion: '1.0.0',
    latestVersion: '1.0.0',
    isUnderMaintenance: false,
    maxAddresses: maxAddresses,
  ),
);

void main() {
  late MockAddressesBloc addressesBloc;
  late MockDeliveryPlaceBloc placeBloc;
  late StreamController<AddressesState> addressesChanges;
  late StreamController<DeliveryPlaceState> placeChanges;
  late StreamController<AppConfigState> configChanges;

  /// What each call of the sheet returned.
  late List<PlaceSheetResult?> results;

  setUpAll(() {
    registerFallbackValue(const AddressesRetried());
    registerFallbackValue(const DeliveryPlaceUserChanged(null));
  });

  setUp(() {
    addressesChanges = StreamController.broadcast();
    placeChanges = StreamController.broadcast();
    configChanges = StreamController.broadcast();
    results = [];
  });

  tearDown(() {
    unawaited(addressesChanges.close());
    unawaited(placeChanges.close());
    unawaited(configChanges.close());
  });

  /// Opens the sheet from a page pushed over another one, in a navigator of its
  /// own like a tab. A second pop would close that page.
  Future<void> open(
    WidgetTester tester, {
    required AddressesState addresses,
    DeliveryPlace place = const NoPlace(),
    AppConfigState? config,
    Size size = const Size(400, 900),
    double textScale = 1,
    double bottomInset = 0,
    bool offersAreaOnly = true,
    bool settles = true,
  }) async {
    final inset = FakeViewPadding(bottom: bottomInset);
    tester.view
      ..physicalSize = size
      ..devicePixelRatio = 1
      ..padding = inset
      ..viewPadding = inset;
    addTearDown(tester.view.reset);
    tester.platformDispatcher.textScaleFactorTestValue = textScale;
    addTearDown(tester.platformDispatcher.clearAllTestValues);

    addressesBloc = mockAddressesBloc(
      initial: addresses,
      changes: addressesChanges.stream,
    );
    placeBloc = mockDeliveryPlaceBloc(
      initial: _at(place),
      changes: placeChanges.stream,
    );
    final navigatorKey = GlobalKey<NavigatorState>();
    await tester.pumpWidget(
      MultiBlocProvider(
        providers: [
          BlocProvider<AddressesBloc>.value(value: addressesBloc),
          BlocProvider<DeliveryPlaceBloc>.value(value: placeBloc),
          BlocProvider<AppConfigBloc>.value(
            value: mockAppConfigBloc(
              initial: config ?? _config(),
              changes: configChanges.stream,
            ),
          ),
        ],
        child: MaterialApp(
          navigatorKey: navigatorKey,
          theme: HikaTheme.light(),
          locale: const Locale('ar'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const Scaffold(),
        ),
      ),
    );
    unawaited(
      navigatorKey.currentState!.push(
        MaterialPageRoute<void>(
          builder: (_) => Scaffold(
            body: Navigator(
              onGenerateRoute: (_) => MaterialPageRoute<void>(
                builder: (context) => Center(
                  child: TextButton(
                    onPressed: () async => results.add(
                      await showPlaceSheet(
                        context,
                        offersAreaOnly: offersAreaOnly,
                      ),
                    ),
                    child: const Text(_openText),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text(_openText));
    if (settles) {
      await tester.pumpAndSettle();
      return;
    }
    // The gray bars of a card never settle.
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
  }

  Finder cardOf(Address address) => find.byWidgetPredicate(
    (widget) => widget is AddressCard && widget.saved.address.id == address.id,
  );

  Finder inCard(Address address, Finder finder) =>
      find.descendant(of: cardOf(address), matching: finder);

  final addButton = find.widgetWithText(HikaButton, _addNew);
  final areaButton = find.widgetWithText(HikaButton, _areaOnly);
  final closeButton = find.byType(HikaIconButton);

  bool canAdd(WidgetTester tester) =>
      tester.widget<HikaButton>(addButton).onPressed != null;

  /// Emits [state] and shows it.
  Future<void> emit<S>(
    WidgetTester tester,
    StreamController<S> changes,
    S state,
  ) async {
    changes.add(state);
    await tester.pumpAndSettle();
  }

  /// The sheet is closed, and the page under it is still there.
  void expectOnPage() {
    expect(find.text(_title), findsNothing);
    expect(find.text(_openText).hitTestable(), findsOneWidget);
  }

  Matcher picked(Address address) => isA<PlaceAddressPicked>().having(
    (result) => result.place,
    'place',
    _placeOf(address),
  );

  group('showPlaceSheet cards', () {
    testWidgets(
      'should show the cards in the order of the list when it opens',
      (tester) async {
        // Act
        await open(tester, addresses: _list(_three));

        // Assert
        final cards = tester.widgetList<AddressCard>(find.byType(AddressCard));
        expect(cards.map((card) => card.saved.address), _three);
      },
    );

    testWidgets('should have 16 at the sides and 10 between the cards when it '
        'opens', (tester) async {
      // Act
      await open(tester, addresses: _list(_three));

      // Assert
      final first = tester.getRect(cardOf(_home));
      expect((first.left, first.right), (16, 400 - 16));
      expect(tester.getRect(cardOf(_work)).top - first.bottom, 10);
    });

    testWidgets('should have no menu and no «$_addLocation» when an address '
        'has no location', (tester) async {
      // Act
      await open(tester, addresses: _list(_three));

      // Assert
      final cards = tester.widgetList<AddressCard>(find.byType(AddressCard));
      expect(cards.map((card) => card.trailing), everyElement(isNull));
      expect(find.text(_addLocation), findsNothing);
    });

    testWidgets('should have the badge on the delivery place only when that is '
        'a saved address', (tester) async {
      // Act
      await open(tester, addresses: _list(_three), place: _placeOf(_work));

      // Assert
      expect(find.byType(HikaBadge), findsOneWidget);
      expect(inCard(_work, find.byType(HikaBadge)), findsOneWidget);
    });

    testWidgets('should have no badge when the delivery place is an area', (
      tester,
    ) async {
      // Act
      await open(
        tester,
        addresses: _list(_three),
        place: AreaPlace(_home.areaId),
      );

      // Assert
      expect(find.byType(HikaBadge), findsNothing);
    });

    testWidgets('should say it and stay open when the card of a closed area is '
        'tapped', (tester) async {
      // Arrange
      await open(
        tester,
        addresses: _list(
          _three,
          areas: {'family': AreaFound(_area('closed', isOpen: false))},
        ),
      );
      expect(inCard(_family, find.text(_closedLine)), findsOneWidget);

      // Act
      await tester.tap(cardOf(_family));
      await tester.pumpAndSettle();

      // Assert
      expect(find.text(_title), findsOneWidget);
      expect(results, isEmpty);
    });

    testWidgets('should say the fee is told by phone with no time when the '
        'area has no fee', (tester) async {
      // Act
      await open(
        tester,
        addresses: _list(
          _three,
          areas: {
            'family': AreaFound(
              _area('village', fee: const FeeByPhone(minutes: 60)),
            ),
          },
        ),
      );

      // Assert
      expect(inCard(_family, find.text(_byPhoneLine)), findsOneWidget);
      expect(inCard(_family, find.textContaining(_minutesPart)), findsNothing);
    });

    testWidgets('should be one named radio group for screen readers when it '
        'opens', (tester) async {
      // Act
      await open(tester, addresses: _list(_three), place: _placeOf(_home));

      // Assert
      final group = find.semantics.byPredicate(
        (node) => node.role == SemanticsRole.radioGroup,
      );
      expect(group, findsOne);
      expect(group.evaluate().single.label, _title);
    });
  });

  group('showPlaceSheet result', () {
    testWidgets('should close and give the address with its area when a card '
        'is tapped', (tester) async {
      // Arrange
      await open(tester, addresses: _list(_three), place: _placeOf(_home));

      // Act
      await tester.tap(cardOf(_work));
      await tester.pumpAndSettle();

      // Assert
      expect(results, [picked(_work)]);
      expectOnPage();
    });

    testWidgets('should give the address when its area is not known yet', (
      tester,
    ) async {
      // Arrange
      await open(
        tester,
        addresses: _list(_three, areas: {'work': const AreaPending()}),
        settles: false,
      );

      // Act
      await tester.tap(cardOf(_work));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));

      // Assert
      expect(results, [picked(_work)]);
    });

    testWidgets('should close and give nothing when the current card is '
        'tapped', (tester) async {
      // Arrange
      await open(tester, addresses: _list(_three), place: _placeOf(_home));

      // Act
      await tester.tap(cardOf(_home));
      await tester.pumpAndSettle();

      // Assert
      expect(results, [null]);
      expectOnPage();
    });

    testWidgets('should give PlaceAddNew when «$_addNew» is tapped', (
      tester,
    ) async {
      // Arrange
      await open(tester, addresses: _list(_three));

      // Act
      await tester.tap(addButton);
      await tester.pumpAndSettle();

      // Assert
      expect(results, [isA<PlaceAddNew>()]);
      expectOnPage();
    });

    testWidgets('should give PlaceAreaOnly when «$_areaOnly» is tapped', (
      tester,
    ) async {
      // Arrange
      await open(tester, addresses: _list(_three));

      // Act
      await tester.tap(areaButton);
      await tester.pumpAndSettle();

      // Assert
      expect(results, [isA<PlaceAreaOnly>()]);
      expectOnPage();
    });

    for (final (name, close) in <(String, Future<void> Function(WidgetTester))>[
      ('the close button is tapped', (tester) => tester.tap(closeButton)),
      (
        'it is dragged down',
        (tester) => tester.fling(find.text(_title), const Offset(0, 400), 2000),
      ),
      (
        'the page above it is tapped',
        (tester) => tester.tapAt(const Offset(200, 10)),
      ),
      ('back is pressed', (tester) => tester.binding.handlePopRoute()),
    ]) {
      testWidgets('should give nothing when $name', (tester) async {
        // Arrange
        await open(tester, addresses: _list(_three));

        // Act
        await close(tester);
        await tester.pumpAndSettle();

        // Assert
        expect(results, [null]);
        expectOnPage();
      });
    }

    for (final (name, first, second, result) in [
      ('a card is tapped twice', cardOf(_work), cardOf(_work), picked(_work)),
      ('two cards are tapped', cardOf(_work), cardOf(_family), picked(_work)),
      (
        'a card then «$_addNew» are tapped',
        cardOf(_work),
        addButton,
        picked(_work),
      ),
      (
        'a card then the close button are tapped',
        cardOf(_work),
        closeButton,
        picked(_work),
      ),
      ('the current card is tapped twice', cardOf(_home), cardOf(_home), null),
      ('«$_addNew» is tapped twice', addButton, addButton, isA<PlaceAddNew>()),
      (
        '«$_areaOnly» then «$_addNew» are tapped',
        areaButton,
        addButton,
        isA<PlaceAreaOnly>(),
      ),
    ]) {
      testWidgets('should give the first choice and keep the page when $name', (
        tester,
      ) async {
        // Arrange
        await open(tester, addresses: _list(_three), place: _placeOf(_home));

        // Act
        await tester.tap(first);
        // The navigator already blocks it.
        await tester.tap(second, warnIfMissed: false);
        await tester.pumpAndSettle();

        // Assert
        expect(results, [result]);
        expectOnPage();
      });
    }

    testWidgets('should keep the page when a second choice gets through before '
        'the next frame', (tester) async {
      // Arrange
      await open(tester, addresses: _list(_three));
      final card = tester.widget<AddressCard>(cardOf(_work));
      final add = tester.widget<HikaButton>(addButton);

      // Act
      card.onTap();
      add.onPressed!();
      await tester.pumpAndSettle();

      // Assert
      expect(results, [picked(_work)]);
      expectOnPage();
    });

    testWidgets('should send nothing to the blocs when a card is tapped', (
      tester,
    ) async {
      // Arrange
      await open(tester, addresses: _list(_three));

      // Act
      await tester.tap(cardOf(_work));
      await tester.pumpAndSettle();

      // Assert
      verifyNever(() => placeBloc.add(any()));
      verifyNever(() => addressesBloc.add(any()));
    });
  });

  group('showPlaceSheet limit', () {
    for (final (limit, addresses, text) in [
      (5, _five, 'الحد الأقصى 5 عناوين'),
      (2, [_home, _work], 'الحد الأقصى عنوانان'),
      (1, [_home], 'الحد الأقصى عنوان واحد'),
    ]) {
      testWidgets('should say «$text» over a disabled button when there are '
          '$limit of $limit', (tester) async {
        // Act
        await open(
          tester,
          addresses: _list(addresses),
          config: _config(maxAddresses: limit),
        );

        // Assert
        expect(
          tester.getRect(find.text(text)).bottom,
          lessThan(tester.getRect(addButton).top),
        );
        expect(canAdd(tester), isFalse);
      });
    }

    testWidgets('should have no text and an enabled button when there is room '
        'for one more', (tester) async {
      // Act
      await open(tester, addresses: _list([..._three, _sister]));

      // Assert
      expect(find.textContaining(_limitPart), findsNothing);
      expect(canAdd(tester), isTrue);
    });

    for (final (name, config) in [
      ('the config has no number', _config(maxAddresses: null)),
      ('there is no config yet', const AppConfigInitial()),
    ]) {
      testWidgets('should have no text and an enabled button when $name', (
        tester,
      ) async {
        // Act
        await open(tester, addresses: _list(_five), config: config);

        // Assert
        expect(find.textContaining(_limitPart), findsNothing);
        expect(canAdd(tester), isTrue);
      });
    }

    testWidgets('should still give PlaceAreaOnly when the limit is reached', (
      tester,
    ) async {
      // Arrange
      await open(tester, addresses: _list(_five));

      // Act
      await tester.tap(areaButton);
      await tester.pumpAndSettle();

      // Assert
      expect(results, [isA<PlaceAreaOnly>()]);
    });
  });

  group('showPlaceSheet without the area alone', () {
    testWidgets('should have «$_addNew» as the only button when the area alone '
        'is not offered', (tester) async {
      // Act
      await open(tester, addresses: _list(_three), offersAreaOnly: false);

      // Assert
      expect(find.byType(HikaButton), findsOneWidget);
      expect(addButton, findsOneWidget);
      expect(areaButton, findsNothing);
      expect(canAdd(tester), isTrue);
    });

    testWidgets('should have the disabled «$_addNew» as the only button when '
        'the area alone is not offered at the limit', (tester) async {
      // Act
      await open(tester, addresses: _list(_five), offersAreaOnly: false);

      // Assert
      expect(find.byType(HikaButton), findsOneWidget);
      expect(areaButton, findsNothing);
      expect(find.textContaining(_limitPart), findsOneWidget);
      expect(canAdd(tester), isFalse);
    });

    testWidgets('should keep «$_addNew» alone and no card when the area alone '
        'is not offered and no address is saved', (tester) async {
      // Act
      await open(tester, addresses: _list([]), offersAreaOnly: false);

      // Assert
      expect(find.byType(AddressCard), findsNothing);
      expect(find.byType(HikaButton), findsOneWidget);
      expect(areaButton, findsNothing);
    });
  });

  group('showPlaceSheet while open', () {
    testWidgets('should fade the card when its area closes', (tester) async {
      // Arrange
      await open(tester, addresses: _list(_three));
      expect(find.text(_closedLine), findsNothing);

      // Act
      await emit(
        tester,
        addressesChanges,
        _list(_three, areas: {'work': AreaFound(_area('work', isOpen: false))}),
      );

      // Assert
      expect(inCard(_work, find.text(_closedLine)), findsOneWidget);
    });

    testWidgets('should drop the card when its address goes', (tester) async {
      // Arrange
      await open(tester, addresses: _list(_three));

      // Act
      await emit(tester, addressesChanges, _list([_home, _family]));

      // Assert
      expect(cardOf(_work), findsNothing);
      expect(find.byType(AddressCard), findsNWidgets(2));
    });

    testWidgets('should move the badge when the delivery place changes', (
      tester,
    ) async {
      // Arrange
      await open(tester, addresses: _list(_three), place: _placeOf(_home));

      // Act
      await emit(tester, placeChanges, _at(_placeOf(_family)));

      // Assert
      expect(find.byType(HikaBadge), findsOneWidget);
      expect(inCard(_family, find.byType(HikaBadge)), findsOneWidget);
    });

    testWidgets('should enable «$_addNew» when one of 5 goes', (tester) async {
      // Arrange
      await open(tester, addresses: _list(_five));

      // Act
      await emit(tester, addressesChanges, _list(_three));

      // Assert
      expect(find.textContaining(_limitPart), findsNothing);
      expect(canAdd(tester), isTrue);
    });

    testWidgets('should follow the number of the config when it changes', (
      tester,
    ) async {
      // Arrange
      await open(tester, addresses: _list(_three));

      // Act
      await emit(tester, configChanges, _config(maxAddresses: 3));

      // Assert
      expect(find.text('الحد الأقصى 3 عناوين'), findsOneWidget);
      expect(canAdd(tester), isFalse);
    });

    for (final (name, state) in [
      (
        'the last address goes',
        const AddressesState(uid: _uid, status: ViewStatus.empty),
      ),
      ('the account ends', const AddressesState(status: ViewStatus.empty)),
    ]) {
      testWidgets('should keep the two buttons and no card when $name', (
        tester,
      ) async {
        // Arrange
        await open(tester, addresses: _list([_home]));

        // Act
        await emit(tester, addressesChanges, state);

        // Assert
        expect(find.byType(AddressCard), findsNothing);
        expect(addButton.hitTestable(), findsOneWidget);
        expect(areaButton.hitTestable(), findsOneWidget);
        expect(results, isEmpty);
      });
    }
  });

  group('showPlaceSheet layout', () {
    const small = Size(360, 640);

    testWidgets('should cover the whole screen when it opens from a tab', (
      tester,
    ) async {
      // Act
      await open(tester, addresses: _list(_three));

      // Assert
      final sheet = tester.element(find.text(_title));
      expect(
        Navigator.of(sheet),
        same(Navigator.of(sheet, rootNavigator: true)),
      );
    });

    testWidgets('should scroll the last card above the buttons when 5 cards '
        'are at 360 × 640 with 130 % text', (tester) async {
      // Arrange
      await open(tester, addresses: _list(_five), size: small, textScale: 1.3);
      final last = cardOf(_grandpa);
      final limit = tester.getRect(find.textContaining(_limitPart));
      expect(tester.getRect(last).bottom, greaterThan(limit.top));

      // Act
      await tester.drag(cardOf(_home), const Offset(0, -2000));
      await tester.pumpAndSettle();

      // Assert
      expect(tester.getRect(last).bottom, lessThan(limit.top));
      expect(tester.takeException(), isNull);
    });

    testWidgets('should keep both buttons over the bar of the phone when 5 '
        'cards are at 360 × 640 with 130 % text', (tester) async {
      // Act
      await open(
        tester,
        addresses: _list(_five),
        size: small,
        textScale: 1.3,
        bottomInset: 48,
      );

      // Assert
      expect(addButton.hitTestable(), findsOneWidget);
      expect(areaButton.hitTestable(), findsOneWidget);
      expect(tester.getRect(areaButton).bottom, lessThanOrEqualTo(640 - 48));
    });
  });
}
