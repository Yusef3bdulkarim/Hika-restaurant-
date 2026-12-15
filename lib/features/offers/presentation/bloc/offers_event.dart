part of 'offers_bloc.dart';

sealed class OffersEvent extends Equatable {
  const OffersEvent();

  @override
  List<Object?> get props => [];
}

/// Starts following the live menu and the live codes.
final class OffersStarted extends OffersEvent {
  const OffersStarted();
}

/// A filter chip was pressed.
final class OffersFilterChanged extends OffersEvent {
  const OffersFilterChanged(this.filter);

  final OfferFilter filter;

  @override
  List<Object?> get props => [filter];
}

/// Asks both sources again after one of them failed.
final class OffersRetried extends OffersEvent {
  const OffersRetried();
}
