import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../l10n/app_localizations.dart';
import '../models/app_theme_preset.dart';
import '../providers/theme_controller.dart';
import '../theme/app_theme.dart';
import '../widgets/theme_preview_card.dart';

/// Fine-grained color customization screen for the active theme preset.
/// Preserves the theme's physical shape while letting users override accent,
/// canvas background, card surface, and border colors.
class ThemeCustomizerScreen extends StatelessWidget {
  const ThemeCustomizerScreen({super.key});

  static const List<Color> _accentSwatches = <Color>[
    Color(0xFF4F8CFF),
    Color(0xFF0E9F6E),
    Color(0xFFFF5436),
    Color(0xFFEC4899),
    Color(0xFF8B5CF6),
    Color(0xFFD97706),
    Color(0xFF0EA5E9),
    Color(0xFF2D6A4F),
    Color(0xFFE11D48),
    Color(0xFF151514),
  ];

  static const List<Color> _lightSurfaceSwatches = <Color>[
    Color(0xFFFFFFFF),
    Color(0xFFF6F6F3),
    Color(0xFFFFF6F8),
    Color(0xFFF9F6EE),
    Color(0xFFEEF1F5),
    Color(0xFFF2F5F7),
  ];

  static const List<Color> _darkSurfaceSwatches = <Color>[
    Color(0xFF0E0F12),
    Color(0xFF16181D),
    Color(0xFF1B1418),
    Color(0xFF171511),
    Color(0xFF0C1016),
    Color(0xFF141D24),
  ];

  Future<void> _pickColor(
    BuildContext context, {
    required String title,
    required Color initialColor,
    required ValueChanged<String> onSelected,
  }) async {
    final hex = await showDialog<String>(
      context: context,
      builder: (_) => _ColorPickerDialog(
        title: title,
        initialColor: initialColor,
      ),
    );
    if (hex != null) onSelected(hex);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = context.palette;
    final shape = context.shape;
    final l10n = AppLocalizations.of(context);
    final themeController = context.watch<ThemeController>();
    final config = themeController.config;
    final isDark = theme.brightness == Brightness.dark;
    final surfaceSwatches = isDark ? _darkSurfaceSwatches : _lightSurfaceSwatches;

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 4,
        title: Text(l10n.themeCustomizerTitle(config.preset.name)),
        actions: [
          if (config.hasCustomColors)
            TextButton(
              onPressed: themeController.resetCustomColors,
              child: Text(l10n.themeCustomizerReset),
            ),
          const SizedBox(width: 4),
        ],
      ),
      body: Column(
        children: [
          // Pinned live preview so every color adjustment gives instant feedback.
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(left: 4, bottom: 8),
                  child: Row(
                    children: [
                      Text(l10n.themeCustomizerLivePreviewSection, style: theme.textTheme.labelSmall),
                      const Spacer(),
                      Text(
                        '${config.preset.name} · ${config.preset.badge}',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: palette.textMuted,
                          fontSize: 11.5,
                        ),
                      ),
                    ],
                  ),
                ),
                ThemeMiniAppPreview(palette: palette, shape: shape),
              ],
            ),
          ),
          Divider(height: 1, color: palette.hairline),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 36),
              children: [
                Padding(
                  padding: const EdgeInsets.only(left: 4, bottom: 8),
                  child: Text(l10n.themeCustomizerAccentSection, style: theme.textTheme.labelSmall),
                ),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: shape.cardDecoration(palette),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        spacing: 10,
                        runSpacing: 10,
                        children: [
                          for (final swatch in _accentSwatches)
                            _SwatchDot(
                              color: swatch,
                              selected: AppThemeConfig.toHex(palette.accent) ==
                                  AppThemeConfig.toHex(swatch),
                              borderColor: palette.hairline,
                              onTap: () => themeController.setCustomAccent(
                                AppThemeConfig.toHex(swatch),
                              ),
                            ),
                          _CustomSwatchButton(
                            onTap: () => _pickColor(
                              context,
                              title: l10n.themeCustomizerAccentLabel,
                              initialColor: palette.accent,
                              onSelected: themeController.setCustomAccent,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      _HexReadoutRow(
                        label: l10n.themeCustomizerCurrentAccent,
                        color: palette.accent,
                        isOverridden: config.customAccentHex != null,
                        onReset: () => themeController.setCustomAccent(null),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 22),
                Padding(
                  padding: const EdgeInsets.only(left: 4, bottom: 8),
                  child: Text(l10n.themeCustomizerSurfacesSection,
                      style: theme.textTheme.labelSmall),
                ),
                Container(
                  decoration: shape.cardDecoration(palette),
                  child: Column(
                    children: [
                      _ColorOverrideTile(
                        title: l10n.themeCustomizerCanvasBg,
                        subtitle: config.customCanvasHex ?? l10n.themeCustomizerThemeDefault,
                        color: palette.canvas,
                        isOverridden: config.customCanvasHex != null,
                        onTap: () => _pickColor(
                          context,
                          title: l10n.themeCustomizerCanvasBg,
                          initialColor: palette.canvas,
                          onSelected: themeController.setCustomCanvas,
                        ),
                        onReset: () => themeController.setCustomCanvas(null),
                      ),
                      Divider(height: 1, color: palette.hairline, indent: 14),
                      _ColorOverrideTile(
                        title: l10n.themeCustomizerCardSurface,
                        subtitle: config.customSurfaceHex ?? l10n.themeCustomizerThemeDefault,
                        color: palette.surface,
                        isOverridden: config.customSurfaceHex != null,
                        onTap: () => _pickColor(
                          context,
                          title: l10n.themeCustomizerCardSurface,
                          initialColor: palette.surface,
                          onSelected: themeController.setCustomSurface,
                        ),
                        onReset: () => themeController.setCustomSurface(null),
                      ),
                      Divider(height: 1, color: palette.hairline, indent: 14),
                      _ColorOverrideTile(
                        title: l10n.themeCustomizerBorderColor,
                        subtitle: config.customBorderHex ?? l10n.themeCustomizerThemeDefault,
                        color: palette.hairline,
                        isOverridden: config.customBorderHex != null,
                        onTap: () => _pickColor(
                          context,
                          title: l10n.themeCustomizerBorderColor,
                          initialColor: palette.hairline,
                          onSelected: themeController.setCustomBorder,
                        ),
                        onReset: () => themeController.setCustomBorder(null),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: shape.cardDecoration(palette),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l10n.themeCustomizerQuickCanvas,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: palette.textSecondary,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 10,
                        runSpacing: 10,
                        children: [
                          for (final swatch in surfaceSwatches)
                            _SwatchDot(
                              color: swatch,
                              selected: AppThemeConfig.toHex(palette.canvas) ==
                                  AppThemeConfig.toHex(swatch),
                              borderColor: palette.hairline,
                              onTap: () => themeController.setCustomCanvas(
                                AppThemeConfig.toHex(swatch),
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),

                if (config.hasCustomColors) ...[
                  const SizedBox(height: 24),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: themeController.resetCustomColors,
                      icon: const Icon(Icons.restart_alt_rounded, size: 18),
                      label: Text(l10n.themeCustomizerResetAll),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SwatchDot extends StatelessWidget {
  const _SwatchDot({
    required this.color,
    required this.selected,
    required this.borderColor,
    required this.onTap,
  });

  final Color color;
  final bool selected;
  final Color borderColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        width: 34,
        height: 34,
        decoration: BoxDecoration(
          color: color,
          shape: BoxShape.circle,
          border: Border.all(
            color: selected ? palette.textPrimary : borderColor,
            width: selected ? 2.5 : 1.0,
          ),
        ),
        child: selected
            ? Icon(
                Icons.check_rounded,
                size: 16,
                color: color.computeLuminance() > 0.56
                    ? const Color(0xFF151514)
                    : Colors.white,
              )
            : null,
      ),
    );
  }
}

class _CustomSwatchButton extends StatelessWidget {
  const _CustomSwatchButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 34,
        height: 34,
        decoration: BoxDecoration(
          color: palette.surfaceSubtle,
          shape: BoxShape.circle,
          border: Border.all(color: palette.hairline, width: 1.2),
        ),
        child: Icon(
          Icons.colorize_rounded,
          size: 16,
          color: palette.textSecondary,
        ),
      ),
    );
  }
}

class _HexReadoutRow extends StatelessWidget {
  const _HexReadoutRow({
    required this.label,
    required this.color,
    required this.isOverridden,
    required this.onReset,
  });

  final String label;
  final Color color;
  final bool isOverridden;
  final VoidCallback onReset;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Row(
      children: [
        Container(
          width: 14,
          height: 14,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(4),
            border: Border.all(color: palette.hairline),
          ),
        ),
        const SizedBox(width: 8),
        Text(
          '$label · ${AppThemeConfig.toHex(color)}',
          style: TextStyle(
            fontSize: 12,
            color: palette.textSecondary,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
        const Spacer(),
        if (isOverridden)
          TextButton(
            style: TextButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            onPressed: onReset,
            child: Text(AppLocalizations.of(context).themeCustomizerDefault),
          ),
      ],
    );
  }
}

class _ColorOverrideTile extends StatelessWidget {
  const _ColorOverrideTile({
    required this.title,
    required this.subtitle,
    required this.color,
    required this.isOverridden,
    required this.onTap,
    required this.onReset,
  });

  final String title;
  final String subtitle;
  final Color color;
  final bool isOverridden;
  final VoidCallback onTap;
  final VoidCallback onReset;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = context.palette;

    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 12, 10, 12),
        child: Row(
          children: [
            Container(
              width: 28,
              height: 28,
              decoration: BoxDecoration(
                color: color,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: palette.textMuted.withValues(alpha: 0.4)),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w500,
                      color: palette.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 1),
                  Text(
                    subtitle,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: palette.textMuted,
                      fontSize: 12,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              ),
            ),
            if (isOverridden)
              IconButton(
                tooltip: AppLocalizations.of(context).themeCustomizerResetTooltip,
                icon: Icon(
                  Icons.undo_rounded,
                  size: 18,
                  color: palette.textSecondary,
                ),
                onPressed: onReset,
              )
            else
              Icon(
                Icons.chevron_right_rounded,
                size: 20,
                color: palette.textMuted,
              ),
          ],
        ),
      ),
    );
  }
}

class _ColorPickerDialog extends StatefulWidget {
  const _ColorPickerDialog({
    required this.title,
    required this.initialColor,
  });

  final String title;
  final Color initialColor;

  @override
  State<_ColorPickerDialog> createState() => _ColorPickerDialogState();
}

class _ColorPickerDialogState extends State<_ColorPickerDialog> {
  late double _r;
  late double _g;
  late double _b;
  late final TextEditingController _hexController;

  @override
  void initState() {
    super.initState();
    final argb = widget.initialColor.toARGB32();
    _r = ((argb >> 16) & 0xFF).toDouble();
    _g = ((argb >> 8) & 0xFF).toDouble();
    _b = (argb & 0xFF).toDouble();
    _hexController = TextEditingController(text: _currentHex);
  }

  @override
  void dispose() {
    _hexController.dispose();
    super.dispose();
  }

  Color get _currentColor =>
      Color.fromARGB(255, _r.round(), _g.round(), _b.round());

  String get _currentHex => AppThemeConfig.toHex(_currentColor);

  void _syncHexText() {
    _hexController.text = _currentHex;
  }

  void _applyHexInput(String raw) {
    final parsed = AppThemeConfig.tryParseHexColor(raw);
    if (parsed == null) return;
    final argb = parsed.toARGB32();
    setState(() {
      _r = ((argb >> 16) & 0xFF).toDouble();
      _g = ((argb >> 8) & 0xFF).toDouble();
      _b = (argb & 0xFF).toDouble();
    });
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final l10n = AppLocalizations.of(context);

    return AlertDialog(
      title: Text(widget.title),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              height: 52,
              decoration: BoxDecoration(
                color: _currentColor,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: palette.hairline),
              ),
              alignment: Alignment.center,
              child: Text(
                _currentHex,
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 14,
                  fontFeatures: const [FontFeature.tabularFigures()],
                  color: _currentColor.computeLuminance() > 0.56
                      ? const Color(0xFF151514)
                      : Colors.white,
                ),
              ),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: _hexController,
              decoration: InputDecoration(
                labelText: l10n.themeCustomizerHexLabel,
                hintText: '#4F8CFF',
              ),
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r'[#0-9a-fA-F]')),
                LengthLimitingTextInputFormatter(7),
              ],
              onChanged: _applyHexInput,
            ),
            const SizedBox(height: 12),
            _ChannelSlider(
              label: 'R',
              value: _r,
              activeColor: const Color(0xFFEF4444),
              onChanged: (v) {
                setState(() => _r = v);
                _syncHexText();
              },
            ),
            _ChannelSlider(
              label: 'G',
              value: _g,
              activeColor: const Color(0xFF22C55E),
              onChanged: (v) {
                setState(() => _g = v);
                _syncHexText();
              },
            ),
            _ChannelSlider(
              label: 'B',
              value: _b,
              activeColor: const Color(0xFF3B82F6),
              onChanged: (v) {
                setState(() => _b = v);
                _syncHexText();
              },
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.commonCancel),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(_currentHex),
          child: Text(l10n.themeCustomizerApply),
        ),
      ],
    );
  }
}

class _ChannelSlider extends StatelessWidget {
  const _ChannelSlider({
    required this.label,
    required this.value,
    required this.activeColor,
    required this.onChanged,
  });

  final String label;
  final double value;
  final Color activeColor;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Row(
      children: [
        SizedBox(
          width: 18,
          child: Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: palette.textSecondary,
            ),
          ),
        ),
        Expanded(
          child: Slider(
            value: value,
            min: 0,
            max: 255,
            activeColor: activeColor,
            onChanged: onChanged,
          ),
        ),
        SizedBox(
          width: 30,
          child: Text(
            value.round().toString(),
            textAlign: TextAlign.end,
            style: TextStyle(
              fontSize: 12,
              color: palette.textSecondary,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ),
      ],
    );
  }
}
