import 'package:material_ui/material_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../l10n/app_localizations.dart';
import '../providers/nickname_controller.dart';
import '../theme/app_theme.dart';

/// Result returned by [NicknamePromptSheet.show].
///
/// A `null` return value means the user dismissed or skipped the sheet without
/// saving a change.
class NicknamePromptResult {
  const NicknamePromptResult({required this.nickname});

  final String nickname;
}

/// Clean modal bottom sheet for entering or editing the user's nickname.
class NicknamePromptSheet extends StatefulWidget {
  const NicknamePromptSheet({
    super.key,
    this.initialNickname,
    this.suggestedName,
    this.isFirstTime = false,
  });

  final String? initialNickname;
  final String? suggestedName;
  final bool isFirstTime;

  static Future<NicknamePromptResult?> show(
    BuildContext context, {
    String? initialNickname,
    String? suggestedName,
    bool isFirstTime = false,
  }) {
    return showModalBottomSheet<NicknamePromptResult>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => NicknamePromptSheet(
        initialNickname: initialNickname,
        suggestedName: suggestedName,
        isFirstTime: isFirstTime,
      ),
    );
  }

  @override
  State<NicknamePromptSheet> createState() => _NicknamePromptSheetState();
}

class _NicknamePromptSheetState extends State<NicknamePromptSheet> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialNickname ?? '');
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    final trimmed = _controller.text.trim();
    if (widget.isFirstTime && trimmed.isEmpty) {
      Navigator.of(context).pop();
      return;
    }
    Navigator.of(context).pop(NicknamePromptResult(nickname: trimmed));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = context.palette;
    final l10n = AppLocalizations.of(context);
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    final suggestion = widget.suggestedName?.trim();
    final showSuggestion = suggestion != null &&
        suggestion.isNotEmpty &&
        _controller.text.trim().toLowerCase() != suggestion.toLowerCase();

    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(20, 12, 20, 20 + bottomInset),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: Container(
              width: 34,
              height: 4,
              decoration: BoxDecoration(
                color: palette.hairline,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: palette.accent.withValues(alpha: 0.14),
                  borderRadius: context.shape.borderRadiusOf(12),
                ),
                child: Icon(
                  LucideIcons.hand,
                  size: 20,
                  color: palette.accent,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  widget.isFirstTime
                      ? l10n.nicknamePromptTitle
                      : l10n.nicknameEditTitle,
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            widget.isFirstTime
                ? l10n.nicknamePromptSubtitle
                : l10n.nicknameEditSubtitle,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: palette.textSecondary,
              height: 1.45,
            ),
          ),
          const SizedBox(height: 16),
          TextField(
            key: const ValueKey('nickname_text_field'),
            controller: _controller,
            autofocus: true,
            maxLength: NicknameController.maxNicknameLength,
            textCapitalization: TextCapitalization.words,
            textInputAction: TextInputAction.done,
            onChanged: (_) => setState(() {}),
            onSubmitted: (_) => _submit(),
            decoration: InputDecoration(
              hintText: l10n.nicknameInputHint,
              counterText: '',
              suffixIcon: _controller.text.isNotEmpty
                  ? IconButton(
                      onPressed: () {
                        _controller.clear();
                        setState(() {});
                      },
                      icon: Icon(
                        LucideIcons.x,
                        size: 18,
                        color: palette.textMuted,
                      ),
                    )
                  : null,
            ),
          ),
          if (showSuggestion) ...[
            const SizedBox(height: 10),
            Align(
              alignment: Alignment.centerLeft,
              child: ActionChip(
                avatar: Icon(
                  LucideIcons.sparkles,
                  size: 15,
                  color: palette.accent,
                ),
                label: Text(l10n.nicknameUseSuggestion(suggestion)),
                onPressed: () {
                  _controller.text = suggestion;
                  _controller.selection = TextSelection.collapsed(
                    offset: suggestion.length,
                  );
                  setState(() {});
                },
              ),
            ),
          ],
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                child: SizedBox(
                  height: 46,
                  child: OutlinedButton(
                    key: const ValueKey('nickname_secondary_btn'),
                    onPressed: () => Navigator.of(context).pop(),
                    child: Text(
                      widget.isFirstTime
                          ? l10n.nicknameSkip
                          : l10n.commonCancel,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                flex: 2,
                child: SizedBox(
                  height: 46,
                  child: FilledButton(
                    key: const ValueKey('nickname_save_btn'),
                    onPressed: widget.isFirstTime &&
                            _controller.text.trim().isEmpty
                        ? null
                        : _submit,
                    child: Text(l10n.commonSave),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
