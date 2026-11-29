import 'package:flutter/widgets.dart';

import '../theme/hika_motion.dart';

/// Shared press behavior for custom tap targets (buttons, icon buttons, chips).
///
/// While the pointer is down, [builder] gets `pressed: true` (to switch colors)
/// and the child scales to [HikaMotion.pressedScale] over [HikaMotion.fast].
/// With reduced motion on, only the colors change.
///
/// A null [onTap] means disabled: no taps, and `enabled: false` for screen readers.
/// When [semanticLabel] is given, it replaces the child's own semantics.
/// [checked] makes it a selectable control (chip, radio, segment): `null` = not one.
/// [inMutuallyExclusiveGroup] marks a pick-one group (radio).
class HikaPressable extends StatefulWidget {
  const HikaPressable({
    required this.onTap,
    required this.builder,
    this.semanticLabel,
    this.semanticHint,
    this.checked,
    this.inMutuallyExclusiveGroup = false,
    super.key,
  });

  final VoidCallback? onTap;
  final Widget Function(BuildContext context, bool pressed) builder;
  final String? semanticLabel;
  final String? semanticHint;
  final bool? checked;
  final bool inMutuallyExclusiveGroup;

  @override
  State<HikaPressable> createState() => _HikaPressableState();
}

class _HikaPressableState extends State<HikaPressable> {
  bool _pressed = false;

  @override
  void didUpdateWidget(HikaPressable oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Disabled mid-press (e.g. loading starts): the gesture is dropped
    // without an up or cancel, so clear the pressed look here.
    if (widget.onTap == null) _pressed = false;
  }

  void _setPressed(bool value) {
    if (_pressed != value) setState(() => _pressed = value);
  }

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onTap != null;
    final scale = _pressed && !MediaQuery.disableAnimationsOf(context)
        ? HikaMotion.pressedScale
        : 1.0;

    return MergeSemantics(
      child: Semantics(
        button: true,
        enabled: enabled,
        label: widget.semanticLabel,
        hint: widget.semanticHint,
        checked: widget.checked,
        inMutuallyExclusiveGroup: widget.inMutuallyExclusiveGroup,
        excludeSemantics: widget.semanticLabel != null,
        onTap: widget.onTap,
        child: GestureDetector(
          // The tap action comes from the Semantics above, so it survives excludeSemantics.
          excludeFromSemantics: true,
          behavior: HitTestBehavior.opaque,
          onTap: widget.onTap,
          onTapDown: enabled ? (_) => _setPressed(true) : null,
          onTapUp: enabled ? (_) => _setPressed(false) : null,
          onTapCancel: enabled ? () => _setPressed(false) : null,
          child: AnimatedScale(
            scale: scale,
            duration: HikaMotion.fast,
            child: widget.builder(context, _pressed),
          ),
        ),
      ),
    );
  }
}
