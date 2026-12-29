import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../models/journal_template_model.dart';
import '../../providers/journals_controller.dart';
import '../../screens/journal_templates_screen.dart';
import '../../theme/app_theme.dart';

/// Bottom sheet letting the user pick a [JournalTemplateModel] before writing
/// a new journal entry, or jump to manage/create templates.
class JournalTemplatePickerSheet {
  const JournalTemplatePickerSheet._();

  static Future<JournalTemplateModel?> show(
    BuildContext context, {
    bool allowBlank = true,
  }) async {
    return showModalBottomSheet<JournalTemplateModel?>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (ctx) => _TemplatePickerContent(allowBlank: allowBlank),
    );
  }
}

class _TemplatePickerContent extends StatelessWidget {
  const _TemplatePickerContent({required this.allowBlank});

  final bool allowBlank;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final theme = Theme.of(context);
    final controller = context.watch<JournalsController>();
    final templates = controller.templates;

    return Padding(
      padding: EdgeInsets.fromLTRB(
        16,
        10,
        16,
        MediaQuery.paddingOf(context).bottom + 16,
      ),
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
                  'Pilih Template Journal',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: palette.textPrimary,
                  ),
                ),
              ),
              TextButton.icon(
                onPressed: () {
                  Navigator.of(context).pop();
                  JournalTemplatesScreen.open(context);
                },
                icon: const Icon(LucideIcons.plus, size: 18),
                label: const Text('Template'),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Flexible(
            child: ListView(
              shrinkWrap: true,
              children: [
                for (final tpl in templates)
                  ListTile(
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 2,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    leading: Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        color: tpl.color.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(tpl.iconData, color: tpl.color, size: 20),
                    ),
                    title: Text(
                      tpl.name,
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        color: palette.textPrimary,
                      ),
                    ),
                    subtitle: tpl.description.isNotEmpty
                        ? Text(
                            tpl.description,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 12,
                              color: palette.textSecondary,
                            ),
                          )
                        : null,
                    onTap: () => Navigator.of(context).pop(tpl),
                  ),
                if (allowBlank) ...[
                  const Divider(height: 16),
                  ListTile(
                    contentPadding: const EdgeInsets.symmetric(horizontal: 8),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    leading: Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        color: palette.textMuted.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(
                        LucideIcons.filePenLine,
                        color: palette.textSecondary,
                        size: 20,
                      ),
                    ),
                    title: Text(
                      'Journal Bebas (tanpa template)',
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        color: palette.textPrimary,
                      ),
                    ),
                    onTap: () => Navigator.of(context).pop(
                      JournalTemplateModel(
                        id: '__blank__',
                        name: 'Journal Bebas',
                        createdAt: DateTime.now(),
                        updatedAt: DateTime.now(),
                      ),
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
