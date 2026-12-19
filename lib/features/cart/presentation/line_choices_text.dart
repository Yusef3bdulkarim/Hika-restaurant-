import '../../../core/l10n/generated/app_localizations.dart';
import '../../menu/presentation/widgets/meal_pick_labels.dart';
import '../domain/utils/line_details.dart';

/// The choices of a cart line in one text (S9): «متوسط وبطاطس بالجبن»,
/// «رانش 2 وباربكيو 1». Null when there are none to show.
String? lineChoicesText(AppLocalizations l10n, LineDetails details) {
  final choices = [
    if (details.size case final size?) sizeName(l10n, size),
    for (final (:name, :count) in details.flavors)
      l10n.itemFlavorCount(name, count),
    ...details.addons,
    for (final (:name, :size) in details.picks)
      size == null ? name : l10n.mealPickWithSize(name, sizeName(l10n, size)),
  ];
  return choices.isEmpty ? null : choices.reduce(l10n.menuMealComponentsJoin);
}
