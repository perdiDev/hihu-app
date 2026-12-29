import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import '../../l10n/app_localizations.dart';
import '../../models/widget_config.dart';
import '../../theme/app_theme.dart';

/// Modal dialog for selecting a custom RGB / hex widget background color.
class CustomColorDialog extends StatefulWidget {
  const CustomColorDialog({super.key, required this.initialHex});

  final String initialHex;

  @override
  State<CustomColorDialog> createState() => _CustomColorDialogState();
}

class _CustomColorDialogState extends State<CustomColorDialog> {
  late final TextEditingController _hexController;
  late double _r;
  late double _g;
  late double _b;

  @override
  void initState() {
    super.initState();
    final initial = WidgetConfig.tryParseHexColor(widget.initialHex) ??
        const Color(0xFF16181D);
    _r = (initial.r * 255).roundToDouble();
    _g = (initial.g * 255).roundToDouble();
    _b = (initial.b * 255).roundToDouble();
    _hexController = TextEditingController(text: _currentHex);
  }

  String get _currentHex {
    final r = _r.round().clamp(0, 255).toRadixString(16).padLeft(2, '0');
    final g = _g.round().clamp(0, 255).toRadixString(16).padLeft(2, '0');
    final b = _b.round().clamp(0, 255).toRadixString(16).padLeft(2, '0');
    return '#${r.toUpperCase()}${g.toUpperCase()}${b.toUpperCase()}';
  }

  Color get _currentColor =>
      Color.fromARGB(255, _r.round(), _g.round(), _b.round());

  void _syncHexField() {
    final hex = _currentHex;
    if (_hexController.text.toUpperCase() != hex) {
      _hexController.text = hex;
      _hexController.selection = TextSelection.collapsed(offset: hex.length);
    }
  }

  void _onHexChanged(String value) {
    final parsed = WidgetConfig.tryParseHexColor(value);
    if (parsed == null) return;
    setState(() {
      _r = (parsed.r * 255).roundToDouble();
      _g = (parsed.g * 255).roundToDouble();
      _b = (parsed.b * 255).roundToDouble();
    });
  }

  @override
  void dispose() {
    _hexController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final palette = context.palette;
    final preview = _currentColor;
    final textOnPreview = preview.computeLuminance() < 0.45
        ? Colors.white
        : const Color(0xFF151514);

    return AlertDialog(
      title: Text(l10n.widgetCustomBgTitle),
      content: SizedBox(
        width: double.maxFinite,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              height: 60,
              decoration: context.shape.cardDecoration(
                palette,
                radiusOverride: context.shape.cardRadius.clamp(4, 16),
                colorOverride: preview,
                showShadow: false,
              ),
              alignment: Alignment.center,
              child: Text(
                _currentHex,
                style: TextStyle(
                  color: textOnPreview,
                  fontWeight: FontWeight.w600,
                  fontSize: 15,
                  letterSpacing: 0.8,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: _hexController,
              decoration: InputDecoration(
                labelText: l10n.widgetCustomHexColorLabel,
                hintText: '#16181D',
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
            _RgbSlider(
              label: 'R',
              value: _r,
              activeColor: const Color(0xFFEF4444),
              onChanged: (v) {
                setState(() => _r = v);
                _syncHexField();
              },
            ),
            _RgbSlider(
              label: 'G',
              value: _g,
              activeColor: const Color(0xFF10B981),
              onChanged: (v) {
                setState(() => _g = v);
                _syncHexField();
              },
            ),
            _RgbSlider(
              label: 'B',
              value: _b,
              activeColor: const Color(0xFF3B82F6),
              onChanged: (v) {
                setState(() => _b = v);
                _syncHexField();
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

class _RgbSlider extends StatelessWidget {
  const _RgbSlider({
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
              max: 255,
              value: value,
              onChanged: onChanged,
            ),
          ),
        ),
        SizedBox(
          width: 30,
          child: Text(
            '${value.round()}',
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
