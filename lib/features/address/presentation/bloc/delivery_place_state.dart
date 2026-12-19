part of 'delivery_place_bloc.dart';

/// The live area of a delivery place.
sealed class PlaceArea extends Equatable {
  const PlaceArea();

  @override
  List<Object?> get props => [];
}

/// No place is chosen.
final class NoArea extends PlaceArea {
  const NoArea();
}

/// The areas are not here yet, or could not be read.
final class AreaPending extends PlaceArea {
  const AreaPending();
}

/// [area] can be closed: the place stays chosen all the same.
final class AreaFound extends PlaceArea {
  const AreaFound(this.area);

  final DeliveryArea area;

  @override
  List<Object?> get props => [area];
}

/// The restaurant removed the area. Shown like no choice, but the place stays.
final class AreaMissing extends PlaceArea {
  const AreaMissing();
}

/// One-time message from the last choice. Each notice carries a growing [seq],
/// so the same notice twice in a row is still a new state.
sealed class DeliveryPlaceNotice extends Equatable {
  const DeliveryPlaceNotice(this.seq);

  final int seq;

  @override
  List<Object?> get props => [seq];
}

/// The place is chosen but not saved on the phone, so the next start of the
/// app shows the old one.
final class DeliveryPlaceSaveFailedNotice extends DeliveryPlaceNotice {
  const DeliveryPlaceSaveFailedNotice(super.seq);
}

final class DeliveryPlaceState extends Equatable {
  const DeliveryPlaceState({
    this.uid,
    this.isReady = false,
    this.place = const NoPlace(),
    this.address,
    this.area = const NoArea(),
    this.notice,
  });

  /// The account the place belongs to. Null means no place can be chosen.
  final String? uid;

  /// Whether the stored place of [uid] was read. Until then [place] says
  /// nothing.
  final bool isReady;
  final DeliveryPlace place;

  /// The live address of [place]. Null for an area alone, or while the list
  /// does not have it yet. Right after an edit it can still be the old one,
  /// so the area comes from [place] and [area], never from here.
  final Address? address;

  /// The live area of [place].
  final PlaceArea area;

  /// Set by the choice that produced this state, null otherwise.
  final DeliveryPlaceNotice? notice;

  @override
  List<Object?> get props => [uid, isReady, place, address, area, notice];
}
