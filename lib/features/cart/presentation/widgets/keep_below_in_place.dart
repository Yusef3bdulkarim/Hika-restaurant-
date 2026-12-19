import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

/// Goes around the lines in a vertical scroll. When a line comes in, what is
/// under [child] stays where it is on the screen: the scroll moves by the
/// height that came in, in the same layout, so no frame shows the jump.
///
/// Any other new height (a line removed, an alert, a bigger font) moves what
/// is below, as usual. So does a line that comes in:
/// - while the page is hidden, or in the frame that shows it again: the
///   customer finds the scroll where it was left
/// - while the end of [child] is under the screen: nothing below is in sight,
///   and the lines in sight would jump
/// - while a scroll runs: it works with the offsets it started from.
class KeepBelowInPlace extends SingleChildRenderObjectWidget {
  const KeepBelowInPlace({
    required this.lineCount,
    required Widget super.child,
    super.key,
  });

  final int lineCount;

  static ScrollPosition? _positionOf(BuildContext context) =>
      Scrollable.maybeOf(context, axis: Axis.vertical)?.position;

  static bool _isVisible(BuildContext context) =>
      TickerMode.valuesOf(context).enabled;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderKeepBelowInPlace(
        lineCount: lineCount,
        isVisible: _isVisible(context),
        position: _positionOf(context),
      );

  @override
  void updateRenderObject(BuildContext context, RenderObject renderObject) =>
      (renderObject as _RenderKeepBelowInPlace).update(
        lineCount: lineCount,
        isVisible: _isVisible(context),
        position: _positionOf(context),
      );
}

class _RenderKeepBelowInPlace extends RenderProxyBox {
  _RenderKeepBelowInPlace({
    required this._lineCount,
    required this._isVisible,
    required this._position,
  });

  int _lineCount;
  bool _isVisible;
  ScrollPosition? _position;

  /// A line came in since the last layout.
  bool _hasNewLine = false;

  void update({
    required int lineCount,
    required bool isVisible,
    required ScrollPosition? position,
  }) {
    if (lineCount > _lineCount && isVisible && _isVisible) {
      _hasNewLine = true;
      markNeedsLayout();
    }
    _lineCount = lineCount;
    _isVisible = isVisible;
    _position = position;
  }

  @override
  void performLayout() {
    final position = _hasNewLine ? _positionToCorrect() : null;
    final oldHeight = position == null ? null : size.height;
    _hasNewLine = false;
    super.performLayout();
    // Past the end of a short page, the viewport of a SingleChildScrollView
    // brings it back in range in this same layout.
    if (oldHeight != null) position?.correctBy(size.height - oldHeight);
  }

  /// Null when the scroll must stay as it is. Called before the layout, so it
  /// reads the geometry of the last frame.
  ScrollPosition? _positionToCorrect() {
    final position = _position;
    final viewport = RenderAbstractViewport.maybeOf(this);
    if (position == null ||
        viewport == null ||
        !hasSize ||
        !position.hasPixels ||
        !position.hasViewportDimension ||
        position.isScrollingNotifier.value) {
      return null;
    }
    final end = localToGlobal(Offset(0, size.height), ancestor: viewport).dy;
    return end < position.viewportDimension ? position : null;
  }
}
