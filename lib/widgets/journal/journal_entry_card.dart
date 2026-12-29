import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../models/journal_entry_model.dart';
import '../../theme/app_theme.dart';

/// Compact card displaying a [JournalEntryModel] in timeline lists, Notes,
/// Calendar, or Dashboard.
class JournalEntryCard extends StatelessWidget {
  const JournalEntryCard({
    super.key,
    required this.entry,
    required this.onTap,
    this.onLongPress,
  });

  final JournalEntryModel entry;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final shape = context.shape;
    final theme = Theme.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();

    final fill = entry.color.surfaceTint(isDark: palette.isDark) ??
        palette.surface;
    final dateLabel = DateFormat('EEE, d MMM yyyy', locale).format(entry.date);

    return Material(
      color: fill,
      borderRadius: BorderRadius.circular(shape.cardRadius),
      child: InkWell(
        onTap: onTap,
        onLongPress: onLongPress,
        borderRadius: BorderRadius.circular(shape.cardRadius),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(shape.cardRadius),
            border: Border.all(color: palette.hairline),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  if (entry.templateName.trim().isNotEmpty)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: palette.accent.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        entry.templateName,
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                          color: palette.accent,
                        ),
                      ),
                    ),
                  if (entry.mood != JournalMood.none) ...[
                    const SizedBox(width: 6),
                    Text(
                      entry.mood.emoji,
                      style: const TextStyle(fontSize: 14),
                    ),
                  ],
                  const Spacer(),
                  if (entry.isPinned)
                    Padding(
                      padding: const EdgeInsets.only(right: 4),
                      child: Icon(
                        LucideIcons.pin,
                        size: 14,
                        color: palette.accent,
                      ),
                    ),
                  if (entry.isLocked)
                    Icon(
                      LucideIcons.lock,
                      size: 14,
                      color: palette.textMuted,
                    ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                entry.displayTitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: palette.textPrimary,
                ),
              ),
              if (!entry.isLocked && entry.previewText.isNotEmpty) ...[
                const SizedBox(height: 4),
                Text(
                  entry.previewText,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: palette.textSecondary,
                    height: 1.35,
                  ),
                ),
              ] else if (entry.isLocked) ...[
                const SizedBox(height: 4),
                Text(
                  'Jurnal terkunci',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: palette.textMuted,
                    fontStyle: FontStyle.italic,
                  ),
                ),
              ],
              const SizedBox(height: 8),
              Row(
                children: [
                  Icon(
                    LucideIcons.calendar,
                    size: 12,
                    color: palette.textMuted,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    dateLabel,
                    style: TextStyle(
                      fontSize: 11,
                      color: palette.textMuted,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  if (entry.tags.isNotEmpty) ...[
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        entry.tags.take(3).map((t) => '#$t').join(' '),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 11,
                          color: palette.accent.withValues(alpha: 0.85),
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
