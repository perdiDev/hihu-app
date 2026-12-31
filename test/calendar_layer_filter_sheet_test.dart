import 'package:flutter_test/flutter_test.dart';
import 'package:hihuu/l10n/app_localizations.dart';
import 'package:hihuu/models/app_theme_preset.dart';
import 'package:hihuu/models/calendar_event_model.dart';
import 'package:hihuu/theme/app_theme.dart';
import 'package:hihuu/widgets/calendar/calendar_components.dart';
import 'package:material_ui/material_ui.dart';

Widget _buildSheetApp({
  required List<CalendarInfoModel> calendars,
  required Set<String> initialVisibleIds,
  Locale locale = const Locale('id'),
  double bottomPadding = 24,
}) {
  return MaterialApp(
    locale: locale,
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    theme: AppTheme.fromConfig(
      const AppThemeConfig(preset: AppThemePreset.minimal),
      brightness: Brightness.light,
    ),
    home: MediaQuery(
      data: MediaQueryData(
        size: const Size(390, 844),
        padding: EdgeInsets.only(bottom: bottomPadding),
        viewPadding: EdgeInsets.only(bottom: bottomPadding),
      ),
      child: _SheetHarness(
        calendars: calendars,
        initialVisibleIds: initialVisibleIds,
      ),
    ),
  );
}

class _SheetHarness extends StatefulWidget {
  const _SheetHarness({
    required this.calendars,
    required this.initialVisibleIds,
  });

  final List<CalendarInfoModel> calendars;
  final Set<String> initialVisibleIds;

  @override
  State<_SheetHarness> createState() => _SheetHarnessState();
}

class _SheetHarnessState extends State<_SheetHarness> {
  late Set<String> _visibleIds;

  @override
  void initState() {
    super.initState();
    _visibleIds = {...widget.initialVisibleIds};
  }

  void _toggle(String id) {
    setState(() {
      if (!_visibleIds.remove(id)) {
        _visibleIds.add(id);
      }
    });
  }

  void _setAll(bool visible) {
    setState(() {
      if (visible) {
        _visibleIds = widget.calendars.map((c) => c.id).toSet();
      } else {
        _visibleIds.clear();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Align(
        alignment: Alignment.bottomCenter,
        child: Material(
          color: Theme.of(context).colorScheme.surface,
          child: CalendarLayerFilterSheet(
            calendars: widget.calendars,
            visibleCalendarIds: _visibleIds,
            onToggleCalendar: _toggle,
            onSetAllVisible: _setAll,
          ),
        ),
      ),
    );
  }
}

void main() {
  testWidgets('supports select all and uncheck all in Indonesian locale',
      (tester) async {
    final calendars = [
      const CalendarInfoModel(
        id: 'c1',
        summary: 'Pancasila Kelas A Teknik Informatika Unhas',
        backgroundColorHex: '#4F8CFF',
        accessRole: 'reader',
      ),
      const CalendarInfoModel(
        id: 'c2',
        summary: 'Personal',
        backgroundColorHex: '#34C759',
        accessRole: 'owner',
      ),
      const CalendarInfoModel(
        id: 'c3',
        summary: 'Tugas Akhir',
        backgroundColorHex: '#FF9500',
        accessRole: 'owner',
      ),
    ];

    await tester.pumpWidget(
      _buildSheetApp(
        calendars: calendars,
        initialVisibleIds: {'c1'},
      ),
    );

    expect(find.text('1 dari 3 ditampilkan'), findsOneWidget);
    expect(
      find.text('Pancasila Kelas A Teknik Informatika Unhas'),
      findsOneWidget,
    );

    // Select all
    await tester.tap(find.text('Centang semua'));
    await tester.pumpAndSettle();
    expect(find.text('3 dari 3 ditampilkan'), findsOneWidget);

    // Uncheck all
    await tester.tap(find.text('Hapus centang'));
    await tester.pumpAndSettle();
    expect(find.text('0 dari 3 ditampilkan'), findsOneWidget);

    // Tapping a long calendar name toggles it back on
    await tester.tap(find.text('Pancasila Kelas A Teknik Informatika Unhas'));
    await tester.pumpAndSettle();
    expect(find.text('1 dari 3 ditampilkan'), findsOneWidget);
  });

  testWidgets('scrolls long list and allows tapping the bottom calendar item',
      (tester) async {
    final calendars = [
      for (var i = 1; i <= 16; i++)
        CalendarInfoModel(
          id: 'cal_$i',
          summary: i == 16
              ? 'Pancasila Kelas A Teknik Informatika Unhas'
              : 'Mata Kuliah Semester $i Teknik Informatika',
          backgroundColorHex: '#4F8CFF',
          accessRole: 'reader',
        ),
    ];

    await tester.pumpWidget(
      _buildSheetApp(
        calendars: calendars,
        initialVisibleIds: {for (var i = 1; i <= 16; i++) 'cal_$i'},
        bottomPadding: 34,
      ),
    );

    expect(find.text('16 dari 16 ditampilkan'), findsOneWidget);

    final lastItem = find.text('Pancasila Kelas A Teknik Informatika Unhas');
    await tester.scrollUntilVisible(
      lastItem,
      200,
      scrollable: find.byType(Scrollable),
    );
    await tester.pumpAndSettle();

    expect(lastItem, findsOneWidget);
    await tester.tap(lastItem);
    await tester.pumpAndSettle();

    expect(find.text('15 dari 16 ditampilkan'), findsOneWidget);
  });

  testWidgets('toggles agenda layers (Events, To-do, Habit, Journal)',
      (tester) async {
    var showEvents = true;
    var showTasks = true;
    var showHabits = true;
    var showJournals = true;

    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('id'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        theme: AppTheme.fromConfig(
          const AppThemeConfig(preset: AppThemePreset.minimal),
          brightness: Brightness.light,
        ),
        home: StatefulBuilder(
          builder: (context, setState) => Scaffold(
            body: Align(
              alignment: Alignment.bottomCenter,
              child: Material(
                color: Theme.of(context).colorScheme.surface,
                child: CalendarLayerFilterSheet(
                  calendars: const [],
                  visibleCalendarIds: const {},
                  onToggleCalendar: (_) {},
                  onSetAllVisible: (_) {},
                  showEvents: showEvents,
                  onToggleEvents: () => setState(() => showEvents = !showEvents),
                  showTasks: showTasks,
                  onToggleTasks: () => setState(() => showTasks = !showTasks),
                  showHabits: showHabits,
                  onToggleHabits: () => setState(() => showHabits = !showHabits),
                  showJournals: showJournals,
                  onToggleJournals: () =>
                      setState(() => showJournals = !showJournals),
                ),
              ),
            ),
          ),
        ),
      ),
    );

    expect(find.text('LAYER AGENDA'), findsOneWidget);
    expect(find.text('Acara'), findsOneWidget);
    expect(find.text('To-do'), findsOneWidget);
    expect(find.text('Habit'), findsOneWidget);
    expect(find.text('Journal'), findsOneWidget);

    await tester.tap(find.text('Acara'));
    await tester.tap(find.text('To-do'));
    await tester.tap(find.text('Habit'));
    await tester.tap(find.text('Journal'));
    await tester.pumpAndSettle();

    expect(showEvents, isFalse);
    expect(showTasks, isFalse);
    expect(showHabits, isFalse);
    expect(showJournals, isFalse);
  });
}
