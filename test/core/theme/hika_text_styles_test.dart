import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/theme/hika_fonts.dart';
import 'package:hika_app/core/theme/hika_text_styles.dart';

void main() {
  group('HikaTextStyles', () {
    const s = HikaTextStyles.standard;

    group('standard', () {
      test('should use Baloo for display and headings when standard styles are read', () {
        // Arrange
        final baloo = [s.display, s.h1, s.h2];
        final readex = [
          s.h3, s.title, s.body, s.bodyStrong, s.bodySemibold, //
          s.bodySmall, s.label, s.labelStrong, s.caption, s.captionStrong, //
          s.captionSemibold, s.micro, //
          s.price, s.priceLarge,
        ];

        // Assert
        expect(baloo.map((e) => e.fontFamily), everyElement(HikaFonts.baloo));
        expect(readex.map((e) => e.fontFamily), everyElement(HikaFonts.readex));
      });

      test('should match M1-Type size weight and line height when standard styles are read', () {
        // Arrange: (style, size, weight, line height) from M1-Type
        final table = <(String, TextStyle, double, FontWeight, double)>[
          ('display', s.display, 32, FontWeight.w700, 40),
          ('h1', s.h1, 24, FontWeight.w700, 32),
          ('h2', s.h2, 20, FontWeight.w700, 28),
          ('h3', s.h3, 17, FontWeight.w600, 26),
          ('title', s.title, 16, FontWeight.w600, 24),
          ('body', s.body, 15, FontWeight.w400, 24),
          ('bodyStrong', s.bodyStrong, 15, FontWeight.w500, 24),
          ('label', s.label, 14, FontWeight.w500, 20),
          ('caption', s.caption, 13, FontWeight.w400, 20),
          ('micro', s.micro, 12, FontWeight.w500, 16),
          ('price', s.price, 16, FontWeight.w700, 24),
          ('priceLarge', s.priceLarge, 20, FontWeight.w700, 28),
        ];

        // Assert
        for (final (name, style, size, weight, line) in table) {
          expect(style.fontSize, size, reason: name);
          expect(style.fontWeight, weight, reason: name);
          expect(
            style.fontSize! * style.height!,
            closeTo(line, 0.001),
            reason: name,
          );
        }
      });

      // Not in M1-Type: the 15 / 600 used by buttons, selected chips and tabs.
      test('should be 15 / 600 when bodySemibold', () {
        // Arrange
        final style = s.bodySemibold;

        // Assert
        expect(style.fontSize, 15);
        expect(style.fontWeight, FontWeight.w600);
        expect(style.fontSize! * style.height!, closeTo(24, 0.001));
      });

      // Not in M1-Type: alert messages, empty-state line (M1-Feedback, HO-C-Feedback).
      test('should be 14 / 400 / 22 when bodySmall', () {
        // Arrange
        final style = s.bodySmall;

        // Assert
        expect(style.fontSize, 14);
        expect(style.fontWeight, FontWeight.w400);
        expect(style.fontSize! * style.height!, closeTo(22, 0.001));
      });

      // Not in M1-Type: alert titles and small links (HO-C-Feedback).
      test('should be 14 / 600 / 20 when labelStrong', () {
        // Arrange
        final style = s.labelStrong;

        // Assert
        expect(style.fontSize, 14);
        expect(style.fontWeight, FontWeight.w600);
        expect(style.fontSize! * style.height!, closeTo(20, 0.001));
      });

      // Not in M1-Type: bottom nav labels, category names (M1-Navigation).
      test('should be 13 / 500 / 20 when captionStrong', () {
        // Arrange
        final style = s.captionStrong;

        // Assert
        expect(style.fontSize, 13);
        expect(style.fontWeight, FontWeight.w500);
        expect(style.fontSize! * style.height!, closeTo(20, 0.001));
      });

      // Not in M1-Type: active nav label, image retry link (M1-Navigation, M1-Images).
      test('should be 13 / 600 / 20 when captionSemibold', () {
        // Arrange
        final style = s.captionSemibold;

        // Assert
        expect(style.fontSize, 13);
        expect(style.fontWeight, FontWeight.w600);
        expect(style.fontSize! * style.height!, closeTo(20, 0.001));
      });
    });

    group('lerp', () {
      test('should return this when lerp other is not HikaTextStyles', () {
        // Act
        final result = s.lerp(null, 0.5);

        // Assert
        expect(result, same(s));
      });

      test('should return other styles when lerp t is 1', () {
        // Arrange
        final other = s.copyWith(body: s.body.copyWith(fontSize: 99));

        // Act
        final result = s.lerp(other, 1);

        // Assert
        expect(result.body.fontSize, 99);
        expect(result.h1.fontSize, s.h1.fontSize);
      });

      test('should lerp the new styles when lerp t is 1', () {
        // Arrange
        final other = s.copyWith(
          bodySmall: s.bodySmall.copyWith(fontSize: 98),
          labelStrong: s.labelStrong.copyWith(fontSize: 97),
          captionStrong: s.captionStrong.copyWith(fontSize: 96),
          captionSemibold: s.captionSemibold.copyWith(fontSize: 95),
        );

        // Act
        final result = s.lerp(other, 1);

        // Assert
        expect(result.bodySmall.fontSize, 98);
        expect(result.labelStrong.fontSize, 97);
        expect(result.captionStrong.fontSize, 96);
        expect(result.captionSemibold.fontSize, 95);
      });
    });

    group('copyWith', () {
      test('should replace only the given style when copyWith is called', () {
        // Arrange
        const custom = TextStyle(fontSize: 99);

        // Act
        final result = s.copyWith(body: custom);

        // Assert
        expect(result.body, custom);
        expect(result.priceLarge, s.priceLarge);
      });
    });
  });
}
