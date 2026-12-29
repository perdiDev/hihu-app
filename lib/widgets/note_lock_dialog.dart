import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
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
    final pin = _pinCtrl.text.trim();
    final confirm = _confirmCtrl.text.trim();
    if (pin.length < 4) {
      setState(() => _error = 'PIN minimal 4 digit angka.');
      return;
    }
    if (pin != confirm) {
      setState(() => _error = 'Konfirmasi PIN tidak cocok.');
      return;
    }
    await NoteLockService.setPin(pin);
    if (mounted) Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Atur PIN Notes'),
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
            decoration: const InputDecoration(
              hintText: 'Minimal 4 digit angka',
              labelText: 'PIN baru',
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
              hintText: 'Ulangi PIN',
              labelText: 'Konfirmasi PIN',
              errorText: _error,
            ),
            onSubmitted: (_) => _submit(),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: const Text('Batal'),
        ),
        FilledButton(
          onPressed: _submit,
          child: const Text('Simpan'),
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
    final result = await NoteLockService.verifyPinDetailed(_controller.text);
    if (result.isSuccess) {
      if (mounted) Navigator.of(context).pop(true);
      return;
    }
    if (!mounted) return;
    switch (result.status) {
      case PinVerifyStatus.lockedOut:
        final secs = (result.lockedFor?.inSeconds ?? 30).clamp(1, 3600);
        setState(
          () => _error =
              'Terlalu banyak percobaan. Coba lagi dalam $secs detik.',
        );
      case PinVerifyStatus.wrongPin:
        final left = result.remainingAttempts;
        setState(
          () => _error = left != null
              ? 'PIN salah. Sisa percobaan: $left.'
              : 'PIN salah. Coba lagi.',
        );
      case PinVerifyStatus.notConfigured:
      case PinVerifyStatus.success:
        Navigator.of(context).pop(true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Masukkan PIN Notes'),
      content: TextField(
        controller: _controller,
        keyboardType: TextInputType.number,
        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
        obscureText: true,
        maxLength: 8,
        autofocus: true,
        decoration: InputDecoration(
          hintText: 'Masukkan PIN',
          errorText: _error,
        ),
        onSubmitted: (_) => _submit(),
      ),
      actions: [
        if (_canUseBiometrics)
          IconButton(
            tooltip: 'Gunakan biometrik',
            onPressed: _tryBiometric,
            icon: const Icon(Icons.fingerprint_rounded),
          ),
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: const Text('Batal'),
        ),
        FilledButton(
          onPressed: _submit,
          child: const Text('Buka'),
        ),
      ],
    );
  }
}
