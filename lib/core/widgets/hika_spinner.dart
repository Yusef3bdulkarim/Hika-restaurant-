import 'package:flutter/material.dart';

/// The design's loading ring (`M1-Buttons`): a 2.5 stroke arc with round caps
/// over a faint track of the same [color].
class HikaSpinner extends StatelessWidget {
  const HikaSpinner({
    required this.size,
    required this.color,
    this.trackOpacity = 0.2,
    super.key,
  });

  final double size;
  final Color color;

  /// 0.3 on a filled primary background, 0.2 elsewhere.
  final double trackOpacity;

  @override
  Widget build(BuildContext context) {
    return SizedBox.square(
      dimension: size,
      child: CircularProgressIndicator(
        strokeWidth: 2.5,
        strokeCap: StrokeCap.round,
        color: color,
        backgroundColor: color.withValues(alpha: trackOpacity),
      ),
    );
  }
}
