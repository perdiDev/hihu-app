import 'package:flutter_test/flutter_test.dart';
import 'package:hihuu/l10n/app_localizations.dart';
import 'package:hihuu/models/app_theme_preset.dart';
import 'package:hihuu/models/widget_config.dart';
import 'package:hihuu/providers/journals_controller.dart';
import 'package:hihuu/providers/notes_controller.dart';
import 'package:hihuu/screens/notes_screen.dart';
import 'package:hihuu/services/note_lock_service.dart';
import 'package:hihuu/theme/app_theme.dart';
import 'package:hihuu/widgets/modern_dropdown_field.dart';
import 'package:hihuu/widgets/sync_status_badge.dart';
import 'package:hihuu/widgets/widget_customizer/custom_color_dialog.dart';
import 'package:hihuu/widgets/widget_customizer/customizer_controls.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

class _FakeBiometrics implements BiometricAuthenticator {
  @override
  Future<bool> isAvailable() async => false;

  @override
  Future<bool> authenticate({required String reason}) async => false;
}

Widget _wrap({
  required Widget child,
  Locale locale = const Locale('en'),
  AppThemePreset preset = AppThemePreset.minimal,
  Brightness brightness = Brightness.light,
}) {
  return MaterialApp(
    locale: locale,
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    theme: AppTheme.fromConfig(
      AppThemeConfig(preset: preset),
      brightness: brightness,
    ),
    home: child,
  );
}

void main() {
  group('Locale switching (Indonesian) widget tests', () {
    testWidgets('SyncStatusBadge renders localized Indonesian strings',
        (tester) async {
      await tester.pumpWidget(
        _wrap(
          locale: const Locale('id'),
          child: const Scaffold(body: SyncStatusBadge(isSyncing: true)),
        ),
      );
      expect(find.text('Menyinkronkan...'), findsOneWidget);

      await tester.pumpWidget(
        _wrap(
          locale: const Locale('id'),
          child: const Scaffold(
            body: SyncStatusBadge(isSyncing: false, hasError: true),
          ),
        ),
      );
      expect(find.text('Offline'), findsOneWidget);

      await tester.pumpWidget(
        _wrap(
          locale: const Locale('id'),
          child: Scaffold(
            body: SyncStatusBadge(
              isSyncing: false,
              lastSyncedAt: DateTime(2026, 12, 29, 9, 42),
            ),
          ),
        ),
      );
      expect(find.text('Tersinkron 09:42'), findsOneWidget);

      await tester.pumpWidget(
        _wrap(
          locale: const Locale('id'),
          child: const Scaffold(body: SyncStatusBadge(isSyncing: false)),
        ),
      );
      expect(find.text('Lokal'), findsOneWidget);
    });

    testWidgets('NotesScreen lock gate and NoteLockDialog work in Indonesian',
        (tester) async {
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );

      NoteLockService.configureForTesting(
        store: InMemoryNoteLockStore(),
        biometrics: _FakeBiometrics(),
        skipLegacyMigration: true,
      );
      addTearDown(NoteLockService.resetForTesting);

      await NoteLockService.setPin('1357');
      NoteLockService.lockSession();

      final notesController = NotesController();
      final journalsController = JournalsController();
      addTearDown(notesController.dispose);
      addTearDown(journalsController.dispose);

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider<NotesController>.value(
              value: notesController,
            ),
            ChangeNotifierProvider<JournalsController>.value(
              value: journalsController,
            ),
          ],
          child: _wrap(
            locale: const Locale('id'),
            child: const NotesScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Open the Locked vault tab; unlocked tabs stay accessible.
      await tester.tap(find.text('Terkunci'));
      await tester.pumpAndSettle();

      expect(find.text('Notes Terkunci'), findsOneWidget);
      expect(find.text('Buka dengan PIN'), findsOneWidget);

      await tester.tap(find.text('Buka dengan PIN'));
      await tester.pumpAndSettle();

      Future<void> enterPin(String pin) async {
        for (final ch in pin.split('')) {
          await tester.tap(find.byKey(ValueKey('pin_key_$ch')));
          await tester.pump();
        }
      }

      // Wrong PIN shows Indonesian error message.
      await enterPin('0000');
      await tester.tap(find.text('Buka'));
      await tester.pumpAndSettle();
      expect(find.textContaining('PIN salah.'), findsOneWidget);

      // Correct PIN unlocks.
      await enterPin('1357');
      await tester.tap(find.text('Buka'));
      await tester.pumpAndSettle();
      expect(NoteLockService.isSessionUnlocked, isTrue);
    });
  });

  group('ModernDropdownField interactive flow', () {
    testWidgets('opens bottom sheet and selects an option', (tester) async {
      String selected = 'a';

      await tester.pumpWidget(
        _wrap(
          preset: AppThemePreset.cutCorner,
          child: StatefulBuilder(
            builder: (context, setState) => Scaffold(
              body: Padding(
                padding: const EdgeInsets.all(16),
                child: ModernDropdownField<String>(
                  sheetTitle: 'Choose option',
                  value: selected,
                  options: const [
                    AppDropdownOption(value: 'a', label: 'Alpha'),
                    AppDropdownOption(value: 'b', label: 'Beta'),
                  ],
                  onChanged: (val) => setState(() => selected = val),
                ),
              ),
            ),
          ),
        ),
      );

      expect(find.text('Alpha'), findsOneWidget);
      await tester.tap(find.text('Alpha'));
      await tester.pumpAndSettle();

      expect(find.text('Choose option'), findsOneWidget);
      expect(find.text('Beta'), findsOneWidget);

      await tester.tap(find.text('Beta'));
      await tester.pumpAndSettle();

      expect(selected, 'b');
      expect(find.text('Beta'), findsOneWidget);
    });
  });

  group('CustomColorDialog interactive flow', () {
    testWidgets('applies typed hex color in Indonesian locale', (tester) async {
      String? picked;

      await tester.pumpWidget(
        _wrap(
          locale: const Locale('id'),
          preset: AppThemePreset.mochi,
          child: Builder(
            builder: (context) => Scaffold(
              body: ElevatedButton(
                onPressed: () async {
                  picked = await showDialog<String>(
                    context: context,
                    builder: (_) => const CustomColorDialog(
                      initialHex: '#112233',
                    ),
                  );
                },
                child: const Text('Open'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();

      expect(find.text('Latar kustom'), findsOneWidget);
      expect(find.text('Terapkan'), findsOneWidget);

      await tester.enterText(find.byType(TextField), 'FF5500');
      await tester.pumpAndSettle();
      await tester.tap(find.text('Terapkan'));
      await tester.pumpAndSettle();

      expect(picked, '#FF5500');
    });
  });

  group('AppShapeTokens cross-preset rendering smoke tests', () {
    for (final preset in [
      AppThemePreset.minimal,
      AppThemePreset.brutalist,
      AppThemePreset.cutCorner,
      AppThemePreset.pixel,
      AppThemePreset.petal,
      AppThemePreset.mochi,
      AppThemePreset.clay,
      AppThemePreset.frosted,
      AppThemePreset.bloom,
    ]) {
      testWidgets('renders themed controls cleanly for ${preset.name}',
          (tester) async {
        await tester.pumpWidget(
          _wrap(
            preset: preset,
            child: Scaffold(
              body: SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    ModernDropdownField<String>(
                      sheetTitle: 'List',
                      value: 'one',
                      options: const [
                        AppDropdownOption(value: 'one', label: 'One'),
                        AppDropdownOption(value: 'two', label: 'Two'),
                      ],
                      onChanged: (_) {},
                    ),
                    const SizedBox(height: 12),
                    CustomizerSettingsCard(
                      children: [
                        Padding(
                          padding: const EdgeInsets.all(12),
                          child: Row(
                            children: [
                              Expanded(
                                child: CustomizerOpacityPresetButton(
                                  label: '100%',
                                  selected: true,
                                  onTap: () {},
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: CustomizerTimeNowFontButton(
                                  font: TimeNowFont.values.first,
                                  selected: false,
                                  onTap: () {},
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      });
    }
  });
}
