import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/l10n/generated/app_localizations.dart';
import 'package:hika_app/core/theme/hika_colors.dart';
import 'package:hika_app/core/theme/hika_theme.dart';
import 'package:hika_app/core/widgets/hika_button.dart';
import 'package:hika_app/core/widgets/hika_icon.dart';
import 'package:hika_app/core/widgets/hika_link_button.dart';
import 'package:hika_app/core/widgets/inline_alert.dart';
import 'package:hika_app/core/widgets/section_title.dart';
import 'package:hika_app/core/widgets/skeleton.dart';
import 'package:hika_app/features/address/domain/entities/address.dart';
import 'package:hika_app/features/address/domain/entities/delivery_area.dart';
import 'package:hika_app/features/address/domain/entities/delivery_place.dart';
import 'package:hika_app/features/address/domain/entities/geo_location.dart';
import 'package:hika_app/features/address/presentation/bloc/delivery_place_bloc.dart';
import 'package:hika_app/features/checkout/domain/entities/checkout_options.dart';
import 'package:hika_app/features/checkout/presentation/widgets/checkout_address_part.dart';

const _areaName = 'منطقة ج';
const _longName = 'عزبة الحاج عبد الرحمن البحرية الجديدة بجوار الطريق';
const _description = 'بجوار مسجد النور والبوابة الخضراء';
const _longDescription =
    'خلف الجمعية الزراعية البيت الأبيض ذو البوابة الخضراء بجوار مسجد النور '
    'والصيدلية الكبيرة في آخر الشارع';
const _fixed = FixedFee(amount: 25, minutes: 45);
const _byPhone = FeeByPhone(minutes: 50);

const _title = 'العنوان';
const _add = 'إضافة عنوان التوصيل';
const _choose = 'اختيار عنوان التوصيل';
const _addHint = 'لتوصيل الطلب إلى المكان الصحيح';
const _missing = 'أضف عنوان التوصيل';
const _complete = 'إكمال العنوان';
const _change = 'تغيير';
const _changeLabel = 'تغيير عنوان التوصيل';
const _changeAddress = 'تغيير العنوان';
const _pickup = 'استلام من الفرع';
const _closed = 'توقف التوصيل إلى منطقة ج الآن';
const _removed = 'التوصيل إلى هذه المنطقة غير متاح الآن';
const _byPhoneNote =
    'رسوم التوصيل إلى منطقة ج يحددها المطعم عند التواصل والدفع نقدا فقط';
const _feeByPhone = 'رسوم التوصيل يحددها المطعم عند التواصل';

AreaFound _area({
  String name = _areaName,
  AreaFee fee = _fixed,
  bool isOpen = true,
}) => AreaFound(
  DeliveryArea(
    id: 'c',
    name: name,
    group: AreaGroup.city,
    fee: fee,
    isOpen: isOpen,
    center: const GeoLocation(lat: 30, lng: 31),
    limitKm: 1,
  ),
);

const _noPlace = DeliveryPlaceState(uid: 'u1', isReady: true);
const _notReady = DeliveryPlaceState(uid: 'u1');

DeliveryPlaceState _areaPlace(PlaceArea area) => DeliveryPlaceState(
  uid: 'u1',
  isReady: true,
  place: const AreaPlace('c'),
  area: area,
);

/// A null [label] is an address that is not here yet.
DeliveryPlaceState _addressPlace(
  AddressLabel? label, {
  PlaceArea? area,
  String description = _description,
}) => DeliveryPlaceState(
  uid: 'u1',
  isReady: true,
  place: const AddressPlace(addressId: 'a1', areaId: 'c'),
  address: label == null
      ? null
      : Address(
          id: 'a1',
          label: label,
          areaId: 'c',
          description: description,
          location: null,
          createdAt: DateTime(2026),
        ),
  area: area ?? _area(),
);

/// How many times each callback was called.
final class _Taps {
  int change = 0;
  int add = 0;
  int complete = 0;
  int pickup = 0;

  List<int> get all => [change, add, complete, pickup];
}

void main() {
  const colors = HikaColors.light;
  final nbsp = String.fromCharCode(0xA0);
  final fee = 'رسوم التوصيل 25$nbspج.م';

  /// Pumps the part on a [width] wide screen, in a scroll as in the page.
  Future<_Taps> pump(
    WidgetTester tester,
    DeliveryPlaceState state, {
    PlaceState? placeState,
    bool hasSavedAddresses = false,
    bool isMissing = false,
    double width = 360,
    double textScale = 1,
  }) async {
    final taps = _Taps();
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
                  child: CheckoutAddressPart(
                    state: state,
                    placeState: placeState,
                    hasSavedAddresses: hasSavedAddresses,
                    isMissing: isMissing,
                    onChange: () => taps.change++,
                    onAdd: () => taps.add++,
                    onComplete: () => taps.complete++,
                    onPickup: () => taps.pickup++,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    return taps;
  }

  /// Every text of the part, from the title down.
  List<String?> textsOf(WidgetTester tester) => [
    for (final text in tester.widgetList<Text>(find.byType(Text))) text.data,
  ];

  Finder iconOf(HikaIcons icon) =>
      find.byWidgetPredicate((w) => w is HikaIcon && w.icon == icon);

  /// The border of the card: the first decorated box under the title.
  BorderSide cardBorder(WidgetTester tester) {
    final boxes = tester.widgetList<DecoratedBox>(find.byType(DecoratedBox));
    final card = boxes.firstWhere(
      (box) => (box.decoration as BoxDecoration).border != null,
    );
    return (card.decoration as BoxDecoration).border!.top;
  }

  group('CheckoutAddressPart', () {
    group('full', () {
      testWidgets('should show the name, the area, the description and «تغيير» '
          'when an address is chosen', (tester) async {
        // Act
        await pump(tester, _addressPlace(const HomeLabel()));

        // Assert
        expect(textsOf(tester), [
          _title,
          'البيت',
          _areaName,
          _description,
          _change,
        ]);
        expect(find.byType(InlineAlert), findsNothing);
        expect(find.byType(HikaButton), findsNothing);
      });

      for (final (label, name, icon) in [
        (const HomeLabel(), 'البيت', HikaIcons.addressHome),
        (const WorkLabel(), 'العمل', HikaIcons.work),
        (const OtherLabel('بيت العائلة'), 'بيت العائلة', HikaIcons.pin),
      ]) {
        testWidgets('should show «$name» with its icon when the label is '
            '${label.runtimeType}', (tester) async {
          // Act
          await pump(tester, _addressPlace(label));

          // Assert
          expect(find.text(name), findsOneWidget);
          expect(iconOf(icon), findsOneWidget);
        });
      }

      testWidgets('should cut the description on one line and read it whole', (
        tester,
      ) async {
        // Arrange
        final semantics = tester.ensureSemantics();

        // Act
        await pump(
          tester,
          _addressPlace(const HomeLabel(), description: _longDescription),
        );

        // Assert
        final text = tester.widget<Text>(find.text(_longDescription));
        expect(text.maxLines, 1);
        expect(text.overflow, TextOverflow.ellipsis);
        expect(
          tester.getSemantics(find.text(_longDescription)),
          isSemantics(label: _longDescription),
        );
        expect(tester.takeException(), isNull);
        semantics.dispose();
      });

      testWidgets('should show the area name only when the address is not '
          'here yet', (tester) async {
        // Act
        await pump(tester, _addressPlace(null));

        // Assert
        expect(textsOf(tester), [_title, _areaName, _change]);
        expect(iconOf(HikaIcons.pin), findsOneWidget);
      });

      testWidgets('should read «تغيير» as «تغيير عنوان التوصيل»', (
        tester,
      ) async {
        // Arrange
        final semantics = tester.ensureSemantics();

        // Act
        await pump(tester, _addressPlace(const HomeLabel()));

        // Assert
        expect(
          tester.getSemantics(find.text(_change)),
          isSemantics(label: _changeLabel, isButton: true, hasTapAction: true),
        );
        semantics.dispose();
      });

      testWidgets('should call onChange once when «تغيير» is tapped', (
        tester,
      ) async {
        // Arrange
        final taps = await pump(tester, _addressPlace(const HomeLabel()));

        // Act
        await tester.tap(find.text(_change));

        // Assert
        expect(taps.all, [1, 0, 0, 0]);
      });

      testWidgets('should show a bar for the area while it is not known', (
        tester,
      ) async {
        // Act
        await pump(
          tester,
          _addressPlace(const HomeLabel(), area: const AreaPending()),
        );

        // Assert
        expect(textsOf(tester), [_title, 'البيت', _description, _change]);
        expect(find.byType(SkeletonBox), findsOneWidget);
      });

      testWidgets('should ignore the missing mark on an address', (
        tester,
      ) async {
        // Act
        await pump(tester, _addressPlace(const HomeLabel()), isMissing: true);

        // Assert
        expect(find.text(_missing), findsNothing);
        expect(cardBorder(tester), BorderSide(color: colors.border));
      });
    });

    group('firsttime', () {
      testWidgets('should show the add card when there is no place and no '
          'saved address', (tester) async {
        // Act
        await pump(tester, _noPlace);

        // Assert
        expect(textsOf(tester), [_title, _add, _addHint]);
        expect(iconOf(HikaIcons.pin), findsOneWidget);
        expect(iconOf(HikaIcons.seeAll), findsOneWidget);
        expect(cardBorder(tester), BorderSide(color: colors.border));
        expect(find.byType(InlineAlert), findsNothing);
      });

      testWidgets('should call onAdd once when the add card is tapped', (
        tester,
      ) async {
        // Arrange
        final taps = await pump(tester, _noPlace);

        // Act
        await tester.tap(find.text(_add));

        // Assert
        expect(taps.all, [0, 1, 0, 0]);
      });

      testWidgets('should say «اختيار عنوان التوصيل» when there are saved '
          'addresses but no place', (tester) async {
        // Act
        await pump(tester, _noPlace, hasSavedAddresses: true);

        // Assert
        expect(textsOf(tester), [_title, _choose, _addHint]);
      });

      testWidgets('should call onChange once when the choose card is tapped', (
        tester,
      ) async {
        // Arrange
        final taps = await pump(tester, _noPlace, hasSavedAddresses: true);

        // Act
        await tester.tap(find.text(_choose));

        // Assert
        expect(taps.all, [1, 0, 0, 0]);
      });

      testWidgets('should show bars when the place is not read yet', (
        tester,
      ) async {
        // Act
        await pump(tester, _notReady);

        // Assert
        expect(textsOf(tester), [_title]);
        expect(find.byType(SkeletonBox), findsNWidgets(2));
      });
    });

    group('areaonly', () {
      testWidgets('should show the area, its fee and «إكمال العنوان» when an '
          'area alone is chosen', (tester) async {
        // Act
        await pump(tester, _areaPlace(_area()));

        // Assert
        expect(textsOf(tester), [_title, _areaName, fee, _complete]);
        expect(find.widgetWithText(HikaButton, _complete), findsOneWidget);
        expect(find.byType(InlineAlert), findsNothing);
      });

      testWidgets('should say the restaurant tells the fee when the area is '
          'by phone', (tester) async {
        // Act
        await pump(tester, _areaPlace(_area(fee: _byPhone)));

        // Assert
        expect(textsOf(tester), [_title, _areaName, _feeByPhone, _complete]);
        expect(find.byType(InlineAlert), findsNothing);
      });

      testWidgets('should call onComplete once when «إكمال العنوان» is '
          'tapped', (tester) async {
        // Arrange
        final taps = await pump(tester, _areaPlace(_area()));

        // Act
        await tester.tap(find.text(_complete));

        // Assert
        expect(taps.all, [0, 0, 1, 0]);
      });

      testWidgets('should show bars and no button while the area is not '
          'known', (tester) async {
        // Act
        await pump(tester, _areaPlace(const AreaPending()));

        // Assert
        expect(textsOf(tester), [_title]);
        expect(find.byType(SkeletonBox), findsNWidgets(2));
        expect(find.byType(HikaButton), findsNothing);
      });
    });

    group('missing', () {
      testWidgets('should have a red border and the line, announced, under '
          'the add card', (tester) async {
        // Arrange
        final semantics = tester.ensureSemantics();

        // Act
        await pump(tester, _noPlace, isMissing: true);

        // Assert
        expect(textsOf(tester), [_title, _add, _addHint, _missing]);
        expect(
          cardBorder(tester),
          BorderSide(color: colors.errorFg, width: 1.5),
        );
        expect(
          tester.getSemantics(find.text(_missing)),
          isSemantics(label: _missing, isLiveRegion: true),
        );
        semantics.dispose();
      });

      testWidgets('should have a red border and the line under the area '
          'card', (tester) async {
        // Act
        await pump(tester, _areaPlace(_area()), isMissing: true);

        // Assert
        expect(textsOf(tester), [_title, _areaName, fee, _complete, _missing]);
        expect(
          cardBorder(tester),
          BorderSide(color: colors.errorFg, width: 1.5),
        );
      });

      testWidgets('should show no line and a light border when nothing is '
          'missing', (tester) async {
        // Act
        await pump(tester, _areaPlace(_area()));

        // Assert
        expect(find.text(_missing), findsNothing);
        expect(cardBorder(tester), BorderSide(color: colors.border));
      });
    });

    group('outrange', () {
      testWidgets('should show the note with the area name under the address '
          'when its fee is by phone', (tester) async {
        // Act
        await pump(
          tester,
          _addressPlace(
            const OtherLabel('بيت العائلة'),
            area: _area(fee: _byPhone),
          ),
        );

        // Assert
        expect(textsOf(tester), [
          _title,
          'بيت العائلة',
          _areaName,
          _description,
          _change,
          _byPhoneNote,
        ]);
        final alert = tester.widget<InlineAlert>(find.byType(InlineAlert));
        expect(alert.tone, InlineAlertTone.neutral);
        expect(alert.actionLabel, isNull);
        final card = tester.getRect(find.text(_change));
        final note = tester.getRect(find.text(_byPhoneNote));
        expect(note.top, greaterThan(card.bottom));
      });

      testWidgets('should show the note when the server says by phone', (
        tester,
      ) async {
        // Act
        await pump(
          tester,
          _addressPlace(const HomeLabel()),
          placeState: PlaceState.byPhone,
        );

        // Assert
        expect(find.text(_byPhoneNote), findsOneWidget);
      });

      testWidgets('should show no note when the fee is fixed', (tester) async {
        // Act
        await pump(
          tester,
          _addressPlace(const HomeLabel()),
          placeState: PlaceState.ok,
        );

        // Assert
        expect(find.byType(InlineAlert), findsNothing);
      });
    });

    group('carea', () {
      for (final (kind, state, placeState) in [
        (
          'the area is closed',
          _addressPlace(const HomeLabel(), area: _area(isOpen: false)),
          null,
        ),
        (
          'the server says closed',
          _addressPlace(const HomeLabel()),
          PlaceState.closed,
        ),
      ]) {
        testWidgets('should show the alert with its two actions over the '
            'card, which stays, when $kind', (tester) async {
          // Act
          await pump(tester, state, placeState: placeState);

          // Assert
          expect(textsOf(tester), [
            _title,
            _closed,
            _changeAddress,
            _pickup,
            'البيت',
            _areaName,
            _description,
            _change,
          ]);
          final alert = tester.widget<InlineAlert>(find.byType(InlineAlert));
          expect(alert.tone, InlineAlertTone.warning);
          final alertRect = tester.getRect(find.byType(InlineAlert));
          final card = tester.getRect(find.text('البيت'));
          expect(card.top, greaterThan(alertRect.bottom));
        });
      }

      for (final (kind, state, placeState) in [
        (
          'the area is gone',
          _addressPlace(const HomeLabel(), area: const AreaMissing()),
          null,
        ),
        (
          'the server says missing',
          _addressPlace(const HomeLabel()),
          PlaceState.missing,
        ),
      ]) {
        testWidgets('should say the area is not available, with no name, '
            'when $kind', (tester) async {
          // Act
          await pump(tester, state, placeState: placeState);

          // Assert
          expect(textsOf(tester), [
            _title,
            _removed,
            _changeAddress,
            _pickup,
            'البيت',
            _description,
            _change,
          ]);
        });
      }

      testWidgets('should show the alert over the area card when the area '
          'alone is closed', (tester) async {
        // Act
        await pump(tester, _areaPlace(_area(isOpen: false)));

        // Assert
        expect(textsOf(tester), [
          _title,
          _closed,
          _changeAddress,
          _pickup,
          _areaName,
          fee,
          _complete,
        ]);
      });

      testWidgets('should show the alert over the add card when the area '
          'alone is gone', (tester) async {
        // Act
        await pump(tester, _areaPlace(const AreaMissing()));

        // Assert
        expect(textsOf(tester), [
          _title,
          _removed,
          _changeAddress,
          _pickup,
          _add,
          _addHint,
        ]);
      });

      testWidgets('should show no note when a by phone area is closed', (
        tester,
      ) async {
        // Act
        await pump(
          tester,
          _addressPlace(
            const HomeLabel(),
            area: _area(fee: _byPhone, isOpen: false),
          ),
        );

        // Assert
        expect(find.text(_byPhoneNote), findsNothing);
        expect(find.byType(InlineAlert), findsOneWidget);
      });

      testWidgets('should call onChange once when «تغيير العنوان» is tapped', (
        tester,
      ) async {
        // Arrange
        final taps = await pump(
          tester,
          _addressPlace(const HomeLabel(), area: _area(isOpen: false)),
        );

        // Act
        await tester.tap(find.widgetWithText(HikaLinkButton, _changeAddress));

        // Assert
        expect(taps.all, [1, 0, 0, 0]);
      });

      testWidgets('should call onPickup once when «استلام من الفرع» is '
          'tapped', (tester) async {
        // Arrange
        final taps = await pump(
          tester,
          _addressPlace(const HomeLabel(), area: _area(isOpen: false)),
        );

        // Act
        await tester.tap(find.widgetWithText(HikaLinkButton, _pickup));

        // Assert
        expect(taps.all, [0, 0, 0, 1]);
      });
    });

    testWidgets('should have the section title «العنوان»', (tester) async {
      // Act
      await pump(tester, _noPlace);

      // Assert
      expect(find.widgetWithText(SectionTitle, _title), findsOneWidget);
    });

    for (final (kind, state, isMissing) in [
      (
        'a long address by phone',
        _addressPlace(
          const OtherLabel(_longName),
          area: _area(name: _longName, fee: _byPhone),
          description: _longDescription,
        ),
        false,
      ),
      (
        'a closed address',
        _addressPlace(
          const OtherLabel(_longName),
          area: _area(name: _longName, isOpen: false),
        ),
        false,
      ),
      ('an area alone, missing', _areaPlace(_area(name: _longName)), true),
      ('no place, missing', _noPlace, true),
    ]) {
      testWidgets(
        'should not overflow at font 1.3 on 360 when it shows $kind',
        (tester) async {
          // Act
          await pump(tester, state, isMissing: isMissing, textScale: 1.3);

          // Assert
          expect(tester.takeException(), isNull);
        },
      );
    }
  });
}
