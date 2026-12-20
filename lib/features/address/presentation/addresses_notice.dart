import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/l10n/generated/app_localizations.dart';
import '../../../core/widgets/hika_snackbar.dart';
import '../../app_config/presentation/bloc/app_config_bloc.dart';
import '../domain/entities/delivery_place.dart';
import 'bloc/addresses_bloc.dart';
import 'bloc/delivery_place_bloc.dart';

/// Shows each new [AddressesNotice], and makes a restored address the delivery
/// place again when it was the current one and the customer chose no other
/// place since.
class AddressesNoticeListener extends StatefulWidget {
  const AddressesNoticeListener({required this.child, super.key});

  final Widget child;

  @override
  State<AddressesNoticeListener> createState() =>
      _AddressesNoticeListenerState();
}

class _AddressesNoticeListenerState extends State<AddressesNoticeListener> {
  /// A restored address that is still the delivery place, so the place did not
  /// see the list without it yet. That list can still come, and clears it.
  DeletedAddress? _restored;

  @override
  Widget build(BuildContext context) {
    return MultiBlocListener(
      listeners: [
        BlocListener<AddressesBloc, AddressesState>(
          listenWhen: (prev, curr) =>
              curr.notice != null && curr.notice != prev.notice,
          listener: (context, state) => _onNotice(context, state.notice!),
        ),
        BlocListener<AddressesBloc, AddressesState>(
          listenWhen: (_, _) => _restored != null,
          listener: (context, _) => _keepRestored(context),
        ),
        BlocListener<DeliveryPlaceBloc, DeliveryPlaceState>(
          listenWhen: (_, _) => _restored != null,
          listener: (context, _) => _keepRestored(context),
        ),
      ],
      child: widget.child,
    );
  }

  void _onNotice(BuildContext context, AddressesNotice notice) {
    showAddressesNotice(context, notice);
    switch (notice) {
      case AddressRestoredNotice(:final deleted) when deleted.wasCurrent:
        _chooseRestored(context, deleted);
      // Deleted again: it must not come back by itself.
      case AddressDeletedNotice(:final deleted)
          when deleted.address.id == _restored?.address.id:
        _restored = null;
      case AddressDeletedNotice() ||
          AddressDeleteFailedNotice() ||
          AddressRestoredNotice() ||
          AddressRestoreFailedNotice():
        break;
    }
  }

  void _chooseRestored(BuildContext context, DeletedAddress deleted) {
    final placeBloc = context.read<DeliveryPlaceBloc>();
    if (!_canBePlace(deleted, placeBloc.state)) return;
    _restored = placeBloc.state.place is NoPlace ? null : deleted;
    placeBloc.add(_chosen(deleted));
  }

  /// Chooses [_restored] once more when the late list without it cleared the
  /// place. It waits for the list to show it, so a new delete is not undone.
  void _keepRestored(BuildContext context) {
    final restored = _restored;
    if (restored == null) return;
    final placeBloc = context.read<DeliveryPlaceBloc>();
    if (!_canBePlace(restored, placeBloc.state)) {
      _restored = null;
      return;
    }
    final isListed = context.read<AddressesBloc>().state.addresses.any(
      (saved) => saved.address.id == restored.address.id,
    );
    if (placeBloc.state.place is! NoPlace || !isListed) return;
    _restored = null;
    placeBloc.add(_chosen(restored));
  }

  /// Whether [state] is of the same account, with no place or still [deleted].
  bool _canBePlace(DeletedAddress deleted, DeliveryPlaceState state) =>
      state.uid == deleted.uid &&
      state.isReady &&
      (state.place is NoPlace || _isPlace(deleted.address.id, state));

  DeliveryPlaceChosen _chosen(DeletedAddress deleted) => DeliveryPlaceChosen(
    AddressPlace(addressId: deleted.address.id, areaId: deleted.address.areaId),
  );
}

/// Shows the snackbar of [notice]. A restored address has none: its card is
/// back.
void showAddressesNotice(BuildContext context, AddressesNotice notice) {
  final l10n = AppLocalizations.of(context);
  // Read now: the snackbar can outlive this context.
  final bloc = context.read<AddressesBloc>();
  final placeBloc = context.read<DeliveryPlaceBloc>();

  void showRetry(String message, VoidCallback onRetry) => showHikaSnackbar(
    context,
    message,
    actionLabel: l10n.retry,
    onAction: onRetry,
  );

  switch (notice) {
    case AddressDeletedNotice(:final deleted):
      showHikaUndoSnackbar(
        context,
        l10n.addressDeleted,
        () => bloc.add(AddressRestoreRequested(deleted)),
      );
    case AddressDeleteFailedNotice(
      :final id,
      :final wasCurrent,
      :final isOffline,
    ):
      showRetry(
        isOffline ? l10n.offlineTitle : l10n.addressDeleteFailed,
        () => bloc.add(
          AddressDeleteRequested(
            id: id,
            // The card is back meanwhile, and can be chosen before the retry.
            wasCurrent: wasCurrent || _isPlace(id, placeBloc.state),
          ),
        ),
      );
    case AddressRestoredNotice():
      break;
    case AddressRestoreFailedNotice(:final deleted, :final reason):
      void retry() => bloc.add(AddressRestoreRequested(deleted));
      switch (reason) {
        case RestoreFailure.offline:
          showRetry(l10n.offlineTitle, retry);
        case RestoreFailure.other:
          showRetry(l10n.addressRestoreFailed, retry);
        // No retry for these two: it would end the same way.
        case RestoreFailure.limit:
          final limit = switch (context.read<AppConfigBloc>().state) {
            AppConfigLoaded(:final config) => config.maxAddresses,
            _ => null,
          };
          showHikaSnackbar(
            context,
            limit == null
                ? l10n.addressRestoreFailed
                : l10n.addressLimit(limit),
          );
        case RestoreFailure.nameTaken:
          showHikaSnackbar(context, l10n.addressNameTaken);
      }
  }
}

/// Whether the order goes to the address [id] in [state].
bool _isPlace(String id, DeliveryPlaceState state) => switch (state.place) {
  AddressPlace(:final addressId) => addressId == id,
  AreaPlace() || NoPlace() => false,
};
