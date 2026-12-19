import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/features/address/domain/entities/address.dart';
import 'package:hika_app/features/address/domain/entities/delivery_area.dart';
import 'package:hika_app/features/address/domain/entities/geo_location.dart';
import 'package:hika_app/features/address/domain/utils/address_rules.dart';

const _noErrors = (area: null, description: null, name: null);

DeliveryArea _area({String id = 'city-a', bool isOpen = true}) => DeliveryArea(
  id: id,
  name: 'وسط البلد',
  group: AreaGroup.city,
  fee: const FixedFee(amount: 20, minutes: 30),
  minOrder: 0,
  isOpen: isOpen,
  center: const GeoLocation(lat: 27.1, lng: 29.2),
  limitKm: 1,
);

Address _address({
  String id = 'saved',
  AddressLabel label = const OtherLabel('بيت العائلة'),
  String areaId = 'city-a',
}) => Address(
  id: id,
  label: label,
  areaId: areaId,
  description: 'شارع البحر جنب المسجد الكبير',
  location: null,
  createdAt: DateTime(2026, 12, 19),
);

/// A good new address, unless a test changes it. The id `saved` makes it an
/// edit of [_address].
AddressErrors _check({
  String? areaId = 'city-a',
  String description = 'شارع البحر جنب المسجد الكبير',
  AddressLabel? label = const OtherLabel('الورشة'),
  String addressId = 'new',
  List<Address> addresses = const [],
  List<DeliveryArea>? areas,
}) => checkAddress(
  areaId: areaId,
  description: description,
  label: label,
  addressId: addressId,
  addresses: addresses,
  areas: areas ?? [_area()],
);

void main() {
  group('cleanAddressText', () {
    for (final (name, text) in [
      ('plain Arabic', 'شارع البحر أمام مدرسة الإيمان'),
      ('Arabic with hamza and madda', 'آخر شارع المؤسسة بعد البناية'),
      ('Arabic-Indic digits and a dash', 'عمارة ٥ الدور ٢ - شقة ٧'),
      ('a vowel mark', 'م\u064Fحمد'),
      ('an emoji with a variation selector', 'البيت \u2764\uFE0F \u{1F3E0}'),
    ]) {
      test('should return the text unchanged when it is $name', () {
        expect(cleanAddressText(text), text);
      });
    }

    for (final (name, char) in [
      ('U+200B zero-width space', '\u200B'),
      ('U+200C zero-width non-joiner', '\u200C'),
      ('U+200D zero-width joiner', '\u200D'),
      ('U+200E left-to-right mark', '\u200E'),
      ('U+200F right-to-left mark', '\u200F'),
      ('U+061C Arabic letter mark', '\u061C'),
      ('U+202E right-to-left override', '\u202E'),
      ('U+2067 right-to-left isolate', '\u2067'),
      ('U+FEFF byte order mark', '\uFEFF'),
      ('U+00AD soft hyphen', '\u00AD'),
      ('U+0000 null', '\u0000'),
      ('U+0008 backspace, just before tab', '\u0008'),
      ('U+000E shift out, just after carriage return', '\u000E'),
      ('U+007F delete', '\u007F'),
      ('U+0084, just before next line', '\u0084'),
      ('U+0086, just after next line', '\u0086'),
      ('U+E0001, two UTF-16 units', '\u{E0001}'),
    ]) {
      test('should remove the character without a space when it is $name', () {
        expect(cleanAddressText('$charشار$charع$char'), 'شارع');
      });
    }

    for (final (name, gap) in [
      ('line feed', '\n'),
      ('Windows line break', '\r\n'),
      ('tab', '\t'),
      ('vertical tab', '\v'),
      ('form feed', '\f'),
      ('U+0085 next line', '\u0085'),
      ('U+00A0 no-break space', '\u00A0'),
      ('U+1680 ogham space', '\u1680'),
      (
        'U+2000 to U+200A',
        String.fromCharCodes([
          for (var code = 0x2000; code <= 0x200A; code++) code,
        ]),
      ),
      ('U+2028 line separator', '\u2028'),
      ('U+2029 paragraph separator', '\u2029'),
      ('U+202F narrow no-break space', '\u202F'),
      ('U+205F mathematical space', '\u205F'),
      ('U+3000 ideographic space', '\u3000'),
      ('two spaces', '  '),
      ('mixed spaces and line breaks', ' \n\n \t '),
      ('spaces around a hidden character', ' \u200B '),
    ]) {
      test('should put one space when the words are split by $name', () {
        expect(cleanAddressText('شارع$gapالبحر'), 'شارع البحر');
      });

      test('should trim the ends when they have $name', () {
        expect(cleanAddressText('$gapشارع$gap'), 'شارع');
      });
    }

    test('should trim when a hidden character sits outside the spaces', () {
      expect(cleanAddressText('\u200F \n شارع البحر \n \u200F'), 'شارع البحر');
    });

    test('should return an empty text when nothing visible is left', () {
      expect(cleanAddressText(' \u200B\n\u200F '), '');
    });
  });

  group('checkAddress', () {
    test('should give no errors when a new address is good', () {
      expect(_check(), _noErrors);
    });

    test('should give every error when all the fields are bad', () {
      expect(_check(areaId: null, description: '', label: null), (
        area: AreaError.notChosen,
        description: DescriptionError.empty,
        name: NameError.notChosen,
      ));
    });

    group('area', () {
      final closed = _area(id: 'closed', isOpen: false);

      test('should be notChosen when there is no area', () {
        expect(_check(areaId: null).area, AreaError.notChosen);
      });

      test('should be missing when the area is not in the list', () {
        expect(_check(areaId: 'gone').area, AreaError.missing);
      });

      test('should be missing when an edit stays in a removed area', () {
        final errors = _check(
          areaId: 'gone',
          addressId: 'saved',
          addresses: [_address(areaId: 'gone')],
        );

        expect(errors.area, AreaError.missing);
      });

      test('should be closed when a new address is in a closed area', () {
        final errors = _check(areaId: 'closed', areas: [_area(), closed]);

        expect(errors.area, AreaError.closed);
      });

      test('should be good when an edit stays in its closed area', () {
        final errors = _check(
          areaId: 'closed',
          addressId: 'saved',
          addresses: [_address(areaId: 'closed')],
          areas: [_area(), closed],
        );

        expect(errors.area, isNull);
      });

      test('should be closed when an edit moves to a closed area', () {
        final errors = _check(
          areaId: 'closed',
          addressId: 'saved',
          addresses: [_address()],
          areas: [_area(), closed],
        );

        expect(errors.area, AreaError.closed);
      });

      test('should be closed when only another address is in that area', () {
        final errors = _check(
          areaId: 'closed',
          addressId: 'saved',
          addresses: [
            _address(id: 'other', areaId: 'closed'),
            _address(),
          ],
          areas: [_area(), closed],
        );

        expect(errors.area, AreaError.closed);
      });

      test('should be good when an edit moves to another open area', () {
        final errors = _check(
          areaId: 'city-b',
          addressId: 'saved',
          addresses: [_address()],
          areas: [
            _area(),
            _area(id: 'city-b'),
          ],
        );

        expect(errors.area, isNull);
      });
    });

    group('description', () {
      for (final (name, description, error) in [
        ('it is empty', '', DescriptionError.empty),
        ('it has only spaces', ' ' * 10, DescriptionError.empty),
        (
          'it has only hidden characters',
          '\u200B' * 10,
          DescriptionError.empty,
        ),
        ('it has 1 character', 'ش', DescriptionError.short),
        ('it has 9 characters', 'ش' * 9, DescriptionError.short),
        (
          'it has 9 characters after cleaning',
          ' ${'ش' * 9}\u200B\n',
          DescriptionError.short,
        ),
        ('it has 10 characters', 'ش' * 10, null),
        ('it has 10 characters after cleaning', ' ${'ش' * 10}\u200B\n', null),
        ('an emoji of two units makes it 10', '${'ش' * 8}\u{1F3E0}', null),
      ]) {
        test('should be ${error?.name ?? 'good'} when $name', () {
          expect(_check(description: description).description, error);
        });
      }
    });

    group('name', () {
      test('should be notChosen when there is no label', () {
        expect(_check(label: null).name, NameError.notChosen);
      });

      for (final (name, typed) in [
        ('empty', ''),
        ('only spaces', '   '),
        ('only hidden characters', '\u200B\u200F'),
      ]) {
        test('should be empty when the typed name is $name', () {
          expect(_check(label: OtherLabel(typed)).name, NameError.empty);
        });
      }

      for (final (name, saved, chosen) in [
        ('a second home is added', const HomeLabel(), const HomeLabel()),
        ('a second work is added', const WorkLabel(), const WorkLabel()),
        (
          'home is saved and its name is typed',
          const HomeLabel(),
          const OtherLabel('البيت'),
        ),
        (
          'work is saved and its name is typed',
          const WorkLabel(),
          const OtherLabel('العمل'),
        ),
        (
          'the name of home is saved as typed and home is chosen',
          const OtherLabel('البيت'),
          const HomeLabel(),
        ),
        (
          'the name of work is saved as typed and work is chosen',
          const OtherLabel('العمل'),
          const WorkLabel(),
        ),
        (
          'the typed name is saved',
          const OtherLabel('بيت العائلة'),
          const OtherLabel('بيت العائلة'),
        ),
        (
          'the typed name is saved in capital letters',
          const OtherLabel('GYM Club'),
          const OtherLabel('gym club'),
        ),
        (
          'the typed name is saved in small letters',
          const OtherLabel('gym club'),
          const OtherLabel('GYM CLUB'),
        ),
        (
          'the typed name is saved and has extra spaces',
          const OtherLabel('بيت العائلة'),
          const OtherLabel(' بيت\u200F  العائلة '),
        ),
      ]) {
        test('should be taken when $name', () {
          final errors = _check(
            label: chosen,
            addresses: [_address(label: saved)],
          );

          expect(errors.name, NameError.taken);
        });
      }

      test('should be good when work is added and only home is saved', () {
        final errors = _check(
          label: const WorkLabel(),
          addresses: [_address(label: const HomeLabel())],
        );

        expect(errors.name, isNull);
      });

      for (final (name, label) in <(String, AddressLabel)>[
        ('home', const HomeLabel()),
        ('a typed name', const OtherLabel('بيت العائلة')),
      ]) {
        test('should be good when an edit keeps $name', () {
          final errors = _check(
            label: label,
            addressId: 'saved',
            addresses: [_address(label: label)],
          );

          expect(errors.name, isNull);
        });
      }

      test('should be taken when an edit takes the name of another', () {
        final errors = _check(
          label: const OtherLabel('المصنع'),
          addressId: 'saved',
          addresses: [
            _address(),
            _address(id: 'other', label: const OtherLabel('المصنع')),
          ],
        );

        expect(errors.name, NameError.taken);
      });
    });
  });
}
