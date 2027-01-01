import 'package:material_ui/material_ui.dart';
import '../utils/date_format_cache.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../l10n/app_localizations.dart';
import '../models/note_model.dart';
import '../services/haptic_service.dart';
import '../theme/app_theme.dart';
import '../utils/markdown_text_controller.dart';

/// Displays a single [NoteModel] in either grid or list layouts.
///
/// Honors active theme shape tokens (`cardDecoration`) and subtle [NoteColor]
/// tints while keeping text hierarchy calm and scannable.
class NoteCard extends StatelessWidget {
  const NoteCard({
    super.key,
    required this.note,
    required this.onTap,
    required this.onLongPress,
    required this.onToggleChecklistItem,
    this.isCompactGrid = true,
  });

  final NoteModel note;
  final VoidCallback onTap;
  final VoidCallback onLongPress;
  final void Function(String itemId) onToggleChecklistItem;
  final bool isCompactGrid;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = context.palette;
    final shape = context.shape;
    final l10n = AppLocalizations.of(context);

    final tint = note.color.surfaceTint(isDark: palette.isDark);
    final baseDecoration = shape.cardDecoration(palette);
    final decoration = tint != null && baseDecoration is BoxDecoration
        ? baseDecoration.copyWith(color: tint)
        : baseDecoration;

    final preview = note.previewText;
    final maxChecklistPreview = isCompactGrid ? 4 : 5;
    final visibleChecklist = note.checklist.take(maxChecklistPreview).toList();
    final remainingChecklist =
        note.checklist.length - visibleChecklist.length;
    final maxTags = isCompactGrid ? 2 : 4;
    final visibleTags = note.tags.take(maxTags).toList();
    final remainingTags = note.tags.length - visibleTags.length;

    final radius = BorderRadius.circular(shape.cardRadius);

    return DecoratedBox(
      decoration: decoration,
      child: Material(
        color: Colors.transparent,
        borderRadius: radius,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          onLongPress: onLongPress,
          splashColor: palette.accent.withValues(alpha: 0.08),
          highlightColor: palette.accent.withValues(alpha: 0.04),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 13, 14, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                // Title row + subtle pin indicator
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Text(
                        note.displayTitle,
                        maxLines: isCompactGrid ? 2 : 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleSmall?.copyWith(
                          color: palette.textPrimary,
                          fontWeight: FontWeight.w600,
                          letterSpacing: -0.2,
                          height: 1.25,
                        ),
                      ),
                    ),
                    if (note.isPinned && !note.isTrashed) ...[
                      const SizedBox(width: 6),
                      Padding(
                        padding: const EdgeInsets.only(top: 1),
                        child: Icon(
                          LucideIcons.pin,
                          size: 14,
                          color: palette.accent,
                        ),
                      ),
                    ],
                  ],
                ),

                // Content preview
                if (preview.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Text.rich(
                    buildMarkdownPreviewSpan(
                      text: preview,
                      baseStyle: (theme.textTheme.bodySmall ?? const TextStyle())
                          .copyWith(
                        color: palette.textSecondary,
                        height: 1.42,
                        fontSize: 12.8,
                      ),
                      theme: MarkdownSpanTheme.fromPalette(palette),
                    ),
                    maxLines: isCompactGrid ? 5 : 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],

                // Checklist preview with direct inline toggle
                if (visibleChecklist.isNotEmpty) ...[
                  SizedBox(height: preview.isNotEmpty ? 8 : 6),
                  for (final item in visibleChecklist)
                    _ChecklistPreviewRow(
                      item: item,
                      enabled: !note.isTrashed,
                      onToggle: () {
                        item.isDone
                            ? HapticService.selection()
                            : HapticService.completion();
                        onToggleChecklistItem(item.id);
                      },
                    ),
                  if (remainingChecklist > 0)
                    Padding(
                      padding: const EdgeInsets.only(top: 2, left: 22),
                      child: Text(
                        l10n.noteCardMoreChecklist(remainingChecklist),
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: palette.textMuted,
                          fontSize: 11,
                          letterSpacing: 0.1,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ),
                ],

                // Tags
                if (visibleTags.isNotEmpty) ...[
                  const SizedBox(height: 9),
                  Wrap(
                    spacing: 5,
                    runSpacing: 4,
                    children: [
                      for (final tag in visibleTags)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: palette.textPrimary.withValues(
                              alpha: palette.isDark ? 0.08 : 0.05,
                            ),
                            borderRadius: BorderRadius.circular(
                              shape.chipRadius.clamp(4, 8).toDouble(),
                            ),
                          ),
                          child: Text(
                            '#$tag',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w500,
                              color: palette.textSecondary,
                              height: 1.25,
                            ),
                          ),
                        ),
                      if (remainingTags > 0)
                        Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 2,
                            vertical: 2,
                          ),
                          child: Text(
                            '+$remainingTags',
                            style: TextStyle(
                              fontSize: 10.5,
                              color: palette.textMuted,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                        ),
                    ],
                  ),
                ],

                // Quiet metadata footer
                const SizedBox(height: 10),
                Row(
                  children: [
                    Text(
                      formatNoteTimestamp(note.updatedAt, l10n: l10n),
                      style: TextStyle(
                        fontSize: 11,
                        color: palette.textMuted,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                    if (note.hasChecklist) ...[
                      const SizedBox(width: 8),
                      Icon(
                        LucideIcons.squareCheck,
                        size: 12,
                        color: palette.textMuted,
                      ),
                      const SizedBox(width: 3),
                      Text(
                        '${note.checklistCompletedCount}/${note.checklistTotalCount}',
                        style: TextStyle(
                          fontSize: 11,
                          color: palette.textMuted,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ChecklistPreviewRow extends StatelessWidget {
  const _ChecklistPreviewRow({
    required this.item,
    required this.enabled,
    required this.onToggle,
  });

  final NoteChecklistItem item;
  final bool enabled;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final l10n = AppLocalizations.of(context);

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: enabled ? onToggle : null,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 2.5),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 1.5),
              child: Icon(
                item.isDone
                    ? LucideIcons.circleCheck
                    : LucideIcons.circle,
                size: 15,
                color: item.isDone ? palette.accent : palette.textMuted,
              ),
            ),
            const SizedBox(width: 7),
            Expanded(
              child: Text(
                item.text.trim().isEmpty
                    ? l10n.noteCardUntitledItem
                    : item.text,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12.5,
                  height: 1.3,
                  color: item.isDone ? palette.textMuted : palette.textSecondary,
                  decoration: item.isDone ? TextDecoration.lineThrough : null,
                  decorationColor: palette.textMuted,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Formats a note timestamp concisely for cards and editor footers.
String formatNoteTimestamp(DateTime dateTime, {AppLocalizations? l10n}) {
  final now = DateTime.now();
  final diff = now.difference(dateTime);

  if (diff.inSeconds < 60) {
    return l10n?.timeJustNow ?? 'Just now';
  }
  if (diff.inMinutes < 60) {
    return l10n?.timeMinutesAgo(diff.inMinutes) ?? '${diff.inMinutes}m ago';
  }
  if (diff.inHours < 24 &&
      dateTime.day == now.day &&
      dateTime.month == now.month &&
      dateTime.year == now.year) {
    return DateFormatCache.format('HH:mm', dateTime);
  }
  if (diff.inDays < 2 &&
      dateTime.day == now.subtract(const Duration(days: 1)).day &&
      dateTime.month == now.subtract(const Duration(days: 1)).month &&
      dateTime.year == now.subtract(const Duration(days: 1)).year) {
    return l10n?.timeYesterday ?? 'Yesterday';
  }
  if (dateTime.year == now.year) {
    return DateFormatCache.format('MMM d', dateTime);
  }
  return DateFormatCache.format('MMM d, y', dateTime);
}
