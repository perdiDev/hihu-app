import 'package:flutter_test/flutter_test.dart';
import 'package:hihuu/l10n/app_localizations.dart';
import 'package:hihuu/models/app_theme_preset.dart';
import 'package:hihuu/models/note_model.dart';
import 'package:hihuu/providers/journals_controller.dart';
import 'package:hihuu/providers/notes_controller.dart';
import 'package:hihuu/providers/tasks_controller.dart';
import 'package:hihuu/screens/active_sessions_screen.dart';
import 'package:hihuu/screens/notes_screen.dart';
import 'package:hihuu/services/backend_auth_client.dart';
import 'package:hihuu/services/note_lock_service.dart';
import 'package:hihuu/services/widget_bridge_service.dart';
import 'package:hihuu/theme/app_theme.dart';
import 'package:hihuu/widgets/note_lock_dialog.dart';
import 'package:hihuu/widgets/sync_status_badge.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

class _FakeBiometrics implements BiometricAuthenticator {
  _FakeBiometrics({this.available = false, this.shouldSucceed = false});

  bool available;
  bool shouldSucceed;

  @override
  Future<bool> isAvailable() async => available;

  @override
  Future<bool> authenticate({required String reason}) async =>
      available && shouldSucceed;
}

class _FakeTasksController extends TasksController {
  _FakeTasksController(this._sessions);

  final List<BackendSessionInfo> _sessions;
  final List<String> revokedIds = [];

  @override
  Future<List<BackendSessionInfo>> listActiveSessions() async =>
      List.of(_sessions);

  @override
  Future<void> revokeActiveSession(String sessionId) async {
    revokedIds.add(sessionId);
  }
}

Widget _wrapWithTheme(Widget child) {
  return MaterialApp(
    locale: const Locale('en'),
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    theme: AppTheme.fromConfig(
      const AppThemeConfig(),
      brightness: Brightness.light,
    ),
    home: child,
  );
}

void main() {
  group('WidgetBridgeService.buildNotesPayload privacy', () {
    final sampleNote = NoteModel(
      id: 'n1',
      title: 'Rahasia Bank',
      content: 'PIN rahasia 9999',
      tags: const ['pribadi'],
      createdAt: DateTime.utc(2026, 12, 29, 8, 0),
      updatedAt: DateTime.utc(2026, 12, 29, 9, 0),
    );

    test('masks note titles, previews, and counts when isLocked is true', () {
      final payload = WidgetBridgeService.buildNotesPayload(
        notes: [sampleNote],
        isSignedIn: true,
        isLocked: true,
        now: DateTime.utc(2026, 12, 29, 9, 5),
      );
      expect(payload['isLocked'], isTrue);
      expect(payload['isSignedIn'], isTrue);
      expect(payload['totalCount'], 0);
      expect(payload['notes'], isEmpty);
    });

    test('includes active notes when unlocked and signed in', () {
      final payload = WidgetBridgeService.buildNotesPayload(
        notes: [sampleNote],
        isSignedIn: true,
        isLocked: false,
        now: DateTime.utc(2026, 12, 29, 9, 5),
      );
      expect(payload['isLocked'], isFalse);
      expect(payload['totalCount'], 1);
      final items = payload['notes'] as List<Map<String, Object?>>;
      expect(items, hasLength(1));
      expect(items.first['title'], 'Rahasia Bank');
    });
  });

  group('SyncStatusBadge widget tests', () {
    testWidgets('renders Syncing, Offline, Synced HH:mm, and Local states',
        (tester) async {
      await tester.pumpWidget(
        _wrapWithTheme(
          const Scaffold(body: SyncStatusBadge(isSyncing: true)),
        ),
      );
      expect(find.text('Syncing...'), findsOneWidget);

      await tester.pumpWidget(
        _wrapWithTheme(
          const Scaffold(
            body: SyncStatusBadge(isSyncing: false, hasError: true),
          ),
        ),
      );
      expect(find.text('Offline'), findsOneWidget);

      await tester.pumpWidget(
        _wrapWithTheme(
          const Scaffold(
            body: SyncStatusBadge(
              isSyncing: false,
              hasError: true,
              isOffline: false,
            ),
          ),
        ),
      );
      expect(find.text('Sync error'), findsOneWidget);

      await tester.pumpWidget(
        _wrapWithTheme(
          Scaffold(
            body: SyncStatusBadge(
              isSyncing: false,
              lastSyncedAt: DateTime(2026, 12, 29, 9, 42),
            ),
          ),
        ),
      );
      expect(find.text('Synced 09:42'), findsOneWidget);

      await tester.pumpWidget(
        _wrapWithTheme(
          const Scaffold(body: SyncStatusBadge(isSyncing: false)),
        ),
      );
      expect(find.text('Local'), findsOneWidget);
    });
  });

  group('NoteLockDialog & NotesScreen lock gate widget tests', () {
    late InMemoryNoteLockStore store;
    late _FakeBiometrics biometrics;

    setUp(() {
      store = InMemoryNoteLockStore();
      biometrics = _FakeBiometrics(available: false, shouldSucceed: false);
      NoteLockService.configureForTesting(
        store: store,
        biometrics: biometrics,
        skipLegacyMigration: true,
      );
    });

    tearDown(NoteLockService.resetForTesting);

    testWidgets('NoteLockDialog validates mismatch and unlocks with right PIN',
        (tester) async {
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );

      bool? setResult;
      await tester.pumpWidget(
        _wrapWithTheme(
          Builder(
            builder: (ctx) => Scaffold(
              body: ElevatedButton(
                onPressed: () async {
                  setResult = await NoteLockDialog.promptSetPin(ctx);
                },
                child: const Text('Set'),
              ),
            ),
          ),
        ),
      );

      Future<void> enterPin(String pin) async {
        for (final ch in pin.split('')) {
          await tester.tap(find.byKey(ValueKey('pin_key_$ch')));
          await tester.pump();
        }
      }

      await tester.tap(find.text('Set'));
      await tester.pumpAndSettle();

      // Step 1: Enter new PIN
      await enterPin('1234');
      await tester.tap(find.text('Next'));
      await tester.pumpAndSettle();

      // Step 2: Enter mismatched confirmation PIN
      await enterPin('4321');
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      expect(find.text('PIN confirmation does not match.'), findsOneWidget);

      // Confirmation is cleared on mismatch; enter matching PIN
      await enterPin('1234');
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      expect(setResult, isTrue);
      expect(await NoteLockService.isEnabled(), isTrue);
    });

    testWidgets('NotesScreen shows locked screen when PIN lock is enabled',
        (tester) async {
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );

      await NoteLockService.setPin('2468');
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
          child: _wrapWithTheme(const NotesScreen()),
        ),
      );
      await tester.pumpAndSettle();

      // Switch to the Locked vault tab; unlocked tabs stay accessible.
      await tester.tap(find.text('Locked'));
      await tester.pumpAndSettle();

      expect(find.text('Notes Locked'), findsOneWidget);
      expect(find.text('Unlock with PIN'), findsOneWidget);

      // Unlock via custom PIN pad sheet.
      await tester.tap(find.text('Unlock with PIN'));
      await tester.pumpAndSettle();
      for (final ch in '2468'.split('')) {
        await tester.tap(find.byKey(ValueKey('pin_key_$ch')));
        await tester.pump();
      }
      await tester.tap(find.text('Unlock'));
      await tester.pumpAndSettle();

      expect(find.text('Unlock with PIN'), findsNothing);
      expect(NoteLockService.isSessionUnlocked, isTrue);
      expect(find.byTooltip('Lock Notes'), findsOneWidget);
    });

    testWidgets(
        'NotesScreen falls back to PIN dialog when biometric fails or cancels',
        (tester) async {
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );

      biometrics
        ..available = true
        ..shouldSucceed = false;
      await NoteLockService.setPin('7890');
      await NoteLockService.setBiometricEnabled(true);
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
          child: _wrapWithTheme(const NotesScreen()),
        ),
      );
      await tester.pumpAndSettle();

      // Switch to the Locked vault tab.
      await tester.tap(find.text('Locked'));
      await tester.pumpAndSettle();

      expect(find.text('Unlock Notes'), findsOneWidget);
      await tester.tap(find.text('Unlock Notes'));
      await tester.pumpAndSettle();

      // Biometric failed -> PIN fallback dialog appears with biometric retry icon.
      expect(find.text('Enter Notes PIN'), findsOneWidget);
      expect(find.byTooltip('Use biometrics'), findsOneWidget);

      for (final ch in '7890'.split('')) {
        await tester.tap(find.byKey(ValueKey('pin_key_$ch')));
        await tester.pump();
      }
      await tester.tap(find.text('Unlock'));
      await tester.pumpAndSettle();

      expect(NoteLockService.isSessionUnlocked, isTrue);
      expect(find.text('Unlock Notes'), findsNothing);
    });
  });

  group('ActiveSessionsScreen widget tests', () {
    testWidgets('lists devices, marks current device, and revokes another',
        (tester) async {
      final now = DateTime.utc(2026, 12, 29, 9, 0);
      final fakeTasks = _FakeTasksController([
        BackendSessionInfo(
          id: 'sess-current',
          clientType: 'android',
          deviceName: 'Pixel 9',
          createdAt: now,
          lastUsedAt: now,
          expiresAt: now.add(const Duration(days: 30)),
          isCurrent: true,
        ),
        BackendSessionInfo(
          id: 'sess-cli',
          clientType: 'cli',
          deviceName: null,
          createdAt: now,
          lastUsedAt: now,
          expiresAt: now.add(const Duration(days: 30)),
          isCurrent: false,
        ),
      ]);
      addTearDown(fakeTasks.dispose);

      await tester.pumpWidget(
        ChangeNotifierProvider<TasksController>.value(
          value: fakeTasks,
          child: _wrapWithTheme(const ActiveSessionsScreen()),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Pixel 9'), findsOneWidget);
      expect(find.text('This device'), findsOneWidget);
      expect(find.text('CLI Client'), findsOneWidget);
      expect(find.text('Revoke'), findsOneWidget);

      await tester.tap(find.text('Revoke'));
      await tester.pumpAndSettle();
      expect(find.text('Revoke device session?'), findsOneWidget);

      await tester.tap(find.widgetWithText(FilledButton, 'Revoke'));
      await tester.pumpAndSettle();

      expect(fakeTasks.revokedIds, ['sess-cli']);
      expect(find.text('CLI Client'), findsNothing);
    });
  });
}
