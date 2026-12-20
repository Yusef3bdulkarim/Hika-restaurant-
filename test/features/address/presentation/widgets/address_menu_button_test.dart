import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/l10n/generated/app_localizations.dart';
import 'package:hika_app/core/theme/hika_colors.dart';
import 'package:hika_app/core/theme/hika_radii.dart';
import 'package:hika_app/core/theme/hika_theme.dart';
import 'package:hika_app/core/widgets/hika_icon.dart';
import 'package:hika_app/features/address/domain/entities/address.dart';
import 'package:hika_app/features/address/domain/entities/delivery_area.dart';
import 'package:hika_app/features/address/domain/entities/geo_location.dart';
import 'package:hika_app/features/address/presentation/bloc/addresses_bloc.dart';
import 'package:hika_app/features/address/presentation/bloc/delivery_place_bloc.dart';
import 'package:hika_app/features/address/presentation/widgets/address_card.dart';
import 'package:hika_app/features/address/presentation/widgets/address_menu_button.dart';

const _edit = 'تعديل';
const _delete = 'حذف';
const _homeOptions = 'خيارات البيت';
const _typedOptions = 'خيارات بيت العائلة';

const _home = HomeLabel();
const _work = WorkLabel();
const _typed = OtherLabel('بيت العائلة');

const _screen = Size(360, 640);

/// What Flutter keeps between a menu and the sides of the screen.
const _screenMargin = 8.0;

SavedAddress _saved(AddressLabel label) => SavedAddress(
  address: Address(
    id: '$label',
    label: label,
    areaId: 'station',
    description: 'بجوار البنك الزراعي',
    location: const GeoLocation(lat: 30, lng: 31),
    createdAt: DateTime(2026, 12),
  ),
  area: const AreaFound(
    DeliveryArea(
      id: 'station',
      name: 'المحطة',
      group: AreaGroup.city,
      fee: FixedFee(amount: 25, minutes: 45),
      isOpen: true,
      center: GeoLocation(lat: 30, lng: 31),
      limitKm: 1,
    ),
  ),
);

void main() {
  const colors = HikaColors.light;

  /// What was called, e.g. `edit HomeLabel`.
  late List<String> calls;

  /// The cards on the page. A card leaves when its label leaves the list.
  late ValueNotifier<List<AddressLabel>> labels;

  setUp(() {
    calls = [];
    labels = ValueNotifier(const [_home, _work, _typed]);
    addTearDown(labels.dispose);
  });

  /// Pumps the cards with their menu buttons on a 360 × 640 screen.
  Future<void> pump(
    WidgetTester tester, {
    Alignment alignment = Alignment.topCenter,
    double textScale = 1,
    bool reduceMotion = false,
  }) {
    tester.view
      ..physicalSize = _screen
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    return tester.pumpWidget(
      MaterialApp(
        theme: HikaTheme.light(),
        locale: const Locale('ar'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(
            textScaler: TextScaler.linear(textScale),
            disableAnimations: reduceMotion,
          ),
          child: child!,
        ),
        home: Scaffold(
          body: Align(
            alignment: alignment,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: ValueListenableBuilder(
                valueListenable: labels,
                builder: (context, labels, _) => Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    for (final label in labels)
                      AddressCard(
                        key: ValueKey(label),
                        saved: _saved(label),
                        isCurrent: false,
                        onTap: () => calls.add('card'),
                        trailing: AddressMenuButton(
                          label: label,
                          onEdit: () => calls.add('edit ${label.runtimeType}'),
                          onDelete: () =>
                              calls.add('delete ${label.runtimeType}'),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Finder buttonOf(AddressLabel label) => find.byWidgetPredicate(
    (widget) => widget is AddressMenuButton && widget.label == label,
  );

  Finder row(String text) => find.ancestor(
    of: find.text(text),
    matching: find.byWidgetPredicate((widget) => widget is PopupMenuItem),
  );

  /// The box of the open menu.
  final menu = find
      .ancestor(of: find.text(_edit), matching: find.byType(Material))
      .first;

  Future<void> open(WidgetTester tester, AddressLabel label) async {
    await tester.tap(buttonOf(label));
    await tester.pumpAndSettle();
  }

  group('AddressMenuButton', () {
    testWidgets('should open «تعديل» over «حذف» when it is tapped', (
      tester,
    ) async {
      // Arrange
      await pump(tester);

      // Act
      await open(tester, _home);

      // Assert
      expect(
        tester.getRect(row(_delete)).top,
        tester.getRect(row(_edit)).bottom,
      );
    });

    testWidgets('should not tap the card when it is tapped', (tester) async {
      // Arrange
      await pump(tester);

      // Act
      await open(tester, _home);

      // Assert
      expect(calls, isEmpty);
    });

    testWidgets('should open under the button, from the side of the card, when '
        'it is the first card', (tester) async {
      // Arrange
      await pump(tester);

      // Act
      await open(tester, _home);

      // Assert
      final card = tester.getRect(find.byType(AddressCard).first);
      expect(
        tester.getTopLeft(menu),
        Offset(card.left, tester.getRect(buttonOf(_home)).bottom),
      );
    });

    testWidgets('should stay inside the screen when the last card is at the '
        'bottom of it', (tester) async {
      // Arrange
      await pump(tester, alignment: Alignment.bottomCenter);

      // Act
      await open(tester, _typed);

      // Assert
      expect(tester.getRect(menu).bottom, _screen.height - _screenMargin);
    });

    testWidgets('should have no shade over the page when the menu is open', (
      tester,
    ) async {
      // Arrange
      await pump(tester);

      // Act
      await open(tester, _home);

      // Assert
      final barrier = tester.widget<ModalBarrier>(
        find.byType(ModalBarrier).last,
      );
      expect(barrier.color, isNull);
    });

    testWidgets('should have the look of the design when the menu is open', (
      tester,
    ) async {
      // Arrange
      await pump(tester);

      // Act
      await open(tester, _home);

      // Assert
      final box = tester.widget<Material>(menu);
      expect(box.color, colors.surface);
      expect(
        box.shape,
        RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(HikaRadii.md),
          side: BorderSide(color: colors.border),
        ),
      );
      expect(tester.getSize(menu).width, 168);
    });

    for (final (text, icon, iconColor, textColor) in [
      (_edit, HikaIcons.edit, colors.textSecondary, colors.textPrimary),
      (_delete, HikaIcons.trash, colors.errorFg, colors.errorFg),
    ]) {
      testWidgets('should draw «$text» with its icon and colors when the menu '
          'is open', (tester) async {
        // Arrange
        await pump(tester);

        // Act
        await open(tester, _home);

        // Assert
        final drawn = tester.widget<HikaIcon>(
          find.descendant(of: row(text), matching: find.byType(HikaIcon)),
        );
        expect(drawn.icon, icon);
        expect(drawn.color, iconColor);
        expect(tester.widget<Text>(find.text(text)).style!.color, textColor);
      });

      testWidgets('should give «$text» a 48 high row when the menu is open', (
        tester,
      ) async {
        // Arrange
        await pump(tester);

        // Act
        await open(tester, _home);

        // Assert
        expect(tester.getSize(row(text)).height, greaterThanOrEqualTo(48));
      });
    }

    for (final (text, call) in [
      (_edit, 'edit WorkLabel'),
      (_delete, 'delete WorkLabel'),
    ]) {
      testWidgets('should close and call back once when «$text» is tapped', (
        tester,
      ) async {
        // Arrange
        await pump(tester);
        await open(tester, _work);

        // Act
        await tester.tap(find.text(text));
        await tester.pumpAndSettle();

        // Assert
        expect(calls, [call]);
        expect(find.text(text), findsNothing);
      });

      testWidgets(
        'should call back once when «$text» is tapped twice at once',
        (tester) async {
          // Arrange
          await pump(tester);
          await open(tester, _work);

          // Act
          await tester.tap(find.text(text));
          await tester.tap(find.text(text), warnIfMissed: false);
          await tester.pumpAndSettle();

          // Assert
          expect(calls, [call]);
        },
      );

      testWidgets('should call nothing when the card went before «$text» is '
          'tapped', (tester) async {
        // Arrange
        await pump(tester);
        await open(tester, _work);
        labels.value = const [_home, _typed];
        await tester.pump();

        // Act
        await tester.tap(find.text(text));
        await tester.pumpAndSettle();

        // Assert
        expect(buttonOf(_work), findsNothing);
        expect(calls, isEmpty);
      });
    }

    testWidgets('should close and call nothing when the tap is outside', (
      tester,
    ) async {
      // Arrange
      await pump(tester);
      await open(tester, _home);

      // Act: over the last card, which must not be chosen by it.
      await tester.tapAt(tester.getCenter(find.byType(AddressCard).last));
      await tester.pumpAndSettle();

      // Assert
      expect(find.text(_edit), findsNothing);
      expect(calls, isEmpty);
    });

    testWidgets('should close and call nothing when back is pressed', (
      tester,
    ) async {
      // Arrange
      await pump(tester);
      await open(tester, _home);

      // Act
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();

      // Assert
      expect(find.text(_edit), findsNothing);
      expect(buttonOf(_home), findsOneWidget);
      expect(calls, isEmpty);
    });

    testWidgets('should open again when it was closed before', (tester) async {
      // Arrange
      await pump(tester);
      await open(tester, _home);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();

      // Act
      await open(tester, _home);

      // Assert
      expect(find.text(_edit), findsOneWidget);
    });

    testWidgets('should open one menu when it is tapped twice at once', (
      tester,
    ) async {
      // Arrange
      await pump(tester);

      // Act
      await tester.tap(buttonOf(_home));
      await tester.tap(buttonOf(_home), warnIfMissed: false);
      await tester.pumpAndSettle();

      // Assert
      expect(find.text(_edit), findsOneWidget);
    });

    testWidgets('should open one menu when two fingers are on the '
        'buttons of two cards', (tester) async {
      // Arrange
      await pump(tester);

      // Act
      final first = await tester.press(buttonOf(_home));
      final second = await tester.press(buttonOf(_work));
      await first.up();
      await second.up();
      await tester.pumpAndSettle();

      // Assert
      expect(find.text(_edit), findsOneWidget);
    });

    testWidgets('should open at once when motion is reduced', (tester) async {
      // Arrange
      await pump(tester, reduceMotion: true);

      // Act: one frame builds the menu, no time passes.
      await tester.tap(buttonOf(_home));
      await tester.pump();
      await tester.pump();

      // Assert
      final fade = tester.widget<FadeTransition>(
        find.ancestor(of: menu, matching: find.byType(FadeTransition)).first,
      );
      expect(fade.opacity.value, 1);
      expect(tester.hasRunningAnimations, isFalse);
    });

    testWidgets('should fit when the font is 130 % on a 360 screen', (
      tester,
    ) async {
      // Arrange
      await pump(tester, textScale: 1.3);

      // Act
      await open(tester, _typed);

      // Assert
      expect(tester.takeException(), isNull);
      for (final text in [_edit, _delete]) {
        final paragraph = tester.renderObject<RenderParagraph>(find.text(text));
        expect(
          paragraph.size.height,
          lessThanOrEqualTo(paragraph.getMaxIntrinsicHeight(double.infinity)),
          reason: '«$text» is on one line',
        );
      }
    });

    for (final (label, name) in [
      (_home, _homeOptions),
      (_typed, _typedOptions),
    ]) {
      testWidgets('should be read as «$name» when that is the address', (
        tester,
      ) async {
        // Act
        await pump(tester);

        // Assert
        expect(
          tester.getSemantics(buttonOf(label)),
          isSemantics(
            label: name,
            isButton: true,
            isEnabled: true,
            hasTapAction: true,
          ),
        );
      });
    }

    testWidgets('should name the menu after the address when it is open', (
      tester,
    ) async {
      // Arrange
      await pump(tester);

      // Act
      await open(tester, _home);

      // Assert
      expect(
        find.semantics.byPredicate(
          (node) =>
              node.role == SemanticsRole.menu && node.label == _homeOptions,
        ),
        findsOne,
      );
    });

    testWidgets(
      'should read each row as a button of the menu when it is open',
      (tester) async {
        // Arrange
        await pump(tester);

        // Act
        await open(tester, _home);

        // Assert
        for (final text in [_edit, _delete]) {
          expect(
            tester.getSemantics(find.text(text)),
            isSemantics(label: text, isButton: true, hasTapAction: true),
          );
        }
      },
    );
  });
}
