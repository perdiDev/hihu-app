import 'package:flutter_test/flutter_test.dart';
import 'package:hihuu/l10n/app_localizations.dart';
import 'package:hihuu/models/app_theme_preset.dart';
import 'package:hihuu/models/nav_tab.dart';
import 'package:hihuu/providers/calendar_controller.dart';
import 'package:hihuu/providers/focus_controller.dart';
import 'package:hihuu/providers/habits_controller.dart';
import 'package:hihuu/providers/haptic_controller.dart';
import 'package:hihuu/providers/journals_controller.dart';
import 'package:hihuu/providers/locale_controller.dart';
import 'package:hihuu/providers/navigation_controller.dart';
import 'package:hihuu/providers/notes_controller.dart';
import 'package:hihuu/providers/tasks_controller.dart';
import 'package:hihuu/providers/theme_controller.dart';
import 'package:hihuu/screens/main_shell.dart';
import 'package:hihuu/screens/settings_screen.dart';
import 'package:hihuu/services/google_auth_service.dart';
import 'package:hihuu/theme/app_theme.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

Widget _wrapWithProviders({
  required AppThemePreset preset,
  required Widget child,
  double viewPaddingBottom = 24,
  double width = 400,
  NavigationController? navigationController,
}) {
  return MultiProvider(
    providers: [
      ChangeNotifierProvider<ThemeController>(create: (_) => ThemeController()),
      ChangeNotifierProvider<LocaleController>(create: (_) => LocaleController()),
      ChangeNotifierProvider<TasksController>(create: (_) => TasksController()),
      ChangeNotifierProvider<CalendarController>(
        create: (_) => CalendarController(authService: GoogleAuthService()),
      ),
      ChangeNotifierProvider<FocusController>(create: (_) => FocusController()),
      ChangeNotifierProvider<HabitsController>(create: (_) => HabitsController()),
      ChangeNotifierProvider<HapticController>(create: (_) => HapticController()),
      ChangeNotifierProvider<JournalsController>(
        create: (_) => JournalsController(),
      ),
      ChangeNotifierProvider<NavigationController>.value(
        value: navigationController ?? NavigationController(),
      ),
      ChangeNotifierProvider<NotesController>(create: (_) => NotesController()),
    ],
    child: MaterialApp(
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      theme: AppTheme.fromConfig(
        AppThemeConfig(preset: preset),
        brightness: Brightness.light,
      ),
      home: MediaQuery(
        data: MediaQueryData(
          size: Size(width, 800),
          padding: EdgeInsets.only(bottom: viewPaddingBottom),
          viewPadding: EdgeInsets.only(bottom: viewPaddingBottom),
        ),
        child: child,
      ),
    ),
  );
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('MainShell bottom navbar clearance across all 12 themes', () {
    for (final preset in AppThemePreset.values) {
      final shape = AppShapeTokens.forPreset(preset);
      final isFloating = shape.navStyle == AppNavStyle.floatingPill;

      testWidgets('${preset.name} exposes proper bottom padding to body',
          (tester) async {
        double? observedBottomPadding;

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.fromConfig(
              AppThemeConfig(preset: preset),
              brightness: Brightness.light,
            ),
            home: MediaQuery(
              data: const MediaQueryData(
                size: Size(400, 800),
                padding: EdgeInsets.only(bottom: 24),
                viewPadding: EdgeInsets.only(bottom: 24),
              ),
              child: Scaffold(
                extendBody: isFloating,
                body: Builder(
                  builder: (ctx) {
                    final mq = MediaQuery.of(ctx);
                    final overhang = shape.navTopOverhang;
                    return MediaQuery(
                      data: overhang > 0
                          ? mq.copyWith(
                              padding: mq.padding.copyWith(
                                bottom: mq.padding.bottom + overhang,
                              ),
                            )
                          : mq,
                      child: Builder(
                        builder: (inner) {
                          observedBottomPadding =
                              MediaQuery.paddingOf(inner).bottom;
                          return const SizedBox.expand();
                        },
                      ),
                    );
                  },
                ),
                bottomNavigationBar: isFloating
                    ? SafeArea(
                        top: false,
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(14, 0, 14, 12),
                          child: SizedBox(height: shape.navHeight),
                        ),
                      )
                    : SafeArea(
                        top: false,
                        child: SizedBox(height: shape.navHeight),
                      ),
              ),
            ),
          ),
        );
        await tester.pump();

        if (isFloating) {
          final expected = shape.navHeight + 12 + 24 + shape.navTopOverhang;
          expect(observedBottomPadding, closeTo(expected, 4.0));
        } else {
          expect(observedBottomPadding, equals(0.0));
        }
      });
    }

    testWidgets('FocusScreen list bottom padding includes nav + overhang on neko',
        (tester) async {
      final nav = NavigationController();
      await nav.setShowFocusInNavbar(true);
      await tester.pumpWidget(
        _wrapWithProviders(
          preset: AppThemePreset.neko,
          viewPaddingBottom: 24,
          navigationController: nav,
          child: const MainShell(initialTab: AppNavTab.focus),
        ),
      );
      await tester.pump();

      final listView = tester.widget<ListView>(find.byType(ListView).first);
      final padding = listView.padding! as EdgeInsets;
      // Neko floating pill: navHeight(66) + margin(12) + safeArea(24) + catOverhang(32) = 134, + 32 breathing room = 166
      expect(padding.bottom, greaterThanOrEqualTo(160));
    });

    testWidgets('SettingsScreen list bottom padding includes padding on neko',
        (tester) async {
      await tester.pumpWidget(
        _wrapWithProviders(
          preset: AppThemePreset.neko,
          viewPaddingBottom: 24,
          child: const SettingsScreen(),
        ),
      );
      await tester.pump();

      final listView = tester.widget<ListView>(find.byType(ListView).first);
      final padding = listView.padding! as EdgeInsets;
      expect(padding.bottom, equals(56));
    });

    testWidgets('DashboardScreen FAB sits above floating navbar on neko',
        (tester) async {
      await tester.pumpWidget(
        _wrapWithProviders(
          preset: AppThemePreset.neko,
          viewPaddingBottom: 24,
          child: const MainShell(initialTab: AppNavTab.home),
        ),
      );
      await tester.pump();

      final fabFinder = find.byType(FloatingActionButton);
      expect(fabFinder, findsOneWidget);
      final fabRect = tester.getRect(fabFinder.first);
      expect(fabRect.bottom, lessThanOrEqualTo(666));
    });

    testWidgets('HabitsScreen FAB sits above floating navbar on neko',
        (tester) async {
      await tester.pumpWidget(
        _wrapWithProviders(
          preset: AppThemePreset.neko,
          viewPaddingBottom: 24,
          child: const MainShell(initialTab: AppNavTab.habits),
        ),
      );
      await tester.pump();

      final fabFinder = find.byType(FloatingActionButton);
      expect(fabFinder, findsOneWidget);
      final fabRect = tester.getRect(fabFinder.first);
      expect(fabRect.bottom, lessThanOrEqualTo(666));
    });

    testWidgets('CalendarScreen FAB sits above floating navbar on neko',
        (tester) async {
      await tester.pumpWidget(
        _wrapWithProviders(
          preset: AppThemePreset.neko,
          viewPaddingBottom: 24,
          child: const MainShell(initialTab: AppNavTab.calendar),
        ),
      );
      await tester.pump();

      final fabFinder = find.byType(FloatingActionButton);
      expect(fabFinder, findsOneWidget);
      final fabRect = tester.getRect(fabFinder.first);
      // Screen height 800; neko nav top including 32px cat overhang is 800 - (66 + 12 + 24 + 32) = 666
      expect(
        fabRect.bottom,
        lessThanOrEqualTo(666),
        reason:
            'FAB bottom (${fabRect.bottom}) should sit above Neko floating navbar + cat (666)',
      );
    });

    testWidgets(
        'TodoScreen quick-add box clears floating navbar + overhang on neko',
        (tester) async {
      await tester.pumpWidget(
        _wrapWithProviders(
          preset: AppThemePreset.neko,
          viewPaddingBottom: 24,
          child: const MainShell(initialTab: AppNavTab.todo),
        ),
      );
      await tester.pump();

      final textFieldFinder = find.byType(TextField);
      expect(textFieldFinder, findsOneWidget);
      final fieldRect = tester.getRect(textFieldFinder);
      expect(
        fieldRect.bottom,
        lessThanOrEqualTo(666),
        reason:
            'Quick-add field bottom (${fieldRect.bottom}) should sit above Neko floating navbar + cat (666)',
      );
    });

    testWidgets(
        'TodoScreen quick-add box drops overhang when keyboard is open on neko',
        (tester) async {
      double? observedBottomPadding;
      double? observedBottomViewPadding;

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider<ThemeController>(
              create: (_) => ThemeController(),
            ),
            ChangeNotifierProvider<LocaleController>(
              create: (_) => LocaleController(),
            ),
            ChangeNotifierProvider<TasksController>(
              create: (_) => TasksController(),
            ),
            ChangeNotifierProvider<CalendarController>(
              create: (_) =>
                  CalendarController(authService: GoogleAuthService()),
            ),
            ChangeNotifierProvider<FocusController>(
              create: (_) => FocusController(),
            ),
            ChangeNotifierProvider<HabitsController>(
              create: (_) => HabitsController(),
            ),
            ChangeNotifierProvider<JournalsController>(
              create: (_) => JournalsController(),
            ),
            ChangeNotifierProvider<NavigationController>(
              create: (_) => NavigationController(),
            ),
            ChangeNotifierProvider<NotesController>(
              create: (_) => NotesController(),
            ),
          ],
          child: MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            theme: AppTheme.fromConfig(
              const AppThemeConfig(preset: AppThemePreset.neko),
              brightness: Brightness.light,
            ),
            home: const MediaQuery(
              data: MediaQueryData(
                size: Size(400, 800),
                padding: EdgeInsets.only(bottom: 0),
                viewPadding: EdgeInsets.only(bottom: 24),
                viewInsets: EdgeInsets.only(bottom: 300),
              ),
              child: MainShell(initialTab: AppNavTab.todo),
            ),
          ),
        ),
      );
      await tester.pump();

      final textFieldContext = tester.element(find.byType(TextField));
      final mq = MediaQuery.of(textFieldContext);
      observedBottomPadding = mq.padding.bottom;
      observedBottomViewPadding = mq.viewPadding.bottom;

      expect(observedBottomPadding, equals(0.0));
      expect(observedBottomViewPadding, equals(0.0));
    });

    for (final preset in AppThemePreset.values.where(
      (p) => AppShapeTokens.forPreset(p).navStyle == AppNavStyle.floatingPill,
    )) {
      final shape = AppShapeTokens.forPreset(preset);
      testWidgets(
        '${preset.name} FAB sits above floating navbar + overhang',
        (tester) async {
          await tester.pumpWidget(
            _wrapWithProviders(
              preset: preset,
              viewPaddingBottom: 24,
              child: const MainShell(initialTab: AppNavTab.habits),
            ),
          );
          await tester.pump();

          final fabFinder = find.byType(FloatingActionButton);
          expect(fabFinder, findsOneWidget);
          final fabRect = tester.getRect(fabFinder.first);
          final navTopWithOverhang =
              800 - (shape.navHeight + 12 + 24 + shape.navTopOverhang);
          expect(
            fabRect.bottom,
            lessThanOrEqualTo(navTopWithOverhang),
            reason:
                'FAB bottom (${fabRect.bottom}) should sit above ${preset.name} navbar top ($navTopWithOverhang)',
          );
        },
      );
    }

    testWidgets('6-tab navbar with Focus enabled renders cleanly on 360px width',
        (tester) async {
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final nav = NavigationController();
      await nav.setShowFocusInNavbar(true);
      await tester.pumpWidget(
        _wrapWithProviders(
          preset: AppThemePreset.minimal,
          width: 360,
          viewPaddingBottom: 0,
          navigationController: nav,
          child: const MainShell(initialTab: AppNavTab.home),
        ),
      );
      await tester.pump();

      expect(tester.takeException(), isNull);
    });

    testWidgets('navbar labels are hidden by default and shown when enabled',
        (tester) async {
      final nav = NavigationController();
      await tester.pumpWidget(
        _wrapWithProviders(
          preset: AppThemePreset.minimal,
          width: 400,
          viewPaddingBottom: 0,
          navigationController: nav,
          child: const MainShell(initialTab: AppNavTab.home),
        ),
      );
      await tester.pump();

      final navBar = find.byType(RepaintBoundary).last;
      expect(
        find.descendant(of: navBar, matching: find.byType(Text)),
        findsNothing,
      );

      await nav.setShowLabelsInNavbar(true);
      await tester.pump();

      expect(
        find.descendant(of: navBar, matching: find.byType(Text)),
        findsNWidgets(nav.visibleTabs.length),
      );
    });
  });
}
