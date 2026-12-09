import 'package:flutter/material.dart';

import '../l10n/generated/app_localizations.dart';
import '../theme/hika_spacing.dart';
import '../theme/theme_context.dart';
import 'hika_icon.dart';
import 'hika_icon_button.dart';

/// The 56 app bar (design `M1-Navigation`) on Material `AppBar`, so `Scaffold`
/// lays it out and the status bar style follows its color.
///
/// Back comes first, only when the route can pop. The optional [title] is one
/// line in `title`, read as a header; leave it out when the page shows its own
/// heading. [actions] (usually `HikaIconButton.bare`) sit at the end, 4 apart.
class HikaAppBar extends StatelessWidget implements PreferredSizeWidget {
  const HikaAppBar({this.title, this.actions = const [], super.key});

  final String? title;
  final List<Widget> actions;

  static const height = 56.0;

  @override
  Size get preferredSize => const Size.fromHeight(height);

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    // This route, not the navigator: a sheet above a first page must not
    // add a back button to it.
    final canPop = ModalRoute.of(context)?.canPop ?? false;
    return AppBar(
      toolbarHeight: height,
      backgroundColor: c.background,
      foregroundColor: c.textPrimary,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      automaticallyImplyLeading: false,
      leadingWidth: HikaSpacing.xs + HikaSpacing.minTouchTarget,
      leading: canPop
          ? Padding(
              padding: const EdgeInsetsDirectional.only(start: HikaSpacing.xs),
              child: HikaIconButton.bare(
                icon: HikaIcons.back,
                semanticLabel: AppLocalizations.of(context).appBarBack,
                onPressed: () => Navigator.of(context).maybePop(),
              ),
            )
          : null,
      titleSpacing: canPop ? HikaSpacing.xs : HikaSpacing.screenMargin,
      titleTextStyle: context.textStyles.title.copyWith(color: c.textPrimary),
      title: switch (title) {
        final title? => Text(title),
        null => null,
      },
      actionsPadding: const EdgeInsetsDirectional.only(end: HikaSpacing.xs),
      actions: [
        for (final (i, action) in actions.indexed) ...[
          if (i > 0) const SizedBox(width: HikaSpacing.xs),
          action,
        ],
      ],
    );
  }
}
