import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import '../l10n/app_localizations.dart';
import '../models/app_theme_preset.dart';
import '../theme/app_theme.dart';

enum _PickerMode { hsv, rgb }

/// Unified, theme-aware color picker dialog supporting HSV sliders, RGB sliders,
/// quick swatches, and direct hex entry.
///
/// Replaces duplicate DIY RGB dialogs across the app.
class AppColorPickerDialog extends StatefulWidget {
  const AppColorPickerDialog({
    super.key,
    required this.title,
    required this.initialColor,
    this.hexLabel,
    this.hexHint = '#4F8CFF',
  });

  final String title;
  final Color initialColor;
  final String? hexLabel;
  final String hexHint;

  /// Shows the dialog and resolves to an uppercase `#RRGGBB` string, or `null`
  /// when dismissed.
  static Future<String?> show(
    BuildContext context, {
    required String title,
    required Color initialColor,
    String? hexLabel,
    String hexHint = '#4F8CFF',
  }) {
    return showDialog<String>(
      context: context,
      builder: (_) => AppColorPickerDialog(
        title: title,
        initialColor: initialColor,
        hexLabel: hexLabel,
        hexHint: hexHint,
      ),
    );
  }

  @override
  State<AppColorPickerDialog> createState() => _AppColorPickerDialogState();
}

class _AppColorPickerDialogState extends State<AppColorPickerDialog> {
  static const List<Color> _quickSwatches = [
    Color(0xFF4F8CFF),
    Color(0xFF14B8A6),
    Color(0xFF22C55E),
    Color(0xFFF59E0B),
    Color(0xFFF97316),
    Color(0xFFEF4444),
    Color(0xFFEC4899),
    Color(0xFF8B5CF6),
    Color(0xFF16181D),
    Color(0xFFF4F1EA),
  ];

  late Color _color;
  late HSVColor _hsv;
  late final TextEditingController _hexController;
  _PickerMode _mode = _PickerMode.hsv;

  @override
  void initState() {
    super.initState();
    _color = widget.initialColor.withAlpha(255);
    _hsv = HSVColor.fromColor(_color);
    _hexController = TextEditingController(text: _currentHex);
  }

  @override
  void dispose() {
    _hexController.dispose();
    super.dispose();
  }

  String get _currentHex => AppThemeConfig.toHex(_color);

  void _setColor(Color next, {bool updateHexField = true}) {
    final opaque = next.withAlpha(255);
    setState(() {
      _color = opaque;
      _hsv = HSVColor.fromColor(opaque);
    });
    if (updateHexField) _syncHexField();
  }

  void _setHsv(HSVColor next) {
    setState(() {
      _hsv = next;
      _color = next.toColor().withAlpha(255);
    });
    _syncHexField();
  }

  void _syncHexField() {
    final hex = _currentHex;
    if (_hexController.text.toUpperCase() != hex) {
      _hexController.text = hex;
      _hexController.selection = TextSelection.collapsed(offset: hex.length);
    }
  }

  void _onHexChanged(String raw) {
    final parsed = AppThemeConfig.tryParseHexColor(raw);
    if (parsed == null) return;
    _setColor(parsed, updateHexField: false);
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final shape = context.shape;
    final l10n = AppLocalizations.of(context);
    final previewTextColor = _color.computeLuminance() > 0.50
        ? const Color(0xFF151514)
        : Colors.white;
    final argb = _color.toARGB32();
    final r = ((argb >> 16) & 0xFF).toDouble();
    final g = ((argb >> 8) & 0xFF).toDouble();
    final b = (argb & 0xFF).toDouble();

    return AlertDialog(
      title: Text(widget.title),
      content: SizedBox(
        width: double.maxFinite,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Live preview swatch
              Container(
                height: 58,
                decoration: shape.cardDecoration(
                  palette,
                  radiusOverride: shape.cardRadius.clamp(4, 16),
                  colorOverride: _color,
                  showShadow: false,
                ),
                alignment: Alignment.center,
                child: Text(
                  _currentHex,
                  style: TextStyle(
                    color: previewTextColor,
                    fontWeight: FontWeight.w600,
                    fontSize: 15,
                    letterSpacing: 0.8,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
              const SizedBox(height: 12),

              // Quick swatches
              Wrap(
                spacing: 8,
                runSpacing: 8,
                alignment: WrapAlignment.spaceBetween,
                children: [
                  for (final swatch in _quickSwatches)
                    GestureDetector(
                      onTap: () => _setColor(swatch),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 140),
                        width: 24,
                        height: 24,
                        decoration: BoxDecoration(
                          color: swatch,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: swatch.toARGB32() == argb
                                ? palette.accent
                                : palette.hairline,
                            width: swatch.toARGB32() == argb ? 2.5 : 1,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 14),

              // Hex input
              TextField(
                controller: _hexController,
                decoration: InputDecoration(
                  labelText: widget.hexLabel ?? l10n.themeCustomizerHexLabel,
                  hintText: widget.hexHint,
                  isDense: true,
                ),
                textCapitalization: TextCapitalization.characters,
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp(r'[#0-9a-fA-F]')),
                  LengthLimitingTextInputFormatter(7),
                ],
                onChanged: _onHexChanged,
              ),
              const SizedBox(height: 12),

              // Mode toggle: HSV vs RGB
              SegmentedButton<_PickerMode>(
                showSelectedIcon: false,
                segments: const [
                  ButtonSegment(value: _PickerMode.hsv, label: Text('HSV')),
                  ButtonSegment(value: _PickerMode.rgb, label: Text('RGB')),
                ],
                selected: {_mode},
                onSelectionChanged: (selection) =>
                    setState(() => _mode = selection.first),
              ),
              const SizedBox(height: 10),

              if (_mode == _PickerMode.hsv) ...[
                _ColorChannelSlider(
                  label: 'H',
                  value: _hsv.hue,
                  max: 360,
                  valueText: '${_hsv.hue.round()}°',
                  activeColor:
                      HSVColor.fromAHSV(1, _hsv.hue, 0.9, 0.95).toColor(),
                  onChanged: (v) => _setHsv(_hsv.withHue(v)),
                ),
                _ColorChannelSlider(
                  label: 'S',
                  value: _hsv.saturation * 100,
                  max: 100,
                  valueText: '${(_hsv.saturation * 100).round()}%',
                  activeColor: _color,
                  onChanged: (v) =>
                      _setHsv(_hsv.withSaturation((v / 100).clamp(0.0, 1.0))),
                ),
                _ColorChannelSlider(
                  label: 'V',
                  value: _hsv.value * 100,
                  max: 100,
                  valueText: '${(_hsv.value * 100).round()}%',
                  activeColor: _color,
                  onChanged: (v) =>
                      _setHsv(_hsv.withValue((v / 100).clamp(0.0, 1.0))),
                ),
              ] else ...[
                _ColorChannelSlider(
                  label: 'R',
                  value: r,
                  max: 255,
                  valueText: '${r.round()}',
                  activeColor: const Color(0xFFEF4444),
                  onChanged: (v) =>
                      _setColor(Color.fromARGB(255, v.round(), g.round(), b.round())),
                ),
                _ColorChannelSlider(
                  label: 'G',
                  value: g,
                  max: 255,
                  valueText: '${g.round()}',
                  activeColor: const Color(0xFF10B981),
                  onChanged: (v) =>
                      _setColor(Color.fromARGB(255, r.round(), v.round(), b.round())),
                ),
                _ColorChannelSlider(
                  label: 'B',
                  value: b,
                  max: 255,
                  valueText: '${b.round()}',
                  activeColor: const Color(0xFF3B82F6),
                  onChanged: (v) =>
                      _setColor(Color.fromARGB(255, r.round(), g.round(), v.round())),
                ),
              ],
            ],
          ),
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

class _ColorChannelSlider extends StatelessWidget {
  const _ColorChannelSlider({
    required this.label,
    required this.value,
    required this.max,
    required this.valueText,
    required this.activeColor,
    required this.onChanged,
  });

  final String label;
  final double value;
  final double max;
  final String valueText;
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
              fontWeight: FontWeight.w600,
              color: palette.textSecondary,
            ),
          ),
        ),
        Expanded(
          child: SliderTheme(
            data: SliderTheme.of(context).copyWith(
              activeTrackColor: activeColor,
              overlayColor: activeColor.withValues(alpha: 0.12),
            ),
            child: Slider(
              min: 0,
              max: max,
              value: value.clamp(0.0, max),
              onChanged: onChanged,
            ),
          ),
        ),
        SizedBox(
          width: 38,
          child: Text(
            valueText,
            textAlign: TextAlign.end,
            style: TextStyle(
              fontSize: 12,
              color: palette.textMuted,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ),
      ],
    );
  }
}
