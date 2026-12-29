import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../l10n/app_localizations.dart';
import '../models/note_model.dart';
import '../models/task_item_model.dart';
import '../models/widget_config.dart';
import '../providers/focus_controller.dart';
import '../providers/habits_controller.dart';
import '../providers/notes_controller.dart';
import '../providers/tasks_controller.dart';
import '../theme/app_theme.dart';
import '../widgets/widget_preview_card.dart';
import 'widget_customizer_screen.dart';

/// Grid gallery of all available home-screen widgets with live sample previews.
/// Tapping a widget card opens [WidgetCustomizerScreen] to customize & pin it.
class WidgetSettingsScreen extends StatelessWidget {
  const WidgetSettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = context.palette;
    final l10n = AppLocalizations.of(context);
    final controller = context.watch<TasksController>();
    final notesController = context.watch<NotesController>();
    final habitsController = context.watch<HabitsController>();
    final focusController = context.watch<FocusController>();
    final config = controller.widgetConfig;
    final targetList = controller.widgetTargetList;
    final focusList = controller.focusTargetList;

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.widgetGalleryTitle),
        actions: [
          IconButton(
            tooltip: l10n.widgetGallerySyncTooltip,
            icon: const Icon(Icons.sync_rounded, size: 20),
            onPressed: () async {
              await controller.pushCurrentToWidget();
              await habitsController.syncHabitsWidget();
              await focusController.syncFocusWidget();
              if (!context.mounted) return;
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text(l10n.widgetGallerySynced)),
              );
            },
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 36),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 0, 4, 14),
            child: Text(
              l10n.widgetGalleryIntro,
              style: theme.textTheme.bodySmall?.copyWith(
                color: palette.textSecondary,
              ),
            ),
          ),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
              mainAxisExtent: 232,
            ),
            itemCount: WidgetKind.values.length,
            itemBuilder: (context, index) {
              final kind = WidgetKind.values[index];
              return _WidgetGalleryCard(
                kind: kind,
                listTitle: targetList?.title ?? l10n.widgetDefaultListTitle,
                tasks: controller.allTasks,
                config: config,
                focusListTitle: focusList?.title ?? targetList?.title,
                focusTask: controller.focusTask,
                focusQueueCount: controller.focusQueue.length,
                quietFocusEntry: controller.quietFocusTopEntry,
                quietFocusCategoryTitle: controller.quietFocusCategoryTitle,
                notes: notesController.allNotes,
                habitsController: habitsController,
                focusController: focusController,
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => WidgetCustomizerScreen(kind: kind),
                    ),
                  );
                },
              );
            },
          ),
        ],
      ),
    );
  }
}

class _WidgetGalleryCard extends StatelessWidget {
  const _WidgetGalleryCard({
    required this.kind,
    required this.listTitle,
    required this.tasks,
    required this.config,
    required this.onTap,
    this.focusListTitle,
    this.focusTask,
    this.focusQueueCount = 0,
    this.quietFocusEntry,
    this.quietFocusCategoryTitle,
    this.notes = const [],
    this.habitsController,
    this.focusController,
  });

  final WidgetKind kind;
  final String listTitle;
  final List<TaskItemModel> tasks;
  final WidgetConfig config;
  final VoidCallback onTap;
  final String? focusListTitle;
  final TaskItemModel? focusTask;
  final int focusQueueCount;
  final ({TaskItemModel task, String categoryTitle})? quietFocusEntry;
  final String? quietFocusCategoryTitle;
  final List<NoteModel> notes;
  final HabitsController? habitsController;
  final FocusController? focusController;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = context.palette;
    final systemIsDark =
        MediaQuery.of(context).platformBrightness == Brightness.dark;
    final previewIsDark = config.resolveIsDark(systemIsDark);

    final previewBgGradient = previewIsDark
        ? const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color(0xFF1A1D26),
              Color(0xFF12141A),
              Color(0xFF181622),
            ],
          )
        : const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color(0xFFE7E8EC),
              Color(0xFFEEECE5),
              Color(0xFFE2E6EC),
            ],
          );

    final dotColor = previewIsDark
        ? Colors.white.withValues(alpha: 0.11)
        : Colors.black.withValues(alpha: 0.10);

    final shape = context.shape;
    final cardRadius = shape.borderRadiusOf(shape.cardRadius.clamp(4.0, 20.0));
    final innerRadius = shape.borderRadiusOf(
      (shape.cardRadius.clamp(4.0, 20.0) - 6.0).clamp(2.0, 14.0),
    );
    return Material(
      color: palette.surface,
      borderRadius: cardRadius,
      child: InkWell(
        onTap: onTap,
        borderRadius: cardRadius,
        child: Container(
          padding: const EdgeInsets.all(6),
          decoration: shape.cardDecoration(
            palette,
            radiusOverride: shape.cardRadius.clamp(4, 20),
            colorOverride: Colors.transparent,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Scaled live widget preview frame (inner = outer - 6)
              Expanded(
                child: ClipRRect(
                  borderRadius: innerRadius,
                  child: DecoratedBox(
                    decoration: BoxDecoration(gradient: previewBgGradient),
                    child: CustomPaint(
                      painter: _GalleryDotPainter(color: dotColor),
                      child: Padding(
                        padding: const EdgeInsets.all(8),
                        child: Center(
                          child: IgnorePointer(
                            child: FittedBox(
                              fit: BoxFit.contain,
                              child: SizedBox(
                                width: 320,
                                child: WidgetPreviewSurface(
                                  kind: kind,
                                  listTitle: listTitle,
                                  tasks: tasks,
                                  config: config,
                                  focusListTitle: focusListTitle,
                                  focusTask: focusTask,
                                  focusQueueCount: focusQueueCount,
                                  quietFocusEntry: quietFocusEntry,
                                  quietFocusCategoryTitle:
                                      quietFocusCategoryTitle,
                                  notes: notes,
                                  habitsController: habitsController,
                                  focusController: focusController,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(6, 10, 6, 6),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            kind.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.titleSmall?.copyWith(
                              color: palette.textPrimary,
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 5,
                            vertical: 1.5,
                          ),
                          decoration: BoxDecoration(
                            color: palette.surfaceSubtle,
                            borderRadius: shape.borderRadiusOf(
                              shape.chipRadius.clamp(2, 8),
                            ),
                          ),
                          child: Text(
                            kind.sizeLabel,
                            style: TextStyle(
                              fontSize: 9.5,
                              fontWeight: FontWeight.w600,
                              color: palette.textSecondary,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      kind.description,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall?.copyWith(
                        fontSize: 11,
                        height: 1.3,
                        color: palette.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _GalleryDotPainter extends CustomPainter {
  const _GalleryDotPainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    const step = 12.0;
    final paint = Paint()..color = color;
    for (double y = step / 2; y < size.height; y += step) {
      for (double x = step / 2; x < size.width; x += step) {
        canvas.drawCircle(Offset(x, y), 0.85, paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _GalleryDotPainter oldDelegate) =>
      oldDelegate.color != color;
}
