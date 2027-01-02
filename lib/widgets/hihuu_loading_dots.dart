import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';

/// Animated "hihuu..." loading indicator used across the app instead of
/// circular spinners.
class HihuuLoadingDots extends StatefulWidget {
  const HihuuLoadingDots({
    super.key,
    this.fontSize,
    this.color,
  });

  final double? fontSize;
  final Color? color;

  @override
  State<HihuuLoadingDots> createState() => _HihuuLoadingDotsState();
}

class _HihuuLoadingDotsState extends State<HihuuLoadingDots>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1200),
  )..repeat();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final style = TextStyle(
      fontSize: widget.fontSize,
      fontWeight: FontWeight.w700,
      color: widget.color ?? palette.textMuted,
      letterSpacing: -0.2,
    );

    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final step = (_controller.value * 4).floor();
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('hihuu', style: style),
            for (var i = 1; i <= 3; i++)
              Opacity(
                opacity: step >= i ? 1.0 : 0.2,
                child: Text('.', style: style),
              ),
          ],
        );
      },
    );
  }
}
