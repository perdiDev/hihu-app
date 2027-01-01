import 'package:flutter_test/flutter_test.dart';
import 'package:hihuu/l10n/app_localizations.dart';
import 'package:hihuu/models/app_theme_preset.dart';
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
import 'package:hihuu/screens/dashboard_screen.dart';
import 'package:hihuu/screens/settings_screen.dart';
import 'package:hihuu/services/google_auth_service.dart';
import 'package:hihuu/theme/app_theme.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

Widget _wrapDashboard() {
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
      ChangeNotifierProvider<NavigationController>(
        create: (_) => NavigationController(),
      ),
      ChangeNotifierProvider<NotesController>(create: (_) => NotesController()),
      ChangeNotifierProvider<JournalsController>(
        create: (_) => JournalsController(),
      ),
    ],
    child: MaterialApp(
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      theme: AppTheme.fromConfig(
        const AppThemeConfig(preset: AppThemePreset.minimal),
        brightness: Brightness.light,
      ),
      home: const DashboardScreen(),
    ),
  );
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets(
      'DashboardScreen shows weekly calendar, focus card, activities, writings, FAB, and top-right settings',
      (tester) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(
      tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
    );

    await tester.pumpWidget(_wrapDashboard());
    await tester.pumpAndSettle();

    expect(find.text('Start Focus'), findsOneWidget);
    expect(find.text('Activities'), findsOneWidget);
    expect(find.byType(FloatingActionButton), findsOneWidget);

    // Speed-dial FAB toggles quick-create actions.
    await tester.tap(find.byType(FloatingActionButton));
    await tester.pumpAndSettle();
    expect(find.text('New habit'), findsOneWidget);
    expect(find.text('New note'), findsOneWidget);
    expect(find.text('New event'), findsOneWidget);
    // Close speed-dial before scrolling and tapping top-right settings.
    await tester.tap(find.byType(FloatingActionButton).last);
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.text('Writings'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Writings'), findsOneWidget);

    // Top-right settings button opens SettingsScreen.
    final settingsBtn = find.byIcon(LucideIcons.settings);
    expect(settingsBtn, findsOneWidget);
    await tester.tap(settingsBtn);
    await tester.pumpAndSettle();
    expect(find.byType(SettingsScreen), findsOneWidget);
  });
}
