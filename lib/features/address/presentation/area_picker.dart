import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/l10n/generated/app_localizations.dart';
import '../../../core/widgets/hika_bottom_sheet.dart';
import 'bloc/areas_bloc.dart';
import 'widgets/area_not_found_sheet.dart';
import 'widgets/areas_list.dart';

/// What the customer chose in [showAreaPicker].
sealed class AreaPickResult {
  const AreaPickResult();
}

/// An area of the list. It can be the current one.
final class AreaPicked extends AreaPickResult {
  const AreaPicked(this.areaId);

  final String areaId;
}

/// «الاتصال بالمطعم».
final class AreaCallChosen extends AreaPickResult {
  const AreaCallChosen();
}

/// «استلام من الفرع».
final class AreaPickupChosen extends AreaPickResult {
  const AreaPickupChosen();
}

/// Lets the customer pick a delivery area (design `M2-07A-Area`). «منطقتي غير
/// موجودة» opens a second sheet, and «الرجوع إلى المناطق» the list again.
///
/// The sheets are closed when it returns, and the caller acts on the result.
/// Null when either sheet was closed without a choice.
///
/// [bloc] must be started. No [restaurantPhone] → no call button, and no
/// [offersPickup] → no pickup button.
Future<AreaPickResult?> showAreaPicker(
  BuildContext context, {
  required AreasBloc bloc,
  String? currentAreaId,
  String? restaurantPhone,
  bool offersPickup = true,
}) async {
  while (true) {
    // The page can go while a sheet is open.
    if (!context.mounted) return null;
    final choice = await _showAreas(context, bloc, currentAreaId);
    if (choice == null) return null;
    if (choice.areaId case final areaId?) return AreaPicked(areaId);

    if (!context.mounted) return null;
    switch (await _showNotFound(context, restaurantPhone, offersPickup)) {
      case null:
        return null;
      case AreaNotFoundChoice.call:
        return const AreaCallChosen();
      case AreaNotFoundChoice.pickup:
        return const AreaPickupChosen();
      case AreaNotFoundChoice.back:
        continue;
    }
  }
}

/// The tapped area, or a null id for «منطقتي غير موجودة».
typedef _AreasChoice = ({String? areaId});

Future<_AreasChoice?> _showAreas(
  BuildContext context,
  AreasBloc bloc,
  String? currentAreaId,
) {
  // The field of the sheet starts empty.
  bloc.add(const AreasQueryChanged(''));
  return showHikaBottomSheet<_AreasChoice>(
    _rootContext(context),
    title: AppLocalizations.of(context).areasTitle,
    fillHeight: true,
    header: BlocProvider<AreasBloc>.value(
      value: bloc,
      child: const AreasHeader(),
    ),
    child: BlocProvider<AreasBloc>.value(
      value: bloc,
      child: Builder(
        builder: (context) => AreasList(
          currentAreaId: currentAreaId,
          onPicked: (areaId) => _close(context, (areaId: areaId)),
          onNotListed: () => _close(context, (areaId: null)),
        ),
      ),
    ),
  );
}

Future<AreaNotFoundChoice?> _showNotFound(
  BuildContext context,
  String? restaurantPhone,
  bool offersPickup,
) => showHikaBottomSheet<AreaNotFoundChoice>(
  _rootContext(context),
  child: Builder(
    builder: (context) => AreaNotFoundSheet(
      canCall: restaurantPhone != null,
      offersPickup: offersPickup,
      onChosen: (choice) => _close(context, choice),
    ),
  ),
);

// Over the shell, which hides the keyboard from its tabs.
BuildContext _rootContext(BuildContext context) =>
    Navigator.of(context, rootNavigator: true).context;

/// Closes the sheet of [context] with [result]. A second quick tap does
/// nothing: it would pop the page under the sheet.
void _close(BuildContext context, Object result) {
  if (ModalRoute.isCurrentOf(context) != true) return;
  Navigator.of(context).pop(result);
}
