import 'package:material_ui/material_ui.dart';
import '../services/note_lock_service.dart';

class NoteLockDialog {
  NoteLockDialog._();

  static Future<bool> promptSetPin(BuildContext context) async {
    final controller = TextEditingController();
    String? error;

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          title: const Text('Atur PIN Notes'),
          content: TextField(
            controller: controller,
            keyboardType: TextInputType.number,
            obscureText: true,
            maxLength: 8,
            autofocus: true,
            decoration: InputDecoration(
              hintText: 'Minimal 4 digit angka',
              errorText: error,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: const Text('Batal'),
            ),
            FilledButton(
              onPressed: () async {
                final pin = controller.text.trim();
                if (pin.length < 4) {
                  setState(() => error = 'PIN minimal 4 digit.');
                  return;
                }
                await NoteLockService.setPin(pin);
                if (ctx.mounted) Navigator.of(ctx).pop(true);
              },
              child: const Text('Simpan'),
            ),
          ],
        ),
      ),
    );
    controller.dispose();
    return saved == true;
  }

  static Future<bool> promptVerifyPin(BuildContext context) async {
    final controller = TextEditingController();
    String? error;

    final verified = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          title: const Text('Masukkan PIN Notes'),
          content: TextField(
            controller: controller,
            keyboardType: TextInputType.number,
            obscureText: true,
            maxLength: 8,
            autofocus: true,
            decoration: InputDecoration(
              hintText: 'Masukkan PIN',
              errorText: error,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: const Text('Batal'),
            ),
            FilledButton(
              onPressed: () async {
                final ok = await NoteLockService.verifyPin(controller.text);
                if (!ok) {
                  setState(() => error = 'PIN salah. Coba lagi.');
                  return;
                }
                if (ctx.mounted) Navigator.of(ctx).pop(true);
              },
              child: const Text('Buka'),
            ),
          ],
        ),
      ),
    );
    controller.dispose();
    return verified == true;
  }
}
