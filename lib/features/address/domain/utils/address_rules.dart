import 'package:hika_app/features/address/domain/entities/address.dart';
import 'package:hika_app/features/address/domain/entities/delivery_area.dart';

enum AreaError { notChosen, missing, closed }

enum DescriptionError { empty, short }

enum NameError { notChosen, empty, taken }

/// The mistake of each field, null when it is good.
typedef AddressErrors = ({
  AreaError? area,
  DescriptionError? description,
  NameError? name,
});

/// In UTF-16 units after cleaning, as the server counts.
const _descriptionMin = 10;

/// The names the app shows for the two fixed labels.
const _homeName = 'البيت';
const _workName = 'العمل';

/// Control and format characters (zero-width, bidi marks, joiners), except the
/// ones that break a line or space the text: tab to carriage return, and
/// U+0085.
final _hiddenChars = RegExp(r'(?![\t-\r\u0085])[\p{Cc}\p{Cf}]', unicode: true);

/// `\s` has every other line break and space, but not U+0085.
final _whitespace = RegExp(r'[\s\u0085]+', unicode: true);

/// [raw] as the server's `cleanText` keeps it, except for NFC, which Dart does
/// not have (H8). The hidden characters go first, so a space on each side of
/// one becomes a single space.
String cleanAddressText(String raw) =>
    raw.replaceAll(_hiddenChars, '').replaceAll(_whitespace, ' ').trim();

/// Every mistake the app can find before it sends the address (H9). The text
/// is cleaned here. An [addressId] that is not in [addresses] is a new one.
AddressErrors checkAddress({
  required String? areaId,
  required String description,
  required AddressLabel? label,
  required String addressId,
  required List<Address> addresses,
  required List<DeliveryArea> areas,
}) => (
  area: _areaError(areaId, addressId, addresses, areas),
  description: _descriptionError(description),
  name: _nameError(label, addressId, addresses),
);

/// A closed area is fine only for an edit that stays in it (A10).
AreaError? _areaError(
  String? areaId,
  String addressId,
  List<Address> addresses,
  List<DeliveryArea> areas,
) {
  if (areaId == null) return AreaError.notChosen;
  final area = areas.where((area) => area.id == areaId).firstOrNull;
  if (area == null) return AreaError.missing;
  final isUnchanged = addresses.any(
    (address) => address.id == addressId && address.areaId == areaId,
  );
  return area.isOpen || isUnchanged ? null : AreaError.closed;
}

DescriptionError? _descriptionError(String description) =>
    switch (cleanAddressText(description).length) {
      0 => DescriptionError.empty,
      < _descriptionMin => DescriptionError.short,
      _ => null,
    };

NameError? _nameError(
  AddressLabel? label,
  String addressId,
  List<Address> addresses,
) {
  if (label == null) return NameError.notChosen;
  final name = _shownName(label);
  if (name.isEmpty) return NameError.empty;
  final isTaken = addresses.any(
    (address) => address.id != addressId && _shownName(address.label) == name,
  );
  return isTaken ? NameError.taken : null;
}

/// The name as the customer sees it, so a typed «البيت» equals [HomeLabel].
/// Latin letters are equal in any case.
String _shownName(AddressLabel label) => switch (label) {
  HomeLabel() => _homeName,
  WorkLabel() => _workName,
  OtherLabel(:final name) => cleanAddressText(name).toLowerCase(),
};
