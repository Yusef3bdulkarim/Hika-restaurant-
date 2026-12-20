import 'dart:ui' show SemanticsRole;

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/l10n/generated/app_localizations.dart';
import '../../../../core/presentation/view_status.dart';
import '../../../../core/theme/hika_spacing.dart';
import '../../../../core/theme/theme_context.dart';
import '../../../../core/widgets/hika_button.dart';
import '../../../../core/widgets/hika_icon.dart';
import '../../../../core/widgets/hika_pressable.dart';
import '../../../../core/widgets/hika_search_field.dart';
import '../../domain/entities/delivery_area.dart';
import '../../domain/utils/area_sections.dart';
import '../bloc/areas_bloc.dart';
import 'area_row.dart';
import 'areas_skeleton.dart';

/// The gap between the blocks of the sheet. Off the spacing scale, from the
/// design.
const _blockGap = 14.0;

/// The fixed part of the areas sheet (design `M2-07A-Area`), under its title:
/// why the area is asked for, and the search field when the list is long
/// enough, or while there is text in it: a live change that makes the list
/// short must not leave it filtered with no way to clear it. Reads the
/// [AreasBloc] of the context.
///
/// The field starts empty, so the query of the bloc must be blank when the
/// sheet opens.
class AreasHeader extends StatefulWidget {
  const AreasHeader({super.key});

  @override
  State<AreasHeader> createState() => _AreasHeaderState();
}

class _AreasHeaderState extends State<AreasHeader> {
  // Here and not next to the field, which comes and goes with the areas.
  final _search = TextEditingController();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        HikaSpacing.screenMargin,
        0,
        HikaSpacing.screenMargin,
        HikaSpacing.sm,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            l10n.areasSubtitle,
            style: context.textStyles.bodySmall.copyWith(
              color: context.colors.textSecondary,
            ),
          ),
          BlocSelector<AreasBloc, AreasState, bool>(
            selector: (state) => state.showSearch || state.query.isNotEmpty,
            builder: (context, showSearch) => showSearch
                ? Padding(
                    padding: const EdgeInsets.only(top: _blockGap),
                    child: HikaSearchField(
                      semanticLabel: l10n.areasSearch,
                      placeholder: l10n.areasSearch,
                      controller: _search,
                      onChanged: (query) => context.read<AreasBloc>().add(
                        AreasQueryChanged(query),
                      ),
                    ),
                  )
                : const SizedBox.shrink(),
          ),
        ],
      ),
    );
  }
}

/// The body of the areas sheet (design `M2-07A-Area`): the areas in two parts
/// and «منطقتي غير موجودة», or the skeleton, no results, offline and error
/// blocks. Reads the [AreasBloc] of the context.
///
/// It is a column: the sheet scrolls it.
class AreasList extends StatelessWidget {
  const AreasList({
    required this.currentAreaId,
    required this.onPicked,
    required this.onNotListed,
    super.key,
  });

  /// The area chosen now. Null when there is none.
  final String? currentAreaId;

  /// Gets the id of the tapped area, also when it is the current one.
  final ValueChanged<String> onPicked;

  /// A tap on «منطقتي غير موجودة».
  final VoidCallback onNotListed;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: HikaSpacing.screenMargin),
      child: BlocBuilder<AreasBloc, AreasState>(
        builder: (context, state) => switch (state.status) {
          ViewStatus.initial || ViewStatus.loading => const AreasSkeleton(),
          ViewStatus.offlineEmpty => _FailureBlock(
            icon: HikaIcons.offline,
            title: l10n.offlineTitle,
            message: l10n.areasOfflineMessage,
          ),
          // No areas at all is an error too (K7).
          ViewStatus.empty || ViewStatus.error => _FailureBlock(
            icon: HikaIcons.error,
            title: l10n.areasLoadFailed,
            message: l10n.areasLoadFailedMessage,
          ),
          ViewStatus.success ||
          ViewStatus.refreshing ||
          ViewStatus.offlineCached =>
            state.sections.isEmpty
                ? _NoResults(onNotListed: onNotListed)
                : _Sections(
                    sections: state.sections,
                    currentAreaId: currentAreaId,
                    onPicked: onPicked,
                    onNotListed: onNotListed,
                  ),
        },
      ),
    );
  }
}

class _Sections extends StatelessWidget {
  const _Sections({
    required this.sections,
    required this.currentAreaId,
    required this.onPicked,
    required this.onNotListed,
  });

  final List<AreaSection> sections;
  final String? currentAreaId;
  final ValueChanged<String> onPicked;
  final VoidCallback onNotListed;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          role: SemanticsRole.radioGroup,
          label: AppLocalizations.of(context).areasLabel,
          container: true,
          explicitChildNodes: true,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final section in sections) ...[
                _SectionTitle(section.group),
                for (final area in section.areas)
                  AreaRow(
                    // A live change can move the rows.
                    key: ValueKey(area.id),
                    area: area,
                    isCurrent: area.id == currentAreaId,
                    onTap: () => onPicked(area.id),
                  ),
              ],
            ],
          ),
        ),
        _NotListedButton(onTap: onNotListed),
      ],
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.group);

  final AreaGroup group;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: HikaSpacing.md),
      child: Semantics(
        header: true,
        child: Text(
          switch (group) {
            AreaGroup.city => l10n.areasCity,
            AreaGroup.village => l10n.areasVillages,
          },
          style: context.textStyles.captionSemibold.copyWith(
            color: context.colors.textSecondary,
          ),
        ),
      ),
    );
  }
}

class _NotListedButton extends StatelessWidget {
  const _NotListedButton({required this.onTap});

  final VoidCallback onTap;

  /// From the design.
  static const _minHeight = 52.0;
  static const _iconSize = 22.0;
  static const _gap = 10.0;

  @override
  Widget build(BuildContext context) {
    final color = context.colors.primaryDeep;
    return HikaPressable(
      onTap: onTap,
      builder: (context, _) => ConstrainedBox(
        constraints: const BoxConstraints(minHeight: _minHeight),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          spacing: _gap,
          children: [
            HikaIcon(HikaIcons.help, size: _iconSize, color: color),
            Flexible(
              child: Text(
                AppLocalizations.of(context).areasNotListed,
                style: context.textStyles.bodySemibold.copyWith(color: color),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _NoResults extends StatelessWidget {
  const _NoResults({required this.onNotListed});

  final VoidCallback onNotListed;

  /// The design's space under the field, less the padding of [AreasHeader].
  static const _top = 30.0;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: _top),
      child: Column(
        spacing: _blockGap,
        children: [
          _StateBlock(
            icon: HikaIcons.search,
            title: l10n.areasNoResults,
            message: l10n.areasNoResultsMessage,
          ),
          _NotListedButton(onTap: onNotListed),
        ],
      ),
    );
  }
}

/// No areas to show, and «إعادة المحاولة».
class _FailureBlock extends StatelessWidget {
  const _FailureBlock({
    required this.icon,
    required this.title,
    required this.message,
  });

  final HikaIcons icon;
  final String title;
  final String message;

  /// The design's space under the field, less the padding of [AreasHeader].
  static const _top = 38.0;

  /// From the design.
  static const _buttonMaxWidth = 280.0;
  static const _buttonGap = 18.0;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: _top),
      child: Column(
        spacing: _buttonGap,
        children: [
          _StateBlock(icon: icon, title: title, message: message),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: _buttonMaxWidth),
            child: HikaButton.secondary(
              label: AppLocalizations.of(context).retry,
              size: HikaButtonSize.large,
              onPressed: () =>
                  context.read<AreasBloc>().add(const AreasRetried()),
            ),
          ),
        ],
      ),
    );
  }
}

/// An icon in a circle over a title and one line.
class _StateBlock extends StatelessWidget {
  const _StateBlock({
    required this.icon,
    required this.title,
    required this.message,
  });

  final HikaIcons icon;
  final String title;
  final String message;

  /// From the design.
  static const _circleSize = 72.0;
  static const _iconSize = 32.0;
  static const _gap = 10.0;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.textStyles;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: HikaSpacing.xl),
      child: Column(
        spacing: _gap,
        children: [
          Container(
            width: _circleSize,
            height: _circleSize,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: c.surfaceMuted,
              shape: BoxShape.circle,
            ),
            child: HikaIcon(icon, size: _iconSize, color: c.textSecondary),
          ),
          Semantics(
            header: true,
            child: Text(
              title,
              textAlign: TextAlign.center,
              style: t.h2.copyWith(color: c.textPrimary),
            ),
          ),
          Text(
            message,
            textAlign: TextAlign.center,
            style: t.body.copyWith(color: c.textSecondary),
          ),
        ],
      ),
    );
  }
}
