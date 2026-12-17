part of 'offers_bloc.dart';

final class OffersState extends Equatable {
  const OffersState({
    this.status = ViewStatus.initial,
    this.offers = const Offers(endingSoon: [], all: []),
    this.filter = OfferFilter.all,
    this.builtAt,
    this.codesFailed = false,
    this.itemsFailed = false,
    this.failure,
  });

  /// [ViewStatus.empty] means no offer at all. A filter with no match is a
  /// success with empty [offers].
  final ViewStatus status;

  /// The offers of [filter]. Empty unless [status] has content.
  final Offers offers;
  final OfferFilter filter;

  /// When [offers] was worked out, so the tickets show prices at the same
  /// time. Set only when [status] has content.
  final DateTime? builtAt;

  /// The codes could not be loaded and there are no older ones to show.
  final bool codesFailed;

  /// The same for the discounted items.
  final bool itemsFailed;

  /// Why no offer could be shown. Set only with no offers on screen.
  final Failure? failure;

  @override
  List<Object?> get props => [
    status,
    offers,
    filter,
    builtAt,
    codesFailed,
    itemsFailed,
    failure,
  ];
}
