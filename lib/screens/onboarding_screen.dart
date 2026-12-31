import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../l10n/app_localizations.dart';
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

  void _cycleMisaExpression() {
    setState(() {
      _expressionIndex = (_expressionIndex + 1) % _greetingExpressions.length;
    });
  }

  List<_OnboardingSlideData> _buildSlides(
    AppLocalizations l10n,
    bool isIndonesian,
  ) => [
    _OnboardingSlideData(
      isMascot: true,
      isInteractiveMascot: true,
      pose: MisaPose.standing,
      expression: MisaExpression.happy,
      accentHex: 0xFF10B981,
      title: isIndonesian
          ? 'Hai, aku Misa!'
          : 'Hi, I\'m Misa!',
      description: isIndonesian
          ? 'Nama lengkapku Misaurus, teman dinomu di hihuu. Aku bakal nemenin kamu atur tugas, kebiasaan, dan catatan setiap hari.'
          : 'My full name is Misaurus, your dino buddy in hihuu. I\'ll help you stay on top of your tasks, habits, and notes every day.',
    ),
    _OnboardingSlideData(
      isMascot: true,
      pose: MisaPose.cheering,
      expression: MisaExpression.proud,
      accentHex: 0xFF6366F1,
      title: l10n.onboardingSlide1Title,
      description: l10n.onboardingSlide1Desc,
    ),
    _OnboardingSlideData(
      isMascot: true,
      pose: MisaPose.flying,
      expression: MisaExpression.amazed,
      accentHex: 0xFF0EA5E9,
      title: l10n.onboardingSlide2NewTitle,
      description: l10n.onboardingSlide2NewDesc,
    ),
    _OnboardingSlideData(
      isMascot: true,
      pose: MisaPose.lyingBelly,
      expression: MisaExpression.daydreaming,
      accentHex: 0xFF10B981,
      title: l10n.onboardingSlide3NewTitle,
      description: l10n.onboardingSlide3NewDesc,
    ),
    _OnboardingSlideData(
      isMascot: true,
      pose: MisaPose.standing,
      expression: MisaExpression.cool,
      accentHex: 0xFFF97316,
      title: l10n.onboardingSlide4Title,
      description: l10n.onboardingSlide4Desc,
    ),
  ];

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

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final isIndonesian = Localizations.localeOf(context).languageCode == 'id';
    final slides = _buildSlides(l10n, isIndonesian);
    final palette = context.palette;
    final isLast = _pageIndex == slides.length - 1;

    return Scaffold(
      backgroundColor: palette.canvas,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
          child: Column(
            children: [
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: _complete,
                  child: Text(l10n.onboardingSkip),
                ),
              ),
              Expanded(
                child: PageView.builder(
                  controller: _pageController,
                  itemCount: slides.length,
                  onPageChanged: (i) => setState(() => _pageIndex = i),
                  itemBuilder: (context, index) {
                    final slide = slides[index];
                    final accent = Color(slide.accentHex);
                    return Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        if (slide.isMascot)
                          Container(
                            width: slide.isInteractiveMascot ? 216 : 180,
                            height: slide.isInteractiveMascot ? 216 : 180,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: RadialGradient(
                                colors: [
                                  accent.withValues(alpha: 0.16),
                                  accent.withValues(alpha: 0.04),
                                  accent.withValues(alpha: 0.0),
                                ],
                                stops: const [0.0, 0.62, 1.0],
                              ),
                            ),
                            alignment: Alignment.center,
                            child: MisaMascot(
                              size: slide.isInteractiveMascot ? 204 : 164,
                              pose: slide.pose,
                              expression: slide.isInteractiveMascot
                                  ? _greetingExpressions[_expressionIndex]
                                  : slide.expression,
                              animation: MisaAnimation.auto,
                              onTap: slide.isInteractiveMascot
                                  ? _cycleMisaExpression
                                  : null,
                            ),
                          )
                        else
                          Container(
                            width: 92,
                            height: 92,
                            decoration: BoxDecoration(
                              color: accent.withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(28),
                            ),
                            child: Icon(
                              slide.icon,
                              size: 46,
                              color: accent,
                            ),
                          ),
                        const SizedBox(height: 28),
                        Text(
                          slide.title,
                          textAlign: TextAlign.center,
                          style: Theme.of(context)
                              .textTheme
                              .headlineSmall
                              ?.copyWith(
                                fontWeight: FontWeight.w700,
                                color: palette.textPrimary,
                              ),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          slide.description,
                          textAlign: TextAlign.center,
                          style:
                              Theme.of(context).textTheme.bodyMedium?.copyWith(
                                    color: palette.textSecondary,
                                    height: 1.55,
                                  ),
                        ),
                      ],
                    );
                  },
                ),
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(slides.length, (i) {
                  final active = i == _pageIndex;
                  return AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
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
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                height: 50,
                child: FilledButton(
                  onPressed: isLast
                      ? _complete
                      : () => _pageController.nextPage(
                            duration: const Duration(milliseconds: 260),
                            curve: Curves.easeOutCubic,
                          ),
                  child: Text(
                    isLast ? l10n.onboardingStart : l10n.onboardingNext,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _OnboardingSlideData {
  const _OnboardingSlideData({
    this.icon,
    this.isMascot = false,
    this.isInteractiveMascot = false,
    this.pose = MisaPose.standing,
    this.expression = MisaExpression.happy,
    required this.accentHex,
    required this.title,
    required this.description,
  }) : assert(icon != null || isMascot);

  final IconData? icon;
  final bool isMascot;
  final bool isInteractiveMascot;
  final MisaPose pose;
  final MisaExpression expression;
  final int accentHex;
  final String title;
  final String description;
}
