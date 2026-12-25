import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/l10n/generated/app_localizations.dart';
import 'package:hika_app/core/theme/hika_colors.dart';
import 'package:hika_app/core/theme/hika_theme.dart';
import 'package:hika_app/core/widgets/hika_button.dart';
import 'package:hika_app/core/widgets/hika_link_button.dart';
import 'package:hika_app/features/orders/domain/entities/receipt.dart';
import 'package:hika_app/features/orders/presentation/bloc/waiting_transfer_bloc.dart';
import 'package:hika_app/features/orders/presentation/widgets/receipt_part.dart';

/// A 1 × 1 PNG.
final _png = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNkYAAAAAYAAjCB0C8AAAAASUVORK5CYII=',
);

const _step = 'صورة الإيصال';
const _upload = 'رفع صورة الإيصال';
const _gallery = 'من المعرض';
const _camera = 'الكاميرا';
const _hint = 'صورة الشاشة التي تظهر المبلغ ورقم العملية والتاريخ';
const _uploading = 'جار الرفع';
const _uploaded = 'تم رفع الصورة';
const _change = 'تغيير الصورة';
const _failed = 'لم يكتمل الرفع وقد يكون الاتصال ضعيفا';
const _retry = 'إعادة المحاولة';
const _bad = 'تعذر فتح هذه الصورة';
const _other = 'اختيار صورة أخرى';
const _denied = 'الوصول إلى الكاميرا غير مسموح';
const _deniedHint =
    'يمكن تفعيل الإذن من إعدادات الهاتف أو اختيار الصورة من المعرض';
const _settings = 'فتح الإعدادات';

const _colors = HikaColors.light;
const _pixelRatio = 3.0;

void main() {
  // The tests are made with the paths, so the folder comes first.
  final folder = Directory.systemTemp.createTempSync('receipt_part_test');
  final picture = ReceiptPicture(
    path: '${folder.path}${Platform.pathSeparator}receipt.png',
    type: ReceiptType.png,
  );
  final gone = ReceiptPicture(
    path: '${folder.path}${Platform.pathSeparator}gone.png',
    type: ReceiptType.png,
  );

  /// The buttons tapped, in order.
  late List<String> taps;

  setUpAll(() => File(picture.path).writeAsBytesSync(_png));

  tearDownAll(() => folder.deleteSync(recursive: true));

  /// Every state of the box, by the name of its design.
  Map<String, ReceiptState> states() => {
    'empty': const ReceiptEmpty(),
    'uploading': ReceiptUploading(picture, 0.6),
    'uploaded': ReceiptUploaded(picture, 'receipt-1.png'),
    'failed': ReceiptFailed(picture),
    'badfile': const ReceiptEmpty(problem: ReceiptProblem.badFile),
    'denied': const ReceiptEmpty(problem: ReceiptProblem.cameraDenied),
  };

  /// Pumps step 2 on a 360 wide screen with the side margins of the page.
  Future<void> pump(
    WidgetTester tester,
    ReceiptState receipt, {
    bool locked = false,
    double textScale = 1,
  }) {
    taps = [];
    return tester.pumpWidget(
      MaterialApp(
        theme: HikaTheme.light(),
        locale: const Locale('ar'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: MediaQuery(
          data: MediaQueryData(
            devicePixelRatio: _pixelRatio,
            textScaler: TextScaler.linear(textScale),
          ),
          child: Material(
            child: SingleChildScrollView(
              child: Center(
                child: SizedBox(
                  width: 360,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: ReceiptPart(
                      receipt: receipt,
                      locked: locked,
                      onGallery: () => taps.add('gallery'),
                      onCamera: () => taps.add('camera'),
                      onRetry: () => taps.add('retry'),
                      onChooseAgain: () => taps.add('chooseAgain'),
                      onOpenSettings: () => taps.add('settings'),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// Pumps the part with [receipt] and loads its picture for real, or fails
  /// to, then shows the result. The image cache starts empty, so no load of
  /// an earlier test is waited for.
  Future<void> pumpLoaded(WidgetTester tester, ReceiptState receipt) async {
    PaintingBinding.instance.imageCache
      ..clear()
      ..clearLiveImages();
    await tester.runAsync(() async {
      await pump(tester, receipt);
      final loaded = Completer<void>();
      tester
          .widget<Image>(find.byType(Image))
          .image
          .resolve(ImageConfiguration.empty)
          .addListener(
            ImageStreamListener(
              (_, _) => loaded.complete(),
              onError: (_, _) => loaded.complete(),
            ),
          );
      await loaded.future;
    });
    await tester.pump();
  }

  /// The labels screen readers read when they appear or change.
  List<String> liveLabels() => find.semantics
      .byPredicate(
        (node) => node.getSemanticsData().flagsCollection.isLiveRegion,
      )
      .evaluate()
      .map((node) => node.label)
      .toList();

  /// The gray drawing of a receipt.
  Finder drawing() => find.byWidgetPredicate(
    (w) => w is ColoredBox && w.color == _colors.surfaceMuted,
  );

  /// All the buttons of the part, by their labels.
  List<String> buttons(WidgetTester tester) => [
    ...tester
        .widgetList<HikaButton>(find.byType(HikaButton))
        .map((b) => b.label),
    ...tester
        .widgetList<HikaLinkButton>(find.byType(HikaLinkButton))
        .map((b) => b.label),
  ];

  group('ReceiptPart', () {
    group('every state', () {
      for (final MapEntry(key: name, value: receipt) in states().entries) {
        testWidgets('should show the step title and the hint when $name', (
          tester,
        ) async {
          // Act
          await pump(tester, receipt);

          // Assert
          expect(find.text(_step), findsOneWidget);
          expect(find.text(_hint), findsOneWidget);
        });

        testWidgets('should not overflow at 130 % font on 360 wide when '
            '$name', (tester) async {
          // Act
          await pump(tester, receipt, textScale: 1.3);

          // Assert
          expect(tester.takeException(), isNull);
        });
      }
    });

    group('empty', () {
      testWidgets('should show the dashed box with the gallery and camera', (
        tester,
      ) async {
        // Act
        await pump(tester, const ReceiptEmpty());

        // Assert
        expect(find.text(_upload), findsOneWidget);
        expect(buttons(tester), [_gallery, _camera]);
      });

      testWidgets('should call onGallery once when the gallery is tapped', (
        tester,
      ) async {
        // Arrange
        await pump(tester, const ReceiptEmpty());

        // Act
        await tester.tap(find.text(_gallery));

        // Assert
        expect(taps, ['gallery']);
      });

      testWidgets('should call onCamera once when the camera is tapped', (
        tester,
      ) async {
        // Arrange
        await pump(tester, const ReceiptEmpty());

        // Act
        await tester.tap(find.text(_camera));

        // Assert
        expect(taps, ['camera']);
      });

      testWidgets('should announce nothing when the box is empty', (
        tester,
      ) async {
        // Arrange
        final handle = tester.ensureSemantics();

        // Act
        await pump(tester, const ReceiptEmpty());

        // Assert
        expect(liveLabels(), isEmpty);
        handle.dispose();
      });
    });

    group('uploading', () {
      testWidgets('should show the percent with no button', (tester) async {
        // Act
        await pump(tester, ReceiptUploading(picture, 0.6));

        // Assert
        expect(find.text(_uploading), findsOneWidget);
        expect(find.text('60%'), findsOneWidget);
        expect(buttons(tester), isEmpty);
      });

      testWidgets('should round the percent down when it is not whole', (
        tester,
      ) async {
        // Act
        await pump(tester, ReceiptUploading(picture, 0.996));

        // Assert
        expect(find.text('99%'), findsOneWidget);
      });

      testWidgets('should read the progress as a percent', (tester) async {
        // Arrange
        final handle = tester.ensureSemantics();

        // Act
        await pump(tester, ReceiptUploading(picture, 0.6));

        // Assert
        final bar = find.semantics.byPredicate(
          (node) => node.role == SemanticsRole.progressBar,
        );
        expect(bar, findsOne);
        final data = bar.evaluate().single.getSemanticsData();
        expect((data.value, data.minValue, data.maxValue), ('60', '0', '100'));
        handle.dispose();
      });

      testWidgets('should announce the upload when it starts', (tester) async {
        // Arrange
        final handle = tester.ensureSemantics();

        // Act
        await pump(tester, ReceiptUploading(picture, 0));

        // Assert
        expect(liveLabels(), [_uploading]);
        handle.dispose();
      });

      testWidgets('should not announce again when the percent grows', (
        tester,
      ) async {
        // Arrange
        final handle = tester.ensureSemantics();
        await pump(tester, ReceiptUploading(picture, 0.3));

        // Act
        await pump(tester, ReceiptUploading(picture, 0.6));

        // Assert
        expect(liveLabels(), [_uploading]);
        handle.dispose();
      });
    });

    group('uploaded', () {
      testWidgets('should show the picture is uploaded with its change '
          'button', (tester) async {
        // Act
        await pump(tester, ReceiptUploaded(picture, 'receipt-1.png'));

        // Assert
        expect(find.text(_uploaded), findsOneWidget);
        expect(buttons(tester), [_change]);
      });

      testWidgets('should call onChooseAgain once when change is tapped', (
        tester,
      ) async {
        // Arrange
        await pump(tester, ReceiptUploaded(picture, 'receipt-1.png'));

        // Act
        await tester.tap(find.text(_change));

        // Assert
        expect(taps, ['chooseAgain']);
      });

      testWidgets('should announce it when the upload ends', (tester) async {
        // Arrange
        final handle = tester.ensureSemantics();
        await pump(tester, ReceiptUploading(picture, 0.9));

        // Act
        await pump(tester, ReceiptUploaded(picture, 'receipt-1.png'));

        // Assert
        expect(liveLabels(), [_uploaded]);
        handle.dispose();
      });
    });

    group('failed', () {
      testWidgets('should show the message with retry', (tester) async {
        // Act
        await pump(tester, ReceiptFailed(picture));

        // Assert
        expect(find.text(_failed), findsOneWidget);
        expect(buttons(tester), [_retry]);
      });

      testWidgets('should call onRetry once when retry is tapped', (
        tester,
      ) async {
        // Arrange
        await pump(tester, ReceiptFailed(picture));

        // Act
        await tester.tap(find.text(_retry));

        // Assert
        expect(taps, ['retry']);
      });

      testWidgets('should announce the message', (tester) async {
        // Arrange
        final handle = tester.ensureSemantics();

        // Act
        await pump(tester, ReceiptFailed(picture));

        // Assert
        expect(liveLabels(), [_failed]);
        handle.dispose();
      });
    });

    group('badfile', () {
      const badFile = ReceiptEmpty(problem: ReceiptProblem.badFile);

      testWidgets('should show the message with only another picture', (
        tester,
      ) async {
        // Act
        await pump(tester, badFile);

        // Assert
        expect(find.text(_bad), findsOneWidget);
        expect(buttons(tester), [_other]);
        expect(find.byType(Image), findsNothing);
      });

      testWidgets('should call onChooseAgain once when another picture is '
          'tapped', (tester) async {
        // Arrange
        await pump(tester, badFile);

        // Act
        await tester.tap(find.text(_other));

        // Assert
        expect(taps, ['chooseAgain']);
      });

      testWidgets('should announce the message', (tester) async {
        // Arrange
        final handle = tester.ensureSemantics();

        // Act
        await pump(tester, badFile);

        // Assert
        expect(liveLabels(), [_bad]);
        handle.dispose();
      });
    });

    group('denied', () {
      const denied = ReceiptEmpty(problem: ReceiptProblem.cameraDenied);

      testWidgets('should show the message with the gallery and settings', (
        tester,
      ) async {
        // Act
        await pump(tester, denied);

        // Assert
        expect(find.text(_denied), findsOneWidget);
        expect(find.text(_deniedHint), findsOneWidget);
        expect(buttons(tester), [_gallery, _settings]);
      });

      testWidgets('should call onGallery once when the gallery is tapped', (
        tester,
      ) async {
        // Arrange
        await pump(tester, denied);

        // Act
        await tester.tap(find.text(_gallery));

        // Assert
        expect(taps, ['gallery']);
      });

      testWidgets('should call onOpenSettings once when settings is tapped', (
        tester,
      ) async {
        // Arrange
        await pump(tester, denied);

        // Act
        await tester.tap(find.text(_settings));

        // Assert
        expect(taps, ['settings']);
      });

      testWidgets('should announce the message with its hint', (tester) async {
        // Arrange
        final handle = tester.ensureSemantics();

        // Act
        await pump(tester, denied);

        // Assert
        expect(liveLabels(), ['$_denied\n$_deniedHint']);
        handle.dispose();
      });
    });

    group('the picture', () {
      testWidgets('should be decoded at the width of the frame', (
        tester,
      ) async {
        // Act
        await pump(tester, ReceiptUploaded(picture, 'receipt-1.png'));

        // Assert
        final image = tester.widget<Image>(find.byType(Image)).image;
        expect(image, isA<ResizeImage>());
        expect((image as ResizeImage).width, (88 * _pixelRatio).round());
        expect(image.height, isNull);
      });

      for (final receipt in [
        ReceiptUploading(picture, 0.6),
        ReceiptUploaded(picture, 'receipt-1.png'),
        ReceiptFailed(picture),
      ]) {
        testWidgets('should show the chosen picture when '
            '${receipt.runtimeType}', (tester) async {
          // Act
          await pumpLoaded(tester, receipt);

          // Assert
          expect(
            tester.widget<RawImage>(find.byType(RawImage)).image,
            isNotNull,
          );
        });
      }

      testWidgets('should leave the gray drawing with no error when the file '
          'is gone', (tester) async {
        // Act
        await pumpLoaded(tester, ReceiptUploaded(gone, 'receipt-1.png'));

        // Assert
        expect(find.byType(RawImage), findsNothing);
        expect(drawing(), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    });

    group('locked', () {
      testWidgets('should not call onGallery when the gallery is tapped', (
        tester,
      ) async {
        // Arrange
        await pump(tester, const ReceiptEmpty(), locked: true);

        // Act
        await tester.tap(find.text(_gallery), warnIfMissed: false);

        // Assert
        expect(taps, isEmpty);
      });

      testWidgets('should not call onChooseAgain when change is tapped', (
        tester,
      ) async {
        // Arrange
        await pump(
          tester,
          ReceiptUploaded(picture, 'receipt-1.png'),
          locked: true,
        );

        // Act
        await tester.tap(find.text(_change), warnIfMissed: false);

        // Assert
        expect(taps, isEmpty);
      });

      testWidgets('should give screen readers no tap', (tester) async {
        // Arrange
        final handle = tester.ensureSemantics();

        // Act
        await pump(
          tester,
          ReceiptUploaded(picture, 'receipt-1.png'),
          locked: true,
        );

        // Assert
        final change = find.semantics.byLabel(_change).evaluate().single;
        expect(
          change.getSemanticsData().hasAction(SemanticsAction.tap),
          isFalse,
        );
        handle.dispose();
      });

      testWidgets('should keep the look of the buttons', (tester) async {
        // Act
        await pump(tester, const ReceiptEmpty(), locked: true);

        // Assert
        expect(
          tester
              .widgetList<HikaButton>(find.byType(HikaButton))
              .every((b) => b.onPressed != null),
          isTrue,
        );
      });
    });
  });
}
