import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../l10n/app_localizations.dart';
import '../models/app_theme_preset.dart';
import '../theme/app_theme.dart';

/// Centralized feedback, confirmation dialog, and bottom sheet helpers.
///
/// Keeps snackbars from stacking, enforces consistent theme tokens across
/// overlays, and removes repeated dialog/sheet boilerplate across screens.
class AppFeedback {
  const AppFeedback._();

  static void showInfo(
    BuildContext context,
    String message, {
    Duration duration = const Duration(seconds: 3),
  }) {
    _showSnackBar(
      context,
      message: message,
      icon: LucideIcons.info,
      duration: duration,
    );
  }

  static void showSuccess(
    BuildContext context,
    String message, {
    Duration duration = const Duration(seconds: 2),
  }) {
    _showSnackBar(
      context,
      message: message,
      icon: LucideIcons.circleCheck,
      iconColor: context.palette.success,
      duration: duration,
    );
  }

  static void showError(
    BuildContext context,
    String message, {
    Duration duration = const Duration(seconds: 4),
  }) {
    _showSnackBar(
      context,
      message: message,
      icon: LucideIcons.circleAlert,
      iconColor: context.palette.danger,
      duration: duration,
    );
  }

  static void showUndo(
    BuildContext context, {
    required String message,
    required String actionLabel,
    required VoidCallback onAction,
    IconData? icon,
    Color? iconColor,
    Duration duration = const Duration(seconds: 4),
  }) {
    _showSnackBar(
      context,
      message: message,
      icon: icon ?? LucideIcons.circleCheck,
      iconColor: iconColor ?? context.palette.accent,
      actionLabel: actionLabel,
      actionIcon: LucideIcons.undo2,
      onAction: onAction,
      showProgressBar: true,
      duration: duration,
    );
  }

  static void _showSnackBar(
    BuildContext context, {
    required String message,
    IconData? icon,
    Color? iconColor,
    String? actionLabel,
    IconData? actionIcon,
    VoidCallback? onAction,
    bool showProgressBar = false,
    Duration duration = const Duration(seconds: 3),
  }) {
    final messenger = ScaffoldMessenger.maybeOf(context);
    if (messenger == null) return;
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final palette = context.palette;
    final shape = context.shape;
    final isBrutalist = shape.preset == AppThemePreset.brutalist;
    final radius = isBrutalist
        ? shape.inputRadius.clamp(2.0, 6.0)
        : shape.inputRadius.clamp(12.0, 18.0);
    final surfaceColor =
        isDark ? const Color(0xFF23262F) : const Color(0xFF181A20);
    final effectiveIcon = icon ?? LucideIcons.info;
    final effectiveIconColor = iconColor ?? palette.accent;
    final hasAction = actionLabel != null && onAction != null;

    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        duration: duration,
        backgroundColor: Colors.transparent,
        elevation: 0,
        padding: EdgeInsets.zero,
        margin: const EdgeInsets.fromLTRB(16, 0, 16, 12),
        behavior: SnackBarBehavior.floating,
        dismissDirection: DismissDirection.horizontal,
        content: _FeedbackSnackBarCard(
          message: message,
          icon: effectiveIcon,
          iconColor: effectiveIconColor,
          accentColor: palette.accent,
          surfaceColor: surfaceColor,
          borderColor: isBrutalist
              ? Colors.white.withValues(alpha: 0.24)
              : Colors.white.withValues(alpha: isDark ? 0.12 : 0.08),
          borderWidth: isBrutalist ? shape.borderWidth : 1.0,
          borderRadius: radius,
          isBrutalist: isBrutalist,
          duration: duration,
          showProgressBar: showProgressBar,
          actionLabel: hasAction ? actionLabel : null,
          actionIcon: actionIcon,
          onAction: hasAction
              ? () {
                  HapticFeedback.lightImpact();
                  messenger.hideCurrentSnackBar(
                    reason: SnackBarClosedReason.action,
                  );
                  onAction();
                }
              : null,
        ),
      ),
    );
  }

  /// Displays a standardized confirmation [AlertDialog] and returns `true` only
  /// when the user explicitly confirms.
  static Future<bool> confirm(
    BuildContext context, {
    required String title,
    required String message,
    required String confirmLabel,
    String? cancelLabel,
    bool isDestructive = false,
    Widget? header,
  }) async {
    final l10n = AppLocalizations.of(context);
    final palette = context.palette;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: header == null
            ? Text(title)
            : Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  header,
                  const SizedBox(height: 8),
                  Text(title, textAlign: TextAlign.center),
                ],
              ),
        content: Text(
          message,
          textAlign: header == null ? TextAlign.start : TextAlign.center,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(cancelLabel ?? l10n.commonCancel),
          ),
          FilledButton(
            style: isDestructive
                ? FilledButton.styleFrom(
                    backgroundColor: palette.danger,
                    foregroundColor: Colors.white,
                  )
                : null,
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(confirmLabel),
          ),
        ],
      ),
    );
    return confirmed == true;
  }

  /// Shows a theme-consistent modal bottom sheet with a drag handle, safe area,
  /// keyboard insets padding, and optional title header.
  static Future<T?> showSheet<T>(
    BuildContext context, {
    String? title,
    required WidgetBuilder builder,
    double maxHeightFactor = 0.85,
  }) {
    final palette = context.palette;
    final theme = Theme.of(context);

    return showModalBottomSheet<T>(
      context: context,
      isScrollControlled: true,
      builder: (sheetContext) {
        final bottomInset = MediaQuery.viewInsetsOf(sheetContext).bottom;
        final maxHeight =
            MediaQuery.sizeOf(sheetContext).height * maxHeightFactor;
        return SafeArea(
          top: false,
          child: Padding(
            padding: EdgeInsets.only(bottom: bottomInset),
            child: ConstrainedBox(
              constraints: BoxConstraints(maxHeight: maxHeight),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const SizedBox(height: 10),
                  Center(
                    child: Container(
                      width: 36,
                      height: 4,
                      decoration: BoxDecoration(
                        color: palette.hairline,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  if (title != null) ...[
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 14, 20, 8),
                      child: Text(
                        title,
                        style: theme.textTheme.titleSmall?.copyWith(
                          color: palette.textSecondary,
                        ),
                      ),
                    ),
                  ] else
                    const SizedBox(height: 10),
                  Flexible(child: builder(sheetContext)),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _FeedbackSnackBarCard extends StatefulWidget {
  const _FeedbackSnackBarCard({
    required this.message,
    required this.icon,
    required this.iconColor,
    required this.accentColor,
    required this.surfaceColor,
    required this.borderColor,
    required this.borderWidth,
    required this.borderRadius,
    required this.isBrutalist,
    required this.duration,
    required this.showProgressBar,
    this.actionLabel,
    this.actionIcon,
    this.onAction,
  });

  final String message;
  final IconData icon;
  final Color iconColor;
  final Color accentColor;
  final Color surfaceColor;
  final Color borderColor;
  final double borderWidth;
  final double borderRadius;
  final bool isBrutalist;
  final Duration duration;
  final bool showProgressBar;
  final String? actionLabel;
  final IconData? actionIcon;
  final VoidCallback? onAction;

  @override
  State<_FeedbackSnackBarCard> createState() => _FeedbackSnackBarCardState();
}

class _FeedbackSnackBarCardState extends State<_FeedbackSnackBarCard>
    with TickerProviderStateMixin {
  AnimationController? _progressController;
  late final AnimationController _badgeController;
  late final Animation<double> _badgeScale;
  bool _acted = false;

  @override
  void initState() {
    super.initState();
    _badgeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 280),
    );
    _badgeScale = CurvedAnimation(
      parent: _badgeController,
      curve: Curves.easeOutBack,
    );
    _badgeController.forward();

    if (widget.showProgressBar) {
      _progressController = AnimationController(
        vsync: this,
        duration: widget.duration,
      )..forward();
    }
  }

  @override
  void dispose() {
    _badgeController.dispose();
    _progressController?.dispose();
    super.dispose();
  }

  void _handleAction() {
    if (_acted || widget.onAction == null) return;
    _acted = true;
    widget.onAction!();
  }

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(widget.borderRadius);
    final badgeRadius = BorderRadius.circular(
      widget.isBrutalist ? 4.0 : 10.0,
    );
    final hasAction = widget.actionLabel != null && widget.onAction != null;

    return Semantics(
      liveRegion: true,
      container: true,
      child: Container(
        decoration: BoxDecoration(
          color: widget.surfaceColor,
          borderRadius: radius,
          border: Border.all(
            color: widget.borderColor,
            width: widget.borderWidth,
          ),
          boxShadow: widget.isBrutalist
              ? [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.45),
                    offset: const Offset(3, 3),
                    blurRadius: 0,
                  ),
                ]
              : [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.32),
                    blurRadius: 20,
                    offset: const Offset(0, 8),
                  ),
                  BoxShadow(
                    color: widget.iconColor.withValues(alpha: 0.06),
                    blurRadius: 12,
                    offset: const Offset(0, 2),
                  ),
                ],
        ),
        child: ClipRRect(
          borderRadius: radius,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: EdgeInsets.fromLTRB(
                  12,
                  11,
                  hasAction ? 10 : 14,
                  widget.showProgressBar ? 10 : 11,
                ),
                child: Row(
                  children: [
                    ScaleTransition(
                      scale: _badgeScale,
                      child: FadeTransition(
                        opacity: _badgeController,
                        child: Container(
                          width: 32,
                          height: 32,
                          decoration: BoxDecoration(
                            color: widget.iconColor.withValues(alpha: 0.16),
                            borderRadius: badgeRadius,
                            border: Border.all(
                              color: widget.iconColor.withValues(alpha: 0.28),
                              width: 1,
                            ),
                          ),
                          child: Icon(
                            widget.icon,
                            size: 16,
                            color: widget.iconColor,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        widget.message,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 13.5,
                          fontWeight: FontWeight.w500,
                          height: 1.28,
                          letterSpacing: -0.1,
                        ),
                      ),
                    ),
                    if (hasAction) ...[
                      const SizedBox(width: 10),
                      _ActionPillButton(
                        label: widget.actionLabel!,
                        icon: widget.actionIcon,
                        accentColor: widget.accentColor,
                        isBrutalist: widget.isBrutalist,
                        onTap: _handleAction,
                      ),
                    ],
                  ],
                ),
              ),
              if (_progressController != null)
                SizedBox(
                  height: 3,
                  width: double.infinity,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.08),
                    ),
                    child: AnimatedBuilder(
                      animation: _progressController!,
                      builder: (context, _) {
                        final remaining =
                            (1.0 - _progressController!.value).clamp(0.0, 1.0);
                        return Align(
                          alignment: Alignment.centerLeft,
                          child: FractionallySizedBox(
                            widthFactor: remaining,
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                color:
                                    widget.accentColor.withValues(alpha: 0.9),
                                borderRadius: const BorderRadius.horizontal(
                                  right: Radius.circular(2),
                                ),
                              ),
                              child: const SizedBox.expand(),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ActionPillButton extends StatefulWidget {
  const _ActionPillButton({
    required this.label,
    required this.accentColor,
    required this.isBrutalist,
    required this.onTap,
    this.icon,
  });

  final String label;
  final IconData? icon;
  final Color accentColor;
  final bool isBrutalist;
  final VoidCallback onTap;

  @override
  State<_ActionPillButton> createState() => _ActionPillButtonState();
}

class _ActionPillButtonState extends State<_ActionPillButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final borderRadius = widget.isBrutalist
        ? BorderRadius.circular(4)
        : BorderRadius.circular(999);

    return AnimatedScale(
      scale: _pressed ? 0.94 : 1.0,
      duration: const Duration(milliseconds: 110),
      curve: Curves.easeOutCubic,
      child: Material(
        color: widget.accentColor.withValues(alpha: 0.16),
        shape: RoundedRectangleBorder(
          borderRadius: borderRadius,
          side: BorderSide(
            color: widget.accentColor.withValues(alpha: 0.45),
            width: 1,
          ),
        ),
        child: InkWell(
          onTap: widget.onTap,
          onHighlightChanged: (value) {
            if (_pressed != value) setState(() => _pressed = value);
          },
          borderRadius: borderRadius,
          splashColor: widget.accentColor.withValues(alpha: 0.25),
          highlightColor: widget.accentColor.withValues(alpha: 0.14),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 36),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (widget.icon != null) ...[
                    Icon(
                      widget.icon,
                      size: 15,
                      color: widget.accentColor,
                    ),
                    const SizedBox(width: 5),
                  ],
                  Text(
                    widget.label,
                    style: TextStyle(
                      color: widget.accentColor,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.1,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
