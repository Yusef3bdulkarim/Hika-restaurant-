import 'package:flutter/material.dart';

import '../theme/theme_context.dart';

/// The 22 radio on white: 2 px ring, plus a 10 dot when [selected].
/// A disabled one (not [enabled]) has a light ring.
///
/// Drawing only: the row or card around it owns the tap and the radio
/// semantics.
class HikaRadioMark extends StatelessWidget {
  const HikaRadioMark({super.key, required this.selected, this.enabled = true});

  final bool selected;
  final bool enabled;

  static const _size = 22.0;
  static const _ring = 2.0;
  static const _dot = 10.0;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final ringColor = selected
        ? c.primary
        : enabled
        ? c.borderInput
        : c.border;

    return Container(
      width: _size,
      height: _size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: c.surface,
        shape: BoxShape.circle,
        border: Border.all(color: ringColor, width: _ring),
      ),
      child: selected
          ? Container(
              width: _dot,
              height: _dot,
              decoration: BoxDecoration(
                color: c.primary,
                shape: BoxShape.circle,
              ),
            )
          : null,
    );
  }
}
