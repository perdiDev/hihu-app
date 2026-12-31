import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../models/journal_template_model.dart';
import '../providers/journals_controller.dart';
import '../theme/app_theme.dart';
import '../widgets/app_feedback.dart';

/// Manage, create, edit, and delete [JournalTemplateModel]s.
class JournalTemplatesScreen extends StatelessWidget {
  const JournalTemplatesScreen({super.key});

  static Future<void> open(BuildContext context) {
    return Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => const JournalTemplatesScreen(),
      ),
    );
  }

  Future<void> _openEditor(
    BuildContext context, {
    JournalTemplateModel? existing,
  }) async {
    final result = await showModalBottomSheet<JournalTemplateModel>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (ctx) => _TemplateEditorSheet(existing: existing),
    );
    if (result == null || !context.mounted) return;
    await context.read<JournalsController>().saveTemplate(result);
  }

  Future<void> _confirmDelete(
    BuildContext context,
    JournalTemplateModel template,
  ) async {
    final ok = await AppFeedback.confirm(
      context,
      title: 'Hapus Template?',
      message:
          'Template "${template.name}" akan dihapus. Jurnal yang sudah dibuat dengan template ini tetap tersimpan.',
      confirmLabel: 'Hapus',
      isDestructive: true,
    );
    if (!ok || !context.mounted) return;
    await context.read<JournalsController>().deleteTemplate(template.id);
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final shape = context.shape;
    final theme = Theme.of(context);
    final controller = context.watch<JournalsController>();
    final templates = controller.templates;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Template Journal'),
      ),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'journal_templates_fab',
        onPressed: () => _openEditor(context),
        icon: const Icon(LucideIcons.plus),
        label: const Text('Template Baru'),
      ),
      body: templates.isEmpty
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      LucideIcons.bookOpen,
                      size: 42,
                      color: palette.textMuted,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Belum ada template journal',
                      style: theme.textTheme.titleMedium?.copyWith(
                        color: palette.textPrimary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Buat template sesuai gaya refleksimu.',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: palette.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            )
          : ListView.separated(
              padding: EdgeInsets.fromLTRB(
                16,
                12,
                16,
                MediaQuery.paddingOf(context).bottom + 96,
              ),
              itemCount: templates.length,
              separatorBuilder: (_, __) => const SizedBox(height: 10),
              itemBuilder: (ctx, index) {
                final tpl = templates[index];
                return Container(
                  decoration: shape.cardDecoration(palette),
                  child: ListTile(
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 6,
                    ),
                    leading: Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        color: tpl.color.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(tpl.iconData, color: tpl.color, size: 22),
                    ),
                    title: Row(
                      children: [
                        Expanded(
                          child: Text(
                            tpl.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                              color: palette.textPrimary,
                            ),
                          ),
                        ),
                        if (tpl.isDefault)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: palette.accent.withValues(alpha: 0.10),
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              'Bawaan',
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w600,
                                color: palette.accent,
                              ),
                            ),
                          ),
                      ],
                    ),
                    subtitle: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (tpl.description.isNotEmpty) ...[
                          const SizedBox(height: 2),
                          Text(
                            tpl.description,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 12,
                              color: palette.textSecondary,
                            ),
                          ),
                        ],
                        const SizedBox(height: 4),
                        Text(
                          '${tpl.sections.length} pertanyaan',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: palette.textMuted,
                          ),
                        ),
                      ],
                    ),
                    trailing: PopupMenuButton<String>(
                      onSelected: (value) {
                        if (value == 'edit') {
                          _openEditor(context, existing: tpl);
                        } else if (value == 'delete') {
                          _confirmDelete(context, tpl);
                        }
                      },
                      itemBuilder: (_) => const [
                        PopupMenuItem(
                          value: 'edit',
                          child: Text('Edit'),
                        ),
                        PopupMenuItem(
                          value: 'delete',
                          child: Text('Hapus'),
                        ),
                      ],
                    ),
                    onTap: () => _openEditor(context, existing: tpl),
                  ),
                );
              },
            ),
    );
  }
}

class _TemplateEditorSheet extends StatefulWidget {
  const _TemplateEditorSheet({this.existing});

  final JournalTemplateModel? existing;

  @override
  State<_TemplateEditorSheet> createState() => _TemplateEditorSheetState();
}

class _TemplateEditorSheetState extends State<_TemplateEditorSheet> {
  late final TextEditingController _nameController;
  late final TextEditingController _descController;
  late final TextEditingController _tagsController;
  late String _iconKey;
  late String _colorHex;
  late List<_SectionDraft> _sections;

  @override
  void initState() {
    super.initState();
    final existing = widget.existing;
    _nameController = TextEditingController(text: existing?.name ?? '');
    _descController = TextEditingController(text: existing?.description ?? '');
    _tagsController = TextEditingController(
      text: existing != null ? existing.defaultTags.join(', ') : '',
    );
    _iconKey = existing?.iconKey ?? 'book';
    _colorHex = existing?.colorHex ?? '#4F7CAC';

    final ctrl = context.read<JournalsController>();
    if (existing != null && existing.sections.isNotEmpty) {
      _sections = existing.sections
          .map(
            (s) => _SectionDraft(
              id: s.id,
              titleController: TextEditingController(text: s.title),
              hintController: TextEditingController(text: s.hint),
            ),
          )
          .toList();
    } else {
      _sections = [
        _SectionDraft(
          id: ctrl.generateSectionId(),
          titleController: TextEditingController(),
          hintController: TextEditingController(),
        ),
      ];
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descController.dispose();
    _tagsController.dispose();
    for (final s in _sections) {
      s.dispose();
    }
    super.dispose();
  }

  void _addSection() {
    final ctrl = context.read<JournalsController>();
    setState(() {
      _sections.add(
        _SectionDraft(
          id: ctrl.generateSectionId(),
          titleController: TextEditingController(),
          hintController: TextEditingController(),
        ),
      );
    });
  }

  void _removeSection(int index) {
    final removed = _sections.removeAt(index);
    removed.dispose();
    setState(() {});
  }

  void _save() {
    final name = _nameController.text.trim();
    if (name.isEmpty) {
      AppFeedback.showInfo(context, 'Nama template tidak boleh kosong.');
      return;
    }
    final ctrl = context.read<JournalsController>();
    final now = DateTime.now();
    final existing = widget.existing;
    final sections = _sections
        .map(
          (s) => JournalPromptSection(
            id: s.id,
            title: s.titleController.text.trim(),
            hint: s.hintController.text.trim(),
          ),
        )
        .where((s) => s.title.isNotEmpty)
        .toList();

    final tags = _tagsController.text
        .split(',')
        .map((t) => t.trim().replaceFirst('#', ''))
        .where((t) => t.isNotEmpty)
        .toList();

    Navigator.of(context).pop(
      JournalTemplateModel(
        id: existing?.id ?? ctrl.generateTemplateId(),
        name: name,
        description: _descController.text.trim(),
        iconKey: _iconKey,
        colorHex: _colorHex,
        sections: sections,
        defaultTags: tags,
        isDefault: existing?.isDefault ?? false,
        sortOrder: existing?.sortOrder ?? ctrl.templates.length,
        createdAt: existing?.createdAt ?? now,
        updatedAt: now,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final theme = Theme.of(context);
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;

    return Padding(
      padding: EdgeInsets.fromLTRB(16, 12, 16, bottomInset + 16),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 36,
                height: 4,
                margin: const EdgeInsets.only(bottom: 12),
                decoration: BoxDecoration(
                  color: palette.hairline,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            Row(
              children: [
                Expanded(
                  child: Text(
                    widget.existing == null
                        ? 'Buat Template Journal'
                        : 'Edit Template Journal',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: palette.textPrimary,
                    ),
                  ),
                ),
                FilledButton(
                  onPressed: _save,
                  child: const Text('Simpan'),
                ),
              ],
            ),
            const SizedBox(height: 14),
            TextField(
              controller: _nameController,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                labelText: 'Nama template',
                hintText: 'Mis. Refleksi Akhir Pekan',
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _descController,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                labelText: 'Deskripsi singkat (opsional)',
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _tagsController,
              decoration: const InputDecoration(
                labelText: 'Tag default (pisahkan dengan koma)',
                hintText: 'mis. refleksi, mingguan',
              ),
            ),
            const SizedBox(height: 14),
            Text(
              'Ikon',
              style: theme.textTheme.labelMedium?.copyWith(
                color: palette.textSecondary,
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final key in JournalTemplateModel.availableIconKeys)
                  InkWell(
                    borderRadius: BorderRadius.circular(10),
                    onTap: () => setState(() => _iconKey = key),
                    child: Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        color: _iconKey == key
                            ? palette.accent.withValues(alpha: 0.16)
                            : palette.surface,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: _iconKey == key
                              ? palette.accent
                              : palette.hairline,
                        ),
                      ),
                      child: Icon(
                        JournalTemplateModel.iconForKey(key),
                        size: 20,
                        color: _iconKey == key
                            ? palette.accent
                            : palette.textSecondary,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 14),
            Text(
              'Warna',
              style: theme.textTheme.labelMedium?.copyWith(
                color: palette.textSecondary,
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: [
                for (final hex in JournalTemplateModel.availableColorHexes)
                  GestureDetector(
                    onTap: () => setState(() => _colorHex = hex),
                    child: Container(
                      width: 28,
                      height: 28,
                      decoration: BoxDecoration(
                        color: Color(
                          int.parse('FF${hex.replaceFirst('#', '')}', radix: 16),
                        ),
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: _colorHex == hex
                              ? palette.textPrimary
                              : Colors.transparent,
                          width: 2.2,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Pertanyaan / Prompt',
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: palette.textSecondary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                TextButton.icon(
                  onPressed: _addSection,
                  icon: const Icon(LucideIcons.plus, size: 18),
                  label: const Text('Tambah'),
                ),
              ],
            ),
            const SizedBox(height: 6),
            for (var i = 0; i < _sections.length; i++)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: palette.surface,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: palette.hairline),
                  ),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: _sections[i].titleController,
                              textCapitalization: TextCapitalization.sentences,
                              decoration: InputDecoration(
                                labelText: 'Pertanyaan ${i + 1}',
                                isDense: true,
                              ),
                            ),
                          ),
                          if (_sections.length > 1)
                            IconButton(
                              onPressed: () => _removeSection(i),
                              icon: Icon(
                                LucideIcons.x,
                                size: 18,
                                color: palette.danger,
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      TextField(
                        controller: _sections[i].hintController,
                        textCapitalization: TextCapitalization.sentences,
                        decoration: const InputDecoration(
                          labelText: 'Placeholder (opsional)',
                          isDense: true,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _SectionDraft {
  _SectionDraft({
    required this.id,
    required this.titleController,
    required this.hintController,
  });

  final String id;
  final TextEditingController titleController;
  final TextEditingController hintController;

  void dispose() {
    titleController.dispose();
    hintController.dispose();
  }
}
