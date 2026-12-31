import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../providers/journals_controller.dart';
import '../providers/tasks_controller.dart';
import '../theme/app_theme.dart';
import '../widgets/dashboard/weekly_calendar_strip.dart';
import '../widgets/horizontal_scroll_edge_fade.dart';
import '../widgets/journal/daily_context_summary_card.dart';
import '../widgets/journal/journal_entry_card.dart';
import '../widgets/journal/journal_template_picker_sheet.dart';
import '../widgets/misa_mascot.dart';
import 'journal_editor_screen.dart';
import 'journal_templates_screen.dart';
import 'note_editor_screen.dart';

/// Standalone Journal page (accessible as optional bottom navbar tab or via
/// route push from Dashboard / Calendar / Notes).
class JournalsScreen extends StatefulWidget {
  const JournalsScreen({super.key});

  static Future<void> open(BuildContext context) {
    return Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => const JournalsScreen(),
      ),
    );
  }

  @override
  State<JournalsScreen> createState() => _JournalsScreenState();
}

class _JournalsScreenState extends State<JournalsScreen> {
  final TextEditingController _searchController = TextEditingController();
  bool _searching = false;
  bool _showCalendarFilter = true;
  late DateTime _selectedDate;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _selectedDate = DateTime(now.year, now.month, now.day);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final uid = context.read<TasksController>().currentUserId;
      context.read<JournalsController>().initializeIfNeeded(userId: uid);
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _createWithTemplate(DateTime date) async {
    final tpl = await JournalTemplatePickerSheet.show(context);
    if (tpl == null || !mounted) return;
    await JournalEditorScreen.open(
      context,
      template: tpl,
      initialDate: date,
    );
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final theme = Theme.of(context);
    final controller = context.watch<JournalsController>();
    final entries = controller.filteredEntries;
    final templates = controller.templates;
    final hasDateFilter = controller.selectedDateFilter != null;

    return Scaffold(
      appBar: AppBar(
        title: _searching
            ? TextField(
                controller: _searchController,
                autofocus: true,
                decoration: const InputDecoration(
                  hintText: 'Cari jurnal...',
                  border: InputBorder.none,
                ),
                onChanged: controller.setSearchQuery,
              )
            : const Text('Journal'),
        actions: [
          IconButton(
            tooltip: 'Template Journal',
            icon: const Icon(LucideIcons.layoutTemplate),
            onPressed: () => JournalTemplatesScreen.open(context),
          ),
          IconButton(
            tooltip: 'Filter kalender mingguan',
            icon: Icon(
              _showCalendarFilter
                  ? LucideIcons.calendarRange
                  : LucideIcons.calendarRange,
              color: _showCalendarFilter ? palette.accent : null,
            ),
            onPressed: () {
              setState(() => _showCalendarFilter = !_showCalendarFilter);
            },
          ),
          IconButton(
            tooltip: _searching ? 'Tutup pencarian' : 'Cari',
            icon: Icon(
              _searching ? LucideIcons.x : LucideIcons.search,
            ),
            onPressed: () {
              setState(() {
                _searching = !_searching;
                if (!_searching) {
                  _searchController.clear();
                  controller.setSearchQuery('');
                }
              });
            },
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'journals_fab',
        onPressed: () => _createWithTemplate(
          controller.selectedDateFilter ?? _selectedDate,
        ),
        icon: const Icon(LucideIcons.pencil),
        label: const Text('Tulis Journal'),
      ),
      body: ListView(
        padding: EdgeInsets.fromLTRB(
          16,
          8,
          16,
          MediaQuery.paddingOf(context).bottom + 96,
        ),
        children: [
          if (_showCalendarFilter) ...[
            WeeklyCalendarStrip(
              selectedDate: controller.selectedDateFilter ?? _selectedDate,
              hasMarkerForDate: controller.hasEntryOnDate,
              onSelectDate: (date) {
                setState(() => _selectedDate = date);
                controller.setDateFilter(date);
              },
            ),
            if (hasDateFilter)
              Align(
                alignment: Alignment.centerRight,
                child: TextButton.icon(
                  onPressed: () => controller.setDateFilter(null),
                  icon: const Icon(LucideIcons.x, size: 15),
                  label: const Text('Tampilkan semua tanggal'),
                ),
              ),
            const SizedBox(height: 8),
          ],

          // Template filter chips
          HorizontalScrollEdgeFade(
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: ChoiceChip(
                      label: const Text('Semua'),
                      selected: controller.selectedTemplateId == null,
                      onSelected: (_) => controller.setTemplateFilter(null),
                    ),
                  ),
                  for (final tpl in templates)
                    Padding(
                      padding: const EdgeInsets.only(right: 6),
                      child: ChoiceChip(
                        label: Text(tpl.name),
                        selected: controller.selectedTemplateId == tpl.id,
                        onSelected: (selected) => controller.setTemplateFilter(
                          selected ? tpl.id : null,
                        ),
                      ),
                    ),
                  ActionChip(
                    avatar: const Icon(LucideIcons.plus, size: 16),
                    label: const Text('Template'),
                    onPressed: () => JournalTemplatesScreen.open(context),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),

          // Daily Hub auto-summary for selected date
          DailyContextSummaryCard(
            date: controller.selectedDateFilter ?? _selectedDate,
            onTapNote: (note) =>
                NoteEditorScreen.open(context, existingNote: note),
          ),
          const SizedBox(height: 14),

          if (entries.isEmpty)
            Container(
              padding: const EdgeInsets.symmetric(vertical: 36, horizontal: 20),
              alignment: Alignment.center,
              child: Column(
                children: [
                  if (context.shape.showsMisa)
                    const MisaMascot(
                      size: 136,
                      pose: MisaPose.lyingBelly,
                      expression: MisaExpression.daydreaming,
                      animation: MisaAnimation.breathe,
                    )
                  else
                    Container(
                      width: 56,
                      height: 56,
                      decoration: BoxDecoration(
                        color: palette.accent.withValues(alpha: 0.1),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        LucideIcons.bookOpen,
                        size: 26,
                        color: palette.accent,
                      ),
                    ),
                  const SizedBox(height: 8),
                  Text(
                    'Belum ada journal',
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: palette.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Pilih template dan mulai menulis refleksimu.',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: palette.textSecondary,
                    ),
                  ),
                ],
              ),
            )
          else
            for (final entry in entries) ...[
              JournalEntryCard(
                entry: entry,
                onTap: () =>
                    JournalEditorScreen.open(context, existingEntry: entry),
              ),
              const SizedBox(height: 10),
            ],
        ],
      ),
    );
  }
}
