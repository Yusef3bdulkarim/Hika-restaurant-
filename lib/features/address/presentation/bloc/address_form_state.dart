part of 'address_form_bloc.dart';

/// The names the form offers. [other] is the one the customer types.
enum AddressLabelChoice { home, work, other }

/// What the customer can change, as it was when the form opened.
typedef AddressFormValues = ({
  String? areaId,
  String description,
  AddressLabel? label,
});

final class AddressFormState extends Equatable {
  const AddressFormState({
    this.addressId = '',
    this.isEdit = false,
    this.opened = (areaId: null, description: '', label: null),
    this.areaId,
    this.areas,
    this.addresses = const [],
    this.description = '',
    this.labelChoice,
    this.otherName = '',
    this.errors = (area: null, description: null, name: null),
  });

  /// The same on every save of this form, also for a new address (M19). Empty
  /// until the form starts.
  final String addressId;

  /// Whether the address was already saved when the form opened.
  final bool isEdit;

  /// What [isDirty] compares with.
  final AddressFormValues opened;

  /// The chosen area. It stays when the restaurant closes or removes it.
  final String? areaId;

  /// The latest live areas, null when they are not here yet.
  final List<DeliveryArea>? areas;

  /// The latest saved addresses, with this one when it is there. Empty when
  /// they are not here yet.
  final List<Address> addresses;

  /// As typed.
  final String description;

  final AddressLabelChoice? labelChoice;

  /// As typed. It stays while another name is chosen (M2).
  final String otherName;

  final AddressErrors errors;

  /// The live [areaId], which can be closed. Null when nothing is chosen, the
  /// restaurant removed it, or the areas are not here yet.
  DeliveryArea? get area =>
      areas?.where((area) => area.id == areaId).firstOrNull;

  /// The name as it would be saved, null when none is chosen.
  AddressLabel? get label => switch (labelChoice) {
    null => null,
    AddressLabelChoice.home => const HomeLabel(),
    AddressLabelChoice.work => const WorkLabel(),
    AddressLabelChoice.other => OtherLabel(otherName),
  };

  /// The names to show, without the fixed ones that another address has (M2).
  /// The chosen one always shows, also when a late list has it: the save says
  /// that it is taken.
  List<AddressLabelChoice> get offeredLabels => [
    if (labelChoice == AddressLabelChoice.home || _isFree(const HomeLabel()))
      AddressLabelChoice.home,
    if (labelChoice == AddressLabelChoice.work || _isFree(const WorkLabel()))
      AddressLabelChoice.work,
    AddressLabelChoice.other,
  ];

  /// Whether leaving now loses something (M7). A typed name counts only while
  /// it is the chosen one.
  bool get isDirty =>
      (areaId: areaId, description: description, label: label) != opened;

  /// Asks the rule of the save, so a typed «البيت» takes the name too.
  bool _isFree(AddressLabel label) =>
      checkAddress(
        areaId: areaId,
        description: description,
        label: label,
        addressId: addressId,
        addresses: addresses,
        areas: const [],
      ).name !=
      NameError.taken;

  AddressFormState copyWith({
    AddressFormValues? opened,
    String? areaId,
    List<DeliveryArea>? areas,
    List<Address>? addresses,
    String? description,
    AddressLabelChoice? labelChoice,
    String? otherName,
    AddressErrors? errors,
  }) => AddressFormState(
    addressId: addressId,
    isEdit: isEdit,
    opened: opened ?? this.opened,
    areaId: areaId ?? this.areaId,
    areas: areas ?? this.areas,
    addresses: addresses ?? this.addresses,
    description: description ?? this.description,
    labelChoice: labelChoice ?? this.labelChoice,
    otherName: otherName ?? this.otherName,
    errors: errors ?? this.errors,
  );

  @override
  List<Object?> get props => [
    addressId,
    isEdit,
    opened,
    areaId,
    areas,
    addresses,
    description,
    labelChoice,
    otherName,
    errors,
  ];
}
