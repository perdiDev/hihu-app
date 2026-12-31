import 'package:flutter_test/flutter_test.dart';
import 'package:hihuu/l10n/app_localizations.dart';
import 'package:hihuu/models/app_theme_preset.dart';
import 'package:hihuu/providers/nickname_controller.dart';
import 'package:hihuu/theme/app_theme.dart';
import 'package:hihuu/utils/daily_greeting.dart';
import 'package:hihuu/widgets/nickname_prompt_sheet.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('DailyGreeting templates', () {
    test('has 50 unique named and 20 unique unnamed templates for ID and EN', () {
      expect(DailyGreeting.namedTemplatesId.length, 50);
      expect(DailyGreeting.namedTemplatesId.toSet().length, 50);
      expect(
        DailyGreeting.namedTemplatesId.every((t) => t.contains('{name}')),
        isTrue,
      );

      expect(DailyGreeting.unnamedTemplatesId.length, 20);
      expect(DailyGreeting.unnamedTemplatesId.toSet().length, 20);
      expect(
        DailyGreeting.unnamedTemplatesId.any((t) => t.contains('{name}')),
        isFalse,
      );

      expect(DailyGreeting.namedTemplatesEn.length, 50);
      expect(DailyGreeting.namedTemplatesEn.toSet().length, 50);
      expect(
        DailyGreeting.namedTemplatesEn.every((t) => t.contains('{name}')),
        isTrue,
      );

      expect(DailyGreeting.unnamedTemplatesEn.length, 20);
      expect(DailyGreeting.unnamedTemplatesEn.toSet().length, 20);
      expect(
        DailyGreeting.unnamedTemplatesEn.any((t) => t.contains('{name}')),
        isFalse,
      );
    });

    test('rotates daily across all 50 named and 20 unnamed templates', () {
      final start = DateTime(2026, 1, 1);
      final named50 = <String>{};
      for (var i = 0; i < 50; i++) {
        final g = DailyGreeting.forDate(
          localeCode: 'id',
          nickname: 'Perdi',
          date: start.add(Duration(days: i)),
        );
        expect(g.contains('Perdi'), isTrue);
        expect(g.contains('{name}'), isFalse);
        named50.add(g);
      }
      expect(named50.length, 50);

      final unnamed20 = <String>{};
      for (var i = 0; i < 20; i++) {
        final g = DailyGreeting.forDate(
          localeCode: 'id',
          nickname: null,
          date: start.add(Duration(days: i)),
        );
        expect(g.contains('{name}'), isFalse);
        unnamed20.add(g);
      }
      expect(unnamed20.length, 20);

      // Same day returns identical greeting regardless of time of day
      final morning = DailyGreeting.forDate(
        localeCode: 'en',
        nickname: 'Alex',
        date: DateTime(2026, 6, 15, 7, 30),
      );
      final night = DailyGreeting.forDate(
        localeCode: 'en',
        nickname: 'Alex',
        date: DateTime(2026, 6, 15, 22, 45),
      );
      expect(morning, night);
    });
  });

  group('NicknameController', () {
    setUp(() {
      SharedPreferences.setMockInitialValues({});
    });

    test('prompts once per user (local or google), persists, and resets on signOut',
        () async {
      final controller = NicknameController();
      await controller.load();

      expect(controller.hasNickname, isFalse);
      expect(controller.shouldPromptFor('local_guest'), isTrue);
      expect(controller.shouldPromptFor('google-uid-1'), isTrue);

      await controller.setNickname('Budi', markPromptedForUserId: 'local_guest');
      expect(controller.nickname, 'Budi');
      expect(controller.hasNickname, isTrue);
      expect(controller.shouldPromptFor('local_guest'), isFalse);

      // Reloading from SharedPreferences preserves saved nickname
      final reloaded = NicknameController();
      await reloaded.load();
      expect(reloaded.nickname, 'Budi');
      expect(reloaded.shouldPromptFor('local_guest'), isFalse);

      // Signing out resets nickname & prompt state for next session
      await reloaded.resetForSignOut();
      expect(reloaded.hasNickname, isFalse);
      expect(reloaded.shouldPromptFor('local_guest'), isTrue);
    });

    test('markPrompted prevents re-prompting when user skips', () async {
      final controller = NicknameController();
      await controller.load();

      expect(controller.shouldPromptFor('local_guest'), isTrue);
      await controller.markPrompted('local_guest');
      expect(controller.hasNickname, isFalse);
      expect(controller.shouldPromptFor('local_guest'), isFalse);
    });

    test('suggestFromDisplayName extracts first name and ignores Local Mode', () {
      expect(NicknameController.suggestFromDisplayName('Budi Santoso'), 'Budi');
      expect(NicknameController.suggestFromDisplayName('Local Mode'), isNull);
      expect(NicknameController.suggestFromDisplayName('   '), isNull);
    });

    test('syncFromRemote restores online nickname and suppresses prompt on re-login',
        () async {
      final pushed = <String?>[];
      final controller = NicknameController(
        fetchRemoteNickname: () async => (fetched: true, nickname: 'Nadia'),
        updateRemoteNickname: (value) async {
          pushed.add(value);
          return true;
        },
        remoteSyncEnabled: true,
      );
      await controller.load();

      // Before remote sync completes, should not prompt yet
      expect(
        controller.needsRemoteSync('google-1', isLocalGuest: false),
        isTrue,
      );
      expect(
        controller.shouldPromptFor('google-1', isLocalGuest: false),
        isFalse,
      );

      await controller.syncFromRemote('google-1', isLocalGuest: false);

      expect(controller.nickname, 'Nadia');
      expect(
        controller.shouldPromptFor('google-1', isLocalGuest: false),
        isFalse,
      );
      expect(pushed, isEmpty);

      // Editing nickname pushes to remote for Google account
      await controller.setNickname(
        'Nadia K',
        markPromptedForUserId: 'google-1',
        isLocalGuest: false,
      );
      await Future<void>.delayed(Duration.zero);
      expect(pushed, ['Nadia K']);
    });

    test('syncFromRemote enables prompt when account has no online nickname yet',
        () async {
      final pushed = <String?>[];
      final controller = NicknameController(
        fetchRemoteNickname: () async => (fetched: true, nickname: null),
        updateRemoteNickname: (value) async {
          pushed.add(value);
          return true;
        },
        remoteSyncEnabled: true,
      );
      await controller.load();

      await controller.syncFromRemote('google-new', isLocalGuest: false);
      expect(controller.hasNickname, isFalse);
      expect(
        controller.shouldPromptFor('google-new', isLocalGuest: false),
        isTrue,
      );

      // Local guest never triggers remote sync or remote push
      await controller.setNickname(
        'Lokal',
        markPromptedForUserId: 'local_guest',
        isLocalGuest: true,
      );
      await Future<void>.delayed(Duration.zero);
      expect(pushed, isEmpty);
    });
  });

  group('NicknamePromptSheet', () {
    testWidgets('first-time prompt supports suggestion tap, save, and skip',
        (tester) async {
      NicknamePromptResult? captured;

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.fromConfig(
            const AppThemeConfig(preset: AppThemePreset.minimal),
            brightness: Brightness.light,
          ),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          locale: const Locale('id'),
          home: Scaffold(
            body: Builder(
              builder: (context) => Center(
                child: FilledButton(
                  onPressed: () async {
                    captured = await NicknamePromptSheet.show(
                      context,
                      suggestedName: 'Raka',
                      isFirstTime: true,
                    );
                  },
                  child: const Text('Buka'),
                ),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Buka'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));

      expect(find.text('Panggil kamu siapa nih?'), findsOneWidget);
      expect(find.text('Lewati'), findsOneWidget);
      expect(find.text('Pakai "Raka"'), findsOneWidget);

      await tester.tap(find.text('Pakai "Raka"'));
      await tester.pump();

      await tester.tap(find.byKey(const ValueKey('nickname_save_btn')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));

      expect(captured, isNotNull);
      expect(captured!.nickname, 'Raka');
    });
  });
}
