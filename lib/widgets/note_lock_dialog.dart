import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'dart:math' as math;
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import '../l10n/app_localizations.dart';
import '../services/note_lock_service.dart';
import '../theme/app_theme.dart';
import 'misa_mascot.dart';

class NoteLockDialog {
  NoteLockDialog._();

  static const int minPinLength = 4;
  static const int maxPinLength = 8;

  static Future<bool> promptSetPin(BuildContext context) async {
    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const _SetPinSheet(),
    );
    return saved == true;
  }

  /// Unlocks Notes using biometrics when enabled & available, and always falls
  /// back to the Notes PIN pad if biometrics are unavailable, canceled, or
  /// fail.
  static Future<bool> promptUnlock(BuildContext context) async {
    final bioOk = await NoteLockService.authenticateWithBiometrics();
    if (bioOk) return true;
    if (!context.mounted) return false;
    return promptVerifyPin(context);
  }

  static Future<bool> promptVerifyPin(BuildContext context) async {
    final verified = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const _VerifyPinSheet(),
    );
    return verified == true;
  }
}

class _SetPinSheet extends StatefulWidget {
  const _SetPinSheet();

  @override
  State<_SetPinSheet> createState() => _SetPinSheetState();
}

class _SetPinSheetState extends State<_SetPinSheet>
    with SingleTickerProviderStateMixin {
  String _firstPin = '';
  String _confirmPin = '';
  bool _isConfirmStep = false;
  bool _saving = false;
  String? _error;
  late final AnimationController _shakeController;

  @override
  void initState() {
    super.initState();
    _shakeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 380),
    );
  }

  @override
  void dispose() {
    _shakeController.dispose();
    super.dispose();
  }

  String get _activePin => _isConfirmStep ? _confirmPin : _firstPin;

  void _triggerError(String message, {bool clearActive = false}) {
    HapticFeedback.heavyImpact();
    setState(() {
      _error = message;
      if (clearActive) {
        if (_isConfirmStep) {
          _confirmPin = '';
        } else {
          _firstPin = '';
        }
      }
    });
    _shakeController.forward(from: 0);
  }

  void _onDigit(String digit) {
    if (_saving) return;
    if (_activePin.length >= NoteLockDialog.maxPinLength) return;
    HapticFeedback.lightImpact();
    setState(() {
      _error = null;
      if (_isConfirmStep) {
        _confirmPin += digit;
      } else {
        _firstPin += digit;
      }
    });
  }

  void _onBackspace() {
    if (_saving || _activePin.isEmpty) return;
    HapticFeedback.selectionClick();
    setState(() {
      _error = null;
      if (_isConfirmStep) {
        _confirmPin = _confirmPin.substring(0, _confirmPin.length - 1);
      } else {
        _firstPin = _firstPin.substring(0, _firstPin.length - 1);
      }
    });
  }

  void _onClear() {
    if (_saving || _activePin.isEmpty) return;
    HapticFeedback.selectionClick();
    setState(() {
      _error = null;
      if (_isConfirmStep) {
        _confirmPin = '';
      } else {
        _firstPin = '';
      }
    });
  }

  void _goBackToFirstStep() {
    HapticFeedback.selectionClick();
    setState(() {
      _isConfirmStep = false;
      _confirmPin = '';
      _error = null;
    });
  }

  Future<void> _submit() async {
    if (_saving) return;
    final l10n = AppLocalizations.of(context);

    if (!_isConfirmStep) {
      if (_firstPin.length < NoteLockDialog.minPinLength) {
        _triggerError(l10n.pinMinDigitsError);
        return;
      }
      HapticFeedback.selectionClick();
      setState(() {
        _isConfirmStep = true;
        _confirmPin = '';
        _error = null;
      });
      return;
    }

    if (_confirmPin != _firstPin) {
      _triggerError(l10n.pinMismatchError, clearActive: true);
      return;
    }

    setState(() => _saving = true);
    await NoteLockService.setPin(_firstPin);
    HapticFeedback.mediumImpact();
    if (mounted) Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final palette = context.palette;

    return _PinSheetContainer(
      title: l10n.pinSetTitle,
      subtitle: _isConfirmStep ? l10n.pinConfirmLabel : l10n.pinNewLabel,
      hint: _isConfirmStep ? l10n.pinConfirmHint : l10n.pinNewHint,
      icon: _isConfirmStep ? LucideIcons.lock : LucideIcons.pin,
      leadingAction: _isConfirmStep
          ? IconButton(
              onPressed: _goBackToFirstStep,
              icon: Icon(
                LucideIcons.arrowLeft,
                size: 20,
                color: palette.textSecondary,
              ),
              visualDensity: VisualDensity.compact,
            )
          : null,
      stepIndicator: _PinStepIndicator(currentStep: _isConfirmStep ? 1 : 0),
      pinLength: _activePin.length,
      error: _error,
      shakeAnimation: _shakeController,
      onDigit: _onDigit,
      onBackspace: _onBackspace,
      onClear: _onClear,
      onCancel: () => Navigator.of(context).pop(false),
      primaryLabel: _isConfirmStep ? l10n.commonSave : l10n.onboardingNext,
      primaryEnabled:
          !_saving && _activePin.length >= NoteLockDialog.minPinLength,
      onPrimary: _submit,
    );
  }
}

class _VerifyPinSheet extends StatefulWidget {
  const _VerifyPinSheet();

  @override
  State<_VerifyPinSheet> createState() => _VerifyPinSheetState();
}

class _VerifyPinSheetState extends State<_VerifyPinSheet>
    with SingleTickerProviderStateMixin {
  String _pin = '';
  String? _error;
  bool _canUseBiometrics = false;
  bool _verifying = false;
  late final AnimationController _shakeController;

  @override
  void initState() {
    super.initState();
    _shakeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 380),
    );
    _checkBiometrics();
  }

  @override
  void dispose() {
    _shakeController.dispose();
    super.dispose();
  }

  Future<void> _checkBiometrics() async {
    final enabled = await NoteLockService.isBiometricEnabled();
    final available = enabled && await NoteLockService.isBiometricAvailable();
    if (!mounted) return;
    setState(() => _canUseBiometrics = available);
  }

  void _triggerError(String message, {bool clearPin = true}) {
    HapticFeedback.heavyImpact();
    setState(() {
      _error = message;
      if (clearPin) _pin = '';
    });
    _shakeController.forward(from: 0);
  }

  void _onDigit(String digit) {
    if (_verifying) return;
    if (_pin.length >= NoteLockDialog.maxPinLength) return;
    HapticFeedback.lightImpact();
    setState(() {
      _error = null;
      _pin += digit;
    });
  }

  void _onBackspace() {
    if (_verifying || _pin.isEmpty) return;
    HapticFeedback.selectionClick();
    setState(() {
      _error = null;
      _pin = _pin.substring(0, _pin.length - 1);
    });
  }

  void _onClear() {
    if (_verifying || _pin.isEmpty) return;
    HapticFeedback.selectionClick();
    setState(() {
      _error = null;
      _pin = '';
    });
  }

  Future<void> _tryBiometric() async {
    final ok = await NoteLockService.authenticateWithBiometrics();
    if (ok && mounted) {
      HapticFeedback.mediumImpact();
      Navigator.of(context).pop(true);
    }
  }

  Future<void> _submit() async {
    if (_verifying || _pin.isEmpty) return;
    final l10n = AppLocalizations.of(context);
    setState(() => _verifying = true);
    final result = await NoteLockService.verifyPinDetailed(_pin);
    if (!mounted) return;
    setState(() => _verifying = false);

    if (result.isSuccess) {
      HapticFeedback.mediumImpact();
      Navigator.of(context).pop(true);
      return;
    }

    switch (result.status) {
      case PinVerifyStatus.lockedOut:
        final secs = (result.lockedFor?.inSeconds ?? 30).clamp(1, 3600);
        _triggerError(l10n.pinLockedOutError(secs));
      case PinVerifyStatus.wrongPin:
        final left = result.remainingAttempts;
        _triggerError(
          left != null ? l10n.pinWrongRemainingError(left) : l10n.pinWrongError,
        );
      case PinVerifyStatus.notConfigured:
      case PinVerifyStatus.success:
        Navigator.of(context).pop(true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return _PinSheetContainer(
      title: l10n.pinVerifyTitle,
      hint: l10n.pinEnterHint,
      icon: LucideIcons.lock,
      pinLength: _pin.length,
      error: _error,
      shakeAnimation: _shakeController,
      onDigit: _onDigit,
      onBackspace: _onBackspace,
      onClear: _onClear,
      onBiometric: _canUseBiometrics ? _tryBiometric : null,
      biometricTooltip: l10n.pinUseBiometricsTooltip,
      onCancel: () => Navigator.of(context).pop(false),
      primaryLabel: l10n.commonUnlock,
      primaryEnabled: !_verifying && _pin.length >= NoteLockDialog.minPinLength,
      onPrimary: _submit,
    );
  }
}

class _PinSheetContainer extends StatelessWidget {
  const _PinSheetContainer({
    required this.title,
    required this.hint,
    required this.icon,
    required this.pinLength,
    required this.error,
    required this.shakeAnimation,
    required this.onDigit,
    required this.onBackspace,
    required this.onClear,
    required this.onCancel,
    required this.primaryLabel,
    required this.primaryEnabled,
    required this.onPrimary,
    this.subtitle,
    this.leadingAction,
    this.stepIndicator,
    this.onBiometric,
    this.biometricTooltip,
  });

  final String title;
  final String? subtitle;
  final String hint;
  final IconData icon;
  final Widget? leadingAction;
  final Widget? stepIndicator;
  final int pinLength;
  final String? error;
  final Animation<double> shakeAnimation;
  final ValueChanged<String> onDigit;
  final VoidCallback onBackspace;
  final VoidCallback onClear;
  final VoidCallback? onBiometric;
  final String? biometricTooltip;
  final VoidCallback onCancel;
  final String primaryLabel;
  final bool primaryEnabled;
  final VoidCallback onPrimary;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = context.palette;
    final media = MediaQuery.of(context);
    final isCompactHeight = media.size.height < 680;
    final bottomPadding = media.padding.bottom + 14;

    return Container(
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        border: Border(
          top: BorderSide(color: palette.hairline),
        ),
      ),
      child: SingleChildScrollView(
        child: Padding(
          padding: EdgeInsets.fromLTRB(20, 10, 20, bottomPadding),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Drag handle
              Container(
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                  color: palette.textMuted.withValues(alpha: 0.35),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              SizedBox(height: isCompactHeight ? 8 : 14),

              // Header row with mascot peeking directly from the title text
              Stack(
                clipBehavior: Clip.none,
                alignment: Alignment.topCenter,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      SizedBox(
                        width: 40,
                        height: 40,
                        child: leadingAction ?? const SizedBox.shrink(),
                      ),
                      SizedBox(
                        width: 40,
                        height: 40,
                        child: IconButton(
                          onPressed: onCancel,
                          icon: Icon(
                            LucideIcons.x,
                            size: 20,
                            color: palette.textSecondary,
                          ),
                          visualDensity: VisualDensity.compact,
                        ),
                      ),
                    ],
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 40),
                    child: context.shape.showsMisa
                        ? Stack(
                            clipBehavior: Clip.none,
                            alignment: Alignment.bottomCenter,
                            children: [
                              Padding(
                                padding: EdgeInsets.only(
                                  bottom: isCompactHeight ? 14 : 18,
                                ),
                                child: MisaMascot(
                                  size: isCompactHeight ? 68 : 82,
                                  pose: MisaPose.peeking,
                                  expression: error != null
                                      ? MisaExpression.surprised
                                      : MisaExpression.cool,
                                  animation: error != null
                                      ? MisaAnimation.shake
                                      : MisaAnimation.idle,
                                ),
                              ),
                              Text(
                                title,
                                textAlign: TextAlign.center,
                                style: theme.textTheme.titleMedium?.copyWith(
                                  color: palette.textPrimary,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          )
                        : Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                width: isCompactHeight ? 44 : 52,
                                height: isCompactHeight ? 44 : 52,
                                decoration: BoxDecoration(
                                  color: (error != null
                                          ? palette.danger
                                          : palette.accent)
                                      .withValues(alpha: 0.12),
                                  shape: BoxShape.circle,
                                ),
                                child: Icon(
                                  LucideIcons.lock,
                                  size: isCompactHeight ? 22 : 24,
                                  color: error != null
                                      ? palette.danger
                                      : palette.accent,
                                ),
                              ),
                              SizedBox(height: isCompactHeight ? 6 : 10),
                              Text(
                                title,
                                textAlign: TextAlign.center,
                                style: theme.textTheme.titleMedium?.copyWith(
                                  color: palette.textPrimary,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                  ),
                ],
              ),
              if (subtitle != null) ...[
                const SizedBox(height: 2),
                Text(
                  subtitle!,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: palette.textSecondary,
                  ),
                ),
              ],
              if (stepIndicator != null) ...[
                const SizedBox(height: 8),
                stepIndicator!,
              ],

              SizedBox(height: isCompactHeight ? 12 : 20),

              // PIN Dots with shake animation
              AnimatedBuilder(
                animation: shakeAnimation,
                builder: (context, child) {
                  final dx = math.sin(shakeAnimation.value * math.pi * 4) *
                      (1 - shakeAnimation.value) *
                      10;
                  return Transform.translate(
                    offset: Offset(dx, 0),
                    child: child,
                  );
                },
                child: _PinDots(
                  length: pinLength,
                  hasError: error != null,
                ),
              ),
              const SizedBox(height: 10),

              // Fixed-height feedback line to prevent keypad jump
              SizedBox(
                height: 20,
                child: Center(
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 180),
                    child: error != null
                        ? Text(
                            error!,
                            key: ValueKey('err_$error'),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.center,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: palette.danger,
                              fontWeight: FontWeight.w600,
                            ),
                          )
                        : Text(
                            hint,
                            key: ValueKey('hint_$hint'),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.center,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: palette.textMuted,
                            ),
                          ),
                  ),
                ),
              ),

              SizedBox(height: isCompactHeight ? 10 : 18),

              // Custom Numeric Keypad
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 312),
                child: _PinKeypad(
                  compact: isCompactHeight,
                  onDigit: onDigit,
                  onBackspace: onBackspace,
                  onClear: onClear,
                  onBiometric: onBiometric,
                  biometricTooltip: biometricTooltip,
                ),
              ),

              SizedBox(height: isCompactHeight ? 10 : 16),

              // Bottom Action Row
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 312),
                child: Row(
                  children: [
                    Expanded(
                      child: TextButton(
                        onPressed: onCancel,
                        child: Text(AppLocalizations.of(context).commonCancel),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      flex: 2,
                      child: FilledButton(
                        onPressed: primaryEnabled ? onPrimary : null,
                        style: FilledButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 13),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        child: Text(primaryLabel),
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

class _PinStepIndicator extends StatelessWidget {
  const _PinStepIndicator({required this.currentStep});

  final int currentStep;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(2, (index) {
        final active = index == currentStep;
        return AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
          margin: const EdgeInsets.symmetric(horizontal: 3),
          width: active ? 22 : 7,
          height: 5,
          decoration: BoxDecoration(
            color: active
                ? palette.accent
                : palette.textMuted.withValues(alpha: 0.25),
            borderRadius: BorderRadius.circular(3),
          ),
        );
      }),
    );
  }
}

class _PinDots extends StatelessWidget {
  const _PinDots({
    required this.length,
    required this.hasError,
  });

  final int length;
  final bool hasError;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final slotCount = math.max(NoteLockDialog.minPinLength, length);

    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(slotCount, (index) {
        final filled = index < length;
        final color = hasError
            ? palette.danger
            : filled
                ? palette.accent
                : Colors.transparent;
        final borderColor = hasError
            ? palette.danger
            : filled
                ? palette.accent
                : palette.textMuted.withValues(alpha: 0.45);

        return AnimatedContainer(
          duration: const Duration(milliseconds: 140),
          curve: Curves.easeOutBack,
          margin: const EdgeInsets.symmetric(horizontal: 8),
          width: filled ? 16 : 14,
          height: filled ? 16 : 14,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: color,
            border: Border.all(
              color: borderColor,
              width: filled ? 0 : 1.6,
            ),
          ),
        );
      }),
    );
  }
}

class _PinKeypad extends StatelessWidget {
  const _PinKeypad({
    required this.compact,
    required this.onDigit,
    required this.onBackspace,
    required this.onClear,
    this.onBiometric,
    this.biometricTooltip,
  });

  final bool compact;
  final ValueChanged<String> onDigit;
  final VoidCallback onBackspace;
  final VoidCallback onClear;
  final VoidCallback? onBiometric;
  final String? biometricTooltip;

  @override
  Widget build(BuildContext context) {
    final rowSpacing = compact ? 8.0 : 12.0;
    final keyHeight = compact ? 50.0 : 60.0;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        _buildRow(['1', '2', '3'], keyHeight),
        SizedBox(height: rowSpacing),
        _buildRow(['4', '5', '6'], keyHeight),
        SizedBox(height: rowSpacing),
        _buildRow(['7', '8', '9'], keyHeight),
        SizedBox(height: rowSpacing),
        Row(
          children: [
            Expanded(
              child: onBiometric != null
                  ? _PinActionKey(
                      key: const ValueKey('pin_key_biometric'),
                      height: keyHeight,
                      icon: LucideIcons.fingerprint,
                      tooltip: biometricTooltip,
                      onTap: onBiometric!,
                      isAccent: true,
                    )
                  : SizedBox(height: keyHeight),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _PinDigitKey(
                key: const ValueKey('pin_key_0'),
                digit: '0',
                height: keyHeight,
                onTap: () => onDigit('0'),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _PinActionKey(
                key: const ValueKey('pin_key_backspace'),
                height: keyHeight,
                icon: LucideIcons.delete,
                onTap: onBackspace,
                onLongPress: onClear,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildRow(List<String> digits, double height) {
    return Row(
      children: [
        for (var i = 0; i < digits.length; i++) ...[
          if (i > 0) const SizedBox(width: 12),
          Expanded(
            child: _PinDigitKey(
              key: ValueKey('pin_key_${digits[i]}'),
              digit: digits[i],
              height: height,
              onTap: () => onDigit(digits[i]),
            ),
          ),
        ],
      ],
    );
  }
}

class _PinDigitKey extends StatelessWidget {
  const _PinDigitKey({
    super.key,
    required this.digit,
    required this.height,
    required this.onTap,
  });

  final String digit;
  final double height;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = context.palette;

    return Material(
      color: palette.surfaceSubtle,
      borderRadius: BorderRadius.circular(height / 2),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(height / 2),
        splashColor: palette.accent.withValues(alpha: 0.14),
        highlightColor: palette.accent.withValues(alpha: 0.08),
        child: Container(
          height: height,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(height / 2),
            border: Border.all(
              color: palette.hairline.withValues(alpha: 0.8),
            ),
          ),
          child: Text(
            digit,
            style: theme.textTheme.headlineSmall?.copyWith(
              color: palette.textPrimary,
              fontWeight: FontWeight.w600,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ),
      ),
    );
  }
}

class _PinActionKey extends StatelessWidget {
  const _PinActionKey({
    super.key,
    required this.height,
    required this.icon,
    required this.onTap,
    this.onLongPress,
    this.tooltip,
    this.isAccent = false,
  });

  final double height;
  final IconData icon;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;
  final String? tooltip;
  final bool isAccent;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final button = Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(height / 2),
      child: InkWell(
        onTap: onTap,
        onLongPress: onLongPress,
        borderRadius: BorderRadius.circular(height / 2),
        splashColor: (isAccent ? palette.accent : palette.textSecondary)
            .withValues(alpha: 0.12),
        child: SizedBox(
          height: height,
          child: Center(
            child: Icon(
              icon,
              size: isAccent ? 28 : 22,
              color: isAccent ? palette.accent : palette.textSecondary,
            ),
          ),
        ),
      ),
    );

    if (tooltip != null) {
      return Tooltip(message: tooltip!, child: button);
    }
    return button;
  }
}
