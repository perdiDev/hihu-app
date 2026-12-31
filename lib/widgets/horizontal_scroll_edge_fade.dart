import 'package:material_ui/material_ui.dart';

/// Adds dynamic left/right radial-feel edge fades to a horizontal scrollable
/// whenever there is hidden overflow content beyond the visible edge.
///
/// Uses [ShaderMask] with [BlendMode.dstIn] so it blends seamlessly over any
/// background (cards, dialogs, bottom sheets, or freeform gradients) without
/// painting mismatched solid overlay colors.
///
/// Zero extra compositing cost when all content fits without scrolling.
class HorizontalScrollEdgeFade extends StatefulWidget {
  const HorizontalScrollEdgeFade({
    super.key,
    required this.child,
    this.fadeWidth = 28.0,
    this.edgeTolerance = 1.5,
  });

  /// Must contain a horizontal [Scrollable] (e.g. [SingleChildScrollView] or
  /// [ListView] with `scrollDirection: Axis.horizontal`).
  final Widget child;

  /// Logical width of the fade region on each active edge.
  final double fadeWidth;

  /// Threshold in pixels before an edge is considered to have hidden overflow.
  final double edgeTolerance;

  @override
  State<HorizontalScrollEdgeFade> createState() =>
      _HorizontalScrollEdgeFadeState();
}

class _HorizontalScrollEdgeFadeState extends State<HorizontalScrollEdgeFade> {
  bool _showLeftFade = false;
  bool _showRightFade = false;

  void _updateFromMetrics(ScrollMetrics metrics) {
    if (metrics.axis != Axis.horizontal) return;
    if (!metrics.hasContentDimensions || !metrics.hasViewportDimension) return;

    final maxExtent = metrics.maxScrollExtent;
    final hasOverflow = maxExtent > widget.edgeTolerance;
    final showLeft = hasOverflow && metrics.pixels > widget.edgeTolerance;
    final showRight =
        hasOverflow && metrics.pixels < maxExtent - widget.edgeTolerance;

    if (showLeft != _showLeftFade || showRight != _showRightFade) {
      if (mounted) {
        setState(() {
          _showLeftFade = showLeft;
          _showRightFade = showRight;
        });
      }
    }
  }

  bool _handleScrollNotification(ScrollNotification notification) {
    if (notification.depth == 0) {
      _updateFromMetrics(notification.metrics);
    }
    return false;
  }

  bool _handleMetricsNotification(ScrollMetricsNotification notification) {
    if (notification.depth == 0) {
      _updateFromMetrics(notification.metrics);
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    Widget result = widget.child;

    if (_showLeftFade || _showRightFade) {
      result = ShaderMask(
        blendMode: BlendMode.dstIn,
        shaderCallback: (bounds) {
          final width = bounds.width;
          if (width <= 0) {
            return const LinearGradient(
              colors: [Colors.white, Colors.white],
            ).createShader(bounds);
          }

          final stop = (widget.fadeWidth / width).clamp(0.02, 0.35);
          final mid = stop * 0.48;
          final colors = <Color>[];
          final stops = <double>[];

          if (_showLeftFade) {
            colors.addAll(const [
              Color(0x00FFFFFF),
              Color(0x8AFFFFFF),
              Color(0xFFFFFFFF),
            ]);
            stops.addAll([0.0, mid, stop]);
          } else {
            colors.add(const Color(0xFFFFFFFF));
            stops.add(0.0);
          }

          if (_showRightFade) {
            colors.addAll(const [
              Color(0xFFFFFFFF),
              Color(0x8AFFFFFF),
              Color(0x00FFFFFF),
            ]);
            stops.addAll([1.0 - stop, 1.0 - mid, 1.0]);
          } else {
            colors.add(const Color(0xFFFFFFFF));
            stops.add(1.0);
          }

          return LinearGradient(
            begin: Alignment.centerLeft,
            end: Alignment.centerRight,
            colors: colors,
            stops: stops,
          ).createShader(bounds);
        },
        child: result,
      );
    }

    return NotificationListener<ScrollMetricsNotification>(
      onNotification: _handleMetricsNotification,
      child: NotificationListener<ScrollNotification>(
        onNotification: _handleScrollNotification,
        child: result,
      ),
    );
  }
}
