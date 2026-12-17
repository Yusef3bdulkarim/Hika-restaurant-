import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/l10n/generated/app_localizations.dart';
import '../../../../core/router/app_routes.dart';
import '../../../../core/theme/hika_radii.dart';
import '../../../../core/theme/hika_spacing.dart';
import '../../../../core/theme/hika_system_bars.dart';
import '../../../../core/theme/theme_context.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/hika_icon.dart';
import '../../../../core/widgets/hika_logo.dart';
import '../../../../core/widgets/hika_pressable.dart';
import '../../../../core/widgets/minute_ticker.dart';
import '../../../app_config/domain/utils/service_status.dart';
import '../../../app_config/presentation/bloc/app_config_bloc.dart';
import '../../../auth/presentation/bloc/auth_bloc.dart';
import '../../domain/utils/greeting.dart';

/// The red Home header (design `M3-08`): the first slivers of the page's
/// scroll view, in this order. The strip behind the status bar and the search
/// pill stay at the top, the greeting row between them scrolls away.
///
/// No fixed heights, so it grows with the font size. [clock] gives the current
/// time; tests pass a fake one.
List<Widget> homeHeaderSlivers({DateTime Function() clock = DateTime.now}) => [
  const PinnedHeaderSliver(child: _StatusBarStrip()),
  SliverToBoxAdapter(child: _GreetingRow(clock: clock)),
  const PinnedHeaderSliver(child: _SearchBar()),
];

/// Red behind the status bar, with light icons over it.
class _StatusBarStrip extends StatelessWidget {
  const _StatusBarStrip();

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: HikaSystemBars.onPrimary,
      child: ColoredBox(
        color: context.colors.primary,
        child: SizedBox(
          width: double.infinity,
          height: MediaQuery.paddingOf(context).top,
        ),
      ),
    );
  }
}

/// The logo, the greeting and the line under it. Worked out again every
/// minute, for the hour in the greeting and the opening hours.
class _GreetingRow extends StatelessWidget {
  const _GreetingRow({required this.clock});

  final DateTime Function() clock;

  // Off the spacing scale, from the design: a 48 circle with a white edge.
  static const _logo = 44.0;
  static const _logoEdge = 2.0;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return ColoredBox(
      color: c.primary,
      child: Padding(
        padding: const EdgeInsetsDirectional.fromSTEB(
          HikaSpacing.screenMargin,
          // The strip above is drawn over this row, and the hamza of «أحمد»
          // rises over its line.
          HikaSpacing.xs,
          HikaSpacing.screenMargin,
          HikaSpacing.sm,
        ),
        child: Row(
          spacing: HikaSpacing.md,
          children: [
            Padding(
              // The ring takes no space of its own.
              padding: const EdgeInsets.all(_logoEdge),
              child: HikaLogoBadge(
                size: _logo,
                ring: (width: _logoEdge, color: c.onPrimary),
              ),
            ),
            Expanded(
              child: MinuteTicker(
                clock: clock,
                builder: (context, now) => Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: HikaSpacing.xs,
                  children: [
                    _Greeting(now: now),
                    _ServiceLine(now: now),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// «مساء الخير أحمد». A guest gets «أهلا بك», an account with no name gets the
/// greeting alone.
class _Greeting extends StatelessWidget {
  const _Greeting({required this.now});

  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Semantics(
      header: true,
      child: BlocBuilder<AuthBloc, AuthState>(
        builder: (context, state) => Text(
          switch (state) {
            AuthUnknown() || AuthGuest() => l10n.homeGreetingGuest,
            AuthSignedIn(:final user) ||
            AuthNeedsPhone(:final user) => _text(l10n, user.name),
          },
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: context.textStyles.h2.copyWith(
            color: context.colors.onPrimary,
          ),
        ),
      ),
    );
  }

  String _text(AppLocalizations l10n, String? name) =>
      switch ((greetingAt(now), name)) {
        (Greeting.morning, null) => l10n.homeGreetingMorning,
        (Greeting.evening, null) => l10n.homeGreetingEvening,
        (Greeting.morning, final name?) => l10n.homeGreetingMorningName(
          firstName(name),
        ),
        (Greeting.evening, final name?) => l10n.homeGreetingEveningName(
          firstName(name),
        ),
      };
}

/// Closed: the «مغلق الآن» chip. Open: the free delivery line while that offer
/// is on. Nothing else, and nothing before the config is here.
class _ServiceLine extends StatelessWidget {
  const _ServiceLine({required this.now});

  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return BlocBuilder<AppConfigBloc, AppConfigState>(
      builder: (context, state) {
        if (state is! AppConfigLoaded) return const SizedBox.shrink();
        if (serviceStatusAt(state.config, now) case ServiceClosed(
          :final opensAt,
        )) {
          return _ClosedChip(opensAt: opensAt);
        }
        return switch (state.config.freeDeliveryMinOrder) {
          null => const SizedBox.shrink(),
          final minOrder => Text(
            l10n.offersFreeDelivery(l10n.money(minOrder)),
            style: context.textStyles.captionStrong.copyWith(
              color: context.colors.onPrimary,
            ),
          ),
        };
      },
    );
  }
}

/// «مغلق الآن نفتح 11:00 ص».
class _ClosedChip extends StatelessWidget {
  const _ClosedChip({required this.opensAt});

  /// Minute of the day it opens next; null when closed by hand.
  final int? opensAt;

  // Off the spacing scale, from the design.
  static const _minHeight = 24.0;
  static const _verticalPadding = 2.0;
  static const _icon = 13.0;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final l10n = AppLocalizations.of(context);
    final opensAt = this.opensAt;
    return Container(
      constraints: const BoxConstraints(minHeight: _minHeight),
      padding: const EdgeInsets.symmetric(
        horizontal: HikaSpacing.sm,
        vertical: _verticalPadding,
      ),
      decoration: BoxDecoration(
        color: c.surfaceMuted,
        borderRadius: BorderRadius.circular(HikaRadii.sm),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: HikaSpacing.inline,
        children: [
          HikaIcon(HikaIcons.moon, size: _icon, color: c.textSecondary),
          Flexible(
            child: Text(
              [
                l10n.menuClosedTitle,
                if (opensAt != null)
                  l10n.menuClosedOpensAt(l10n.minuteOfDay(opensAt)),
              ].join(' '),
              style: context.textStyles.micro.copyWith(color: c.textSecondary),
            ),
          ),
        ],
      ),
    );
  }
}

/// The red bar with the search pill, the bottom of the header. The pill is a
/// button that opens the Search page, not a field.
class _SearchBar extends StatelessWidget {
  const _SearchBar();

  // Off the spacing and radii scales, from the design.
  static const _radius = 24.0;
  static const _icon = 22.0;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final l10n = AppLocalizations.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: c.primary,
        borderRadius: const BorderRadius.vertical(
          bottom: Radius.circular(_radius),
        ),
      ),
      child: Padding(
        padding: const EdgeInsetsDirectional.fromSTEB(
          HikaSpacing.screenMargin,
          HikaSpacing.xs,
          HikaSpacing.screenMargin,
          HikaSpacing.lg,
        ),
        child: HikaPressable(
          onTap: () => unawaited(context.pushNamed(AppRoutes.searchName)),
          semanticLabel: l10n.searchInMenu,
          builder: (context, _) => Container(
            constraints: const BoxConstraints(
              minHeight: HikaSpacing.minTouchTarget,
            ),
            padding: const EdgeInsets.symmetric(
              horizontal: HikaSpacing.lg,
              vertical: HikaSpacing.xs,
            ),
            decoration: BoxDecoration(
              color: c.surface,
              borderRadius: BorderRadius.circular(HikaRadii.full),
            ),
            child: Row(
              spacing: HikaSpacing.sm,
              children: [
                HikaIcon(HikaIcons.search, size: _icon, color: c.textSecondary),
                Expanded(
                  child: Text(
                    l10n.searchInMenu,
                    style: context.textStyles.body.copyWith(
                      color: c.textSecondary,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
