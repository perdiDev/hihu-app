import 'dart:async';
import 'package:flutter/material.dart';
import 'package:home_widget/home_widget.dart';
import 'package:provider/provider.dart';
import 'package:workmanager/workmanager.dart';
import 'providers/tasks_controller.dart';
import 'screens/auth_screen.dart';
import 'screens/home_screen.dart';
import 'screens/widget_settings_screen.dart';
import 'services/background_sync.dart';
import 'widgets/task_editor_sheet.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Workmanager().initialize(workmanagerCallbackDispatcher);
  await registerWidgetBackgroundHandlers();
  runApp(const GTaskWidgetApp());
}

class GTaskWidgetApp extends StatefulWidget {
  const GTaskWidgetApp({super.key});

  @override
  State<GTaskWidgetApp> createState() => _GTaskWidgetAppState();
}

class _GTaskWidgetAppState extends State<GTaskWidgetApp> {
  final GlobalKey<NavigatorState> _navKey = GlobalKey<NavigatorState>();
  late final TasksController _controller;
  StreamSubscription<Uri?>? _widgetClickSub;

  @override
  void initState() {
    super.initState();
    _controller = TasksController();
    _controller.initialize().then((_) async {
      final launchUri = await HomeWidget.initiallyLaunchedFromHomeWidget();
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

  Future<void> _handleWidgetDeepLink(Uri uri) async {
    if (!_controller.isSignedIn) return;
    final ctx = _navKey.currentContext;
    if (ctx == null) return;

    if (uri.host == 'settings') {
      _navKey.currentState?.push(
        MaterialPageRoute<void>(
          builder: (_) => const WidgetSettingsScreen(),
        ),
      );
      return;
    }

    if (uri.host == 'quick-add') {
      final listId = uri.queryParameters['listId'] ?? _controller.activeListId;
      if (listId == null || _controller.taskLists.isEmpty) return;

      final result = await TaskEditorSheet.show(
        ctx,
        taskLists: _controller.taskLists,
        initialListId: listId,
      );
      if (result != null) {
        await _controller.addTask(
          title: result.title,
          taskListId: result.taskListId,
          notes: result.notes,
          priority: result.priority,
          due: result.due,
        );
      }
    }
  }

  @override
  void dispose() {
    _widgetClickSub?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider<TasksController>.value(
      value: _controller,
      child: Consumer<TasksController>(
        builder: (context, controller, _) {
          final seedColor = controller.widgetConfig.accentColor;
          return MaterialApp(
            navigatorKey: _navKey,
            title: 'GTask Widget',
            debugShowCheckedModeBanner: false,
            themeMode: ThemeMode.system,
            theme: ThemeData(
              useMaterial3: true,
              colorScheme: ColorScheme.fromSeed(
                seedColor: seedColor,
                brightness: Brightness.light,
              ),
            ),
            darkTheme: ThemeData(
              useMaterial3: true,
              colorScheme: ColorScheme.fromSeed(
                seedColor: seedColor,
                brightness: Brightness.dark,
              ),
            ),
            home: controller.isInitializing
                ? const Scaffold(
                    body: Center(child: CircularProgressIndicator()),
                  )
                : controller.isSignedIn
                    ? const HomeScreen()
                    : const AuthScreen(),
          );
        },
      ),
    );
  }
}
