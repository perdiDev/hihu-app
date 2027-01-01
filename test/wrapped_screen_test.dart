import 'package:flutter_test/flutter_test.dart';
import 'package:hihuu/l10n/app_localizations.dart';
import 'package:hihuu/models/focus_session_model.dart';
import 'package:hihuu/models/habit_log_model.dart';
import 'package:hihuu/models/habit_model.dart';
import 'package:hihuu/models/journal_entry_model.dart';
import 'package:hihuu/models/wrapped_stats.dart';
import 'package:hihuu/screens/wrapped_screen.dart';
import 'package:hihuu/services/wrapped_service.dart';
import 'package:hihuu/theme/app_theme.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

class _FakeWrappedDataSource implements WrappedDataSource {
  _FakeWrappedDataSource(this.raw);
  final WrappedRawData raw;

  @override
  Future<WrappedRawData> loadRange({
    required String userId,
    required DateTime since,
    required DateTime untilExclusive,
  }) async {
    return raw;
  }
}

void main() {
  Widget wrapWithApp(Widget child, {Locale locale = const Locale('id')}) {
    return MaterialApp(
      locale: locale,
      theme: AppTheme.light(const Color(0xFF4F46E5)),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: child,
    );
  }

  testWidgets('renders empty state when no activity exists', (tester) async {
    final service = WrappedService(
      dataSource: _FakeWrappedDataSource(const WrappedRawData()),
    );

    await tester.pumpWidget(
      wrapWithApp(
        WrappedScreen(
          userId: 'u1',
          service: service,
          initialAnchor: DateTime(2026, 12, 23),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));

    expect(find.text('Hihuu Wrapped'), findsOneWidget);
    expect(find.text('Belum ada data di periode ini'), findsOneWidget);
  });

  testWidgets('switches between weekly and monthly and overview mode', (
    tester,
  ) async {
    final raw = WrappedRawData(
      completedTaskTimestamps: [DateTime(2026, 12, 22, 10)],
      focusSessions: [
        FocusSessionModel(
          id: 'f1',
          userId: 'u1',
          durationMinutes: 45,
          mode: FocusTimerMode.focus,
          completedAt: DateTime(2026, 12, 22, 11),
        ),
      ],
      habits: [
        HabitModel(
          id: 'h1',
          userId: 'u1',
          title: 'Baca buku',
          createdAt: DateTime(2026, 12, 1),
          updatedAt: DateTime(2026, 12, 1),
        ),
      ],
      habitLogs: const [
        HabitLogModel(
          id: 'l1',
          habitId: 'h1',
          userId: 'u1',
          dateKey: '2026-12-22',
          completedCount: 1,
          isCompleted: true,
        ),
      ],
      journals: [
        JournalEntryModel(
          id: 'j1',
          dateKey: '2026-12-22',
          mood: JournalMood.great,
          createdAt: DateTime(2026, 12, 22, 20),
          updatedAt: DateTime(2026, 12, 22, 20),
        ),
      ],
    );

    final service = WrappedService(dataSource: _FakeWrappedDataSource(raw));

    await tester.pumpWidget(
      wrapWithApp(
        WrappedScreen(
          userId: 'u1',
          service: service,
          initialAnchor: DateTime(2026, 12, 23),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));

    expect(find.text('Minggu yang penuh cerita!'), findsOneWidget);

    // Switch to monthly period
    await tester.tap(find.text('Bulanan'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    expect(find.text('Sebulan yang luar biasa!'), findsOneWidget);

    // Toggle overview mode
    await tester.tap(find.byIcon(LucideIcons.layoutDashboard));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    expect(find.text('Tugas & Fokus'), findsOneWidget);
  });

  testWidgets('supports initialOverviewMode parameter', (tester) async {
    final service = WrappedService(
      dataSource: _FakeWrappedDataSource(
        WrappedRawData(
          completedTaskTimestamps: [DateTime(2026, 12, 22, 10)],
        ),
      ),
    );

    await tester.pumpWidget(
      wrapWithApp(
        WrappedScreen(
          userId: 'u1',
          service: service,
          initialPeriod: WrappedPeriod.weekly,
          initialAnchor: DateTime(2026, 12, 23),
          initialOverviewMode: true,
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));

    expect(find.text('Tugas & Fokus'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Perjalanan Habit'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Perjalanan Habit'), findsOneWidget);
  });
}
