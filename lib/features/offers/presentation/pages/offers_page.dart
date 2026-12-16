import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/l10n/generated/app_localizations.dart';
import '../../../../core/router/app_routes.dart';
import '../../../../core/theme/hika_spacing.dart';
import '../../../../core/theme/theme_context.dart';
import '../../../../core/widgets/hika_app_bar.dart';
import '../../../../core/widgets/hika_icon.dart';
import '../../../app_config/presentation/bloc/app_config_bloc.dart';
import '../../domain/entities/offers.dart';
import '../bloc/offers_bloc.dart';
import '../widgets/code_ticket.dart';
import '../widgets/free_delivery_strip.dart';
import '../widgets/item_ticket.dart';
import '../widgets/offer_filter_chips.dart';

/// The Offers page (design `M4-14`): the filter chips, fixed under the
/// header, over the offers of the chosen filter.
class OffersPage extends StatelessWidget {
  const OffersPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: HikaAppBar(title: AppLocalizations.of(context).offersTitle),
      body: BlocBuilder<OffersBloc, OffersState>(
        builder: (context, state) {
          if (!state.status.hasContent) return const SizedBox.shrink();
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              OfferFilterChips(
                selected: state.filter,
                onSelected: (filter) =>
                    context.read<OffersBloc>().add(OffersFilterChanged(filter)),
              ),
              Expanded(
                child: _OffersList(
                  // Another filter starts at the top.
                  key: ValueKey(state.filter),
                  offers: state.offers,
                  now: state.builtAt!,
                  showFreeDelivery: state.filter == OfferFilter.all,
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

/// The free delivery strip, then «ينتهي قريبا» and «كل العروض». A group with
/// no offers is left out with its title.
class _OffersList extends StatelessWidget {
  const _OffersList({
    required this.offers,
    required this.now,
    required this.showFreeDelivery,
    super.key,
  });

  final Offers offers;

  /// The time [offers] was built at.
  final DateTime now;

  /// The strip shows on «الكل» only.
  final bool showFreeDelivery;

  static const _bottomSpace = 40.0;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return CustomScrollView(
      slivers: [
        if (showFreeDelivery) const SliverToBoxAdapter(child: _FreeDelivery()),
        if (offers.endingSoon.isNotEmpty) ...[
          SliverToBoxAdapter(
            child: _GroupTitle(l10n.offersEndingSoon, withClock: true),
          ),
          _tickets(offers.endingSoon),
        ],
        if (offers.all.isNotEmpty) ...[
          SliverToBoxAdapter(child: _GroupTitle(l10n.offersAll)),
          _tickets(offers.all),
        ],
        SliverToBoxAdapter(
          child: SizedBox(
            height: _bottomSpace + MediaQuery.paddingOf(context).bottom,
          ),
        ),
      ],
    );
  }

  Widget _tickets(List<Offer> group) => SliverPadding(
    padding: const EdgeInsets.symmetric(horizontal: HikaSpacing.screenMargin),
    sliver: SliverList.separated(
      itemCount: group.length,
      separatorBuilder: (_, _) => const SizedBox(height: HikaSpacing.md),
      itemBuilder: (context, index) => switch (group[index]) {
        final CodeOffer offer => CodeTicket(
          key: ValueKey(('code', offer.code.code)),
          offer: offer,
        ),
        final ItemOffer offer => ItemTicket(
          key: ValueKey(('item', offer.item.id)),
          offer: offer,
          now: now,
          onOpen: () => unawaited(
            context.pushNamed(
              AppRoutes.itemName,
              pathParameters: {'id': offer.item.id},
            ),
          ),
        ),
      },
    ),
  );
}

/// [FreeDeliveryStrip] when the config has the offer on, else nothing.
class _FreeDelivery extends StatelessWidget {
  const _FreeDelivery();

  /// Off the 4 scale on purpose (design `M4-14`).
  static const _topMargin = 14.0;

  @override
  Widget build(BuildContext context) {
    return BlocSelector<AppConfigBloc, AppConfigState, int?>(
      selector: (state) => switch (state) {
        AppConfigLoaded(:final config) => config.freeDeliveryMinOrder,
        AppConfigInitial() || AppConfigLoading() || AppConfigError() => null,
      },
      builder: (context, minOrder) => minOrder == null
          ? const SizedBox.shrink()
          : Padding(
              padding: const EdgeInsets.fromLTRB(
                HikaSpacing.screenMargin,
                _topMargin,
                HikaSpacing.screenMargin,
                0,
              ),
              child: FreeDeliveryStrip(minOrder: minOrder),
            ),
    );
  }
}

class _GroupTitle extends StatelessWidget {
  const _GroupTitle(this.title, {this.withClock = false});

  final String title;
  final bool withClock;

  static const _clock = 18.0;

  // Off the spacing scale, from the design.
  static const _padding = EdgeInsets.fromLTRB(
    HikaSpacing.screenMargin,
    20,
    HikaSpacing.screenMargin,
    10,
  );

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Padding(
      padding: _padding,
      child: Row(
        spacing: HikaSpacing.inline,
        children: [
          if (withClock)
            HikaIcon(HikaIcons.clock, size: _clock, color: c.warningIcon),
          Flexible(
            child: Semantics(
              header: true,
              child: Text(
                title,
                style: context.textStyles.title.copyWith(
                  fontWeight: FontWeight.w700,
                  color: c.textPrimary,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
