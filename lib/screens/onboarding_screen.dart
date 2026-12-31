import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../l10n/app_localizations.dart';
import '../providers/locale_controller.dart';
import '../theme/app_theme.dart';
import '../widgets/misa_mascot.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key, this.onFinish});

  static const String prefKey = 'has_seen_onboarding_v1';

  final VoidCallback? onFinish;

  static Future<bool> hasSeen() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(prefKey) ?? false;
  }

  static Future<void> markSeen() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(prefKey, true);
  }

  static Future<void> reset() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(prefKey, false);
  }

  static Future<void> open(BuildContext context) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        settings: const RouteSettings(name: 'onboarding'),
        builder: (_) => OnboardingScreen(
          onFinish: () => Navigator.of(context).pop(),
        ),
      ),
    );
  }

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  static const List<MisaExpression> _greetingExpressions = [
    MisaExpression.happy,
    MisaExpression.celebrating,
    MisaExpression.winking,
    MisaExpression.playful,
    MisaExpression.amazed,
    MisaExpression.cool,
    MisaExpression.loved,
  ];

  final PageController _pageController = PageController();
  int _pageIndex = 0;
  int _expressionIndex = 0;
  String? _localLanguageCode;

  void _cycleMisaExpression() {
    setState(() {
      _expressionIndex = (_expressionIndex + 1) % _greetingExpressions.length;
    });
  }

  LocaleController? _maybeLocaleController(
    BuildContext context, {
    bool listen = false,
  }) {
    try {
      return Provider.of<LocaleController>(context, listen: listen);
    } on ProviderNotFoundException {
      return null;
    }
  }

  Future<void> _selectLanguage(String code) async {
    setState(() => _localLanguageCode = code);
    final controller = _maybeLocaleController(context);
    if (controller != null) {
      await controller.setLocale(Locale(code));
    }
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  Future<void> _complete() async {
    await OnboardingScreen.markSeen();
    if (!mounted) return;
    if (widget.onFinish != null) {
      widget.onFinish!();
    } else {
      Navigator.of(context).maybePop();
    }
  }

  double _resolvedPage() {
    if (_pageController.hasClients && _pageController.position.haveDimensions) {
      return _pageController.page ?? _pageIndex.toDouble();
    }
    return _pageIndex.toDouble();
  }

  List<_OnboardingSlideData> _buildSlides(
    AppLocalizations l10n,
    AppPalette palette,
    String activeLanguageCode,
  ) =>
      [
        _OnboardingSlideData(
          eyebrow: null,
          title: l10n.onboardingLanguageTitle,
          description: l10n.onboardingLanguageSubtitle,
          hero: _LanguagePickerHero(
            palette: palette,
            selectedCode: activeLanguageCode,
            onSelect: _selectLanguage,
          ),
        ),
        _OnboardingSlideData(
          eyebrow: 'hihuu',
          title: l10n.onboardingIntroTitle,
          description: l10n.onboardingIntroDesc,
          hero: _MisaIntroHero(
            expression: _greetingExpressions[_expressionIndex],
            palette: palette,
            onTap: _cycleMisaExpression,
          ),
        ),
        _OnboardingSlideData(
          eyebrow: null,
          title: l10n.onboardingSlide1Title,
          description: l10n.onboardingSlide1Desc,
          hero: _TodoCalendarPreview(palette: palette, l10n: l10n),
        ),
        _OnboardingSlideData(
          eyebrow: null,
          title: l10n.onboardingSlide2NewTitle,
          description: l10n.onboardingSlide2NewDesc,
          hero: _HabitsPreview(palette: palette, l10n: l10n),
        ),
        _OnboardingSlideData(
          eyebrow: null,
          title: l10n.onboardingSlide3NewTitle,
          description: l10n.onboardingSlide3NewDesc,
          hero: _NotesJournalPreview(palette: palette, l10n: l10n),
        ),
        _OnboardingSlideData(
          eyebrow: null,
          title: l10n.onboardingSlide4Title,
          description: l10n.onboardingSlide4Desc,
          hero: _FocusSyncPreview(palette: palette, l10n: l10n),
        ),
      ];

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final palette = context.palette;
    final theme = Theme.of(context);
    final localeController = _maybeLocaleController(context, listen: true);
    final activeLanguageCode = localeController?.locale?.languageCode ??
        _localLanguageCode ??
        Localizations.localeOf(context).languageCode;
    final slides = _buildSlides(l10n, palette, activeLanguageCode);
    final isLast = _pageIndex == slides.length - 1;

    return Scaffold(
      backgroundColor: palette.canvas,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 14, 24, 0),
              child: Row(
                children: [
                  Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: palette.accent,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 7),
                  Text(
                    'hihuu',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.5,
                      color: palette.textPrimary,
                    ),
                  ),
                  const Spacer(),
                  TextButton(
                    onPressed: _complete,
                    style: TextButton.styleFrom(
                      foregroundColor: palette.textSecondary,
                    ),
                    child: Text(l10n.onboardingSkip),
                  ),
                ],
              ),
            ),
            Expanded(
              child: PageView.builder(
                controller: _pageController,
                itemCount: slides.length,
                onPageChanged: (i) => setState(() => _pageIndex = i),
                itemBuilder: (context, index) {
                  final slide = slides[index];
                  return AnimatedBuilder(
                    animation: _pageController,
                    builder: (context, child) {
                      final delta = (_resolvedPage() - index).clamp(-1.0, 1.0);
                      final absDelta = delta.abs();
                      final heroScale = 1.0 - (0.12 * absDelta);
                      final heroOpacity = (1.0 - (0.55 * absDelta)).clamp(0.0, 1.0);
                      final heroOffset = Offset(delta * -32, absDelta * 14);
                      final textOpacity = (1.0 - (0.9 * absDelta)).clamp(0.0, 1.0);
                      final textOffset = Offset(delta * 20, absDelta * 6);

                      return Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 28),
                        child: Center(
                          child: SingleChildScrollView(
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 400),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Transform.translate(
                                    offset: heroOffset,
                                    child: Transform.scale(
                                      scale: heroScale,
                                      child: Opacity(
                                        opacity: heroOpacity,
                                        child: slide.hero,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 24),
                                  Transform.translate(
                                    offset: textOffset,
                                    child: Opacity(
                                      opacity: textOpacity,
                                      child: Column(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          if (slide.eyebrow != null) ...[
                                            Text(
                                              slide.eyebrow!.toUpperCase(),
                                              textAlign: TextAlign.center,
                                              style: theme.textTheme.labelSmall?.copyWith(
                                                fontSize: 11,
                                                fontWeight: FontWeight.w700,
                                                letterSpacing: 0.9,
                                                color: palette.accent,
                                              ),
                                            ),
                                            const SizedBox(height: 6),
                                          ],
                                          Text(
                                            slide.title,
                                            textAlign: TextAlign.center,
                                            style: theme.textTheme.headlineSmall?.copyWith(
                                              fontWeight: FontWeight.w800,
                                              letterSpacing: -0.5,
                                              color: palette.textPrimary,
                                            ),
                                          ),
                                          const SizedBox(height: 10),
                                          Text(
                                            slide.description,
                                            textAlign: TextAlign.center,
                                            style: theme.textTheme.bodyMedium?.copyWith(
                                              color: palette.textSecondary,
                                              height: 1.55,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  );
                },
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 4, 24, 24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(slides.length, (i) {
                      final active = i == _pageIndex;
                      return AnimatedContainer(
                        duration: const Duration(milliseconds: 240),
                        curve: Curves.easeOutCubic,
                        width: active ? 24 : 8,
                        height: 8,
                        margin: const EdgeInsets.symmetric(horizontal: 4),
                        decoration: BoxDecoration(
                          color: active ? palette.accent : palette.surfaceSubtle,
                          borderRadius: BorderRadius.circular(999),
                        ),
                      );
                    }),
                  ),
                  const SizedBox(height: 20),
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 400),
                    child: SizedBox(
                      width: double.infinity,
                      height: 52,
                      child: FilledButton(
                        onPressed: isLast
                            ? _complete
                            : () => _pageController.nextPage(
                                  duration: const Duration(milliseconds: 360),
                                  curve: Curves.easeOutQuart,
                                ),
                        style: FilledButton.styleFrom(
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        child: Text(
                          isLast ? l10n.onboardingStart : l10n.onboardingNext,
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _OnboardingSlideData {
  const _OnboardingSlideData({
    required this.eyebrow,
    required this.title,
    required this.description,
    required this.hero,
  });

  final String? eyebrow;
  final String title;
  final String description;
  final Widget hero;
}

class _LanguagePickerHero extends StatelessWidget {
  const _LanguagePickerHero({
    required this.palette,
    required this.selectedCode,
    required this.onSelect,
  });

  final AppPalette palette;
  final String selectedCode;
  final ValueChanged<String> onSelect;

  @override
  Widget build(BuildContext context) {
    final isId = selectedCode == 'id';
    final isEn = selectedCode == 'en';

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 60,
          height: 60,
          decoration: BoxDecoration(
            color: palette.accent.withValues(alpha: 0.12),
            shape: BoxShape.circle,
          ),
          alignment: Alignment.center,
          child: Icon(
            LucideIcons.globe,
            size: 28,
            color: palette.accent,
          ),
        ),
        const SizedBox(height: 22),
        _LanguageOptionCard(
          palette: palette,
          label: 'Bahasa Indonesia',
          subtitle: 'Indonesia',
          flag: _FlagBadge.indonesia(borderColor: palette.hairline),
          selected: isId,
          onTap: () => onSelect('id'),
        ),
        const SizedBox(height: 12),
        _LanguageOptionCard(
          palette: palette,
          label: 'English',
          subtitle: 'United States',
          flag: _FlagBadge.english(borderColor: palette.hairline),
          selected: isEn,
          onTap: () => onSelect('en'),
        ),
      ],
    );
  }
}

class _LanguageOptionCard extends StatelessWidget {
  const _LanguageOptionCard({
    required this.palette,
    required this.label,
    required this.subtitle,
    required this.flag,
    required this.selected,
    required this.onTap,
  });

  final AppPalette palette;
  final String label;
  final String subtitle;
  final Widget flag;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Material(
      color: selected
          ? palette.accent.withValues(alpha: palette.isDark ? 0.16 : 0.08)
          : palette.surface,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: selected ? palette.accent : palette.hairline,
              width: selected ? 1.6 : 1.0,
            ),
          ),
          child: Row(
            children: [
              flag,
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: palette.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 1),
                    Text(
                      subtitle,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: palette.textMuted,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                curve: Curves.easeOutCubic,
                width: 22,
                height: 22,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: selected ? palette.accent : Colors.transparent,
                  border: Border.all(
                    color: selected ? palette.accent : palette.hairline,
                    width: 1.5,
                  ),
                ),
                child: selected
                    ? Icon(
                        LucideIcons.check,
                        size: 13,
                        color: palette.onAccent,
                      )
                    : null,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FlagBadge extends StatelessWidget {
  const _FlagBadge({
    required this.painter,
    required this.borderColor,
  });

  factory _FlagBadge.indonesia({required Color borderColor}) => _FlagBadge(
        painter: const _IndonesiaFlagPainter(),
        borderColor: borderColor,
      );

  factory _FlagBadge.english({required Color borderColor}) => _FlagBadge(
        painter: const _UsFlagPainter(),
        borderColor: borderColor,
      );

  final CustomPainter painter;
  final Color borderColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 34,
      height: 24,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: borderColor.withValues(alpha: 0.9), width: 0.8),
      ),
      clipBehavior: Clip.antiAlias,
      child: CustomPaint(painter: painter),
    );
  }
}

class _IndonesiaFlagPainter extends CustomPainter {
  const _IndonesiaFlagPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final redPaint = Paint()..color = const Color(0xFFCE1126);
    final whitePaint = Paint()..color = const Color(0xFFFFFFFF);
    final halfHeight = size.height / 2;
    canvas.drawRect(Rect.fromLTWH(0, 0, size.width, halfHeight), redPaint);
    canvas.drawRect(
      Rect.fromLTWH(0, halfHeight, size.width, halfHeight),
      whitePaint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _UsFlagPainter extends CustomPainter {
  const _UsFlagPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final redPaint = Paint()..color = const Color(0xFFB22234);
    final whitePaint = Paint()..color = const Color(0xFFFFFFFF);
    final bluePaint = Paint()..color = const Color(0xFF3C3B6E);

    const stripeCount = 7;
    final stripeHeight = size.height / stripeCount;
    for (var i = 0; i < stripeCount; i++) {
      canvas.drawRect(
        Rect.fromLTWH(0, i * stripeHeight, size.width, stripeHeight + 0.5),
        i.isEven ? redPaint : whitePaint,
      );
    }

    final cantonWidth = size.width * 0.44;
    final cantonHeight = stripeHeight * 4;
    canvas.drawRect(
      Rect.fromLTWH(0, 0, cantonWidth, cantonHeight),
      bluePaint,
    );

    const rows = 3;
    const cols = 3;
    for (var r = 0; r < rows; r++) {
      for (var c = 0; c < cols; c++) {
        final cx = cantonWidth * (c + 0.5) / cols;
        final cy = cantonHeight * (r + 0.5) / rows;
        canvas.drawCircle(Offset(cx, cy), 0.95, whitePaint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _MisaIntroHero extends StatelessWidget {
  const _MisaIntroHero({
    required this.expression,
    required this.palette,
    required this.onTap,
  });

  final MisaExpression expression;
  final AppPalette palette;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 204,
      height: 204,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(
          colors: [
            palette.accent.withValues(alpha: 0.16),
            palette.accent.withValues(alpha: 0.04),
            palette.accent.withValues(alpha: 0.0),
          ],
          stops: const [0.0, 0.62, 1.0],
        ),
      ),
      alignment: Alignment.center,
      child: MisaMascot(
        size: 188,
        pose: MisaPose.standing,
        expression: expression,
        animation: MisaAnimation.auto,
        onTap: onTap,
      ),
    );
  }
}

class _PreviewFrame extends StatelessWidget {
  const _PreviewFrame({
    required this.palette,
    required this.child,
    this.mascot,
  });

  final AppPalette palette;
  final Widget child;
  final Widget? mascot;

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: palette.surface,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: palette.hairline),
          ),
          child: child,
        ),
        if (mascot != null)
          Positioned(
            top: -40,
            right: 8,
            child: IgnorePointer(child: mascot!),
          ),
      ],
    );
  }
}

class _TodoCalendarPreview extends StatelessWidget {
  const _TodoCalendarPreview({
    required this.palette,
    required this.l10n,
  });

  final AppPalette palette;
  final AppLocalizations l10n;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: 28),
      child: _PreviewFrame(
        palette: palette,
        mascot: const MisaMascot(
          size: 62,
          pose: MisaPose.peeking,
          expression: MisaExpression.proud,
          animation: MisaAnimation.idle,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(LucideIcons.circleCheck, size: 15, color: palette.accent),
                const SizedBox(width: 6),
                Text(
                  l10n.dateToday,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: palette.textPrimary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            _MiniCheckRow(
              palette: palette,
              label: l10n.authTeaserTask1,
              ringColor: const Color(0xFFD14343),
            ),
            const SizedBox(height: 9),
            _MiniCheckRow(
              palette: palette,
              label: l10n.authTeaserTask3,
              done: true,
              ringColor: palette.accent,
            ),
            const SizedBox(height: 12),
            Divider(color: palette.hairline, height: 1),
            const SizedBox(height: 12),
            _MiniTimeRow(
              palette: palette,
              time: '09:30',
              label: l10n.authDeckEvent1,
              color: palette.accent,
            ),
            const SizedBox(height: 8),
            _MiniTimeRow(
              palette: palette,
              time: '13:00',
              label: l10n.authDeckEvent2,
              color: const Color(0xFF3B82F6),
            ),
          ],
        ),
      ),
    );
  }
}

class _HabitsPreview extends StatelessWidget {
  const _HabitsPreview({
    required this.palette,
    required this.l10n,
  });

  final AppPalette palette;
  final AppLocalizations l10n;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: 28),
      child: _PreviewFrame(
        palette: palette,
        mascot: const MisaMascot(
          size: 66,
          pose: MisaPose.cheering,
          expression: MisaExpression.amazed,
          animation: MisaAnimation.auto,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(LucideIcons.flame, size: 15, color: palette.accent),
                const SizedBox(width: 6),
                Text(
                  l10n.authDeckHabits,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: palette.textPrimary,
                  ),
                ),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 2.5,
                  ),
                  decoration: BoxDecoration(
                    color: palette.accent.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    '14d',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: palette.accent,
                      fontWeight: FontWeight.w700,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            _HabitBar(
              palette: palette,
              label: l10n.authDeckHabit1,
              days: const [true, true, true, true, true, false, true],
            ),
            const SizedBox(height: 14),
            _HabitBar(
              palette: palette,
              label: l10n.authDeckHabit2,
              days: const [true, true, false, true, true, true, true],
            ),
          ],
        ),
      ),
    );
  }
}

class _NotesJournalPreview extends StatelessWidget {
  const _NotesJournalPreview({
    required this.palette,
    required this.l10n,
  });

  final AppPalette palette;
  final AppLocalizations l10n;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: 28),
      child: _PreviewFrame(
        palette: palette,
        mascot: const MisaMascot(
          size: 70,
          pose: MisaPose.lyingBelly,
          expression: MisaExpression.daydreaming,
          animation: MisaAnimation.auto,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(LucideIcons.fileText, size: 15, color: palette.accent),
                const SizedBox(width: 6),
                Text(
                  l10n.authDeckNoteTitle,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: palette.textPrimary,
                  ),
                ),
                const Spacer(),
                Icon(LucideIcons.lock, size: 13.5, color: palette.textMuted),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Icon(LucideIcons.squareCheck, size: 14, color: palette.accent),
                const SizedBox(width: 7),
                Expanded(
                  child: Text(
                    l10n.authDeckNoteLine1,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontSize: 13,
                      color: palette.textSecondary,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: palette.accent.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                l10n.authDeckNoteTag,
                style: theme.textTheme.labelSmall?.copyWith(
                  color: palette.accent,
                  fontWeight: FontWeight.w600,
                  fontSize: 11,
                ),
              ),
            ),
            const SizedBox(height: 12),
            Divider(color: palette.hairline, height: 1),
            const SizedBox(height: 12),
            Row(
              children: [
                Icon(LucideIcons.bookOpen, size: 14, color: palette.accent),
                const SizedBox(width: 6),
                Text(
                  l10n.authDeckJournalTitle,
                  style: theme.textTheme.labelLarge?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: palette.textPrimary,
                  ),
                ),
                const Spacer(),
                Text(
                  l10n.authDeckJournalMood,
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: palette.accent,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 5),
            Text(
              l10n.authDeckJournalBody,
              style: theme.textTheme.bodySmall?.copyWith(
                color: palette.textSecondary,
                height: 1.45,
              ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }
}

class _FocusSyncPreview extends StatelessWidget {
  const _FocusSyncPreview({
    required this.palette,
    required this.l10n,
  });

  final AppPalette palette;
  final AppLocalizations l10n;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: 28),
      child: _PreviewFrame(
        palette: palette,
        mascot: const MisaMascot(
          size: 64,
          pose: MisaPose.standing,
          expression: MisaExpression.cool,
          animation: MisaAnimation.auto,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '25:00',
              style: theme.textTheme.displaySmall?.copyWith(
                fontWeight: FontWeight.w800,
                letterSpacing: -1.0,
                color: palette.textPrimary,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
            const SizedBox(height: 4),
            Text(
              l10n.authDeckEvent2,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: palette.textSecondary,
              ),
            ),
            const SizedBox(height: 16),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _StatusPill(
                  palette: palette,
                  icon: LucideIcons.shieldCheck,
                  label: 'Focus Shield',
                ),
                _StatusPill(
                  palette: palette,
                  icon: LucideIcons.smartphone,
                  label: l10n.authContinueLocalBadge,
                ),
                _StatusPill(
                  palette: palette,
                  icon: LucideIcons.refreshCw,
                  label: 'Cloud Sync',
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _MiniCheckRow extends StatelessWidget {
  const _MiniCheckRow({
    required this.palette,
    required this.label,
    required this.ringColor,
    this.done = false,
  });

  final AppPalette palette;
  final String label;
  final Color ringColor;
  final bool done;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 16,
          height: 16,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: done ? palette.accent : Colors.transparent,
            border: Border.all(
              color: done ? palette.accent : ringColor,
              width: 1.6,
            ),
          ),
          child: done
              ? Icon(LucideIcons.check, size: 10, color: palette.onAccent)
              : null,
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            label,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  fontSize: 13.5,
                  color: done ? palette.textMuted : palette.textPrimary,
                  decoration: done ? TextDecoration.lineThrough : null,
                ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }
}

class _MiniTimeRow extends StatelessWidget {
  const _MiniTimeRow({
    required this.palette,
    required this.time,
    required this.label,
    required this.color,
  });

  final AppPalette palette;
  final String time;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        SizedBox(
          width: 40,
          child: Text(
            time,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              color: palette.textMuted,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ),
        Container(
          width: 3,
          height: 15,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(999),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            label,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  fontSize: 13.5,
                  color: palette.textPrimary,
                ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }
}

class _HabitBar extends StatelessWidget {
  const _HabitBar({
    required this.palette,
    required this.label,
    required this.days,
  });

  final AppPalette palette;
  final String label;
  final List<bool> days;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                fontSize: 13.5,
                fontWeight: FontWeight.w600,
                color: palette.textPrimary,
              ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        const SizedBox(height: 6),
        Row(
          children: [
            for (var i = 0; i < days.length; i++) ...[
              if (i > 0) const SizedBox(width: 5),
              Expanded(
                child: Container(
                  height: 7,
                  decoration: BoxDecoration(
                    color: days[i]
                        ? palette.accent.withValues(alpha: i == 6 ? 1.0 : 0.65)
                        : palette.surfaceSubtle,
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              ),
            ],
          ],
        ),
      ],
    );
  }
}

class _StatusPill extends StatelessWidget {
  const _StatusPill({
    required this.palette,
    required this.icon,
    required this.label,
  });

  final AppPalette palette;
  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: palette.surfaceSubtle,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: palette.hairline),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: palette.accent),
          const SizedBox(width: 6),
          Text(
            label,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: palette.textSecondary,
                  fontWeight: FontWeight.w600,
                ),
          ),
        ],
      ),
    );
  }
}
