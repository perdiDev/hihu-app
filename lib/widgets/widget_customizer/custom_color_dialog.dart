import 'package:material_ui/material_ui.dart';
import '../../l10n/app_localizations.dart';
import '../../models/widget_config.dart';
import '../app_color_picker_dialog.dart';

/// Modal dialog for selecting a custom widget background color.
///
/// Delegates to the shared [AppColorPickerDialog] so widget and app theme
/// customizers share one implementation.
class CustomColorDialog extends StatelessWidget {
  const CustomColorDialog({super.key, required this.initialHex});

  final String initialHex;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final initial = WidgetConfig.tryParseHexColor(initialHex) ??
        const Color(0xFF16181D);
    return AppColorPickerDialog(
      title: l10n.widgetCustomBgTitle,
      initialColor: initial,
      hexLabel: l10n.widgetCustomHexColorLabel,
      hexHint: '#16181D',
    );
  }
}
