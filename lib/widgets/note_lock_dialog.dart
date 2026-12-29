import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import '../l10n/app_localizations.dart';
import '../services/note_lock_service.dart';

class NoteLockDialog {
  NoteLockDialog._();

  static Future<bool> promptSetPin(BuildContext context) async {
    final saved = await showDialog<bool>(
      context: context,
      builder: (_) => const _SetPinDialog(),
    );
    return saved == true;
  }

  /// Unlocks Notes using biometrics when enabled & available, and always falls
  /// back to the Notes PIN dialog if biometrics are unavailable, canceled, or
  /// fail.
  static Future<bool> promptUnlock(BuildContext context) async {
    final bioOk = await NoteLockService.authenticateWithBiometrics();
    if (bioOk) return true;
    if (!context.mounted) return false;
    return promptVerifyPin(context);
  }

  static Future<bool> promptVerifyPin(BuildContext context) async {
    final verified = await showDialog<bool>(
      context: context,
      builder: (_) => const _VerifyPinDialog(),
    );
    return verified == true;
  }
}

class _SetPinDialog extends StatefulWidget {
  const _SetPinDialog();

  @override
  State<_SetPinDialog> createState() => _SetPinDialogState();
}

class _SetPinDialogState extends State<_SetPinDialog> {
  final TextEditingController _pinCtrl = TextEditingController();
  final TextEditingController _confirmCtrl = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _pinCtrl.dispose();
    _confirmCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final l10n = AppLocalizations.of(context);
    final pin = _pinCtrl.text.trim();
    final confirm = _confirmCtrl.text.trim();
    if (pin.length < 4) {
      setState(() => _error = l10n.pinMinDigitsError);
      return;
    }
    if (pin != confirm) {
      setState(() => _error = l10n.pinMismatchError);
      return;
    }
    await NoteLockService.setPin(pin);
    if (mounted) Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return AlertDialog(
      title: Text(l10n.pinSetTitle),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: _pinCtrl,
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            obscureText: true,
            maxLength: 8,
            autofocus: true,
            decoration: InputDecoration(
              hintText: l10n.pinNewHint,
              labelText: l10n.pinNewLabel,
            ),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _confirmCtrl,
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            obscureText: true,
            maxLength: 8,
            decoration: InputDecoration(
              hintText: l10n.pinConfirmHint,
              labelText: l10n.pinConfirmLabel,
              errorText: _error,
            ),
            onSubmitted: (_) => _submit(),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: Text(l10n.commonCancel),
        ),
        FilledButton(
          onPressed: _submit,
          child: Text(l10n.commonSave),
        ),
      ],
    );
  }
}

class _VerifyPinDialog extends StatefulWidget {
  const _VerifyPinDialog();

  @override
  State<_VerifyPinDialog> createState() => _VerifyPinDialogState();
}

class _VerifyPinDialogState extends State<_VerifyPinDialog> {
  final TextEditingController _controller = TextEditingController();
  String? _error;
  bool _canUseBiometrics = false;

  @override
  void initState() {
    super.initState();
    _checkBiometrics();
  }

  Future<void> _checkBiometrics() async {
    final enabled = await NoteLockService.isBiometricEnabled();
    final available = enabled && await NoteLockService.isBiometricAvailable();
    if (!mounted) return;
    setState(() => _canUseBiometrics = available);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _tryBiometric() async {
    final ok = await NoteLockService.authenticateWithBiometrics();
    if (ok && mounted) {
      Navigator.of(context).pop(true);
    }
  }

  Future<void> _submit() async {
    final l10n = AppLocalizations.of(context);
    final result = await NoteLockService.verifyPinDetailed(_controller.text);
    if (result.isSuccess) {
      if (mounted) Navigator.of(context).pop(true);
      return;
    }
    if (!mounted) return;
    switch (result.status) {
      case PinVerifyStatus.lockedOut:
        final secs = (result.lockedFor?.inSeconds ?? 30).clamp(1, 3600);
        setState(() => _error = l10n.pinLockedOutError(secs));
      case PinVerifyStatus.wrongPin:
        final left = result.remainingAttempts;
        setState(
          () => _error = left != null
              ? l10n.pinWrongRemainingError(left)
              : l10n.pinWrongError,
        );
      case PinVerifyStatus.notConfigured:
      case PinVerifyStatus.success:
        Navigator.of(context).pop(true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return AlertDialog(
      title: Text(l10n.pinVerifyTitle),
      content: TextField(
        controller: _controller,
        keyboardType: TextInputType.number,
        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
        obscureText: true,
        maxLength: 8,
        autofocus: true,
        decoration: InputDecoration(
          hintText: l10n.pinEnterHint,
          errorText: _error,
        ),
        onSubmitted: (_) => _submit(),
      ),
      actions: [
        if (_canUseBiometrics)
          IconButton(
            tooltip: l10n.pinUseBiometricsTooltip,
            onPressed: _tryBiometric,
            icon: const Icon(Icons.fingerprint_rounded),
          ),
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: Text(l10n.commonCancel),
        ),
        FilledButton(
          onPressed: _submit,
          child: Text(l10n.commonUnlock),
        ),
      ],
    );
  }
}
