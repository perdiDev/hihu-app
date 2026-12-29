import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../l10n/app_localizations.dart';
import '../../providers/journals_controller.dart';
import '../../screens/journal_editor_screen.dart';
import '../../screens/journals_screen.dart';
import '../../theme/app_theme.dart';
import '../journal/journal_entry_card.dart';
import '../journal/journal_template_picker_sheet.dart';
import 'dashboard_section_header.dart';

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
    final l10n = AppLocalizations.of(context);
    final palette = context.palette;
    final shape = context.shape;
    final controller = context.watch<JournalsController>();
    final entries = controller.entriesForDate(selectedDate);
    final isIndonesian = Localizations.localeOf(context).languageCode == 'id';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        DashboardSectionHeader(
          icon: LucideIcons.bookOpen,
          title: 'Journal',
          badgeText: entries.isNotEmpty ? '${entries.length}' : null,
          onAdd: () => _createJournal(context),
          addTooltip: isIndonesian ? 'Tambah Journal' : 'New Journal',
          actionLabel: l10n.dashboardSeeAll,
          onAction: () => JournalsScreen.open(context),
        ),
        const SizedBox(height: 10),
        if (entries.isEmpty)
          Container(
            decoration: shape.cardDecoration(palette),
            child: Material(
              color: Colors.transparent,
              shape: shape.outlinedBorder(shape.cardRadius),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: () => _createJournal(context),
                child: DashboardEmptyState(
                  icon: LucideIcons.bookOpen,
                  message: isIndonesian
                      ? 'Belum ada journal tanggal ini'
                      : 'No journal entry for this date',
                  subtitle: isIndonesian
                      ? 'Ketuk untuk pilih template & mulai refleksi'
                      : 'Tap to pick a template and start reflecting',
                  actionLabel: isIndonesian ? 'Tulis' : 'Write',
                  onAction: () => _createJournal(context),
                ),
              ),
            ),
          )
        else ...[
          for (var i = 0; i < entries.take(2).length; i++) ...[
            if (i > 0) const SizedBox(height: 8),
            JournalEntryCard(
              entry: entries[i],
              onTap: () =>
                  JournalEditorScreen.open(context, existingEntry: entries[i]),
            ),
          ],
        ],
      ],
    );
  }
}
