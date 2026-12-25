import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/l10n/generated/app_localizations.dart';
import '../../../../core/launcher/url_launcher_service.dart';
import '../../../../core/result/api_result.dart';
import '../../../../core/theme/hika_motion.dart';
import '../../../../core/theme/hika_spacing.dart';
import '../../../../core/theme/hika_system_bars.dart';
import '../../../../core/theme/theme_context.dart';
import '../../../../core/widgets/hika_button.dart';
import '../../../../core/widgets/hika_snackbar.dart';
import '../../../../core/widgets/hika_stamp.dart';
import '../../../../core/widgets/inline_error_block.dart';
import '../../../app_config/domain/entities/branch.dart';
import '../../../app_config/presentation/bloc/app_config_bloc.dart';
import '../../../notifications/presentation/bloc/push_prompt_bloc.dart';
import '../../../notifications/presentation/widgets/push_prompt_sheet.dart';
import '../../../notifications/presentation/widgets/push_sample_cards.dart';
import '../../domain/entities/order.dart';
import '../../domain/entities/order_payment.dart';
import '../bloc/order_placed_bloc.dart';
import '../order_placed_text.dart';
import '../widgets/order_placed_card.dart';
import '../widgets/order_placed_skeleton.dart';

/// Page 19, the order was placed (design `M5-19-Confirm`; Z22-Z24, Z29).
///
/// The stamp starts at once with [number] (Z22). Without it, the stamp waits
/// for the number of the order the [OrderPlacedBloc] above reads. Once the
/// stamp is at rest, the title, the card and the buttons fade in over
/// `base` (Z24); gray bars stand for the card while the order is read. With
/// reduced motion the whole page fades in once, with the stamp. An order that
/// could not be read shows a box with «إعادة المحاولة»: the stamp and both
/// buttons stay. With no number and no order, the box and the buttons show
/// at once, in the place of the stamp.
///
/// System back is [onHome], never the checkout (Z29).
///
/// A transfer (`M5-19-Transfer`, X34) has the blue stamp. With
/// [onStillWaiting] the stamp waits for the order in any case, and never
/// starts for one that still waits for its receipt: that is no
/// confirmation, the page calls [onStillWaiting] once and shows nothing.
///
/// One second after both the stamp is at rest and the order is here, the
/// page asks once to turn the notifications on (`M5-19-PermCash`, plan 09),
/// through the [PushPromptBloc] above: only while nothing is over it, and
/// never for an order with no [pushPromptKindOf].
class OrderPlacedPage extends StatefulWidget {
  const OrderPlacedPage({
    required this.number,
    required this.launcher,
    required this.onTrack,
    required this.onHome,
    this.onStillWaiting,
    super.key,
  });

  /// The order number when the answer of the server had it, else null.
  final int? number;

  /// Opens the branch in a maps app.
  final UrlLauncherService launcher;

  /// «تتبع الطلب».
  final VoidCallback onTrack;

  /// «العودة إلى الرئيسية» and system back.
  final VoidCallback onHome;

  /// Called once with the id of an order that still waits for its receipt,
  /// so the transfer page opens in place of this one. Null = the stamp
  /// starts with [number] at once, as for cash.
  final ValueChanged<String>? onStillWaiting;

  @override
  State<OrderPlacedPage> createState() => _OrderPlacedPageState();
}

class _OrderPlacedPageState extends State<OrderPlacedPage>
    with SingleTickerProviderStateMixin {
  // Design values.
  static const _top = 36.0;

  /// From the later of the stamp and the order to the notifications sheet
  /// (plan 09 F1).
  static const _pushDelay = Duration(seconds: 1);

  /// Fades in everything under the stamp. `preserve`: the phone's reduced
  /// motion keeps the planned times, as the stamp does.
  late final AnimationController _rest = AnimationController(
    vsync: this,
    animationBehavior: AnimationBehavior.preserve,
  );

  /// Reduced motion: [_rest] waits as the stamp does, then fades with it.
  CurvedAnimation? _withStamp;
  late final Animation<double> _restOpacity;
  bool _reducedMotion = false;
  bool _calledBack = false;

  bool _isStampDone = false;

  /// Set once: the second never starts again.
  Timer? _pushTimer;

  /// The words of the notifications sheet, from the order as the second ended.
  PushPromptKind? _pushKind;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Set up once, as the stamp: a later change must not replay the page.
    if (_rest.duration != null) return;
    _reducedMotion = MediaQuery.disableAnimationsOf(context);
    if (_reducedMotion) {
      final total = HikaStamp.delay + HikaMotion.base;
      _rest.duration = total;
      _restOpacity = _withStamp = CurvedAnimation(
        parent: _rest,
        curve: Interval(
          HikaStamp.delay.inMicroseconds / total.inMicroseconds,
          1,
        ),
      );
    } else {
      _rest.duration = HikaMotion.base;
      _restOpacity = _rest;
    }
    _follow(context.read<OrderPlacedBloc>().state, inBuild: true);
  }

  @override
  void dispose() {
    _pushTimer?.cancel();
    _withStamp?.dispose();
    _rest.dispose();
    super.dispose();
  }

  /// With reduced motion the page fades in with the stamp. With no number,
  /// an order that could not be read shows the box and the buttons at once.
  /// An order that still waits calls back, after the frame when [inBuild].
  void _follow(OrderPlacedState state, {bool inBuild = false}) {
    final onStillWaiting = widget.onStillWaiting;
    final order = state.order;
    if (onStillWaiting != null && order != null && _isStillWaiting(order)) {
      if (_calledBack) return;
      _calledBack = true;
      if (inBuild) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) onStillWaiting(order.id);
        });
      } else {
        onStillWaiting(order.id);
      }
      return;
    }
    final hasNumber = _stampOf(state).number != null;
    final failed = switch (state.load) {
      OrderPlacedLoad.offline || OrderPlacedLoad.failed => true,
      OrderPlacedLoad.loading || OrderPlacedLoad.ready => false,
    };
    if (hasNumber ? _reducedMotion : failed) _showRest();
    _waitToAsk();
  }

  /// The number and the tone of the stamp. With
  /// [OrderPlacedPage.onStillWaiting] the number comes only with an order
  /// that does not wait any more.
  _StampFace _stampOf(OrderPlacedState state) {
    final order = state.order;
    final isTransfer = order?.payment is TransferPayment;
    if (widget.onStillWaiting == null) {
      return (number: widget.number ?? order?.number, isTransfer: isTransfer);
    }
    final number = order == null || _isStillWaiting(order)
        ? null
        : order.number;
    return (number: number, isTransfer: isTransfer);
  }

  void _onStampDone() {
    _showRest();
    _isStampDone = true;
    _waitToAsk();
  }

  /// Starts the second before the notifications sheet, once the stamp is at
  /// rest and the order is here.
  void _waitToAsk() {
    if (_pushTimer != null || !_isStampDone) return;
    if (context.read<OrderPlacedBloc>().state.order == null) return;
    _pushTimer = Timer(_pushDelay, _askForPush);
  }

  /// The second is over. With another page or a sheet over this one, nothing
  /// opens, now or later, and nothing is counted (plan 09 F7).
  void _askForPush() {
    if (ModalRoute.isCurrentOf(context) != true) return;
    final order = context.read<OrderPlacedBloc>().state.order;
    if (order == null) return;
    _pushKind = pushPromptKindOf(order);
    if (_pushKind == null) return;
    context.read<PushPromptBloc>().add(PushPromptDue(order.id));
  }

  /// Opens the notifications sheet, unless the page was covered since it
  /// asked. Says so when the notifications could not be turned on.
  Future<void> _openPushSheet() async {
    final kind = _pushKind;
    if (kind == null || ModalRoute.isCurrentOf(context) != true) return;
    final bloc = context.read<PushPromptBloc>();
    await showPushPromptSheet(context, kind: kind, bloc: bloc);
    if (!mounted || bloc.state is! PushPromptFailed) return;
    showHikaSnackbar(
      context,
      AppLocalizations.of(context).pushFailed,
      tone: HikaSnackbarTone.error,
    );
  }

  void _showRest() {
    if (_rest.isDismissed) _rest.forward();
  }

  /// Opens the branch in a maps app, or says it could not (P4).
  Future<void> _openMap() async {
    final result = await widget.launcher.openWebPage(
      _branchOf(context.read<AppConfigBloc>().state)?.mapsUrl,
    );
    if (result is ApiFailure && mounted) {
      showHikaSnackbar(
        context,
        AppLocalizations.of(context).mapsOpenFailed,
        tone: HikaSnackbarTone.error,
      );
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: false,
    onPopInvokedWithResult: (didPop, _) {
      if (!didPop) widget.onHome();
    },
    child: AnnotatedRegion(
      value: HikaSystemBars.onLight,
      child: Scaffold(
        backgroundColor: context.colors.background,
        body: MultiBlocListener(
          listeners: [
            BlocListener<OrderPlacedBloc, OrderPlacedState>(
              listener: (context, state) => _follow(state),
            ),
            BlocListener<PushPromptBloc, PushPromptState>(
              listenWhen: (_, state) => state is PushPromptReady,
              listener: (context, _) => _openPushSheet(),
            ),
          ],
          child: SafeArea(
            // The top margin leaves room for the stamp's 130 % frame.
            child: SingleChildScrollView(
              padding: const EdgeInsets.only(top: _top, bottom: HikaSpacing.lg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: _Stamp(face: _stampOf, onDone: _onStampDone),
                  ),
                  // No taps on buttons that do not show yet.
                  ListenableBuilder(
                    listenable: _rest,
                    builder: (context, child) => IgnorePointer(
                      ignoring: _restOpacity.value == 0,
                      child: child,
                    ),
                    child: FadeTransition(
                      opacity: _restOpacity,
                      child: _Rest(
                        onTrack: widget.onTrack,
                        onHome: widget.onHome,
                        onOpenMap: _openMap,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

Branch? _branchOf(AppConfigState state) => switch (state) {
  AppConfigLoaded(:final config) => config.branch,
  AppConfigInitial() || AppConfigLoading() || AppConfigError() => null,
};

/// An order still waits for its receipt: no confirmation yet.
bool _isStillWaiting(Order order) =>
    order.status == OrderStatus.awaitingReceipt;

/// The number on the stamp, null while there is none, and whether it is the
/// blue one of a transfer.
typedef _StampFace = ({int? number, bool isTransfer});

/// The stamp with the number [face] gives for the state. Its place is kept
/// while there is none.
class _Stamp extends StatelessWidget {
  const _Stamp({required this.face, required this.onDone});

  final _StampFace Function(OrderPlacedState state) face;
  final VoidCallback onDone;

  @override
  Widget build(BuildContext context) =>
      BlocSelector<OrderPlacedBloc, OrderPlacedState, _StampFace>(
        selector: face,
        builder: (context, face) => switch (face.number) {
          null => const SizedBox.square(dimension: HikaStamp.placedSize),
          final number => HikaStamp.placed(
            number: number,
            waiting: face.isTransfer,
            onDone: onDone,
          ),
        },
      );
}

/// Everything under the stamp: the order, its bars or its box, then the
/// buttons.
class _Rest extends StatelessWidget {
  const _Rest({
    required this.onTrack,
    required this.onHome,
    required this.onOpenMap,
  });

  final VoidCallback onTrack;
  final VoidCallback onHome;
  final VoidCallback onOpenMap;

  // Design values.
  static const _buttonsTop = HikaSpacing.lg;
  static const _buttonsGap = HikaSpacing.xs;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        BlocBuilder<OrderPlacedBloc, OrderPlacedState>(
          builder: (context, state) => switch ((state.load, state.order)) {
            (OrderPlacedLoad.ready, final Order order) => _Details(
              order: order,
              onOpenMap: onOpenMap,
            ),
            (OrderPlacedLoad.offline || OrderPlacedLoad.failed, _) => _Margin(
              child: InlineErrorBlock(
                message: l10n.placedLoadFailed,
                onRetry: () => context.read<OrderPlacedBloc>().add(
                  const OrderPlacedRetried(),
                ),
              ),
            ),
            // The bloc never says ready with no order: the bars are what is
            // left.
            (OrderPlacedLoad.loading || OrderPlacedLoad.ready, _) =>
              const _Margin(child: OrderPlacedSkeleton()),
          },
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(
            HikaSpacing.screenMargin,
            _buttonsTop,
            HikaSpacing.screenMargin,
            0,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: _buttonsGap,
            children: [
              HikaButton.primary(
                label: l10n.placedTrack,
                size: HikaButtonSize.large,
                onPressed: onTrack,
              ),
              HikaButton.text(label: l10n.placedHome, onPressed: onHome),
            ],
          ),
        ),
      ],
    );
  }
}

/// The box or the bars, where the title would start.
class _Margin extends StatelessWidget {
  const _Margin({required this.child});

  final Widget child;

  // Design values: the top of the title.
  static const _top = HikaSpacing.xl;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(
      HikaSpacing.screenMargin,
      _top,
      HikaSpacing.screenMargin,
      0,
    ),
    child: child,
  );
}

/// The title, its line and the card of the stored [order].
class _Details extends StatelessWidget {
  const _Details({required this.order, required this.onOpenMap});

  final Order order;
  final VoidCallback onOpenMap;

  // Design values.
  static const _titleTop = HikaSpacing.xl;
  static const _titleSide = HikaSpacing.xl;
  static const _lineTop = HikaSpacing.inline;
  static const _lineSide = HikaSpacing.xxl;
  static const _cardTop = 20.0;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final c = context.colors;
    final t = context.textStyles;
    final now = DateTime.now();
    final line = placedLineOf(l10n, order, now);
    final branch = context.select(
      (AppConfigBloc bloc) => _branchOf(bloc.state),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
            _titleSide,
            _titleTop,
            _titleSide,
            0,
          ),
          child: Semantics(
            header: true,
            child: Text(
              placedTitleOf(l10n, order),
              style: t.h1,
              textAlign: TextAlign.center,
            ),
          ),
        ),
        if (line != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(
              _lineSide,
              _lineTop,
              _lineSide,
              0,
            ),
            child: Text(
              line,
              style: t.body.copyWith(color: c.textSecondary),
              textAlign: TextAlign.center,
            ),
          ),
        Padding(
          padding: const EdgeInsets.fromLTRB(
            HikaSpacing.screenMargin,
            _cardTop,
            HikaSpacing.screenMargin,
            0,
          ),
          child: OrderPlacedCard(
            order: order,
            branch: branch,
            now: now,
            onOpenMap: onOpenMap,
          ),
        ),
      ],
    );
  }
}
