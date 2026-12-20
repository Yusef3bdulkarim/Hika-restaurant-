import 'dart:async';
import 'dart:ui' show SemanticsRole;

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/l10n/generated/app_localizations.dart';
import '../../../../core/presentation/view_status.dart';
import '../../../../core/router/app_routes.dart';
import '../../../../core/theme/hika_spacing.dart';
import '../../../../core/theme/theme_context.dart';
import '../../../../core/widgets/hika_app_bar.dart';
import '../../../../core/widgets/hika_button.dart';
import '../../../../core/widgets/hika_icon.dart';
import '../../../../core/widgets/hika_illustration.dart';
import '../../../../core/widgets/state_views.dart';
import '../../../app_config/presentation/bloc/app_config_bloc.dart';
import '../../../auth/domain/entities/auth_reason.dart';
import '../../../auth/presentation/account_gate.dart';
import '../../domain/entities/address.dart';
import '../../domain/entities/delivery_place.dart';
import '../bloc/addresses_bloc.dart';
import '../bloc/delivery_place_bloc.dart';
import '../widgets/address_card.dart';
import '../widgets/address_menu_button.dart';
import '../widgets/addresses_skeleton.dart';

/// The saved addresses (design `M7-27-Addresses`): a tap on a card makes it the
/// delivery place, its menu edits or deletes it, and a fixed button adds one.
///
/// Shows no snackbar itself: the shell shows the messages of the deletes.
///
/// Needs the [AddressesBloc], [DeliveryPlaceBloc], [AppConfigBloc], `AuthBloc`
/// and router of the app above it.
class AddressesPage extends StatefulWidget {
  const AddressesPage({super.key});

  @override
  State<AddressesPage> createState() => _AddressesPageState();
}

class _AddressesPageState extends State<AddressesPage> {
  /// From the tap until the form closes, so a double tap opens one form.
  bool _isFormOpen = false;

  /// Opens the form on the address [id], or on a new one.
  Future<void> _openForm({String? id}) async {
    if (_isFormOpen) return;
    _isFormOpen = true;
    try {
      if (!await requireAccount(context, AuthReason.general)) return;
      if (!mounted) return;
      // Read now: it can change, or go, while the menu is open.
      final address = id == null ? null : _find(id);
      if (id != null && address == null) return;
      await context.push(AppRoutes.address, extra: address);
    } finally {
      _isFormOpen = false;
    }
  }

  Address? _find(String id) => context
      .read<AddressesBloc>()
      .state
      .addresses
      .where((saved) => saved.address.id == id)
      .firstOrNull
      ?.address;

  void _choose(Address address) {
    final placeBloc = context.read<DeliveryPlaceBloc>();
    if (placeBloc.state.isAt(address.id)) return;
    placeBloc.add(
      DeliveryPlaceChosen(
        AddressPlace(addressId: address.id, areaId: address.areaId),
      ),
    );
  }

  void _delete(String id) => context.read<AddressesBloc>().add(
    AddressDeleteRequested(
      id: id,
      wasCurrent: context.read<DeliveryPlaceBloc>().state.isAt(id),
    ),
  );

  void _retry() => context.read<AddressesBloc>().add(const AddressesRetried());

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: HikaAppBar(title: l10n.addressesTitle),
      bottomNavigationBar: _AddBar(onAdd: _openForm),
      body: BlocSelector<AddressesBloc, AddressesState, ViewStatus>(
        selector: (state) => state.status,
        builder: (context, status) => switch (status) {
          ViewStatus.initial ||
          ViewStatus.loading => const SingleChildScrollView(
            padding: _listPadding,
            child: AddressesSkeleton(),
          ),
          ViewStatus.success ||
          ViewStatus.refreshing ||
          ViewStatus.offlineCached => _Cards(
            onChoose: _choose,
            onEdit: (id) => _openForm(id: id),
            onDelete: _delete,
          ),
          ViewStatus.empty => EmptyState(
            illustration: HikaIllustrations.noAddresses,
            title: l10n.addressesEmpty,
            message: l10n.addressesEmptyMessage,
            actionLabel: l10n.addressAdd,
            onAction: _openForm,
          ),
          ViewStatus.offlineEmpty => OfflineFullScreen(
            message: l10n.addressesOfflineMessage,
            onRetry: _retry,
          ),
          ViewStatus.error => ErrorFullScreen(
            title: l10n.addressesLoadFailed,
            message: l10n.areasLoadFailedMessage,
            onRetry: _retry,
          ),
        },
      ),
    );
  }
}

const _listPadding = EdgeInsets.fromLTRB(
  HikaSpacing.screenMargin,
  HikaSpacing.md,
  HikaSpacing.screenMargin,
  HikaSpacing.xl,
);

extension on DeliveryPlaceState {
  /// Whether the order goes to the saved address [id].
  bool isAt(String id) => switch (place) {
    AddressPlace(:final addressId) => addressId == id,
    AreaPlace() || NoPlace() => false,
  };
}

/// The addresses, oldest first.
class _Cards extends StatelessWidget {
  const _Cards({
    required this.onChoose,
    required this.onEdit,
    required this.onDelete,
  });

  /// Also called for the current address.
  final ValueChanged<Address> onChoose;

  /// Get the id: the address can change while the menu is open.
  final ValueChanged<String> onEdit;
  final ValueChanged<String> onDelete;

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    padding: _listPadding,
    child: Semantics(
      role: SemanticsRole.radioGroup,
      label: AppLocalizations.of(context).addressesTitle,
      container: true,
      explicitChildNodes: true,
      child: BlocSelector<AddressesBloc, AddressesState, List<SavedAddress>>(
        selector: (state) => state.addresses,
        builder: (context, addresses) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: HikaSpacing.md,
          children: [
            for (final saved in addresses)
              _Card(
                // Else the open menu of a deleted card acts on the next one.
                key: ValueKey(saved.address.id),
                saved: saved,
                onChoose: () => onChoose(saved.address),
                onEdit: () => onEdit(saved.address.id),
                onDelete: () => onDelete(saved.address.id),
              ),
          ],
        ),
      ),
    ),
  );
}

class _Card extends StatelessWidget {
  const _Card({
    required this.saved,
    required this.onChoose,
    required this.onEdit,
    required this.onDelete,
    super.key,
  });

  final SavedAddress saved;
  final VoidCallback onChoose;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) =>
      BlocSelector<DeliveryPlaceBloc, DeliveryPlaceState, bool>(
        selector: (state) => state.isAt(saved.address.id),
        builder: (context, isCurrent) => AddressCard(
          saved: saved,
          isCurrent: isCurrent,
          onTap: onChoose,
          onAddLocation: onEdit,
          trailing: AddressMenuButton(
            label: saved.address.label,
            onEdit: onEdit,
            onDelete: onDelete,
          ),
        ),
      );
}

/// «إضافة عنوان» under the list, off at the limit of the config with the reason
/// over it (design `M7-27-Limit`).
///
/// With no list there is no button (N12), only the space of the phone's own bar,
/// so a view that scrolls ends above it.
class _AddBar extends StatelessWidget {
  const _AddBar({required this.onAdd});

  final VoidCallback onAdd;

  /// Design value, off the 4 scale.
  static const _verticalPadding = 10.0;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return BlocSelector<AddressesBloc, AddressesState, int?>(
      selector: (state) =>
          state.status.hasContent ? state.addresses.length : null,
      builder: (context, count) => count == null
          ? const SafeArea(top: false, child: SizedBox.shrink())
          : DecoratedBox(
              decoration: BoxDecoration(
                color: c.background,
                border: Border(top: BorderSide(color: c.border)),
              ),
              child: SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: HikaSpacing.screenMargin,
                    vertical: _verticalPadding,
                  ),
                  child: _AddButton(count: count, onAdd: onAdd),
                ),
              ),
            ),
    );
  }
}

class _AddButton extends StatelessWidget {
  const _AddButton({required this.count, required this.onAdd});

  /// How many addresses there are.
  final int count;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return BlocSelector<AppConfigBloc, AppConfigState, int?>(
      selector: (state) => switch (state) {
        AppConfigLoaded(:final config) => config.maxAddresses,
        _ => null,
      },
      builder: (context, limit) {
        // With no number only the server knows, and it says so on save.
        final isFull = limit != null && count >= limit;
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: HikaSpacing.sm,
          children: [
            if (isFull)
              Text(
                l10n.addressLimit(limit),
                textAlign: TextAlign.center,
                style: context.textStyles.caption.copyWith(
                  color: context.colors.textSecondary,
                ),
              ),
            HikaButton.secondary(
              label: l10n.addressAdd,
              icon: HikaIcons.plus,
              size: HikaButtonSize.large,
              onPressed: isFull ? null : onAdd,
            ),
          ],
        );
      },
    );
  }
}
