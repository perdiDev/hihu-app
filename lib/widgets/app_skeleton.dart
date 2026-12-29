import 'package:material_ui/material_ui.dart';
import '../theme/app_theme.dart';

/// Theme-aware animated skeleton placeholder list replacing plain full-page
/// [CircularProgressIndicator] spinners.
///
/// Adapts automatically to all 12 theme presets via [AppPalette] and
/// [AppShapeTokens].
class AppSkeletonList extends StatefulWidget {
  const AppSkeletonList({
    super.key,
    this.count = 5,
    this.itemHeight = 72,
    this.padding = const EdgeInsets.fromLTRB(16, 12, 16, 24),
  });

  final int count;
  final double itemHeight;
  final EdgeInsetsGeometry padding;

  @override
  State<AppSkeletonList> createState() => _AppSkeletonListState();
}

class _AppSkeletonListState extends State<AppSkeletonList>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final shape = context.shape;

    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final t = Curves.easeInOut.transform(_controller.value);
        final barColor = Color.lerp(
          palette.surfaceSubtle,
          palette.hairline.withValues(alpha: palette.isDark ? 0.55 : 0.75),
          t,
        )!;
        return ListView.separated(
          physics: const NeverScrollableScrollPhysics(),
          padding: widget.padding,
          itemCount: widget.count,
          separatorBuilder: (_, __) => const SizedBox(height: 10),
          itemBuilder: (context, index) {
            return Container(
              height: widget.itemHeight,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: shape.cardDecoration(palette, showShadow: false),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  FractionallySizedBox(
                    widthFactor: index.isEven ? 0.62 : 0.48,
                    child: Container(
                      height: 12,
                      decoration: BoxDecoration(
                        color: barColor,
                        borderRadius: shape.borderRadiusOf(
                          shape.chipRadius.clamp(2, 8),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  FractionallySizedBox(
                    widthFactor: index.isEven ? 0.86 : 0.72,
                    child: Container(
                      height: 10,
                      decoration: BoxDecoration(
                        color: barColor.withValues(alpha: 0.7),
                        borderRadius: shape.borderRadiusOf(
                          shape.chipRadius.clamp(2, 8),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }
}
