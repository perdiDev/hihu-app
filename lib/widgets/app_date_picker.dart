import 'package:calendar_date_picker2/calendar_date_picker2.dart';
// Required for interop with `calendar_date_picker2`, which still depends on
// legacy `package:flutter/material.dart`.
// ignore: deprecated_member_use
import 'package:flutter/material.dart' as fm;
import 'package:flutter_localizations/flutter_localizations.dart' as fl;
import 'package:material_ui/material_ui.dart';

/// Shared single-date picker powered by `calendar_date_picker2` so every date
/// selection dialog across the app has consistent styling and behavior.
///
/// Uses `material_ui`'s [showDialog] and provides
/// [GlobalMaterialLocalizations.delegate] so `calendar_date_picker2` works
/// seamlessly inside a `material_ui` app.
Future<DateTime?> showAppDatePicker({
  required BuildContext context,
  required DateTime initialDate,
  required DateTime firstDate,
  required DateTime lastDate,
}) async {
  final theme = Theme.of(context);
  final colors = theme.colorScheme;
  final normalizedInitial =
      DateTime(initialDate.year, initialDate.month, initialDate.day);
  final normalizedFirst =
      DateTime(firstDate.year, firstDate.month, firstDate.day);
  final normalizedLast = DateTime(lastDate.year, lastDate.month, lastDate.day);

  final clampedInitial = normalizedInitial.isBefore(normalizedFirst)
      ? normalizedFirst
      : normalizedInitial.isAfter(normalizedLast)
          ? normalizedLast
          : normalizedInitial;

  var currentValue = <DateTime?>[clampedInitial];

  final results = await showDialog<List<DateTime?>>(
    context: context,
    builder: (dialogContext) {
      return Dialog(
        backgroundColor: colors.surfaceContainerHigh,
        insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
        clipBehavior: Clip.antiAlias,
        child: Localizations.override(
          context: dialogContext,
          delegates: const [
            // ignore: deprecated_member_use
            fl.GlobalMaterialLocalizations.delegate,
            fl.GlobalWidgetsLocalizations.delegate,
            // ignore: deprecated_member_use
            fl.GlobalCupertinoLocalizations.delegate,
          ],
          child: fm.Material(
            type: fm.MaterialType.transparency,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 400),
              child: StatefulBuilder(
                builder: (context, setState) {
                  return CalendarDatePicker2WithActionButtons(
                    config: CalendarDatePicker2WithActionButtonsConfig(
                      calendarType: CalendarDatePicker2Type.single,
                      firstDate: normalizedFirst,
                      lastDate: normalizedLast,
                      currentDate: DateTime.now(),
                      centerAlignModePicker: true,
                      selectedDayHighlightColor: colors.primary,
                      selectedDayTextStyle:
                          theme.textTheme.bodyMedium?.copyWith(
                        color: colors.onPrimary,
                        fontWeight: FontWeight.w600,
                      ),
                      todayTextStyle: theme.textTheme.bodyMedium?.copyWith(
                        color: colors.primary,
                        fontWeight: FontWeight.w600,
                      ),
                      dayTextStyle: theme.textTheme.bodyMedium?.copyWith(
                        color: colors.onSurface,
                      ),
                      weekdayLabelTextStyle:
                          theme.textTheme.labelSmall?.copyWith(
                        color: colors.onSurfaceVariant,
                        fontWeight: FontWeight.w600,
                      ),
                      controlsTextStyle: theme.textTheme.titleSmall?.copyWith(
                        color: colors.onSurface,
                        fontWeight: FontWeight.w600,
                        fontSize: 13,
                      ),
                      yearTextStyle: theme.textTheme.bodyMedium?.copyWith(
                        color: colors.onSurface,
                      ),
                      selectedYearTextStyle:
                          theme.textTheme.bodyMedium?.copyWith(
                        color: colors.onPrimary,
                        fontWeight: FontWeight.w600,
                      ),
                      disabledDayTextStyle:
                          theme.textTheme.bodyMedium?.copyWith(
                        color: colors.onSurface.withValues(alpha: 0.3),
                      ),
                      cancelButtonTextStyle:
                          theme.textTheme.labelLarge?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                      okButtonTextStyle: theme.textTheme.labelLarge?.copyWith(
                        color: colors.primary,
                        fontWeight: FontWeight.w600,
                      ),
                      dayBorderRadius: BorderRadius.circular(10),
                    ),
                    value: currentValue,
                    onValueChanged: (dates) {
                      setState(() => currentValue = dates);
                    },
                    onCancelTapped: () => Navigator.of(dialogContext).pop(),
                    onOkTapped: () =>
                        Navigator.of(dialogContext).pop(currentValue),
                  );
                },
              ),
            ),
          ),
        ),
      );
    },
  );

  final picked = results?.whereType<DateTime>().firstOrNull;
  if (picked == null) return null;
  return DateTime(picked.year, picked.month, picked.day);
}
