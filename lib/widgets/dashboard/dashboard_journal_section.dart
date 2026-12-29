import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../../providers/journals_controller.dart';
import '../../screens/journal_editor_screen.dart';
import '../../screens/journals_screen.dart';
import '../../theme/app_theme.dart';
import '../journal/journal_entry_card.dart';
import '../journal/journal_template_picker_sheet.dart';

/// Beranda (Dashboard) section showing journal entries for [selectedDate],
/// with a quick action to write using a template or open the full Journal page.
class DashboardJournalSection extends StatelessWidget {
  const DashboardJournalSection({
    super.key,
    required this.selectedDate,
  });

  final DateTime selectedDate;

  Future<void> _createJournal(BuildContext context) async {
    final tpl = await JournalTemplatePickerSheet.show(context);
    if (tpl == null || !context.mounted) return;
    await JournalEditorScreen.open(
      context,
      template: tpl,
      initialDate: selectedDate,
    );
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final shape = context.shape;
    final theme = Theme.of(context);
    final controller = context.watch<JournalsController>();
    final entries = controller.entriesForDate(selectedDate);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              'Journal',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
                color: palette.textPrimary,
              ),
            ),
            const Spacer(),
            TextButton(
              style: TextButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              onPressed: () => JournalsScreen.open(context),
              child: const Text(
                'Lihat semua',
                style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        if (entries.isEmpty)
          Material(
            color: palette.surface,
            borderRadius: BorderRadius.circular(shape.cardRadius),
            child: InkWell(
              onTap: () => _createJournal(context),
              borderRadius: BorderRadius.circular(shape.cardRadius),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 14,
                ),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(shape.cardRadius),
                  border: Border.all(color: palette.hairline),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: palette.accent.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(
                        Icons.menu_book_outlined,
                        color: palette.accent,
                        size: 18,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Belum ada journal tanggal ini',
                            style: theme.textTheme.bodyMedium?.copyWith(
                              fontWeight: FontWeight.w600,
                              color: palette.textPrimary,
                            ),
                          ),
                          Text(
                            'Tap untuk pilih template & mulai refleksi',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: palette.textMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Icon(
                      Icons.add_rounded,
                      color: palette.accent,
                    ),
                  ],
                ),
              ),
            ),
          )
        else ...[
          for (final entry in entries.take(2)) ...[
            JournalEntryCard(
              entry: entry,
              onTap: () =>
                  JournalEditorScreen.open(context, existingEntry: entry),
            ),
            const SizedBox(height: 8),
          ],
          Align(
            alignment: Alignment.centerRight,
            child: TextButton.icon(
              onPressed: () => _createJournal(context),
              icon: const Icon(Icons.add_rounded, size: 16),
              label: const Text('Tambah Journal'),
            ),
          ),
        ],
      ],
    );
  }
}
