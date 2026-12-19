import 'package:equatable/equatable.dart';
import 'package:hika_app/core/utils/search_text.dart';
import 'package:hika_app/features/address/domain/entities/delivery_area.dart';

/// The fewest areas that show the search field (K2).
const minAreasForSearch = 8;

/// One part of the areas list, never empty.
final class AreaSection extends Equatable {
  const AreaSection({required this.group, required this.areas});

  final AreaGroup group;

  /// In alphabetical order.
  final List<DeliveryArea> areas;

  @override
  List<Object?> get props => [group, areas];
}

/// The parts of the list, the city first, with the areas that match [query]
/// (K1, K2). Every query word must be in the name, in any order. A blank query
/// gives every area, and a part with no areas is left out.
List<AreaSection> areaSections(List<DeliveryArea> areas, {String query = ''}) {
  final normalized = normalizeSearch(query).text;
  final words = normalized.isEmpty ? const <String>[] : normalized.split(' ');
  final sorted = [
    for (final area in areas)
      if (matchWords(area.name, words) != null) area,
  ]..sort(_byName);
  return [
    for (final group in const [AreaGroup.city, AreaGroup.village])
      if (sorted.where((area) => area.group == group).toList()
          case final inGroup when inGroup.isNotEmpty)
        AreaSection(group: group, areas: inGroup),
  ];
}

/// Whether the list is long enough to search. Closed areas count (K2).
bool showsAreaSearch(List<DeliveryArea> areas) =>
    areas.length >= minAreasForSearch;

/// Alphabetical in the search form, so أ إ آ count as ا. The same name → by id.
int _byName(DeliveryArea a, DeliveryArea b) {
  final byName = normalizeSearch(a.name).text
      .compareTo(normalizeSearch(b.name).text);
  return byName != 0 ? byName : a.id.compareTo(b.id);
}
