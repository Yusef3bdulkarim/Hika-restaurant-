import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/l10n/generated/app_localizations.dart';
import '../../../../core/router/app_routes.dart';
import '../../../../core/theme/hika_spacing.dart';
import '../../../../core/widgets/hika_icon.dart';
import '../../../../core/widgets/hika_icon_button.dart';
import '../../../../core/widgets/hika_search_field.dart';
import '../bloc/search_bloc.dart';
import '../widgets/search_idle_view.dart';

/// The Search page (design `M3-09`): back and the search field over the
/// before-typing view ([SearchIdleView]). The keyboard opens on entry.
///
/// The page owns the field's text; the [SearchBloc] gets every change.
class SearchPage extends StatefulWidget {
  const SearchPage({super.key});

  @override
  State<SearchPage> createState() => _SearchPageState();
}

class _SearchPageState extends State<SearchPage> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _add(SearchEvent event) => context.read<SearchBloc>().add(event);

  void _onQueryChanged(String query) => _add(SearchQueryChanged(query));

  /// A recent search goes back into the field and is searched again.
  void _onRecentTap(String entry) {
    _controller.value = TextEditingValue(
      text: entry,
      selection: TextSelection.collapsed(offset: entry.length),
    );
    _onQueryChanged(entry);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _SearchHeader(
              controller: _controller,
              onChanged: _onQueryChanged,
              onSubmitted: () => _add(const SearchSubmitted()),
            ),
            Expanded(
              child: BlocBuilder<SearchBloc, SearchState>(
                builder: (context, state) {
                  if (state.hasQuery) return const SizedBox.shrink();
                  return SearchIdleView(
                    recent: state.recent,
                    bestSellers: state.bestSellerChips,
                    categories: state.categories,
                    onRecentTap: _onRecentTap,
                    onRecentRemoved: (entry) =>
                        _add(RecentSearchRemoved(entry)),
                    onRecentCleared: () => _add(const RecentSearchesCleared()),
                    onBestSellerTap: (item) => unawaited(
                      context.pushNamed(
                        AppRoutes.itemName,
                        pathParameters: {'id': item.id},
                      ),
                    ),
                    onCategoryTap: (_) {},
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Back and the search field, 64 high (design `M3-09-Search`).
class _SearchHeader extends StatelessWidget {
  const _SearchHeader({
    required this.controller,
    required this.onChanged,
    required this.onSubmitted,
  });

  final TextEditingController controller;
  final ValueChanged<String> onChanged;
  final VoidCallback onSubmitted;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Padding(
      padding: const EdgeInsetsDirectional.only(
        start: HikaSpacing.xs,
        end: HikaSpacing.screenMargin,
        top: HikaSpacing.sm,
        bottom: HikaSpacing.sm,
      ),
      child: Row(
        spacing: HikaSpacing.xs,
        children: [
          HikaIconButton.bare(
            icon: HikaIcons.back,
            semanticLabel: l10n.appBarBack,
            onPressed: () => Navigator.of(context).maybePop(),
          ),
          Expanded(
            child: HikaSearchField(
              semanticLabel: l10n.searchInMenu,
              placeholder: l10n.searchInMenu,
              controller: controller,
              autofocus: true,
              onChanged: onChanged,
              onSubmitted: (_) => onSubmitted(),
            ),
          ),
        ],
      ),
    );
  }
}
