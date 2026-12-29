import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../l10n/app_localizations.dart';
import '../models/notification_sound_model.dart';
import '../providers/notification_sounds_controller.dart';
import '../providers/tasks_controller.dart';
import '../theme/app_theme.dart';

class NotificationSoundsScreen extends StatefulWidget {
  const NotificationSoundsScreen({super.key});

  @override
  State<NotificationSoundsScreen> createState() =>
      _NotificationSoundsScreenState();
}

class _NotificationSoundsScreenState extends State<NotificationSoundsScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        context.read<NotificationSoundsController>().load();
      }
    });
  }

  @override
  void dispose() {
    // Best-effort stop preview when leaving screen.
    super.dispose();
  }

  String _categoryTitle(AppLocalizations l10n, NotificationSoundCategory cat) {
    switch (cat) {
      case NotificationSoundCategory.todo:
        return l10n.soundCategoryTodo;
      case NotificationSoundCategory.habit:
        return l10n.soundCategoryHabit;
      case NotificationSoundCategory.journal:
        return l10n.soundCategoryJournal;
    }
  }

  String _categorySubtitle(
    AppLocalizations l10n,
    NotificationSoundCategory cat,
  ) {
    switch (cat) {
      case NotificationSoundCategory.todo:
        return l10n.soundCategoryTodoSubtitle;
      case NotificationSoundCategory.habit:
        return l10n.soundCategoryHabitSubtitle;
      case NotificationSoundCategory.journal:
        return l10n.soundCategoryJournalSubtitle;
    }
  }

  IconData _categoryIcon(NotificationSoundCategory cat) {
    switch (cat) {
      case NotificationSoundCategory.todo:
        return Icons.check_circle_outline_rounded;
      case NotificationSoundCategory.habit:
        return Icons.repeat_rounded;
      case NotificationSoundCategory.journal:
        return Icons.menu_book_outlined;
    }
  }

  String _categoryShortBadge(NotificationSoundCategory cat) {
    switch (cat) {
      case NotificationSoundCategory.todo:
        return 'T';
      case NotificationSoundCategory.habit:
        return 'H';
      case NotificationSoundCategory.journal:
        return 'J';
    }
  }

  Future<void> _importSound(
    BuildContext context,
    NotificationSoundsController controller,
  ) async {
    final l10n = AppLocalizations.of(context);
    try {
      final imported = await controller.importSound();
      if (!context.mounted) return;
      if (imported != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(l10n.soundImportedFeedback(imported.name))),
        );
      }
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.soundImportFailed)),
      );
    }
  }

  Future<void> _renameCustomSound(
    BuildContext context,
    NotificationSoundsController controller,
    NotificationSoundItem sound,
  ) async {
    final l10n = AppLocalizations.of(context);
    final textController = TextEditingController(text: sound.name);
    final newName = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.soundRenameTitle),
        content: TextField(
          controller: textController,
          autofocus: true,
          maxLength: 48,
          decoration: InputDecoration(
            hintText: l10n.soundRenameHint,
          ),
          textInputAction: TextInputAction.done,
          onSubmitted: (val) => Navigator.of(ctx).pop(val),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text(l10n.commonCancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(textController.text),
            child: Text(l10n.commonSave),
          ),
        ],
      ),
    );
    textController.dispose();
    if (newName == null || newName.trim().isEmpty || !context.mounted) return;
    await controller.renameCustomSound(sound.id, newName);
  }

  Future<void> _confirmDeleteCustomSound(
    BuildContext context,
    NotificationSoundsController controller,
    NotificationSoundItem sound,
  ) async {
    final l10n = AppLocalizations.of(context);
    final palette = context.palette;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.soundDeleteTitle),
        content: Text(l10n.soundDeleteMessage(sound.name)),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(l10n.commonCancel),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: palette.danger,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(l10n.commonDelete),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    await controller.deleteCustomSound(sound.id);
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(l10n.soundDeletedFeedback)),
    );
  }

  Future<void> _openSoundPicker(
    BuildContext context,
    NotificationSoundsController controller,
    NotificationSoundCategory category,
  ) async {
    final l10n = AppLocalizations.of(context);
    await controller.stopPreview();
    if (!context.mounted) return;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (sheetContext) => _SoundPickerSheet(
        title: l10n.soundPickerTitle(_categoryTitle(l10n, category)),
        category: category,
        onImport: () => _importSound(sheetContext, controller),
      ),
    );
    await controller.stopPreview();
  }

  Future<void> _pickJournalTime(
    BuildContext context,
    NotificationSoundsController controller,
  ) async {
    final picked = await showTimePicker(
      context: context,
      initialTime: controller.journalReminderTime,
    );
    if (picked == null || !mounted) return;
    await controller.setJournalReminder(
      hour: picked.hour,
      minute: picked.minute,
    );
  }

  Future<void> _confirmResetDefaults(
    BuildContext context,
    NotificationSoundsController controller,
  ) async {
    final l10n = AppLocalizations.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.soundResetTitle),
        content: Text(l10n.soundResetMessage),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(l10n.commonCancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(l10n.soundResetAction),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    await controller.resetAllToDefaults();
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(l10n.soundResetFeedback)),
    );
  }

  Future<void> _showAssignSheet(
    BuildContext context,
    NotificationSoundsController controller,
    NotificationSoundItem sound,
  ) async {
    final l10n = AppLocalizations.of(context);
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (ctx) {
        final palette = ctx.palette;
        final theme = Theme.of(ctx);
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  sound.name,
                  style: theme.textTheme.titleMedium?.copyWith(
                    color: palette.textPrimary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  l10n.soundSetAsDefaultPrompt,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: palette.textMuted,
                  ),
                ),
                const SizedBox(height: 12),
                for (final cat in NotificationSoundCategory.values)
                  ListTile(
                    contentPadding: const EdgeInsets.symmetric(horizontal: 4),
                    leading: Icon(_categoryIcon(cat), color: palette.accent),
                    title: Text(_categoryTitle(l10n, cat)),
                    trailing: controller.soundIdFor(cat) == sound.id
                        ? Icon(Icons.check_rounded, color: palette.accent)
                        : null,
                    onTap: () async {
                      await controller.setCategorySound(cat, sound.id);
                      if (!ctx.mounted) return;
                      Navigator.of(ctx).pop();
                      if (!context.mounted) return;
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            l10n.soundAssignedFeedback(
                              sound.name,
                              _categoryTitle(l10n, cat),
                            ),
                          ),
                          duration: const Duration(seconds: 2),
                        ),
                      );
                    },
                  ),
                const SizedBox(height: 4),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton(
                    onPressed: () async {
                      for (final cat in NotificationSoundCategory.values) {
                        await controller.setCategorySound(cat, sound.id);
                      }
                      if (!ctx.mounted) return;
                      Navigator.of(ctx).pop();
                      if (!context.mounted) return;
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(l10n.soundAssignedAllFeedback(sound.name)),
                          duration: const Duration(seconds: 2),
                        ),
                      );
                    },
                    child: Text(l10n.soundSetForAll),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final palette = context.palette;
    final shape = context.shape;
    final controller = context.watch<NotificationSoundsController>();
    final tasks = context.read<TasksController>();

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.soundSettingsTitle),
        actions: [
          IconButton(
            tooltip: l10n.soundResetAction,
            icon: const Icon(Icons.restart_alt_rounded),
            onPressed: () => _confirmResetDefaults(context, controller),
          ),
        ],
      ),
      body: ListView(
        padding: EdgeInsets.fromLTRB(
          16,
          8,
          16,
          MediaQuery.paddingOf(context).bottom + 36,
        ),
        children: [
          // 1. Default sounds by category (Todo, Habit, Journal)
          _SectionHeader(title: l10n.soundCategorySection),
          Container(
            decoration: shape.cardDecoration(palette),
            child: Column(
              children: [
                for (var i = 0;
                    i < NotificationSoundCategory.values.length;
                    i++) ...[
                  if (i > 0)
                    Divider(height: 1, color: palette.hairline, indent: 60),
                  Builder(
                    builder: (_) {
                      final cat = NotificationSoundCategory.values[i];
                      final current = controller.soundFor(cat);
                      return InkWell(
                        onTap: () => _openSoundPicker(context, controller, cat),
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(14, 12, 8, 12),
                          child: Row(
                            children: [
                              Container(
                                width: 34,
                                height: 34,
                                decoration: BoxDecoration(
                                  color:
                                      palette.accent.withValues(alpha: 0.12),
                                  borderRadius: BorderRadius.circular(
                                    shape.chipRadius.clamp(4, 10),
                                  ),
                                ),
                                child: Icon(
                                  _categoryIcon(cat),
                                  size: 18,
                                  color: palette.accent,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      _categoryTitle(l10n, cat),
                                      style:
                                          theme.textTheme.bodyMedium?.copyWith(
                                        color: palette.textPrimary,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      '${_categorySubtitle(l10n, cat)} · ${current.name}',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style:
                                          theme.textTheme.bodySmall?.copyWith(
                                        color: palette.textMuted,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              IconButton(
                                tooltip: l10n.soundTestTooltip,
                                icon: Icon(
                                  Icons.notifications_active_outlined,
                                  size: 19,
                                  color: palette.accent,
                                ),
                                onPressed: () async {
                                  if (!tasks
                                      .alarmPermissions.notificationsGranted) {
                                    await tasks.requestNotificationPermission();
                                  }
                                  await controller.sendTestNotification(cat);
                                  if (!context.mounted) return;
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text(
                                        l10n.soundTestSent(
                                          _categoryTitle(l10n, cat),
                                        ),
                                      ),
                                      duration: const Duration(seconds: 2),
                                    ),
                                  );
                                },
                              ),
                              Icon(
                                Icons.chevron_right_rounded,
                                size: 20,
                                color: palette.textMuted,
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ],
              ],
            ),
          ),

          // 2. Journal daily reminder quick card
          const SizedBox(height: 24),
          _SectionHeader(title: l10n.soundJournalReminderSection),
          Container(
            decoration: shape.cardDecoration(palette),
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 10, 10, 10),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              l10n.soundJournalReminderTitle,
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: palette.textPrimary,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              l10n.soundJournalReminderSubtitle,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: palette.textMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Switch(
                        value: controller.journalReminderEnabled,
                        onChanged: (enabled) async {
                          if (enabled &&
                              !tasks.alarmPermissions.notificationsGranted) {
                            await tasks.requestNotificationPermission();
                          }
                          await controller.setJournalReminder(enabled: enabled);
                        },
                      ),
                    ],
                  ),
                ),
                if (controller.journalReminderEnabled) ...[
                  Divider(height: 1, color: palette.hairline),
                  InkWell(
                    onTap: () => _pickJournalTime(context, controller),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 14,
                      ),
                      child: Row(
                        children: [
                          Text(
                            l10n.soundJournalReminderTime,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: palette.textPrimary,
                            ),
                          ),
                          const Spacer(),
                          Text(
                            controller.journalReminderTimeFormatted,
                            style: theme.textTheme.titleSmall?.copyWith(
                              color: palette.accent,
                              fontWeight: FontWeight.w600,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                          const SizedBox(width: 4),
                          Icon(
                            Icons.chevron_right_rounded,
                            size: 18,
                            color: palette.textMuted,
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),

          // 3. Imported custom sounds
          const SizedBox(height: 24),
          Row(
            children: [
              Expanded(
                child: _SectionHeader(
                  title: l10n.soundImportedSection(
                    controller.customSounds.length,
                  ),
                  bottomPadding: 8,
                ),
              ),
              TextButton.icon(
                onPressed: controller.isImporting
                    ? null
                    : () => _importSound(context, controller),
                icon: controller.isImporting
                    ? const SizedBox(
                        width: 14,
                        height: 14,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.upload_file_rounded, size: 18),
                label: Text(l10n.soundImportAction),
              ),
            ],
          ),
          if (controller.customSounds.isEmpty)
            Container(
              decoration: shape.cardDecoration(palette),
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Icon(
                    Icons.library_music_outlined,
                    size: 20,
                    color: palette.textMuted,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      l10n.soundImportedEmpty,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: palette.textMuted,
                      ),
                    ),
                  ),
                ],
              ),
            )
          else
            Container(
              decoration: shape.cardDecoration(palette),
              child: Column(
                children: [
                  for (var i = 0; i < controller.customSounds.length; i++) ...[
                    if (i > 0) Divider(height: 1, color: palette.hairline),
                    _SoundLibraryRow(
                      sound: controller.customSounds[i],
                      isPlaying: controller.previewingSoundId ==
                          controller.customSounds[i].id,
                      assignedBadges: [
                        for (final cat in NotificationSoundCategory.values)
                          if (controller.soundIdFor(cat) ==
                              controller.customSounds[i].id)
                            _categoryShortBadge(cat),
                      ],
                      onPreview: () => controller.togglePreview(
                        controller.customSounds[i].id,
                      ),
                      onTap: () => _showAssignSheet(
                        context,
                        controller,
                        controller.customSounds[i],
                      ),
                      trailingMenu: PopupMenuButton<String>(
                        icon: Icon(
                          Icons.more_vert_rounded,
                          size: 19,
                          color: palette.textMuted,
                        ),
                        onSelected: (value) {
                          final item = controller.customSounds[i];
                          if (value == 'assign') {
                            _showAssignSheet(context, controller, item);
                          } else if (value == 'rename') {
                            _renameCustomSound(context, controller, item);
                          } else if (value == 'delete') {
                            _confirmDeleteCustomSound(
                              context,
                              controller,
                              item,
                            );
                          }
                        },
                        itemBuilder: (ctx) => [
                          PopupMenuItem(
                            value: 'assign',
                            child: Text(l10n.soundAssignAction),
                          ),
                          PopupMenuItem(
                            value: 'rename',
                            child: Text(l10n.soundRenameAction),
                          ),
                          PopupMenuItem(
                            value: 'delete',
                            child: Text(
                              l10n.commonDelete,
                              style: TextStyle(color: palette.danger),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),

          // 4. Default sounds library (built-in tones)
          const SizedBox(height: 24),
          _SectionHeader(
            title: l10n.soundLibrarySection(controller.builtInSounds.length),
          ),
          Container(
            decoration: shape.cardDecoration(palette),
            child: Column(
              children: [
                for (var i = 0; i < controller.builtInSounds.length; i++) ...[
                  if (i > 0) Divider(height: 1, color: palette.hairline),
                  _SoundLibraryRow(
                    sound: controller.builtInSounds[i],
                    indexLabel: '${i + 1}',
                    isPlaying: controller.previewingSoundId ==
                        controller.builtInSounds[i].id,
                    assignedBadges: [
                      for (final cat in NotificationSoundCategory.values)
                        if (controller.soundIdFor(cat) ==
                            controller.builtInSounds[i].id)
                          _categoryShortBadge(cat),
                    ],
                    onPreview: () => controller.togglePreview(
                      controller.builtInSounds[i].id,
                    ),
                    onTap: () => _showAssignSheet(
                      context,
                      controller,
                      controller.builtInSounds[i],
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({
    required this.title,
    this.bottomPadding = 8,
  });

  final String title;
  final double bottomPadding;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(left: 4, bottom: bottomPadding),
      child: Text(
        title,
        style: Theme.of(context).textTheme.labelSmall,
      ),
    );
  }
}

class _SoundLibraryRow extends StatelessWidget {
  const _SoundLibraryRow({
    required this.sound,
    required this.isPlaying,
    required this.assignedBadges,
    required this.onPreview,
    required this.onTap,
    this.indexLabel,
    this.trailingMenu,
  });

  final NotificationSoundItem sound;
  final bool isPlaying;
  final List<String> assignedBadges;
  final VoidCallback onPreview;
  final VoidCallback onTap;
  final String? indexLabel;
  final Widget? trailingMenu;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = context.palette;
    final shape = context.shape;

    final metaParts = <String>[
      if (sound.subtitle.isNotEmpty) sound.subtitle,
      if (sound.durationLabel.isNotEmpty) sound.durationLabel,
      if (sound.sizeLabel.isNotEmpty) sound.sizeLabel,
    ];

    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 10, 8, 10),
        child: Row(
          children: [
            IconButton(
              visualDensity: VisualDensity.compact,
              onPressed: onPreview,
              icon: Icon(
                isPlaying
                    ? Icons.stop_circle_rounded
                    : Icons.play_circle_outline_rounded,
                size: 24,
                color: isPlaying ? palette.accent : palette.textSecondary,
              ),
            ),
            const SizedBox(width: 6),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      if (indexLabel != null) ...[
                        Text(
                          '$indexLabel.',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: palette.textMuted,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                        const SizedBox(width: 6),
                      ],
                      Flexible(
                        child: Text(
                          sound.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: isPlaying
                                ? palette.accent
                                : palette.textPrimary,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ],
                  ),
                  if (metaParts.isNotEmpty) ...[
                    const SizedBox(height: 1),
                    Text(
                      metaParts.join(' · '),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: palette.textMuted,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            if (assignedBadges.isNotEmpty) ...[
              const SizedBox(width: 6),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: assignedBadges
                    .map(
                      (b) => Container(
                        margin: const EdgeInsets.only(left: 4),
                        width: 22,
                        height: 22,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: palette.accent.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(
                            shape.chipRadius.clamp(4, 8),
                          ),
                        ),
                        child: Text(
                          b,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: palette.accent,
                          ),
                        ),
                      ),
                    )
                    .toList(),
              ),
            ],
            if (trailingMenu != null)
              trailingMenu!
            else
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6),
                child: Icon(
                  Icons.tune_rounded,
                  size: 16,
                  color: palette.textMuted,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _SoundPickerSheet extends StatelessWidget {
  const _SoundPickerSheet({
    required this.title,
    required this.category,
    required this.onImport,
  });

  final String title;
  final NotificationSoundCategory category;
  final VoidCallback onImport;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final palette = context.palette;
    final controller = context.watch<NotificationSoundsController>();
    final selectedId = controller.soundIdFor(category);
    final all = controller.allSounds;

    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.78,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 12, 8),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      title,
                      style: theme.textTheme.titleMedium?.copyWith(
                        color: palette.textPrimary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  TextButton.icon(
                    onPressed: onImport,
                    icon: const Icon(Icons.upload_file_rounded, size: 17),
                    label: Text(l10n.soundImportAction),
                  ),
                ],
              ),
            ),
            Divider(height: 1, color: palette.hairline),
            Flexible(
              child: ListView.separated(
                shrinkWrap: true,
                itemCount: all.length,
                separatorBuilder: (_, __) =>
                    Divider(height: 1, color: palette.hairline, indent: 56),
                itemBuilder: (ctx, index) {
                  final item = all[index];
                  final isSelected = item.id == selectedId;
                  final isPlaying = controller.previewingSoundId == item.id;
                  final subtitle = item.isCustom
                      ? l10n.soundCustomTag
                      : item.isSystem
                          ? l10n.soundSystemTag
                          : [
                              if (item.subtitle.isNotEmpty) item.subtitle,
                              if (item.durationLabel.isNotEmpty)
                                item.durationLabel,
                            ].join(' · ');

                  return ListTile(
                    leading: IconButton(
                      visualDensity: VisualDensity.compact,
                      onPressed: () => controller.togglePreview(item.id),
                      icon: Icon(
                        isPlaying
                            ? Icons.stop_circle_rounded
                            : Icons.play_circle_outline_rounded,
                        color: isPlaying
                            ? palette.accent
                            : palette.textSecondary,
                      ),
                    ),
                    title: Text(
                      item.name,
                      style: TextStyle(
                        fontWeight:
                            isSelected ? FontWeight.w600 : FontWeight.w400,
                        color: isSelected ? palette.accent : palette.textPrimary,
                      ),
                    ),
                    subtitle: subtitle.isNotEmpty ? Text(subtitle) : null,
                    trailing: isSelected
                        ? Icon(Icons.check_rounded, color: palette.accent)
                        : null,
                    onTap: () async {
                      await controller.setCategorySound(category, item.id);
                      await controller.togglePreview(item.id);
                    },
                  );
                },
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
              child: SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: Text(l10n.commonDone),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
