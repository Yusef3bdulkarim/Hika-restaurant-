import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/features/home/domain/utils/greeting.dart';

void main() {
  group('greetingAt', () {
    final cases = {
      (0, 0): Greeting.evening,
      (4, 59): Greeting.evening,
      (5, 0): Greeting.morning,
      (11, 59): Greeting.morning,
      (12, 0): Greeting.evening,
      (23, 59): Greeting.evening,
    };
    for (final MapEntry(key: (hour, minute), value: greeting)
        in cases.entries) {
      test('should be ${greeting.name} when the time is $hour:$minute', () {
        final now = DateTime(2026, 12, 17, hour, minute);

        expect(greetingAt(now), greeting);
      });
    }
  });

  group('firstName', () {
    const cases = {
      'أحمد': 'أحمد',
      'أحمد محمد علي': 'أحمد',
      'عبد الله محمود': 'عبد الله',
      'عبدالله محمود': 'عبدالله',
      'أبو بكر حسن': 'أبو بكر',
      'ابو بكر حسن': 'ابو بكر',
      'Ahmed Mohamed': 'Ahmed',
      'Abd Allah Mahmoud': 'Abd Allah',
      'Abdel Rahman Ali': 'Abdel Rahman',
      'Abdul Rahman Ali': 'Abdul Rahman',
      'Abu Bakr Hassan': 'Abu Bakr',
      'ABDEL RAHMAN ALI': 'ABDEL RAHMAN',
      'Abd El Rahman Ali': 'Abd El Rahman',
      'Abd Al Rahman Ali': 'Abd Al Rahman',
      'ABD EL RAHMAN ALI': 'ABD EL RAHMAN',
      'Abd El': 'Abd El',
      'Abdallah Mahmoud': 'Abdallah',
      'عبد': 'عبد',
      '  عبد   الله  محمود ': 'عبد الله',
    };
    for (final MapEntry(key: name, value: first) in cases.entries) {
      test('should be «$first» when the name is «$name»', () {
        expect(firstName(name), first);
      });
    }
  });
}
