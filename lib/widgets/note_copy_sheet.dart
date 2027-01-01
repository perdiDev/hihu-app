import 'package:flutter/services.dart';
import '../services/haptic_service.dart';
import 'package:material_ui/material_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../l10n/app_localizations.dart';
import '../models/note_model.dart';
import '../theme/app_theme.dart';

/// Output format when copying a [NoteModel] to the clipboard.
enum NoteCopyFormat {
  markdown,
  plainText,
}

/// Presents a compact sheet letting the user copy [note] as either Markdown
/// or clean plain text, then writes the result to the clipboard and shows a
/// confirmation snackbar.
Future<void> copyNoteWithFormatPicker(
  BuildContext context,
  NoteModel note,
) async {
  if (note.isEmpty) return;

  final l10n = AppLocalizations.of(context);
  final messenger = ScaffoldMessenger.of(context);

  final format = await showModalBottomSheet<NoteCopyFormat>(
    context: context,
    showDragHandle: true,
    backgroundColor: context.palette.surface,
    builder: (ctx) {
      final palette = ctx.palette;
      final theme = Theme.of(ctx);
      return SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(4, 0, 4, 10),
                child: Text(
                  l10n.notesCopyAsTitle,
                  style: theme.textTheme.titleSmall?.copyWith(
                    color: palette.textPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              _CopyFormatOptionTile(
                icon: LucideIcons.code,
                title: l10n.notesCopyMarkdownTitle,
                subtitle: l10n.notesCopyMarkdownSubtitle,
                onTap: () => Navigator.of(ctx).pop(NoteCopyFormat.markdown),
              ),
              const SizedBox(height: 8),
              _CopyFormatOptionTile(
                icon: LucideIcons.type,
                title: l10n.notesCopyPlainTextTitle,
                subtitle: l10n.notesCopyPlainTextSubtitle,
                onTap: () => Navigator.of(ctx).pop(NoteCopyFormat.plainText),
              ),
            ],
          ),
        ),
      );
    },
  );

  if (format == null) return;

  final payload = format == NoteCopyFormat.markdown
      ? note.toMarkdown()
      : note.toPlainText();
  if (payload.isEmpty) return;

  await HapticService.selection();
  await Clipboard.setData(ClipboardData(text: payload));

  final message = format == NoteCopyFormat.markdown
      ? l10n.notesCopiedMarkdown
      : l10n.notesCopiedPlainText;
  messenger.hideCurrentSnackBar();
  messenger.showSnackBar(
    SnackBar(
      content: Text(message),
      duration: const Duration(seconds: 2),
    ),
  );
}

class _CopyFormatOptionTile extends StatelessWidget {
  const _CopyFormatOptionTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final shape = context.shape;

    return Material(
      color: palette.surfaceSubtle,
      borderRadius: BorderRadius.circular(shape.cardRadius.clamp(10, 14).toDouble()),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: palette.accent.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, size: 19, color: palette.accent),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w600,
                        color: palette.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: TextStyle(
                        fontSize: 12,
                        color: palette.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                LucideIcons.chevronRight,
                size: 18,
                color: palette.textMuted,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
