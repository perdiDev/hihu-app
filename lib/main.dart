import 'dart:async';
import 'dart:ui';
import 'package:material_ui/material_ui.dart';
import 'package:home_widget/home_widget.dart';
import 'package:provider/provider.dart';
import 'package:workmanager/workmanager.dart';
import 'l10n/app_localizations.dart';
import 'models/nav_tab.dart';
import 'models/task_priority.dart';
import 'providers/calendar_controller.dart';
import 'providers/focus_controller.dart';
import 'providers/habits_controller.dart';
import 'providers/haptic_controller.dart';
import 'providers/journals_controller.dart';
import 'providers/locale_controller.dart';
import 'providers/navigation_controller.dart';
import 'providers/nickname_controller.dart';
import 'providers/notes_controller.dart';
import 'providers/notification_sounds_controller.dart';
import 'providers/sync_status_controller.dart';
import 'providers/tasks_controller.dart';
import 'providers/theme_controller.dart';
import 'screens/auth_screen.dart';
import 'screens/main_shell.dart';
import 'screens/note_editor_screen.dart';
import 'screens/onboarding_screen.dart';
import 'screens/widget_settings_screen.dart';
import 'services/background_sync.dart';
import 'services/connectivity_service.dart';
import 'services/google_auth_service.dart';
import 'services/realtime_sync_service.dart';
import 'services/secure_token_store.dart';
import 'theme/app_theme.dart';
import 'widgets/calendar_event_sheet.dart';
import 'widgets/habit_editor_sheet.dart';
import 'widgets/task_editor_sheet.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();

  FlutterError.onError = (FlutterErrorDetails details) {
    FlutterError.presentError(details);
    debugPrint('Unhandled FlutterError: ${details.exceptionAsString()}');
    if (details.stack != null) {
      debugPrint(details.stack.toString());
    }
  };

  PlatformDispatcher.instance.onError = (Object error, StackTrace stack) {
    debugPrint('Unhandled async error: $error\n$stack');
    return true;
  };

  runApp(const GTaskWidgetApp());
  WidgetsBinding.instance.addPostFrameCallback((_) {
    unawaited(_initBackgroundServices());
  });
}

Future<void> _initBackgroundServices() async {
  try {
    await Future.wait([
      Workmanager().initialize(workmanagerCallbackDispatcher),
      registerWidgetBackgroundHandlers(),
    ]);
  } catch (e) {
    debugPrint('_initBackgroundServices failed: $e');
  }
}

class GTaskWidgetApp extends StatefulWidget {
  const GTaskWidgetApp({super.key});

  @override
  State<GTaskWidgetApp> createState() => _GTaskWidgetAppState();
}

class _GTaskWidgetAppState extends State<GTaskWidgetApp>
    with WidgetsBindingObserver {
  final GlobalKey<NavigatorState> _navKey = GlobalKey<NavigatorState>();
  late final GoogleAuthService _authService;
  late final TasksController _controller;
  late final CalendarController _calendarController;
  late final NotesController _notesController;
  late final JournalsController _journalsController;
  late final FocusController _focusController;
  late final HabitsController _habitsController;
  late final NavigationController _navigationController;
  late final LocaleController _localeController;
  late final NicknameController _nicknameController;
  late final NotificationSoundsController _soundsController;
  late final HapticController _hapticController;
  late final ThemeController _themeController;
  late final SyncStatusController _syncStatusController;
  RealtimeSyncService? _realtimeSync;
  StreamSubscription<RealtimeSyncEvent>? _realtimeSub;
  StreamSubscription<bool>? _connectivitySub;
  VoidCallback? _realtimeConnListener;
  StreamSubscription<Uri?>? _widgetClickSub;
  bool _isDeepLinkSheetOpen = false;
  bool _isWidgetSettingsOpen = false;
  bool _onboardingChecked = false;
  bool _hasSeenOnboarding = true;
  bool _wasSignedIn = false;
  bool _initialPullDoneForSession = false;
  bool _fullSyncInFlight = false;
  Object? _cachedThemeConfig;
  ThemeData? _cachedLightTheme;
  ThemeData? _cachedDarkTheme;
  final SecureTokenStore _tokenStore = FlutterSecureTokenStore();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    OnboardingScreen.hasSeen().then((seen) {
      if (!mounted) return;
      setState(() {
        _onboardingChecked = true;
        _hasSeenOnboarding = seen;
      });
    });
    _authService = GoogleAuthService();
    _controller = TasksController(authService: _authService);
    _calendarController = CalendarController(authService: _authService);
    _notesController = NotesController();
    _journalsController = JournalsController();
    _habitsController = HabitsController();
    _focusController = FocusController(
      onHabitSessionCompleted: (habitId, _) =>
          _habitsController.recordFocusSessionForHabit(habitId),
    );
    _navigationController = NavigationController()..load();
    _localeController = LocaleController()..load();
    _nicknameController = NicknameController(authService: _authService)..load();
    _soundsController = NotificationSoundsController()..load();
    _hapticController = HapticController()..load();
    _themeController = ThemeController()..load();
    _syncStatusController = SyncStatusController();
    unawaited(
      ConnectivityService.instance.initialize().then((_) {
        if (!mounted) return;
        _syncStatusController.updateDeviceOffline(
          ConnectivityService.instance.isOffline,
        );
      }),
    );
    _connectivitySub =
        ConnectivityService.instance.onStatusChanged.listen((online) {
      _syncStatusController.updateDeviceOffline(!online);
      if (online && _controller.isSignedIn && !_controller.isLocalGuest) {
        _realtimeSync?.start();
        unawaited(_triggerFullNativeSync(includeTasksAndCalendar: true));
      }
    });
    final apiBaseUrl = GoogleAuthService.apiBaseUrl.trim();
    if (apiBaseUrl.isNotEmpty) {
      _realtimeSync = RealtimeSyncService(
        baseUrl: apiBaseUrl,
        tokenProvider: _tokenStore.readSessionToken,
        onReconnected: () {
          unawaited(_triggerFullNativeSync(includeTasksAndCalendar: true));
        },
      );
      _realtimeConnListener = () {
        _syncStatusController
            .updateConnectionState(_realtimeSync!.connectionState.value);
      };
      _realtimeSync!.connectionState.addListener(_realtimeConnListener!);
      _realtimeSub = _realtimeSync!.events.listen((event) {
        if (!_controller.isSignedIn || _controller.isLocalGuest) return;
        if (event.type == RealtimeEventType.tasksUpdated) {
          unawaited(_controller.applyRealtimeTaskEvent(event.data));
        } else if (event.type == RealtimeEventType.calendarUpdated) {
          unawaited(_calendarController.refresh(silent: true));
        } else if (event.type == RealtimeEventType.notesUpdated) {
          unawaited(_notesController.syncFromBackend());
        } else if (event.type == RealtimeEventType.journalsUpdated) {
          unawaited(_journalsController.syncFromBackend());
        } else if (event.type == RealtimeEventType.habitsUpdated) {
          unawaited(_habitsController.syncFromBackend());
        } else if (event.type == RealtimeEventType.focusUpdated) {
          unawaited(_focusController.syncFromBackend());
        }
        unawaited(
          _syncStatusController.refreshPendingCount(_controller.currentUserId),
        );
      });
    }
    _controller.addListener(_syncNotesSession);
    _controller.initialize().then((_) async {
      final launchUri = await HomeWidget.initiallyLaunchedFromHomeWidget();
      final isQuickAddLaunch = launchUri?.host == 'quick-add';
      if (_controller.isSignedIn) {
        _calendarController.initializeIfNeeded(
          userId: _controller.currentUserId,
          syncRemote: !isQuickAddLaunch,
        );
        _notesController.initializeIfNeeded(
          userId: _controller.currentUserId,
        );
        _journalsController.initializeIfNeeded(
          userId: _controller.currentUserId,
        );
        _focusController.initializeIfNeeded(
          userId: _controller.currentUserId,
        );
        _habitsController.initializeIfNeeded(
          userId: _controller.currentUserId,
        );
        if (!_controller.isLocalGuest && !_initialPullDoneForSession) {
          unawaited(_triggerFullNativeSync(includeTasksAndCalendar: false));
        }
      }
      if (launchUri != null) {
        _handleWidgetDeepLink(launchUri);
      }
    });
    _widgetClickSub = HomeWidget.widgetClicked.listen((uri) {
      if (uri != null) {
        _handleWidgetDeepLink(uri);
      }
    });
  }

  Future<void> _triggerFullNativeSync({
    bool includeTasksAndCalendar = false,
  }) async {
    if (_fullSyncInFlight ||
        ConnectivityService.instance.isOffline ||
        !_controller.isSignedIn ||
        _controller.isLocalGuest ||
        _controller.needsReauth) {
      return;
    }
    final uid = _controller.currentUserId;
    if (uid == null || uid.isEmpty) return;

    _fullSyncInFlight = true;
    String? error;
    var didStartSync = false;
    try {
      final token = await _tokenStore.readSessionToken();
      if (token == null || token.isEmpty || _controller.needsReauth) {
        return;
      }
      _initialPullDoneForSession = true;
      didStartSync = true;
      _syncStatusController.beginSync();
      final futures = <Future<void>>[
        _notesController.syncFromBackend(),
        _journalsController.syncFromBackend(),
        _habitsController.syncFromBackend(),
        _focusController.syncFromBackend(),
        if (includeTasksAndCalendar) _controller.refreshAll(silent: true),
        if (includeTasksAndCalendar) _calendarController.refresh(silent: true),
      ];
      await Future.wait(futures);
    } catch (e) {
      error = e.toString();
      debugPrint('_triggerFullNativeSync failed: $e');
    } finally {
      _fullSyncInFlight = false;
      if (didStartSync) {
        _syncStatusController.endSync(error: error);
        await _syncStatusController.refreshPendingCount(uid);
      }
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _controller.refreshAlarmPermissions();
      _controller.drainPendingAlarmActions();
      unawaited(_habitsController.drainPendingDoneReminders());
      unawaited(_focusController.syncWithClock());
      if (_controller.isSignedIn && !_controller.isLocalGuest) {
        unawaited(_triggerFullNativeSync(includeTasksAndCalendar: true));
      }
    }
  }

  Future<void> _handleWidgetDeepLink(Uri uri) async {
    if (!_controller.isSignedIn) return;
    final ctx = _navKey.currentContext;
    if (ctx == null) return;

    if (uri.host == 'task') {
      final listId = uri.queryParameters['listId'];
      final taskId = uri.queryParameters['taskId'];
      if (taskId == null || taskId.isEmpty || taskId == '__test_alarm__') {
        return;
      }
      if (listId != null &&
          listId.isNotEmpty &&
          listId != _controller.activeListId &&
          _controller.taskLists.any((l) => l.id == listId)) {
        await _controller.selectTaskList(listId);
      }
      if (!ctx.mounted) return;
      final match = _controller.allTasks
          .where((t) => t.id == taskId)
          .followedBy(
            _controller.allTasks.expand((t) => t.subtasks).where((s) => s.id == taskId),
          )
          .firstOrNull;
      if (match == null || _isDeepLinkSheetOpen) return;
      _navKey.currentState?.popUntil((route) => route.isFirst);
      _navigationController.requestTab(AppNavTab.todo);
      _isDeepLinkSheetOpen = true;
      try {
        final result = await TaskEditorSheet.show(
          ctx,
          taskLists: _controller.taskLists,
          initialListId: match.taskListId,
          existingTask: match,
        );
        if (result != null && ctx.mounted) {
          await TaskEditorSheet.applyExistingResult(
            ctx,
            _controller,
            existing: match,
            result: result,
          );
        }
      } finally {
        _isDeepLinkSheetOpen = false;
      }
      return;
    }

    if (uri.host == 'list') {
      final listId = uri.queryParameters['listId'];
      if (listId != null &&
          listId.isNotEmpty &&
          listId != _controller.activeListId &&
          _controller.taskLists.any((l) => l.id == listId)) {
        await _controller.selectTaskList(listId);
      }
      return;
    }

    if (uri.host == 'settings') {
      if (_isWidgetSettingsOpen) return;
      final nav = _navKey.currentState;
      if (nav == null) return;
      _isWidgetSettingsOpen = true;
      unawaited(
        nav
            .push(
              MaterialPageRoute<void>(
                settings: const RouteSettings(name: 'widget_settings'),
                builder: (_) => const WidgetSettingsScreen(),
              ),
            )
            .whenComplete(() => _isWidgetSettingsOpen = false),
      );
      return;
    }

    if (uri.host == 'calendar') {
      final dateStr = uri.queryParameters['date'];
      final parsedDate = dateStr != null ? DateTime.tryParse(dateStr) : null;
      if (parsedDate != null) {
        _calendarController.selectDate(parsedDate);
      }
      await _calendarController.initializeIfNeeded();
      if (ctx.mounted) {
        MainShell.switchToTab(ctx, AppNavTab.calendar);
      }
      return;
    }

    if (uri.host == 'new-event') {
      await _calendarController.initializeIfNeeded();
      if (!ctx.mounted) return;
      final dateStr = uri.queryParameters['date'];
      final initialDate = (dateStr != null ? DateTime.tryParse(dateStr) : null) ??
          _calendarController.selectedDate;
      final writable = _calendarController.writableCalendars;
      if (writable.isEmpty || _isDeepLinkSheetOpen) return;
      _isDeepLinkSheetOpen = true;
      try {
        final result = await CalendarEventSheet.show(
          ctx,
          calendars: writable,
          initialDate: initialDate,
        );
        if (result != null && result.action == CalendarSheetAction.save) {
          await _calendarController.createEvent(
            calendarId: result.calendarId,
            title: result.title,
            start: result.start,
            end: result.end,
            isAllDay: result.isAllDay,
            description: result.description,
            location: result.location,
          );
        }
      } finally {
        _isDeepLinkSheetOpen = false;
      }
      return;
    }

    if (uri.host == 'notes') {
      await _notesController.initializeIfNeeded(
        userId: _controller.currentUserId,
      );
      if (!ctx.mounted) return;
      MainShell.switchToTab(ctx, AppNavTab.notes);
      return;
    }

    if (uri.host == 'habits') {
      await _habitsController.initializeIfNeeded(
        userId: _controller.currentUserId,
      );
      if (!ctx.mounted) return;
      MainShell.switchToTab(ctx, AppNavTab.habits);
      return;
    }

    if (uri.host == 'journal') {
      await _journalsController.initializeIfNeeded(
        userId: _controller.currentUserId,
      );
      if (!ctx.mounted) return;
      MainShell.switchToTab(ctx, AppNavTab.journal);
      return;
    }

    if (uri.host == 'new-habit') {
      await _habitsController.initializeIfNeeded(
        userId: _controller.currentUserId,
      );
      if (!ctx.mounted || _isDeepLinkSheetOpen) return;
      _isDeepLinkSheetOpen = true;
      try {
        final result = await HabitEditorSheet.show(ctx);
        if (result != null) {
          await _habitsController.createHabit(
            title: result.title,
            description: result.description,
            iconKey: result.iconKey,
            colorHex: result.colorHex,
            frequency: result.frequency,
            targetDays: result.targetDays,
            targetCount: result.targetCount,
            startDate: result.startDate,
            endMode: result.endMode,
            endDate: result.endDate,
            endRepetitions: result.endRepetitions,
          );
        }
      } finally {
        _isDeepLinkSheetOpen = false;
      }
      return;
    }

    if (uri.host == 'focus' || uri.host == 'focus-start') {
      await _focusController.initializeIfNeeded(
        userId: _controller.currentUserId,
      );
      if (uri.host == 'focus-start') {
        _focusController.startOrPause();
      }
      if (!ctx.mounted) return;
      MainShell.switchToTab(ctx, AppNavTab.focus);
      return;
    }

    if (uri.host == 'new-note') {
      await _notesController.initializeIfNeeded(
        userId: _controller.currentUserId,
      );
      if (!ctx.mounted || _isDeepLinkSheetOpen) return;
      _isDeepLinkSheetOpen = true;
      try {
        await NoteEditorScreen.open(ctx);
      } finally {
        _isDeepLinkSheetOpen = false;
      }
      return;
    }

    if (uri.host == 'note') {
      final noteId = uri.queryParameters['noteId'];
      if (noteId == null || noteId.isEmpty) return;
      await _notesController.initializeIfNeeded(
        userId: _controller.currentUserId,
      );
      if (!ctx.mounted || _isDeepLinkSheetOpen) return;
      final note = _notesController.getNoteById(noteId);
      if (note == null) {
        MainShell.switchToTab(ctx, AppNavTab.notes);
        return;
      }
      _isDeepLinkSheetOpen = true;
      try {
        await NoteEditorScreen.open(ctx, existingNote: note);
      } finally {
        _isDeepLinkSheetOpen = false;
      }
      return;
    }

    if (uri.host == 'quick-add') {
      final listId = uri.queryParameters['listId'] ?? _controller.activeListId;
      if (listId == null || _controller.taskLists.isEmpty) return;

      final priorityParam = uri.queryParameters['priority'];
      final initialPriority = priorityParam == null
          ? null
          : TaskPriority.values.firstWhere(
              (p) => p.name == priorityParam,
              orElse: () => TaskPriority.none,
            );

      if (_isDeepLinkSheetOpen) return;
      _navKey.currentState?.popUntil((route) => route.isFirst);
      _navigationController.requestTab(AppNavTab.todo);
      _isDeepLinkSheetOpen = true;
      try {
        final result = await TaskEditorSheet.show(
          ctx,
          taskLists: _controller.taskLists,
          initialListId: listId,
          initialPriority: initialPriority,
        );
        if (result != null) {
          await _controller.addTask(
            title: result.title,
            taskListId: result.taskListId,
            notes: result.notes,
            priority: result.priority,
            due: result.due,
            dueTime: result.dueTime,
            repeatDays: result.repeatDays,
            recurrence: result.recurrence,
            isStarred: result.isStarred,
            remindBeforeMinutes: result.remindBeforeMinutes,
          );
        }
      } finally {
        _isDeepLinkSheetOpen = false;
      }
    }
  }

  void _syncNotesSession() {
    final isSignedIn = _controller.isSignedIn;
    if (_wasSignedIn && !isSignedIn) {
      _hasSeenOnboarding = false;
      unawaited(OnboardingScreen.reset());
      unawaited(_nicknameController.resetForSignOut());
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        _navKey.currentState?.popUntil((route) => route.isFirst);
      });
    }
    _wasSignedIn = isSignedIn;

    if (!isSignedIn) {
      _initialPullDoneForSession = false;
      _syncStatusController.setCloudEnabled(false);
      unawaited(_realtimeSync?.stop());
      if (_notesController.isInitialized) {
        _notesController.clear();
      }
      if (_journalsController.isInitialized) {
        _journalsController.clearSession();
      }
      if (_focusController.isInitialized) {
        _focusController.clear();
      }
      if (_habitsController.isInitialized) {
        _habitsController.clear();
      }
      _calendarController.clear();
      return;
    }
    final uid = _controller.currentUserId;
    final cloudEnabled = !_controller.isLocalGuest && _realtimeSync != null;
    _syncStatusController.setCloudEnabled(cloudEnabled);
    if (cloudEnabled) {
      _realtimeSync?.start();
    }
    final reinitFutures = <Future<void>>[];
    if (uid != null && uid != _notesController.userId) {
      reinitFutures.add(_notesController.initializeIfNeeded(userId: uid));
    }
    if (uid != null && uid != _journalsController.userId) {
      reinitFutures.add(_journalsController.initializeIfNeeded(userId: uid));
    }
    if (uid != null && uid != _focusController.userId) {
      reinitFutures.add(_focusController.initializeIfNeeded(userId: uid));
    }
    if (uid != null && uid != _habitsController.userId) {
      reinitFutures.add(_habitsController.initializeIfNeeded(userId: uid));
    }
    if (cloudEnabled && !_initialPullDoneForSession) {
      final includeTasks = _controller.lastMergedGuestItemCount > 0;
      if (reinitFutures.isEmpty) {
        unawaited(
          _triggerFullNativeSync(includeTasksAndCalendar: includeTasks),
        );
      } else {
        unawaited(
          Future.wait(reinitFutures).then(
            (_) => _triggerFullNativeSync(
              includeTasksAndCalendar: includeTasks,
            ),
          ),
        );
      }
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _widgetClickSub?.cancel();
    _connectivitySub?.cancel();
    _realtimeSub?.cancel();
    if (_realtimeConnListener != null && _realtimeSync != null) {
      _realtimeSync!.connectionState.removeListener(_realtimeConnListener!);
    }
    unawaited(_realtimeSync?.dispose());
    _controller.removeListener(_syncNotesSession);
    _controller.dispose();
    _calendarController.dispose();
    _notesController.dispose();
    _journalsController.dispose();
    _focusController.dispose();
    _habitsController.dispose();
    _navigationController.dispose();
    _localeController.dispose();
    _nicknameController.dispose();
    _soundsController.dispose();
    _hapticController.dispose();
    _themeController.dispose();
    _syncStatusController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider<TasksController>.value(value: _controller),
        ChangeNotifierProvider<CalendarController>.value(
          value: _calendarController,
        ),
        ChangeNotifierProvider<NotesController>.value(
          value: _notesController,
        ),
        ChangeNotifierProvider<JournalsController>.value(
          value: _journalsController,
        ),
        ChangeNotifierProvider<FocusController>.value(
          value: _focusController,
        ),
        ChangeNotifierProvider<HabitsController>.value(
          value: _habitsController,
        ),
        ChangeNotifierProvider<NavigationController>.value(
          value: _navigationController,
        ),
        ChangeNotifierProvider<LocaleController>.value(
          value: _localeController,
        ),
        ChangeNotifierProvider<NicknameController>.value(
          value: _nicknameController,
        ),
        ChangeNotifierProvider<NotificationSoundsController>.value(
          value: _soundsController,
        ),
        ChangeNotifierProvider<HapticController>.value(
          value: _hapticController,
        ),
        ChangeNotifierProvider<ThemeController>.value(
          value: _themeController,
        ),
        ChangeNotifierProvider<SyncStatusController>.value(
          value: _syncStatusController,
        ),
      ],
      child: Consumer2<ThemeController, LocaleController>(
        builder: (context, themeController, localeController, _) {
          final themeConfig = themeController.config;
          if (!identical(_cachedThemeConfig, themeConfig)) {
            _cachedThemeConfig = themeConfig;
            _cachedLightTheme = AppTheme.fromConfig(
              themeConfig,
              brightness: Brightness.light,
            );
            _cachedDarkTheme = AppTheme.fromConfig(
              themeConfig,
              brightness: Brightness.dark,
            );
          }
          return MaterialApp(
            navigatorKey: _navKey,
            title: 'hihuu',
            onGenerateTitle: (ctx) => AppLocalizations.of(ctx).appTitle,
            debugShowCheckedModeBanner: false,
            locale: localeController.locale,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            themeMode: themeConfig.themeMode,
            theme: _cachedLightTheme,
            darkTheme: _cachedDarkTheme,
            home: Selector<TasksController,
                ({bool isInitializing, bool isSignedIn})>(
              selector: (_, c) => (
                isInitializing: c.isInitializing,
                isSignedIn: c.isSignedIn,
              ),
              builder: (_, authState, __) {
                if (authState.isInitializing || !_onboardingChecked) {
                  return const _StartupSplashView();
                }
                if (!_hasSeenOnboarding) {
                  return OnboardingScreen(
                    onFinish: () {
                      if (!mounted) return;
                      setState(() => _hasSeenOnboarding = true);
                    },
                  );
                }
                return authState.isSignedIn
                    ? const MainShell()
                    : const AuthScreen();
              },
            ),
          );
        },
      ),
    );
  }
}

class _StartupSplashView extends StatefulWidget {
  const _StartupSplashView();

  @override
  State<_StartupSplashView> createState() => _StartupSplashViewState();
}

class _StartupSplashViewState extends State<_StartupSplashView>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1200),
  )..repeat();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final bgColor =
        palette.isDark ? const Color(0xFF161C24) : const Color(0xFFF6F6F3);
    final style = TextStyle(
      fontSize: 28,
      fontWeight: FontWeight.w800,
      letterSpacing: -0.8,
      color: palette.textPrimary,
    );

    return Scaffold(
      backgroundColor: bgColor,
      body: Center(
        child: AnimatedBuilder(
          animation: _controller,
          builder: (context, _) {
            final step = (_controller.value * 4).floor();
            return Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('hihuu', style: style),
                for (var i = 1; i <= 3; i++)
                  Opacity(
                    opacity: step >= i ? 1.0 : 0.2,
                    child: Text('.', style: style),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}
