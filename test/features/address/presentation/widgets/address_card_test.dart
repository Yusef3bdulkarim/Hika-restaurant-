import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/l10n/generated/app_localizations.dart';
import 'package:hika_app/core/theme/hika_colors.dart';
import 'package:hika_app/core/theme/hika_fonts.dart';
import 'package:hika_app/core/theme/hika_theme.dart';
import 'package:hika_app/core/utils/formatters.dart';
import 'package:hika_app/core/widgets/hika_badge.dart';
import 'package:hika_app/core/widgets/hika_icon.dart';
import 'package:hika_app/core/widgets/hika_icon_button.dart';
import 'package:hika_app/core/widgets/hika_pressable.dart';
import 'package:hika_app/core/widgets/skeleton.dart';
import 'package:hika_app/features/address/domain/entities/address.dart';
import 'package:hika_app/features/address/domain/entities/delivery_area.dart';
import 'package:hika_app/features/address/domain/entities/geo_location.dart';
import 'package:hika_app/features/address/presentation/bloc/addresses_bloc.dart';
import 'package:hika_app/features/address/presentation/bloc/delivery_place_bloc.dart';
import 'package:hika_app/features/address/presentation/widgets/address_card.dart';

const _areaName = 'المحطة';
const _description = 'بجوار البنك الزراعي';
const _longDescription =
    'بجوار مسجد النور والبوابة الخضراء خلف الجمعية الزراعية البيت الأبيض في '
    'آخر الشارع';
const _location = GeoLocation(lat: 30, lng: 31);

const _home = 'البيت';
const _work = 'العمل';
const _typed = 'بيت العائلة';
const _current = 'الحالي';
const _closed = 'التوصيل إلى هذه المنطقة غير متاح الآن';
const _addLocation = 'إضافة الموقع';
const _menu = 'قائمة';

PlaceArea _area({
  String name = _areaName,
  AreaFee fee = const FixedFee(amount: 25, minutes: 45),
  bool isOpen = true,
}) => AreaFound(
  DeliveryArea(
    id: 'station',
    name: name,
    group: AreaGroup.city,
    fee: fee,
    isOpen: isOpen,
    center: _location,
    limitKm: 1,
  ),
);

SavedAddress _saved({
  AddressLabel label = const HomeLabel(),
  String description = _description,
  GeoLocation? location = _location,
  PlaceArea? area,
}) => SavedAddress(
  address: Address(
    id: 'a1',
    label: label,
    areaId: 'station',
    description: description,
    location: location,
    createdAt: DateTime(2026, 12),
  ),
  area: area ?? _area(),
);

void main() {
  final l10n = lookupAppLocalizations(const Locale('ar'));
  const colors = HikaColors.light;
  final fee = l10n.cartPlaceFee(l10n.money(25));
  final minutes = l10n.addressMinutes(45);

  // The real font: the widths decide what stays on one line.
  setUpAll(() async {
    final loader = FontLoader(HikaFonts.readex);
    for (final weight in ['Regular', 'Medium', 'SemiBold', 'Bold']) {
      loader.addFont(rootBundle.load('assets/fonts/ReadexPro-$weight.ttf'));
    }
    await loader.load();
  });

  /// The name of every target that was tapped.
  late List<String> taps;
  setUp(() => taps = []);

  /// Pumps the card 328 wide, as on a 360 screen. One frame: the bars of a
  /// pending area never settle.
  Future<void> pump(
    WidgetTester tester,
    SavedAddress saved, {
    bool isCurrent = false,
    bool canAddLocation = true,
    double textScale = 1,
  }) => tester.pumpWidget(
    MaterialApp(
      theme: HikaTheme.light(),
      locale: const Locale('ar'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: MediaQuery(
        data: MediaQueryData(textScaler: TextScaler.linear(textScale)),
        child: Material(
          child: Align(
            alignment: Alignment.topCenter,
            child: SizedBox(
              width: 328,
              child: AddressCard(
                saved: saved,
                isCurrent: isCurrent,
                onTap: () => taps.add('card'),
                onAddLocation: canAddLocation
                    ? () => taps.add('location')
                    : null,
                trailing: HikaIconButton.bare(
                  icon: HikaIcons.more,
                  semanticLabel: _menu,
                  onPressed: () => taps.add('trailing'),
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );

  /// The card without its two buttons.
  final radio = find.byType(HikaPressable).first;
  final trailing = find.byType(HikaIconButton);
  final addLocation = find.ancestor(
    of: find.text(_addLocation),
    matching: find.byType(HikaPressable),
  );

  Finder iconOf(HikaIcons icon) =>
      find.byWidgetPredicate((w) => w is HikaIcon && w.icon == icon);

  BorderSide border(WidgetTester tester) {
    final box = tester.widget<DecoratedBox>(
      find.descendant(of: radio, matching: find.byType(DecoratedBox)).first,
    );
    return (box.decoration as BoxDecoration).border!.top;
  }

  double opacityOf(WidgetTester tester, Finder finder) => tester
      .widget<Opacity>(
        find.ancestor(of: finder, matching: find.byType(Opacity)),
      )
      .opacity;

  group('AddressLabelText', () {
    for (final (label, text) in const [
      (HomeLabel(), _home),
      (WorkLabel(), _work),
      (OtherLabel(_typed), _typed),
    ]) {
      test('should be «$text» when the label is ${label.runtimeType}', () {
        // Act & Assert
        expect(l10n.addressLabelText(label), text);
      });
    }
  });

  group('AddressCard', () {
    for (final (label, name, icon) in const [
      (HomeLabel(), _home, HikaIcons.addressHome),
      (WorkLabel(), _work, HikaIcons.work),
      (OtherLabel(_typed), _typed, HikaIcons.pin),
    ]) {
      testWidgets('should show «$name» with its icon when that is the name', (
        tester,
      ) async {
        // Act
        await pump(tester, _saved(label: label));

        // Assert
        expect(find.text(name), findsOneWidget);
        expect(iconOf(icon), findsOneWidget);
      });
    }

    testWidgets('should show the area and the description under the name', (
      tester,
    ) async {
      // Act
      await pump(tester, _saved());

      // Assert
      final name = tester.getRect(find.text(_home));
      final area = tester.getRect(find.text(_areaName));
      final description = tester.getRect(find.text(_description));
      expect(area.top, greaterThanOrEqualTo(name.bottom));
      expect(description.top, greaterThanOrEqualTo(area.bottom));
    });

    testWidgets('should have the badge, a red border and a tinted icon when '
        'it is the current address', (tester) async {
      // Act
      await pump(tester, _saved(), isCurrent: true);

      // Assert
      final icon = iconOf(HikaIcons.addressHome);
      expect(find.widgetWithText(HikaBadge, _current), findsOneWidget);
      expect(border(tester), BorderSide(color: colors.primary, width: 1.5));
      expect(tester.widget<HikaIcon>(icon).color, colors.primary);
    });

    testWidgets('should have no badge, a light border and a gray icon when it '
        'is not the current address', (tester) async {
      // Act
      await pump(tester, _saved());

      // Assert
      final icon = iconOf(HikaIcons.addressHome);
      expect(find.byType(HikaBadge), findsNothing);
      expect(border(tester), BorderSide(color: colors.border));
      expect(tester.widget<HikaIcon>(icon).color, colors.textSecondary);
    });

    testWidgets('should keep its content in place when it becomes the current '
        'address', (tester) async {
      // Arrange
      await pump(tester, _saved());
      final before = tester.getRect(find.text(_description));

      // Act
      await pump(tester, _saved(), isCurrent: true);

      // Assert
      expect(tester.getRect(find.text(_description)), before);
    });

    testWidgets('should show the fee and the time on one line when the fee is '
        'fixed', (tester) async {
      // Act
      await pump(tester, _saved());

      // Assert
      final feeRect = tester.getRect(find.text(fee));
      final timeRect = tester.getRect(find.text(minutes));
      expect(timeRect.top, feeRect.top);
      expect(timeRect.right, moreOrLessEquals(feeRect.left - 12));
    });

    testWidgets('should say the restaurant tells the fee and show no time '
        'when the fee is by phone', (tester) async {
      // Act
      await pump(
        tester,
        _saved(area: _area(fee: const FeeByPhone(minutes: 45))),
      );

      // Assert
      expect(
        find.text('رسوم التوصيل يحددها المطعم عند التواصل'),
        findsOneWidget,
      );
      expect(find.text(minutes), findsNothing);
    });

    for (final (state, area) in [
      ('is closed', _area(isOpen: false)),
      ('is gone', const AreaMissing()),
    ]) {
      testWidgets('should say it is closed with no fee and no time when the '
          'area $state', (tester) async {
        // Act
        await pump(tester, _saved(area: area));

        // Assert
        expect(find.text(_closed), findsOneWidget);
        expect(find.text(fee), findsNothing);
        expect(find.text(minutes), findsNothing);
      });

      testWidgets('should fade its icon and its text when the area $state', (
        tester,
      ) async {
        // Act
        await pump(tester, _saved(area: area));

        // Assert
        expect(opacityOf(tester, iconOf(HikaIcons.addressHome)), 0.5);
        expect(opacityOf(tester, find.text(_home)), 0.5);
        expect(opacityOf(tester, find.text(_description)), 0.5);
      });

      testWidgets('should not fade the closed line when the area $state', (
        tester,
      ) async {
        // Act
        await pump(tester, _saved(area: area));

        // Assert
        expect(
          find.ancestor(of: find.text(_closed), matching: find.byType(Opacity)),
          findsNothing,
        );
      });

      testWidgets('should do nothing on a tap when the area $state', (
        tester,
      ) async {
        // Arrange
        await pump(tester, _saved(area: area));

        // Act
        await tester.tap(find.text(_description));

        // Assert
        expect(taps, isEmpty);
      });

      testWidgets('should keep the badge and the red border when the area of '
          'the current address $state', (tester) async {
        // Act
        await pump(tester, _saved(area: area), isCurrent: true);

        // Assert
        expect(find.text(_current), findsOneWidget);
        expect(border(tester).color, colors.primary);
      });

      testWidgets('should still report the location button when the area '
          '$state', (tester) async {
        // Arrange
        await pump(tester, _saved(area: area, location: null));

        // Act
        await tester.tap(addLocation);

        // Assert
        expect(taps, ['location']);
      });
    }

    testWidgets('should not be faded when the area is open', (tester) async {
      // Act
      await pump(tester, _saved());

      // Assert
      expect(opacityOf(tester, find.text(_home)), 1);
    });

    testWidgets('should show bars for the area and the fee when the area is '
        'not known yet', (tester) async {
      // Act
      await pump(tester, _saved(area: const AreaPending()));

      // Assert
      expect(find.byType(SkeletonBox), findsNWidgets(2));
      expect(find.text(_home), findsOneWidget);
      expect(find.text(_description), findsOneWidget);
      expect(find.text(_closed), findsNothing);
    });

    testWidgets('should keep its height when the area comes', (tester) async {
      // Arrange
      await pump(tester, _saved(area: const AreaPending()));
      final before = tester.getSize(find.byType(AddressCard));

      // Act
      await pump(tester, _saved());

      // Assert
      expect(tester.getSize(find.byType(AddressCard)), before);
    });

    testWidgets('should report a tap when the area is not known yet', (
      tester,
    ) async {
      // Arrange
      await pump(tester, _saved(area: const AreaPending()));

      // Act
      await tester.tap(find.text(_home));

      // Assert
      expect(taps, ['card']);
    });

    testWidgets('should have the location button when there is no location', (
      tester,
    ) async {
      // Act
      await pump(tester, _saved(location: null));

      // Assert
      expect(find.text(_addLocation), findsOneWidget);
    });

    testWidgets('should have no location button when there is a location', (
      tester,
    ) async {
      // Act
      await pump(tester, _saved());

      // Assert
      expect(find.text(_addLocation), findsNothing);
    });

    testWidgets('should have no location button when it cannot be added here', (
      tester,
    ) async {
      // Act
      await pump(tester, _saved(location: null), canAddLocation: false);

      // Assert
      expect(find.text(_addLocation), findsNothing);
    });

    testWidgets('should report only the card when it is tapped right beside '
        'its buttons', (tester) async {
      // Arrange
      await pump(tester, _saved(location: null));
      final location = tester.getRect(addLocation);
      final menu = tester.getRect(trailing);

      // Act
      await tester.tapAt(location.centerLeft - const Offset(2, 0));
      await tester.tapAt(menu.bottomCenter + const Offset(0, 2));

      // Assert
      expect(taps, ['card', 'card']);
    });

    testWidgets('should report only the location when its button is tapped at '
        'its edges', (tester) async {
      // Arrange
      await pump(tester, _saved(location: null));
      final button = tester.getRect(addLocation);

      // Act
      await tester.tapAt(button.topCenter + const Offset(0, 1));
      await tester.tapAt(button.bottomCenter - const Offset(0, 1));

      // Assert
      expect(taps, ['location', 'location']);
    });

    testWidgets('should report only the trailing button when it is tapped at '
        'its edges', (tester) async {
      // Arrange
      await pump(tester, _saved(location: null));
      final button = tester.getRect(trailing);

      // Act
      await tester.tapAt(button.topCenter + const Offset(0, 1));
      await tester.tapAt(button.bottomCenter - const Offset(0, 1));

      // Assert
      expect(taps, ['trailing', 'trailing']);
    });

    testWidgets('should have buttons 48 high inside the card', (tester) async {
      // Act
      await pump(tester, _saved(location: null));

      // Assert
      final card = tester.getRect(radio);
      for (final button in [trailing, addLocation]) {
        final rect = tester.getRect(button);
        expect(rect.height, 48);
        expect(card.expandToInclude(rect), card);
      }
    });

    testWidgets('should have the location button under the fee', (
      tester,
    ) async {
      // Act
      await pump(tester, _saved(location: null));

      // Assert
      expect(
        tester.getRect(addLocation).top,
        tester.getRect(find.text(fee)).bottom,
      );
    });

    testWidgets('should cut the description on one line beside the trailing '
        'button when it is long', (tester) async {
      // Act
      await pump(tester, _saved(description: _longDescription));

      // Assert
      final description = find.text(_longDescription);
      expect(
        tester.renderObject<RenderParagraph>(description).didExceedMaxLines,
        isTrue,
      );
      expect(tester.getSize(description).height, 20);
      expect(
        tester.getRect(description).left,
        greaterThanOrEqualTo(tester.getRect(trailing).right),
      );
    });

    testWidgets('should read as one enabled radio with the whole description '
        'when the area is open', (tester) async {
      // Arrange
      final semantics = tester.ensureSemantics();

      // Act
      await pump(tester, _saved(description: _longDescription));

      // Assert
      expect(
        tester.getSemantics(radio),
        isSemantics(
          label: '$_home\n$_areaName\n$_longDescription\n$fee\n$minutes',
          isButton: true,
          hasCheckedState: true,
          isChecked: false,
          isInMutuallyExclusiveGroup: true,
          hasEnabledState: true,
          isEnabled: true,
          hasTapAction: true,
        ),
      );
      semantics.dispose();
    });

    testWidgets('should read as checked when it is the current address', (
      tester,
    ) async {
      // Arrange
      final semantics = tester.ensureSemantics();

      // Act
      await pump(tester, _saved(), isCurrent: true);

      // Assert
      expect(
        tester.getSemantics(radio),
        isSemantics(
          label: '$_home\n$_current\n$_areaName\n$_description\n$fee\n$minutes',
          hasCheckedState: true,
          isChecked: true,
        ),
      );
      semantics.dispose();
    });

    testWidgets('should read as checked and disabled when the area of the '
        'current address is closed', (tester) async {
      // Arrange
      final semantics = tester.ensureSemantics();

      // Act
      await pump(tester, _saved(area: _area(isOpen: false)), isCurrent: true);

      // Assert
      expect(
        tester.getSemantics(radio),
        isSemantics(
          label: '$_home\n$_current\n$_areaName\n$_description\n$_closed',
          hasCheckedState: true,
          isChecked: true,
          hasEnabledState: true,
          isEnabled: false,
          hasTapAction: false,
        ),
      );
      semantics.dispose();
    });

    testWidgets('should say it loads once when the area is not known yet', (
      tester,
    ) async {
      // Arrange
      final semantics = tester.ensureSemantics();

      // Act
      await pump(tester, _saved(area: const AreaPending()));

      // Assert
      expect(
        tester.getSemantics(radio),
        isSemantics(
          label: '$_home\n$_description\n${l10n.loadingLabel}',
          isEnabled: true,
        ),
      );
      semantics.dispose();
    });

    testWidgets('should read its buttons outside the radio, the location with '
        'the name of the address', (tester) async {
      // Arrange
      final semantics = tester.ensureSemantics();

      // Act
      await pump(tester, _saved(location: null));

      // Assert
      expect(tester.getSemantics(radio).childrenCount, 0);
      for (final (button, label) in [
        (addLocation, 'إضافة الموقع إلى البيت'),
        (trailing, _menu),
      ]) {
        expect(
          tester.getSemantics(button),
          isSemantics(label: label, isButton: true, hasTapAction: true),
        );
      }
      semantics.dispose();
    });

    for (final (state, area) in [
      (
        'has a fixed fee',
        _area(
          name: 'عزبة الحاج عبد الرحمن البحرية الجديدة',
          fee: const FixedFee(amount: 1250, minutes: 120),
        ),
      ),
      ('is by phone', _area(fee: const FeeByPhone(minutes: 45))),
      ('is closed', _area(isOpen: false)),
      ('is not known yet', const AreaPending()),
    ]) {
      testWidgets('should not overflow at font 1.3 when the name is long and '
          'the area $state', (tester) async {
        // Act
        await pump(
          tester,
          _saved(
            label: const OtherLabel('بيت العائلة القديم في البلد'),
            description: _longDescription,
            location: null,
            area: area,
          ),
          isCurrent: true,
          textScale: 1.3,
        );

        // Assert
        expect(tester.takeException(), isNull);
        expect(tester.getSize(addLocation).height, 48);
      });
    }
  });
}
