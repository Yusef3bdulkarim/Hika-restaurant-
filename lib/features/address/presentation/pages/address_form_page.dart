import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/l10n/generated/app_localizations.dart';
import '../../../../core/launcher/dial_phone.dart';
import '../../../../core/launcher/url_launcher_service.dart';
import '../../../../core/theme/hika_motion.dart';
import '../../../../core/theme/hika_spacing.dart';
import '../../../../core/theme/theme_context.dart';
import '../../../../core/widgets/hika_app_bar.dart';
import '../../../../core/widgets/hika_button.dart';
import '../../../../core/widgets/hika_dialog.dart';
import '../../../../core/widgets/hika_multiline_field.dart';
import '../../../../core/widgets/hika_snackbar.dart';
import '../../../app_config/domain/entities/app_config.dart';
import '../../../app_config/presentation/bloc/app_config_bloc.dart';
import '../../../auth/domain/entities/auth_reason.dart';
import '../../../auth/presentation/account_gate.dart';
import '../../../auth/presentation/bloc/auth_bloc.dart';
import '../../domain/entities/delivery_area.dart';
import '../../domain/entities/delivery_place.dart';
import '../../domain/utils/address_rules.dart';
import '../area_picker.dart';
import '../bloc/address_form_bloc.dart';
import '../bloc/areas_bloc.dart';
import '../bloc/delivery_place_bloc.dart';
import '../widgets/address_area_field.dart';
import '../widgets/address_location_block.dart';
import '../widgets/address_name_field.dart';

/// The form of a new or edited address (design `M2-07C-Address`): the location,
/// the area, the description and the name in one scroll, over the fixed save
/// button.
///
/// Closes with `true` after a save, and with nothing on back, which asks first
/// when something would be lost. A save while another account is signed in sends
/// nothing: the page closes with nothing too, and says that it is not saved. A
/// saved new address becomes the delivery place of the cart, an edited one only
/// when it already was (M20).
///
/// Needs a started [AddressFormBloc] and a started [AreasBloc] above it, and the
/// [AuthBloc], [AppConfigBloc], [DeliveryPlaceBloc] and router of the app.
class AddressFormPage extends StatefulWidget {
  const AddressFormPage({required this.uid, required this.launcher, super.key});

  /// The account the [AddressFormBloc] was started for.
  final String uid;

  /// Calls the restaurant from the areas.
  final UrlLauncherService launcher;

  @override
  State<AddressFormPage> createState() => _AddressFormPageState();
}

class _AddressFormPageState extends State<AddressFormPage> {
  final _description = TextEditingController();
  final _otherName = TextEditingController();

  // The parts that an outcome can scroll to.
  final _locationKey = GlobalKey();
  final _areaKey = GlobalKey();
  final _descriptionKey = GlobalKey();
  final _nameKey = GlobalKey();

  late final AddressFormBloc _bloc;
  late final AppLifecycleListener _lifecycle;

  AppConfig? get _config => switch (context.read<AppConfigBloc>().state) {
    AppConfigLoaded(:final config) => config,
    _ => null,
  };

  @override
  void initState() {
    super.initState();
    _bloc = context.read<AddressFormBloc>();
    _fillTexts(_bloc.state);
    _lifecycle = AppLifecycleListener(
      onResume: () => _bloc.add(const AddressResumed()),
    );
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    _description.dispose();
    _otherName.dispose();
    super.dispose();
  }

  /// Only when the form starts: after that the text comes from the fields, and
  /// setting it would move the cursor.
  void _fillTexts(AddressFormState state) {
    _description.text = state.description;
    _otherName.text = state.otherName;
  }

  /// The server saves for whoever is signed in, and the session can be lost or
  /// change while the form is open.
  Future<void> _save() async {
    // How the save before ended says nothing about this one.
    ScaffoldMessenger.of(context).clearSnackBars();
    final authBloc = context.read<AuthBloc>();
    if (authBloc.state is! AuthSignedIn) {
      // Else it opens again when the sign in closes.
      _closeKeyboard(context);
      final isSignedIn = await requireAccount(context, AuthReason.general);
      if (!isSignedIn || !mounted) return;
    }
    // A tap before this one closed the page: one more would close the one below.
    if (ModalRoute.of(context)?.isCurrent != true) return;
    switch (authBloc.state) {
      // The phone page closes a moment before the state says it is done.
      case AuthSignedIn(:final user) || AuthNeedsPhone(:final user):
        if (user.uid == widget.uid) {
          _bloc.add(const AddressSaveTapped());
        } else {
          _closeNotSaved();
        }
      case AuthGuest() || AuthUnknown():
        break;
    }
  }

  void _closeNotSaved() {
    showHikaSnackbar(context, AppLocalizations.of(context).addressSaveFailed);
    Navigator.of(context).pop();
  }

  /// The snackbar stays for a moment after the page is closed, also while it
  /// moves out.
  void _retrySave() {
    if (mounted && ModalRoute.isCurrentOf(context) == true) {
      unawaited(_save());
    }
  }

  /// Opens the areas, then does what the customer chose there.
  Future<void> _pickArea() async {
    // A tap closed it already, a screen reader did not.
    _closeKeyboard(context);
    final phone = _config?.restaurantPhone;
    final result = await showAreaPicker(
      context,
      bloc: context.read<AreasBloc>(),
      currentAreaId: _bloc.state.areaId,
      restaurantPhone: phone,
      offersPickup: false,
    );
    if (!mounted) return;
    switch (result) {
      case AreaPicked(:final areaId):
        _bloc.add(AddressAreaPicked(areaId));
      case AreaCallChosen():
        // Only offered with a phone.
        if (phone != null) await dialPhone(context, widget.launcher, phone);
      case AreaPickupChosen() || null:
        break;
    }
  }

  /// Back was stopped: while saving it only cancels the wait for the location
  /// (M5), else the question.
  Future<void> _onBackStopped() async {
    if (_bloc.state.isSaving) {
      _bloc.add(const AddressSaveCancelled());
      return;
    }
    final l10n = AppLocalizations.of(context);
    final stays = await showHikaDialog(
      context,
      title: l10n.addressLeaveTitle,
      message: l10n.addressLeaveMessage,
      actionLabel: l10n.addressLeaveStay,
      cancelLabel: l10n.addressLeaveExit,
      backResult: true,
    );
    if (stays || !mounted) return;
    Navigator.of(context).pop();
  }

  void _onOutcome(BuildContext context, AddressFormState state) {
    final l10n = AppLocalizations.of(context);
    switch (state.outcome?.kind) {
      case AddressFormOutcome.invalid:
        unawaited(_reveal(_firstMistakeKey(state.errors).currentContext));
      case AddressFormOutcome.notLocated:
        unawaited(_reveal(_locationKey.currentContext));
      case AddressFormOutcome.offline:
        _sayNotSaved(l10n.offlineTitle);
      case AddressFormOutcome.failed:
        _sayNotSaved(l10n.addressSaveFailed);
      case AddressFormOutcome.limit:
        // No retry: it would end the same way.
        final limit = _config?.maxAddresses;
        showHikaSnackbar(
          context,
          limit == null ? l10n.addressSaveFailed : l10n.addressLimit(limit),
        );
      case AddressFormOutcome.settingsFailed:
        showHikaSnackbar(
          context,
          l10n.settingsOpenFailed,
          tone: HikaSnackbarTone.error,
        );
      case AddressFormOutcome.saved:
        _finish(state);
      case null:
        break;
    }
  }

  void _sayNotSaved(String message) => showHikaSnackbar(
    context,
    message,
    actionLabel: AppLocalizations.of(context).retry,
    onAction: _retrySave,
  );

  /// In the order of the screen.
  GlobalKey _firstMistakeKey(AddressErrors errors) {
    if (errors.area != null) return _areaKey;
    if (errors.description != null) return _descriptionKey;
    return _nameKey;
  }

  void _finish(AddressFormState state) {
    _choosePlace(state);
    // The sheet of a lost session can be over the page: it goes with it.
    final route = ModalRoute.of(context);
    Navigator.of(context)
      ..popUntil((other) => other == route)
      ..pop(true);
  }

  void _choosePlace(AddressFormState state) {
    // The account can change while the save runs, and the place is the one of
    // whoever is signed in.
    final isSameAccount = switch (context.read<AuthBloc>().state) {
      AuthSignedIn(:final user) => user.uid == widget.uid,
      _ => false,
    };
    final areaId = state.areaId;
    if (!isSameAccount || areaId == null) return;
    final placeBloc = context.read<DeliveryPlaceBloc>();
    final isPlace = switch (placeBloc.state.place) {
      AddressPlace(:final addressId) => addressId == state.addressId,
      AreaPlace() || NoPlace() => false,
    };
    if (state.isEdit && !isPlace) return;
    placeBloc.add(
      DeliveryPlaceChosen(
        AddressPlace(addressId: state.addressId, areaId: areaId),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => MultiBlocListener(
    listeners: [
      BlocListener<AddressFormBloc, AddressFormState>(
        listenWhen: (prev, curr) => prev.addressId != curr.addressId,
        listener: (_, state) => _fillTexts(state),
      ),
      BlocListener<AddressFormBloc, AddressFormState>(
        listenWhen: (prev, curr) => prev.outcome != curr.outcome,
        listener: _onOutcome,
      ),
    ],
    child: _BackGuard(
      onStopped: _onBackStopped,
      child: Scaffold(
        appBar: const _AppBar(),
        // Not in the body, so an open keyboard covers it (M4).
        bottomNavigationBar: _SaveBar(onSave: _save),
        body: SingleChildScrollView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: const EdgeInsets.fromLTRB(
            HikaSpacing.screenMargin,
            HikaSpacing.sm,
            HikaSpacing.screenMargin,
            HikaSpacing.xl,
          ),
          child: _SaveLock(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: _partGap,
              children: [
                _Location(key: _locationKey),
                _Area(key: _areaKey, onTap: _pickArea),
                _Description(key: _descriptionKey, controller: _description),
                _Name(key: _nameKey, otherController: _otherName),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

/// Design value, off the 4 scale.
const _partGap = 22.0;

/// Scrolls the form only as far as needed to show the whole [part], with its
/// message at the end.
Future<void> _reveal(BuildContext? part) async {
  // The message, or the place left by the keyboard, is not laid out yet.
  await WidgetsBinding.instance.endOfFrame;
  if (part == null || !part.mounted) return;
  final box = part.findRenderObject();
  box?.showOnScreen(
    // Some space to the bars.
    rect: box.paintBounds.inflate(HikaSpacing.sm),
    duration: MediaQuery.disableAnimationsOf(part)
        ? Duration.zero
        : HikaMotion.slowIn,
    curve: Curves.easeInOutCubic,
  );
}

/// Unfocusing the scope itself would give the field its focus back when a sheet
/// over the page closes.
void _closeKeyboard(BuildContext context) =>
    FocusScope.of(context).focusedChild?.unfocus();

/// Lets back close the page only when nothing is lost (M7). The arrow of the
/// app bar asks it too.
class _BackGuard extends StatelessWidget {
  const _BackGuard({required this.onStopped, required this.child});

  final VoidCallback onStopped;
  final Widget child;

  @override
  Widget build(BuildContext context) =>
      BlocSelector<AddressFormBloc, AddressFormState, bool>(
        selector: (state) => !state.isSaving && !state.isDirty,
        builder: (context, canPop) => PopScope<bool>(
          canPop: canPop,
          onPopInvokedWithResult: (didPop, _) {
            if (!didPop) onStopped();
          },
          child: child,
        ),
      );
}

class _AppBar extends StatelessWidget implements PreferredSizeWidget {
  const _AppBar();

  @override
  Size get preferredSize => const Size.fromHeight(HikaAppBar.height);

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return BlocSelector<AddressFormBloc, AddressFormState, bool>(
      selector: (state) => state.isEdit,
      builder: (context, isEdit) =>
          HikaAppBar(title: isEdit ? l10n.addressEdit : l10n.addressNew),
    );
  }
}

/// While saving, the form looks the same but takes no tap and no text (M5). It
/// still scrolls.
class _SaveLock extends StatelessWidget {
  const _SaveLock({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) =>
      BlocSelector<AddressFormBloc, AddressFormState, bool>(
        selector: (state) => state.isSaving,
        builder: (context, isSaving) => IgnorePointer(
          ignoring: isSaving,
          child: ExcludeFocus(excluding: isSaving, child: child),
        ),
      );
}

class _Location extends StatelessWidget {
  const _Location({super.key});

  @override
  Widget build(BuildContext context) {
    final bloc = context.read<AddressFormBloc>();
    return BlocSelector<
      AddressFormBloc,
      AddressFormState,
      ({bool hasLocation, bool isLocating, LocationNote? note})
    >(
      selector: (state) => (
        hasLocation: state.location != null,
        isLocating: state.isLocating,
        note: state.note,
      ),
      builder: (context, location) => AddressLocationBlock(
        hasLocation: location.hasLocation,
        isLocating: location.isLocating,
        note: location.note,
        onLocate: () => bloc.add(const AddressLocateTapped()),
        onRemove: () => bloc.add(const AddressLocationRemoved()),
        onSettings: () => bloc.add(const AddressSettingsTapped()),
      ),
    );
  }
}

class _Area extends StatelessWidget {
  const _Area({required this.onTap, super.key});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) =>
      BlocSelector<
        AddressFormBloc,
        AddressFormState,
        ({DeliveryArea? area, bool isFilled, bool isFar, AreaError? error})
      >(
        selector: (state) => (
          area: state.area,
          isFilled: state.isAreaFilled,
          isFar: state.isFar,
          error: state.errors.area,
        ),
        builder: (context, field) => AddressAreaField(
          area: field.area,
          isFilled: field.isFilled,
          isFar: field.isFar,
          error: field.error,
          onTap: onTap,
        ),
      );
}

class _Description extends StatefulWidget {
  const _Description({required this.controller, super.key});

  final TextEditingController controller;

  static const _maxLength = 200;

  @override
  State<_Description> createState() => _DescriptionState();
}

class _DescriptionState extends State<_Description>
    with WidgetsBindingObserver {
  final _focus = FocusNode();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _focus.dispose();
    super.dispose();
  }

  /// The text field alone keeps only the line of the cursor over the keyboard.
  @override
  void didChangeMetrics() {
    if (_focus.hasFocus) unawaited(_reveal(context));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    // One for the page: a tap in any other text field does not count as
    // outside.
    return TextFieldTapRegion(
      onTapOutside: (_) => _closeKeyboard(context),
      child: BlocSelector<AddressFormBloc, AddressFormState, DescriptionError?>(
        selector: (state) => state.errors.description,
        builder: (context, error) => HikaMultilineField(
          label: l10n.addressDescription,
          controller: widget.controller,
          focusNode: _focus,
          maxLength: _Description._maxLength,
          hintText: l10n.addressDescriptionExample,
          helperText: l10n.addressDescriptionHint,
          errorText: switch (error) {
            DescriptionError.empty => l10n.addressDescriptionMissing,
            DescriptionError.short => l10n.addressDescriptionShort,
            null => null,
          },
          onChanged: (text) => context.read<AddressFormBloc>().add(
            AddressDescriptionChanged(text),
          ),
        ),
      ),
    );
  }
}

class _Name extends StatelessWidget {
  const _Name({required this.otherController, super.key});

  final TextEditingController otherController;

  @override
  Widget build(BuildContext context) {
    final bloc = context.read<AddressFormBloc>();
    return BlocBuilder<AddressFormBloc, AddressFormState>(
      buildWhen: (prev, curr) =>
          prev.labelChoice != curr.labelChoice ||
          prev.errors.name != curr.errors.name ||
          !listEquals(prev.offeredLabels, curr.offeredLabels),
      builder: (context, state) => AddressNameField(
        offered: state.offeredLabels,
        choice: state.labelChoice,
        otherController: otherController,
        error: state.errors.name,
        onChosen: (choice) => bloc.add(AddressLabelChosen(choice)),
        onOtherChanged: (text) => bloc.add(AddressOtherNameChanged(text)),
      ),
    );
  }
}

/// The fixed bar with the save button.
class _SaveBar extends StatelessWidget {
  const _SaveBar({required this.onSave});

  final VoidCallback onSave;

  /// Design value, off the 4 scale.
  static const _verticalPadding = 10.0;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final l10n = AppLocalizations.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: c.surface,
        border: Border(top: BorderSide(color: c.border)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: HikaSpacing.screenMargin,
            vertical: _verticalPadding,
          ),
          child:
              BlocSelector<
                AddressFormBloc,
                AddressFormState,
                ({bool isEdit, bool isSaving})
              >(
                selector: (state) =>
                    (isEdit: state.isEdit, isSaving: state.isSaving),
                builder: (context, save) => HikaButton.primary(
                  label: save.isEdit ? l10n.addressSaveEdit : l10n.addressSave,
                  size: HikaButtonSize.large,
                  isLoading: save.isSaving,
                  loadingLabel: l10n.addressSaving,
                  onPressed: onSave,
                ),
              ),
        ),
      ),
    );
  }
}
