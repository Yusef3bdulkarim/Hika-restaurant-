part of 'address_form_bloc.dart';

/// The names the form offers. [other] is the one the customer types.
enum AddressLabelChoice { home, work, other }

/// Why there is no new location. [denied] is for good: after a refusal that can
/// be asked again there is no note (M11).
enum LocationNote { denied, approximate, serviceOff, failed }

/// What the page does once. [notLocated] is a save that waited for a location
/// that did not come: nothing is saved, and there can be no note (M11, M18).
enum AddressFormOutcome {
  invalid,
  notLocated,
  offline,
  failed,
  limit,
  settingsFailed,
  saved,
}

const AddressErrors _noErrors = (area: null, description: null, name: null);

/// What the customer can change, as it was when the form opened.
typedef AddressFormValues = ({
  GeoLocation? location,
  String? areaId,
  String description,
  AddressLabel? label,
});

final class AddressFormState extends Equatable {
  const AddressFormState({
    this.addressId = '',
    this.isEdit = false,
    this.opened = (location: null, areaId: null, description: '', label: null),
    this.location,
    this.isLocating = false,
    this.note,
    this.areaId,
    this.isAreaFilled = false,
    this.areas,
    this.addresses = const [],
    this.description = '',
    this.labelChoice,
    this.otherName = '',
    this.errors = _noErrors,
    this.isSaving = false,
    this.outcome,
  });

  /// The same on every save of this form, also for a new address (M19). Empty
  /// until the form starts.
  final String addressId;

  /// Whether the address was already saved when the form opened.
  final bool isEdit;

  /// What [isDirty] compares with.
  final AddressFormValues opened;

  /// Null when the customer did not share it. It stays while a new one is read,
  /// and when that fails (M17).
  final GeoLocation? location;

  /// Whether the phone is being read. There is no [note] meanwhile.
  final bool isLocating;

  final LocationNote? note;

  /// The chosen area. It stays when the restaurant closes or removes it.
  final String? areaId;

  /// Whether the app filled [areaId] from [location], and the customer did not
  /// choose it (M15).
  final bool isAreaFilled;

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

  /// Whether a save is running, also while it waits for the location. Nothing
  /// the customer does changes the form meanwhile (M5), and only that wait can be
  /// cancelled.
  final bool isSaving;

  /// The last one stays until the next: react only when it changes. `seq` grows
  /// with each one, so the same twice is two.
  final ({AddressFormOutcome kind, int seq})? outcome;

  /// The live [areaId], which can be closed. Null when nothing is chosen, the
  /// restaurant removed it, or the areas are not here yet.
  DeliveryArea? get area =>
      areas?.where((area) => area.id == areaId).firstOrNull;

  /// Whether a new location can change the area: the customer chose none, or
  /// the restaurant removed it (M15).
  bool get _areaFollowsLocation => area == null || isAreaFilled;

  /// Whether [location] is past the limit of [area]. Never stops the save.
  bool get isFar => switch ((location, area)) {
    (final location?, final area?) => area_distance.isFar(location, area),
    _ => false,
  };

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
      (
        location: location,
        areaId: areaId,
        description: description,
        label: label,
      ) !=
      opened;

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
    GeoLocation? location,
    bool clearLocation = false,
    bool? isLocating,
    LocationNote? note,
    bool clearNote = false,
    String? areaId,
    bool clearArea = false,
    bool? isAreaFilled,
    List<DeliveryArea>? areas,
    List<Address>? addresses,
    String? description,
    AddressLabelChoice? labelChoice,
    String? otherName,
    AddressErrors? errors,
    bool? isSaving,
    ({AddressFormOutcome kind, int seq})? outcome,
  }) => AddressFormState(
    addressId: addressId,
    isEdit: isEdit,
    opened: opened ?? this.opened,
    location: clearLocation ? null : location ?? this.location,
    isLocating: isLocating ?? this.isLocating,
    note: clearNote ? null : note ?? this.note,
    areaId: clearArea ? null : areaId ?? this.areaId,
    isAreaFilled: isAreaFilled ?? this.isAreaFilled,
    areas: areas ?? this.areas,
    addresses: addresses ?? this.addresses,
    description: description ?? this.description,
    labelChoice: labelChoice ?? this.labelChoice,
    otherName: otherName ?? this.otherName,
    errors: errors ?? this.errors,
    isSaving: isSaving ?? this.isSaving,
    outcome: outcome ?? this.outcome,
  );

  @override
  List<Object?> get props => [
    addressId,
    isEdit,
    opened,
    location,
    isLocating,
    note,
    areaId,
    isAreaFilled,
    areas,
    addresses,
    description,
    labelChoice,
    otherName,
    errors,
    isSaving,
    outcome,
  ];
}
