import 'package:material_ui/material_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../theme/app_theme.dart';

/// Option model for [ModernDropdownField].
class AppDropdownOption<T> {
  const AppDropdownOption({
    required this.value,
    required this.label,
    this.labelWidget,
    this.leading,
    this.subtitle,
  });

  final T value;
  final String label;
  final Widget? labelWidget;
  final Widget? leading;
  final String? subtitle;
}

/// Modern, non-default dropdown selector that opens a clean modal bottom sheet.
///
/// Follows the app's surface hierarchy, hairline borders, and restrained
/// regular-weight typography (no bold text).
class ModernDropdownField<T> extends StatefulWidget {
  const ModernDropdownField({
    super.key,
    required this.value,
    required this.options,
    required this.onChanged,
    this.sheetTitle,
    this.placeholder,
    this.leadingIcon,
    this.enabled = true,
    this.padding = const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
  });

  final T value;
  final List<AppDropdownOption<T>> options;
  final ValueChanged<T> onChanged;
  final String? sheetTitle;
  final String? placeholder;
  final Widget? leadingIcon;
  final bool enabled;
  final EdgeInsetsGeometry padding;

  @override
  State<ModernDropdownField<T>> createState() => _ModernDropdownFieldState<T>();
}

class _ModernDropdownFieldState<T> extends State<ModernDropdownField<T>> {
  bool _isOpen = false;

  AppDropdownOption<T>? get _selectedOption {
    for (final option in widget.options) {
      if (option.value == widget.value) return option;
    }
    return null;
  }

  Future<void> _openSheet() async {
    if (!widget.enabled || widget.options.isEmpty) return;
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() => _isOpen = true);

    final palette = context.palette;
    final theme = Theme.of(context);

    final picked = await showModalBottomSheet<_DropdownSelection<T>>(
      context: context,
      isScrollControlled: true,
      builder: (sheetContext) {
        final maxHeight = MediaQuery.sizeOf(sheetContext).height * 0.6;
        return SafeArea(
          top: false,
          child: ConstrainedBox(
            constraints: BoxConstraints(maxHeight: maxHeight),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(height: 10),
                Center(
                  child: Container(
                    width: 36,
                    height: 4,
                    decoration: BoxDecoration(
                      color: palette.hairline,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                if (widget.sheetTitle != null) ...[
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 14, 20, 8),
                    child: Text(
                      widget.sheetTitle!,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontSize: 14,
                        fontWeight: FontWeight.w400,
                        color: palette.textSecondary,
                      ),
                    ),
                  ),
                ] else
                  const SizedBox(height: 12),
                Flexible(
                  child: ListView.separated(
                    shrinkWrap: true,
                    padding: const EdgeInsets.fromLTRB(12, 4, 12, 16),
                    itemCount: widget.options.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 2),
                    itemBuilder: (context, index) {
                      final option = widget.options[index];
                      final isSelected = option.value == widget.value;
                      final itemRadius = context.shape.borderRadiusOf(
                        context.shape.cardRadius.clamp(4, 14),
                      );
                      return Material(
                        color: Colors.transparent,
                        child: InkWell(
                          borderRadius: itemRadius,
                          onTap: () => Navigator.of(sheetContext).pop(
                            _DropdownSelection<T>(option.value),
                          ),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 160),
                            curve: Curves.easeOutCubic,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 12,
                            ),
                            decoration: BoxDecoration(
                              color: isSelected
                                  ? palette.accent.withValues(alpha: 0.08)
                                  : Colors.transparent,
                              borderRadius: itemRadius,
                            ),
                            child: Row(
                              children: [
                                if (option.leading != null) ...[
                                  option.leading!,
                                  const SizedBox(width: 12),
                                ],
                                Expanded(
                                  child: option.labelWidget != null
                                      ? DefaultTextStyle.merge(
                                          style: theme.textTheme.bodyMedium
                                              ?.copyWith(
                                            fontSize: 14.5,
                                            fontWeight: FontWeight.w400,
                                            color: palette.textPrimary,
                                          ),
                                          child: option.labelWidget!,
                                        )
                                      : Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Text(
                                              option.label,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: theme.textTheme.bodyMedium
                                                  ?.copyWith(
                                                fontSize: 14.5,
                                                fontWeight: FontWeight.w400,
                                                color: palette.textPrimary,
                                              ),
                                            ),
                                            if (option.subtitle != null) ...[
                                              const SizedBox(height: 2),
                                              Text(
                                                option.subtitle!,
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: theme.textTheme.bodySmall
                                                    ?.copyWith(
                                                  fontWeight: FontWeight.w400,
                                                  color: palette.textMuted,
                                                ),
                                              ),
                                            ],
                                          ],
                                        ),
                                ),
                                if (isSelected) ...[
                                  const SizedBox(width: 10),
                                  Icon(
                                    LucideIcons.check,
                                    size: 18,
                                    color: palette.accent,
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );

    if (!mounted) return;
    setState(() => _isOpen = false);

    if (picked != null && picked.value != widget.value) {
      widget.onChanged(picked.value);
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final shape = context.shape;
    final fieldRadius = shape.borderRadiusOf(shape.inputRadius.clamp(4, 20));
    final theme = Theme.of(context);
    final selected = _selectedOption;
    final borderColor = _isOpen
        ? palette.accent.withValues(alpha: 0.65)
        : palette.hairline;

    return Semantics(
      button: true,
      enabled: widget.enabled,
      value: selected?.label ?? widget.placeholder,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: widget.enabled ? _openSheet : null,
          borderRadius: fieldRadius,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            curve: Curves.easeOutCubic,
            constraints: const BoxConstraints(minHeight: 46),
            padding: widget.padding,
            decoration: BoxDecoration(
              color: palette.surfaceSubtle,
              borderRadius: fieldRadius,
              border: Border.all(color: borderColor, width: 1),
            ),
            child: Row(
              children: [
                if (selected?.leading != null) ...[
                  selected!.leading!,
                  const SizedBox(width: 10),
                ] else if (widget.leadingIcon != null) ...[
                  IconTheme(
                    data: IconThemeData(
                      size: 18,
                      color: palette.textSecondary,
                    ),
                    child: widget.leadingIcon!,
                  ),
                  const SizedBox(width: 10),
                ],
                Expanded(
                  child: selected?.labelWidget != null
                      ? DefaultTextStyle.merge(
                          style: theme.textTheme.bodyMedium?.copyWith(
                            fontSize: 14,
                            fontWeight: FontWeight.w400,
                            color: widget.enabled
                                ? palette.textPrimary
                                : palette.textMuted,
                          ),
                          child: selected!.labelWidget!,
                        )
                      : Text(
                          selected?.label ?? widget.placeholder ?? 'Select',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            fontSize: 14,
                            fontWeight: FontWeight.w400,
                            color: selected != null && widget.enabled
                                ? palette.textPrimary
                                : palette.textMuted,
                          ),
                        ),
                ),
                const SizedBox(width: 8),
                AnimatedRotation(
                  turns: _isOpen ? 0.5 : 0,
                  duration: const Duration(milliseconds: 180),
                  curve: Curves.easeOutCubic,
                  child: Icon(
                    LucideIcons.chevronDown,
                    size: 20,
                    color: palette.textMuted,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Wrapper so nullable `T` values (e.g. `null` = "Follow active list")
/// are distinguishable from dismissing the bottom sheet.
class _DropdownSelection<T> {
  const _DropdownSelection(this.value);
  final T value;
}
