import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/l10n/generated/app_localizations.dart';
import 'package:hika_app/core/theme/hika_theme.dart';
import 'package:hika_app/core/widgets/hika_button.dart';
import 'package:hika_app/features/orders/presentation/bloc/transfer_action_bloc.dart';
import 'package:hika_app/features/orders/presentation/widgets/waiting_transfer_sheet.dart';
import 'package:mocktail/mocktail.dart';

class _MockTransferActionBloc
    extends MockBloc<TransferActionEvent, TransferActionState>
    implements TransferActionBloc {}

const _openText = 'فتح';
const _title = 'يوجد طلب في انتظار التحويل';
const _hint = 'يمكن إرسال طلب واحد بالتحويل في المرة الواحدة';
const _continue = 'متابعة الدفع';
const _cancel = 'إلغاء الطلب السابق';
const _failed = 'تعذر إلغاء الطلب السابق';
const _offline = 'لا يوجد اتصال بالإنترنت';
const _orderId = 'order-1';

const _working = TransferActionWorking(TransferActionKind.cancel);

void main() {
  late _MockTransferActionBloc bloc;
  late StreamController<TransferActionState> states;

  /// What each call of the sheet returned.
  late List<WaitingTransferChoice?> results;

  setUp(() {
    bloc = _MockTransferActionBloc();
    states = StreamController<TransferActionState>();
    whenListen(bloc, states.stream, initialState: const TransferActionIdle());
    results = [];
  });

  tearDown(() => unawaited(states.close()));

  /// Opens the sheet from a page pushed over another one: a second pop would
  /// close that page.
  Future<void> open(
    WidgetTester tester, {
    Size size = const Size(400, 900),
    double textScale = 1,
  }) async {
    tester.view
      ..physicalSize = size
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    tester.platformDispatcher.textScaleFactorTestValue = textScale;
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
                onPressed: () async => results.add(
                  await showWaitingTransferSheet(
                    context,
                    bloc: bloc,
                    orderId: _orderId,
                  ),
                ),
                child: const Text(_openText),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text(_openText));
    await tester.pumpAndSettle();
  }

  /// Pumps one second: a spinner never settles.
  Future<void> wait(WidgetTester tester) async {
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
  }

  final continueButton = find.widgetWithText(HikaButton, _continue);
  final cancelButton = find.widgetWithText(HikaButton, _cancel);

  /// Taps «إلغاء الطلب السابق» and lets the call run.
  Future<void> cancelRuns(WidgetTester tester) async {
    await tester.tap(cancelButton);
    states.add(_working);
    await wait(tester);
  }

  group('showWaitingTransferSheet', () {
    testWidgets(
      'should show the title, its line and the two buttons when it opens',
      (tester) async {
        // Arrange & Act
        await open(tester);

        // Assert
        expect(find.text(_title), findsOneWidget);
        expect(find.text(_hint), findsOneWidget);
        expect(continueButton, findsOneWidget);
        expect(cancelButton, findsOneWidget);
      },
    );

    testWidgets('should return continue when continue is tapped', (
      tester,
    ) async {
      // Arrange
      await open(tester);

      // Act
      await tester.tap(continueButton);
      await tester.pumpAndSettle();

      // Assert
      expect(find.text(_title), findsNothing);
      expect(find.text(_openText), findsOneWidget);
      expect(results, [WaitingTransferChoice.continuePayment]);
    });

    testWidgets('should return nothing when it is dragged down', (
      tester,
    ) async {
      // Arrange
      await open(tester);

      // Act
      await tester.drag(find.text(_title), const Offset(0, 400));
      await tester.pumpAndSettle();

      // Assert
      expect(find.text(_openText), findsOneWidget);
      expect(results, [null]);
    });

    testWidgets('should send the cancel of the order when cancel is tapped', (
      tester,
    ) async {
      // Arrange
      await open(tester);

      // Act
      await tester.tap(cancelButton);
      await tester.pump();

      // Assert
      verify(() => bloc.add(const TransferCancelled(_orderId))).called(1);
    });

    testWidgets('should spin on cancel while the cancel runs', (tester) async {
      // Arrange
      await open(tester);

      // Act
      await cancelRuns(tester);

      // Assert
      expect(tester.widget<HikaButton>(cancelButton).isLoading, isTrue);
    });

    testWidgets('should return cancelled when the cancel is done', (
      tester,
    ) async {
      // Arrange
      await open(tester);
      await cancelRuns(tester);

      // Act
      states.add(const TransferActionDone(TransferActionKind.cancel, 1));
      await tester.pumpAndSettle();

      // Assert
      expect(find.text(_title), findsNothing);
      expect(find.text(_openText), findsOneWidget);
      expect(results, [WaitingTransferChoice.cancelled]);
    });

    testWidgets('should stay open with its message when the cancel failed', (
      tester,
    ) async {
      // Arrange
      await open(tester);
      await cancelRuns(tester);

      // Act
      states.add(
        const TransferActionRefused(
          TransferActionKind.cancel,
          TransferActionRefusal.failed,
          1,
        ),
      );
      await tester.pumpAndSettle();

      // Assert
      expect(find.text(_failed), findsOneWidget);
      expect(find.text(_title), findsOneWidget);
      expect(tester.widget<HikaButton>(cancelButton).isLoading, isFalse);
      expect(results, isEmpty);
    });

    testWidgets('should show the offline message when there is no '
        'connection', (tester) async {
      // Arrange
      await open(tester);
      await tester.tap(cancelButton);

      // Act
      states.add(
        const TransferActionRefused(
          TransferActionKind.cancel,
          TransferActionRefusal.offline,
          1,
        ),
      );
      await tester.pumpAndSettle();

      // Assert
      expect(find.text(_offline), findsOneWidget);
      expect(find.text(_title), findsOneWidget);
    });

    testWidgets('should take the message away when cancel is tapped again', (
      tester,
    ) async {
      // Arrange
      await open(tester);
      await tester.tap(cancelButton);
      states.add(
        const TransferActionRefused(
          TransferActionKind.cancel,
          TransferActionRefusal.failed,
          1,
        ),
      );
      await tester.pumpAndSettle();

      // Act
      await tester.tap(cancelButton);
      await tester.pump();

      // Assert
      expect(find.text(_failed), findsNothing);
    });

    testWidgets('should not close by back while the cancel runs', (
      tester,
    ) async {
      // Arrange
      await open(tester);
      await cancelRuns(tester);

      // Act
      await tester.binding.handlePopRoute();
      await wait(tester);

      // Assert
      expect(find.text(_title), findsOneWidget);
    });

    testWidgets('should not close by a scrim tap while the cancel runs', (
      tester,
    ) async {
      // Arrange
      await open(tester);
      await cancelRuns(tester);

      // Act
      await tester.tapAt(const Offset(20, 20));
      await wait(tester);

      // Assert
      expect(find.text(_title), findsOneWidget);
    });

    testWidgets('should not close by a drag down while the cancel runs', (
      tester,
    ) async {
      // Arrange
      await open(tester);
      await cancelRuns(tester);

      // Act: the body takes no hit while busy, the drag still reaches the
      // sheet.
      await tester.drag(
        find.text(_title),
        const Offset(0, 400),
        warnIfMissed: false,
      );
      await wait(tester);

      // Assert
      expect(find.text(_title), findsOneWidget);
    });

    testWidgets('should not continue while the cancel runs', (tester) async {
      // Arrange
      await open(tester);
      await cancelRuns(tester);

      // Act
      await tester.tap(continueButton, warnIfMissed: false);
      await wait(tester);

      // Assert
      expect(find.text(_title), findsOneWidget);
      expect(results, isEmpty);
    });

    testWidgets('should fit 360 x 640 at 130 % font with no overflow', (
      tester,
    ) async {
      // Arrange
      await open(tester, size: const Size(360, 640), textScale: 1.3);
      await tester.tap(cancelButton);

      // Act
      states.add(
        const TransferActionRefused(
          TransferActionKind.cancel,
          TransferActionRefusal.failed,
          1,
        ),
      );
      await tester.pumpAndSettle();

      // Assert
      expect(tester.takeException(), isNull);
      expect(cancelButton.hitTestable(), findsOneWidget);
    });
  });
}
