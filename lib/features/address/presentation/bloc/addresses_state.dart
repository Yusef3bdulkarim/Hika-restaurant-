part of 'addresses_bloc.dart';

/// A saved [address] with the live [area] it is in.
final class SavedAddress extends Equatable {
  const SavedAddress({required this.address, required this.area});

  final Address address;

  /// Never [NoArea]: an address always has an area.
  final PlaceArea area;

  @override
  List<Object?> get props => [address, area];
}

/// A deleted [address], with all that its undo needs.
final class DeletedAddress extends Equatable {
  const DeletedAddress({
    required this.uid,
    required this.address,
    required this.wasCurrent,
  });

  /// The account it belonged to.
  final String uid;
  final Address address;

  /// Whether the order went to this address when it was deleted.
  final bool wasCurrent;

  @override
  List<Object?> get props => [uid, address, wasCurrent];
}

/// Why a deleted address did not come back.
enum RestoreFailure {
  offline,

  /// The account has the most addresses it can have again.
  limit,

  /// Another address has its name now.
  nameTaken,
  other,
}

/// One-time message from the last delete or undo. Each notice carries a growing
/// [seq], so the same notice twice in a row is still a new state.
sealed class AddressesNotice extends Equatable {
  const AddressesNotice(this.seq);

  final int seq;

  @override
  List<Object?> get props => [seq];
}

final class AddressDeletedNotice extends AddressesNotice {
  const AddressDeletedNotice(super.seq, this.deleted);

  final DeletedAddress deleted;

  @override
  List<Object?> get props => [seq, deleted];
}

/// The address is back in the list. [id] and [wasCurrent] ask for the same
/// delete again.
final class AddressDeleteFailedNotice extends AddressesNotice {
  const AddressDeleteFailedNotice(
    super.seq, {
    required this.id,
    required this.wasCurrent,
    required this.isOffline,
  });

  final String id;
  final bool wasCurrent;
  final bool isOffline;

  @override
  List<Object?> get props => [seq, id, wasCurrent, isOffline];
}

/// The server has the address again. The live list can still be behind.
final class AddressRestoredNotice extends AddressesNotice {
  const AddressRestoredNotice(super.seq, this.deleted);

  final DeletedAddress deleted;

  @override
  List<Object?> get props => [seq, deleted];
}

final class AddressRestoreFailedNotice extends AddressesNotice {
  const AddressRestoreFailedNotice(
    super.seq,
    this.deleted, {
    required this.reason,
  });

  final DeletedAddress deleted;
  final RestoreFailure reason;

  @override
  List<Object?> get props => [seq, deleted, reason];
}

final class AddressesState extends Equatable {
  const AddressesState({
    this.uid,
    this.status = ViewStatus.initial,
    this.addresses = const [],
    this.notice,
  });

  /// The account the addresses belong to. Null for a guest, and while the
  /// account is not known yet.
  final String? uid;

  /// Initial until the account is known, empty for a guest.
  final ViewStatus status;

  /// Oldest first, without the ones being deleted.
  final List<SavedAddress> addresses;

  /// Set by the delete or the undo that produced this state, null otherwise.
  final AddressesNotice? notice;

  @override
  List<Object?> get props => [uid, status, addresses, notice];
}
