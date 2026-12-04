import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/theme/hika_colors.dart';
import 'package:hika_app/core/theme/hika_theme.dart';
import 'package:hika_app/core/widgets/hika_refresh.dart';

void main() {
  const colors = HikaColors.light;
  const item = 'عنصر';

  Future<void> pump(WidgetTester tester, RefreshCallback onRefresh) =>
      tester.pumpWidget(
        MaterialApp(
          theme: HikaTheme.light(),
          home: Scaffold(
            body: HikaRefresh(
              onRefresh: onRefresh,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                children: const [Text(item)],
              ),
            ),
          ),
        ),
      );

  group('HikaRefresh', () {
    testWidgets('should use primary arc on a surface circle', (tester) async {
      // Arrange + Act
      await pump(tester, () async {});

      // Assert
      final indicator = tester.widget<RefreshIndicator>(
        find.byType(RefreshIndicator),
      );
      expect(indicator.color, colors.primary);
      expect(indicator.backgroundColor, colors.surface);
    });

    testWidgets('should call onRefresh when pulled', (tester) async {
      // Arrange
      var refreshes = 0;
      await pump(tester, () async => refreshes++);

      // Act
      await tester.fling(find.text(item), const Offset(0, 300), 1000);
      await tester.pumpAndSettle();

      // Assert
      expect(refreshes, 1);
    });
  });
}
