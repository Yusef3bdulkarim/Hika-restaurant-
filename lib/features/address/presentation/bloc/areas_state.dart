part of 'areas_bloc.dart';

final class AreasState extends Equatable {
  const AreasState({
    this.status = ViewStatus.initial,
    this.sections = const [],
    this.query = '',
    this.showSearch = false,
  });

  final ViewStatus status;

  /// The areas that match [query]. Empty with a success means no match.
  final List<AreaSection> sections;

  /// As typed.
  final String query;

  /// Whether the whole list, not only [sections], is long enough to search.
  final bool showSearch;

  @override
  List<Object?> get props => [status, sections, query, showSearch];
}
