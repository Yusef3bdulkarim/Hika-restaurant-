import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/l10n/generated/app_localizations.dart';
import 'package:hika_app/core/theme/hika_colors.dart';
import 'package:hika_app/core/theme/hika_theme.dart';
import 'package:hika_app/core/widgets/hika_button.dart';
import 'package:hika_app/core/widgets/hika_logo.dart';
import 'package:hika_app/core/widgets/hika_spinner.dart';
import 'package:hika_app/features/notifications/presentation/bloc/push_prompt_bloc.dart';
import 'package:hika_app/features/notifications/presentation/widgets/push_prompt_sheet.dart';
import 'package:hika_app/features/notifications/presentation/widgets/push_sample_cards.dart';
import 'package:mocktail/mocktail.dart';

class _MockPushPromptBloc extends MockBloc<PushPromptEvent, PushPromptState>
    implements PushPromptBloc {}

const _openText = 'فتح';
const _title = 'إشعارات بكل خطوة في طلبك';
const _line = 'تصلك الإشعارات عند تأكيد الطلب وخروجه للتوصيل';
const _linePickup = 'تصلك الإشعارات عند تأكيد الطلب وتجهيزه';
const _titleTransfer = 'إشعار فوري عند تأكيد الدفع';
const _lineTransfer = 'يصلك إشعار لحظة تأكيد الدفع ثم مع كل خطوة في الطلب';
const _allow = 'تفعيل الإشعارات';
const _later = 'ليس الآن';

/// The back card of a delivery order.
const _confirmed = 'تم تأكيد طلبك';

/// The text of a route opened over the sheet.
const _over = 'فوق';

/// A place on the page above the sheet.
const _outside = Offset(200, 20);

void main() {
  late _MockPushPromptBloc bloc;
  late StreamController<PushPromptState> states;

  /// How many times the future of the sheet completed.
  late int closed;

  setUp(() {
    bloc = _MockPushPromptBloc();
    states = StreamController<PushPromptState>.broadcast();
    addTearDown(states.close);
    whenListen(bloc, states.stream, initialState: const PushPromptReady());
    closed = 0;
  });

  final allowButton = find.byWidgetPredicate(
    (w) => w is HikaButton && w.label == _allow,
  );
  final laterButton = find.byWidgetPredicate(
    (w) => w is HikaButton && w.label == _later,
  );
  final sheet = find.byType(BottomSheet);

  /// Opens the sheet from a page pushed over another one: a second pop would
  /// close that page. Stops on the first frame of the sheet.
  Future<void> start(
    WidgetTester tester, {
    PushPromptKind kind = PushPromptKind.delivery,
    Size size = const Size(400, 900),
    double textScale = 1,
    bool reduceMotion = false,
  }) async {
    tester.view
      ..physicalSize = size
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    tester.platformDispatcher
      ..textScaleFactorTestValue = textScale
      ..accessibilityFeaturesTestValue = FakeAccessibilityFeatures(
        disableAnimations: reduceMotion,
      );
    addTearDown(tester.platformDispatcher.clearAllTestValues);

    final navigatorKey = GlobalKey<NavigatorState>();
    await tester.pumpWidget(
      MaterialApp(
        navigatorKey: navigatorKey,
        theme: HikaTheme.light(),
        locale: const Locale('ar'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: const Scaffold(),
      ),
    );
    unawaited(
      navigatorKey.currentState!.push(
        MaterialPageRoute<void>(
          builder: (context) => Scaffold(
            body: Center(
              child: TextButton(
                onPressed: () async {
                  await showPushPromptSheet(context, kind: kind, bloc: bloc);
                  closed++;
                },
                child: const Text(_openText),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text(_openText));
    await tester.pump();
  }

  /// [start], then the sheet and its cards come to rest.
  Future<void> open(
    WidgetTester tester, {
    PushPromptKind kind = PushPromptKind.delivery,
    Size size = const Size(400, 900),
    double textScale = 1,
  }) async {
    await start(tester, kind: kind, size: size, textScale: textScale);
    await tester.pumpAndSettle();
  }

  /// A new [state] of the bloc, on the screen.
  Future<void> emit(WidgetTester tester, PushPromptState state) async {
    states.add(state);
    // One for the stream, one for the rebuild.
    await tester.pump();
    await tester.pump();
  }

  /// The slide out. Not `pumpAndSettle`: the spinner never settles.
  Future<void> slideOut(WidgetTester tester) async {
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 300));
  }

  void expectOnlySheetClosed() {
    expect(sheet, findsNothing);
    expect(find.text(_openText), findsOneWidget);
    expect(closed, 1);
  }

  final closers = <(String, Future<void> Function(WidgetTester))>[
    ('«ليس الآن» is tapped', (t) => t.tap(laterButton, warnIfMissed: false)),
    ('back is pressed', (t) => t.binding.handlePopRoute()),
    (
      'the text is swiped down',
      (t) => t.drag(find.text(_title), const Offset(0, 500)),
    ),
    (
      'the panel is swiped down',
      (t) => t.drag(find.byType(PushSampleCards), const Offset(0, 600)),
    ),
    ('the page outside is tapped', (t) => t.tapAt(_outside)),
  ];

  group('showPushPromptSheet', () {
    for (final (kind, title, line) in [
      (PushPromptKind.delivery, _title, _line),
      (PushPromptKind.pickup, _title, _linePickup),
      (PushPromptKind.transfer, _titleTransfer, _lineTransfer),
    ]) {
      testWidgets('should show the title, the line, the cards and the buttons '
          'when the kind is ${kind.name}', (tester) async {
        // Arrange & Act
        await open(tester, kind: kind);

        // Assert
        expect(find.text(title), findsOneWidget);
        expect(find.text(line), findsOneWidget);
        expect(
          tester.widget<PushSampleCards>(find.byType(PushSampleCards)).kind,
          kind,
        );
        expect(allowButton, findsOneWidget);
        expect(laterButton, findsOneWidget);
      });
    }

    testWidgets('should have a panel 220 high up to the edges, with three '
        'rings, when it is open', (tester) async {
      // Arrange & Act
      await open(tester);

      // Assert
      final box = tester.getRect(sheet);
      expect(
        tester.getRect(find.byType(PushSampleCards)),
        Rect.fromLTWH(0, box.top, 400, 220),
      );
      final rings = tester.widgetList<HikaLogo>(find.byType(HikaLogo));
      expect(
        [for (final ring in rings) (ring.variant, ring.width)],
        [
          (HikaLogoVariant.rings, 420),
          (HikaLogoVariant.rings, 300),
          (HikaLogoVariant.rings, 160),
        ],
      );
    });

    testWidgets('should dim the page with the scrim of the app when it is '
        'open', (tester) async {
      // Arrange & Act
      await open(tester);

      // Assert
      final barrier = tester.widget<ModalBarrier>(
        find.byType(ModalBarrier).last,
      );
      expect(barrier.color, HikaColors.light.scrim);
    });

    testWidgets('should slide in over 300 ms when it opens', (tester) async {
      // Arrange
      await start(tester);

      // Act
      await tester.pump(const Duration(milliseconds: 290));
      final topAt290 = tester.getTopLeft(sheet).dy;
      await tester.pump(const Duration(milliseconds: 10));
      final topAt300 = tester.getTopLeft(sheet).dy;
      await tester.pumpAndSettle();

      // Assert
      expect(topAt290, greaterThan(topAt300));
      expect(topAt300, tester.getTopLeft(sheet).dy);
    });

    testWidgets('should show the sheet and its cards at once when motion is '
        'reduced', (tester) async {
      // Arrange & Act
      await start(tester, reduceMotion: true);

      // Assert
      expect(tester.getBottomLeft(sheet).dy, 900);
      expect(
        tester
            .widget<FadeTransition>(
              find
                  .ancestor(
                    of: find.text(_confirmed),
                    matching: find.byType(FadeTransition),
                  )
                  .first,
            )
            .opacity
            .value,
        0.78,
      );
    });

    testWidgets('should send one accepted and stay open when «تفعيل الإشعارات» '
        'is tapped', (tester) async {
      // Arrange
      await open(tester);

      // Act
      await tester.tap(allowButton);
      await tester.pumpAndSettle();

      // Assert
      verify(() => bloc.add(const PushPromptAccepted())).called(1);
      expect(sheet, findsOneWidget);
      expect(closed, 0);
    });

    testWidgets('should show a spinner on the button when it is asking', (
      tester,
    ) async {
      // Arrange
      await open(tester);

      // Act
      await emit(tester, const PushPromptAsking());

      // Assert
      expect(
        find.descendant(of: allowButton, matching: find.byType(HikaSpinner)),
        findsOneWidget,
      );
      expect(sheet, findsOneWidget);
    });

    testWidgets('should send nothing when the button is tapped while it is '
        'asking', (tester) async {
      // Arrange
      await open(tester);
      await emit(tester, const PushPromptAsking());

      // Act
      await tester.tap(allowButton, warnIfMissed: false);
      await tester.pump();

      // Assert
      verifyNever(() => bloc.add(const PushPromptAccepted()));
    });

    for (final (moment, act) in closers) {
      testWidgets('should close with no event when $moment', (tester) async {
        // Arrange
        await open(tester);

        // Act
        await act(tester);
        await tester.pumpAndSettle();

        // Assert
        expectOnlySheetClosed();
        verifyNever(() => bloc.add(const PushPromptAccepted()));
      });

      testWidgets('should stay open when $moment while it is asking', (
        tester,
      ) async {
        // Arrange
        await open(tester);
        await emit(tester, const PushPromptAsking());
        final before = tester.getRect(sheet);

        // Act
        await act(tester);
        await slideOut(tester);

        // Assert
        expect(tester.getRect(sheet), before);
        expect(closed, 0);
      });
    }

    for (final (name, answer) in const [
      ('done', PushPromptDone()),
      ('failed', PushPromptFailed()),
    ]) {
      testWidgets('should close by itself when the answer is $name', (
        tester,
      ) async {
        // Arrange
        await open(tester);
        await emit(tester, const PushPromptAsking());

        // Act
        await emit(tester, answer);
        await slideOut(tester);

        // Assert
        expectOnlySheetClosed();
      });

      testWidgets('should keep the page under it when the sheet is already '
          'closing and the answer is $name', (tester) async {
        // Arrange
        await open(tester);
        await tester.tap(laterButton);
        await tester.pump(const Duration(milliseconds: 50));

        // Act
        await emit(tester, answer);
        await tester.pumpAndSettle();

        // Assert
        expectOnlySheetClosed();
      });

      testWidgets('should be gone from under the route over it when the '
          'answer is $name', (tester) async {
        // Arrange
        await open(tester);
        await emit(tester, const PushPromptAsking());
        final context = tester.element(sheet);
        final navigator = Navigator.of(context);
        unawaited(
          showDialog<void>(context: context, builder: (_) => const Text(_over)),
        );
        await slideOut(tester);

        // Act
        await emit(tester, answer);
        final over = find.text(_over).evaluate().length;
        navigator.pop();
        await slideOut(tester);

        // Assert
        expect(over, 1);
        expectOnlySheetClosed();
      });
    }

    testWidgets('should keep the spinner when it slides out after the answer', (
      tester,
    ) async {
      // Arrange
      await open(tester);
      await emit(tester, const PushPromptAsking());

      // Act
      await emit(tester, const PushPromptDone());
      await tester.pump(const Duration(milliseconds: 100));

      // Assert
      expect(sheet, findsOneWidget);
      expect(find.byType(HikaSpinner), findsOneWidget);
      await slideOut(tester);
    });

    testWidgets('should pop only the sheet when «ليس الآن» is tapped twice '
        'quickly', (tester) async {
      // Arrange
      await open(tester);

      // Act
      await tester.tap(laterButton);
      await tester.tap(laterButton, warnIfMissed: false);
      await tester.pumpAndSettle();

      // Assert
      expectOnlySheetClosed();
    });

    testWidgets('should leave nothing running when it is closed while the '
        'cards move', (tester) async {
      // Arrange
      await start(tester);
      await tester.pump(const Duration(milliseconds: 301));
      await tester.pump(const Duration(milliseconds: 100));

      // Act
      await tester.tap(laterButton);
      await tester.pump();
      await slideOut(tester);

      // Assert
      expectOnlySheetClosed();
      expect(tester.hasRunningAnimations, isFalse);
    });

    testWidgets('should read the title first and never the cards when a screen '
        'reader goes over it', (tester) async {
      // Arrange
      final handle = tester.ensureSemantics();
      await open(tester);

      // Act
      final labels = [
        for (final node in tester.semantics.simulatedAccessibilityTraversal())
          if (node.label.isNotEmpty) node.label,
      ];

      // Assert
      // The scrim comes last.
      expect(labels.take(4), [_title, _line, _allow, _later]);
      expect(labels.where((label) => label.contains(_confirmed)), isEmpty);
      handle.dispose();
    });

    testWidgets('should name the route with the title when it opens', (
      tester,
    ) async {
      // Arrange
      final handle = tester.ensureSemantics();
      await open(tester);

      // Act
      final node = tester.getSemantics(find.text(_title));

      // Assert
      expect(
        node,
        matchesSemantics(label: _title, isHeader: true, namesRoute: true),
      );
      handle.dispose();
    });

    for (final kind in PushPromptKind.values) {
      testWidgets(
        'should reach both buttons with no overflow when ${kind.name} '
        'opens at 360 x 640 at 130 % font',
        (tester) async {
          // Arrange
          await open(
            tester,
            kind: kind,
            size: const Size(360, 640),
            textScale: 1.3,
          );

          // Act
          await tester.ensureVisible(laterButton);
          await tester.pumpAndSettle();

          // Assert
          expect(tester.takeException(), isNull);
          expect(allowButton.hitTestable(), findsOneWidget);
          expect(laterButton.hitTestable(), findsOneWidget);
        },
      );
    }

    testWidgets('should scroll the text under a fixed panel when the sheet is '
        'taller than 90 % of the screen', (tester) async {
      // Arrange
      await open(tester, size: const Size(360, 480), textScale: 1.3);
      final panel = tester.getRect(find.byType(PushSampleCards));

      // Act
      await tester.drag(find.text(_title), const Offset(0, -400));
      await tester.pumpAndSettle();

      // Assert
      expect(tester.getSize(sheet).height, 480 * 0.9);
      expect(tester.getRect(find.byType(PushSampleCards)), panel);
      expect(laterButton.hitTestable(), findsOneWidget);
    });
  });
}
