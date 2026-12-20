import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/l10n/generated/app_localizations.dart';
import 'package:hika_app/core/theme/hika_theme.dart';
import 'package:hika_app/core/widgets/hika_icon.dart';
import 'package:hika_app/core/widgets/hika_pressable.dart';
import 'package:hika_app/core/widgets/skeleton.dart';
import 'package:hika_app/features/address/domain/entities/address.dart';
import 'package:hika_app/features/address/domain/entities/delivery_area.dart';
import 'package:hika_app/features/address/domain/entities/delivery_place.dart';
import 'package:hika_app/features/address/domain/entities/geo_location.dart';
import 'package:hika_app/features/address/presentation/bloc/delivery_place_bloc.dart';
import 'package:hika_app/features/cart/presentation/widgets/cart_place_row.dart';

const _areaName = 'المحطة';
const _longName = 'عزبة الحاج عبد الرحمن البحرية الجديدة بجوار الطريق';
const _fixed = FixedFee(amount: 25, minutes: 45);
const _byPhone = FeeByPhone(minutes: 50);

AreaFound _area({
  String name = _areaName,
  AreaFee fee = _fixed,
  bool isOpen = true,
}) => AreaFound(
  DeliveryArea(
    id: 'station',
    name: name,
    group: AreaGroup.city,
    fee: fee,
    isOpen: isOpen,
    center: const GeoLocation(lat: 30, lng: 31),
    limitKm: 1,
  ),
);

const _noPlace = DeliveryPlaceState(uid: 'u1', isReady: true);

DeliveryPlaceState _areaPlace(PlaceArea area) => DeliveryPlaceState(
  uid: 'u1',
  isReady: true,
  place: const AreaPlace('station'),
  area: area,
);

/// A null [label] is an address that is not here yet.
DeliveryPlaceState _addressPlace(AddressLabel? label, {PlaceArea? area}) =>
    DeliveryPlaceState(
      uid: 'u1',
      isReady: true,
      place: const AddressPlace(addressId: 'a1', areaId: 'station'),
      address: label == null
          ? null
          : Address(
              id: 'a1',
              label: label,
              // Behind the place, as right after an edit.
              areaId: 'old',
              description: 'شارع المحطة بجوار الصيدلية',
              location: null,
              createdAt: DateTime(2026),
            ),
      area: area ?? _area(),
    );

void main() {
  final nbsp = String.fromCharCode(0xA0);
  final fee = 'رسوم التوصيل 25$nbspج.م';

  /// Pumps the row in a scroll, as in the cart, 328 wide for a 360 screen. The
  /// test font is wider than the real one: give it more [width] to keep the
  /// texts on one line. The returned function counts the taps.
  Future<int Function()> pump(
    WidgetTester tester,
    DeliveryPlaceState state, {
    double width = 328,
    double textScale = 1,
  }) async {
    var taps = 0;
    await tester.pumpWidget(
      MaterialApp(
        theme: HikaTheme.light(),
        locale: const Locale('ar'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: MediaQuery(
          data: MediaQueryData(textScaler: TextScaler.linear(textScale)),
          child: Material(
            child: SingleChildScrollView(
              child: Center(
                child: SizedBox(
                  width: width,
                  child: CartPlaceRow(state: state, onTap: () => taps++),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    return () => taps;
  }

  /// Every text of the row, from the title to the button.
  List<String?> textsOf(WidgetTester tester) => [
    for (final text in tester.widgetList<Text>(find.byType(Text))) text.data,
  ];

  group('CartPlaceRow', () {
    for (final (kind, state) in [
      ('no place is chosen', _noPlace),
      ('the area is gone', _areaPlace(const AreaMissing())),
      ('the area is closed', _areaPlace(_area(isOpen: false))),
      (
        'the area of the address is closed',
        _addressPlace(const HomeLabel(), area: _area(isOpen: false)),
      ),
    ]) {
      testWidgets('should ask to choose an area when $kind', (tester) async {
        // Act
        await pump(tester, state);

        // Assert
        expect(textsOf(tester), [
          'اختيار منطقة التوصيل',
          'لحساب رسوم التوصيل',
          'اختيار',
        ]);
      });
    }

    testWidgets('should show the area and its fee when an area alone is '
        'chosen', (tester) async {
      // Act
      await pump(tester, _areaPlace(_area()));

      // Assert
      expect(textsOf(tester), ['التوصيل إلى المحطة', fee, 'تغيير']);
    });

    testWidgets('should say the restaurant tells the fee when it is by phone', (
      tester,
    ) async {
      // Act
      await pump(tester, _areaPlace(_area(fee: _byPhone)));

      // Assert
      expect(textsOf(tester), [
        'التوصيل إلى المحطة',
        'رسوم التوصيل يحددها المطعم عند التواصل',
        'تغيير',
      ]);
    });

    for (final (kind, label, title) in const [
      ('home', HomeLabel(), 'التوصيل إلى البيت'),
      ('work', WorkLabel(), 'التوصيل إلى العمل'),
      ('typed', OtherLabel('بيت جدي'), 'التوصيل إلى بيت جدي'),
    ]) {
      testWidgets('should show the address name, then the area and the fee '
          'apart when the name is $kind', (tester) async {
        // Act
        await pump(tester, _addressPlace(label));

        // Assert
        expect(textsOf(tester), [title, _areaName, fee, 'تغيير']);
      });
    }

    testWidgets('should show the area name when the address is not here yet', (
      tester,
    ) async {
      // Act
      await pump(tester, _addressPlace(null));

      // Assert
      expect(textsOf(tester), ['التوصيل إلى المحطة', fee, 'تغيير']);
    });

    testWidgets('should put the area and the fee on one line under the title '
        'when they fit', (tester) async {
      // Act
      await pump(tester, _addressPlace(const HomeLabel()), width: 600);

      // Assert
      final title = tester.getRect(find.text('التوصيل إلى البيت'));
      final area = tester.getRect(find.text(_areaName));
      final feeRect = tester.getRect(find.text(fee));
      expect(area.top, title.bottom);
      expect(area.right, title.right);
      expect(feeRect.top, area.top);
      expect(area.left - feeRect.right, 10);
    });

    for (final (kind, state) in [
      ('the stored place is not read yet', const DeliveryPlaceState()),
      ('the area is not here yet', _areaPlace(const AreaPending())),
      (
        'the area of the address is not here yet',
        _addressPlace(const HomeLabel(), area: const AreaPending()),
      ),
    ]) {
      testWidgets('should show two bars and the button when $kind', (
        tester,
      ) async {
        // Act
        await pump(tester, state);

        // Assert
        expect(find.byType(SkeletonBox), findsNWidgets(2));
        expect(textsOf(tester), ['تغيير']);
      });
    }

    testWidgets('should start both bars next to the icon when the area is not '
        'here yet', (tester) async {
      // Act
      await pump(tester, _areaPlace(const AreaPending()));

      // Assert
      final bars = find.byType(SkeletonBox);
      final start = tester.getRect(find.byType(HikaIcon)).left - 9 - 12;
      expect(tester.getRect(bars.first).right, start);
      expect(tester.getRect(bars.last).right, start);
    });

    testWidgets('should keep its height when the area arrives', (tester) async {
      // Arrange
      await pump(tester, _areaPlace(const AreaPending()), width: 600);
      final before = tester.getSize(find.byType(CartPlaceRow)).height;

      // Act
      await pump(tester, _areaPlace(_area()), width: 600);

      // Assert
      expect(tester.getSize(find.byType(CartPlaceRow)).height, before);
    });

    for (final (kind, state) in [
      ('no place is chosen', _noPlace),
      ('an area is chosen', _areaPlace(_area())),
      ('the area is not here yet', _areaPlace(const AreaPending())),
    ]) {
      testWidgets('should report one tap when the card is tapped and $kind', (
        tester,
      ) async {
        // Arrange
        final taps = await pump(tester, state);

        // Act
        await tester.tap(find.byType(HikaIcon));

        // Assert
        expect(taps(), 1);
      });

      testWidgets('should report one tap when the button is tapped and $kind', (
        tester,
      ) async {
        // Arrange
        final taps = await pump(tester, state);

        // Act
        await tester.tap(find.byType(Text).last);

        // Assert
        expect(taps(), 1);
      });
    }

    for (final (kind, state, label) in [
      (
        'no place is chosen',
        _noPlace,
        'اختيار منطقة التوصيل\nلحساب رسوم التوصيل\nاختيار',
      ),
      (
        'an address is chosen',
        _addressPlace(const HomeLabel()),
        'التوصيل إلى البيت\n$_areaName\n$fee\nتغيير',
      ),
      (
        'the area is not here yet',
        _areaPlace(const AreaPending()),
        'تغيير\nجار التحميل',
      ),
    ]) {
      testWidgets('should read as one button with the whole text when $kind', (
        tester,
      ) async {
        // Arrange
        final semantics = tester.ensureSemantics();

        // Act
        await pump(tester, state);

        // Assert
        final node = tester.getSemantics(find.byType(HikaPressable));
        expect(
          node,
          isSemantics(label: label, isButton: true, hasTapAction: true),
        );
        expect(node.mergeAllDescendantsIntoThisNode, isTrue);
        semantics.dispose();
      });
    }

    for (final (kind, state) in [
      (
        'an address with a fixed fee',
        _addressPlace(
          const OtherLabel(_longName),
          area: _area(
            name: _longName,
            fee: const FixedFee(amount: 1250, minutes: 120),
          ),
        ),
      ),
      ('an area by phone', _areaPlace(_area(name: _longName, fee: _byPhone))),
      ('no place', _noPlace),
    ]) {
      testWidgets('should not overflow at font 1.3 when it shows $kind', (
        tester,
      ) async {
        // Act
        await pump(tester, state, textScale: 1.3);

        // Assert
        expect(tester.takeException(), isNull);
      });
    }
  });
}
