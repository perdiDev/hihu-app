part of '../tasks_controller.dart';

extension TasksControllerAuthAndSync on TasksController {
  // ---------------------------------------------------------------------------
  // Lifecycle & Auth (Local-First)
  // ---------------------------------------------------------------------------

  Future<void> initialize() async {
    // Load local configuration and persisted session concurrently so the first
    // frame renders as fast as possible.
    final configFuture = _widgetBridge.loadConfig();
    final alarmConfigFuture = _alarmService.loadConfig();
    final alarmPermsFuture = _alarmService.getPermissionStatus();
    final sessionFuture = _sessionService.loadActiveSession();

    _widgetConfig = await configFuture;
    _alarmConfig = await alarmConfigFuture;
    _alarmPermissions = await alarmPermsFuture;
    _session = await sessionFuture;

    _authSub = _authService.onCurrentUserChanged.listen((account) {
      _user = account;
      if (account != null) {
        unawaited(_persistSession(account));
      }
      _notify();
    });

    _needsReauth = _authService.needsReauth;
    _reauthSub = _authService.onReauthRequiredChanged.listen((required) {
      if (_needsReauth == required) return;
      _needsReauth = required;
      _notify();
    });

    try {
      final cachedSession = _session;
      if (cachedSession != null) {
        if (!cachedSession.isLocalGuest) {
          // Seed the session identity so cold-start/background requests can
          // obtain OAuth2 tokens silently without triggering Credential Manager.
          _authService.setSessionHint(
            userId: cachedSession.userId,
            email: cachedSession.email,
          );
        }
        // Fast path: hydrate cached workspace from SQLite and show UI immediately.
        await _hydrateFromDatabase(cachedSession);
        _isInitializing = false;
        _notify();

        if (!cachedSession.isLocalGuest) {
          // Re-verify Google session and sync in the background (stale-while-revalidate).
          unawaited(_verifySessionAndSyncInBackground());
        }
        return;
      }

      // No local session yet — show AuthScreen directly without triggering
      // Credential Manager's account-picker sheet on cold start.
      await _widgetBridge.clearWidgetOnSignOut(_widgetConfig);
      await _alarmService.cancelAll();
    } catch (e) {
      _errorMessage = 'Failed to initialize session: $e';
    } finally {
      if (_isInitializing) {
        _isInitializing = false;
        _notify();
      }
    }
  }

  Future<void> _hydrateFromDatabase(UserSession session) async {
    try {
      final userId = session.userId;
      // Purge expired trash asynchronously so it never blocks cold start.
      unawaited(
        _db.purgeExpiredTrashedTasks(userId, TrashRetention.cutoffDate()),
      );

      final results = await Future.wait<Object?>([
        _db.getTrashedTasks(userId),
        _db.getIdOrder(TasksController._listOrderKey(userId)),
        _db.getPendingMutationCount(userId),
        _db.getTaskLists(userId),
      ]);
      _trashedTasks = results[0] as List<TrashedTaskModel>;
      _taskListOrder = results[1] as List<String>;
      _pendingSyncCount = results[2] as int;
      final lists = TasksController.applyTaskListOrder(
        results[3] as List<TaskListModel>,
        _taskListOrder,
      );
      _taskLists = lists;
      final activeLists = lists.where((l) => !l.isArchived).toList();

      if (activeLists.isNotEmpty) {
        final preferredListId =
            session.lastActiveListId ?? _widgetConfig.selectedTaskListId;
        _activeListId = activeLists.any((l) => l.id == preferredListId)
            ? preferredListId
            : activeLists.first.id;

        final activeResults = await Future.wait<Object?>([
          _db.getIdOrder(TasksController._taskOrderKey(userId, _activeListId!)),
          _db.getTasksForList(userId, _activeListId!),
          _db.getLastSyncTime('$userId:tasks:$_activeListId'),
          _db.getLastSyncTime('$userId:task_lists'),
        ]);
        final activeOrder = activeResults[0] as List<String>;
        _taskOrderByListId[_activeListId!] = activeOrder;
        _tasks = TasksController.applyTaskOrder(
          activeResults[1] as List<TaskItemModel>,
          activeOrder,
        );
        _lastSyncedAt = (activeResults[2] ?? activeResults[3]) as DateTime?;

        final focusId = focusTargetList?.id;
        if (focusId != null && focusId != _activeListId) {
          final focusResults = await Future.wait<Object?>([
            _db.getIdOrder(TasksController._taskOrderKey(userId, focusId)),
            _db.getTasksForList(userId, focusId),
          ]);
          final focusOrder = focusResults[0] as List<String>;
          _taskOrderByListId[focusId] = focusOrder;
          _focusListTasks = TasksController.applyTaskOrder(
            focusResults[1] as List<TaskItemModel>,
            focusOrder,
          );
        } else {
          _focusListTasks = const [];
        }
      } else {
        _activeListId = null;
        _tasks = [];
        _focusListTasks = [];
      }
    } catch (_) {
      // Non-fatal: background sync will repopulate the cache.
    }
  }

  Future<void> _verifySessionAndSyncInBackground() async {
    try {
      final account = _authService.currentUser;
      if (account != null) {
        _user = account;
        _session = await _sessionService.saveFromGoogleAccount(
          account,
          lastActiveListId: _activeListId ?? _session?.lastActiveListId,
        );
        _notify();

        await _runPostSignInSync();
        return;
      }

      final cachedSession = _session;
      if (cachedSession == null || cachedSession.isLocalGuest) return;
      final authorized = await _authService.hasSilentAuthorization(
        const [GoogleAuthService.tasksScope],
      );
      if (!authorized) return;

      await _runPostSignInSync();
      unawaited(_sessionService.markVerified(cachedSession.userId));
    } catch (_) {
      // Keep showing cached data when offline or temporarily unable to refresh.
    }
  }

  Future<void> _runPostSignInSync() async {
    await refreshAll(silent: true);
    await drainPendingAlarmActions();
    await schedulePeriodicWidgetSync(_widgetConfig.syncIntervalMinutes);
  }

  Future<void> _persistSession(GoogleSignInAccount account) async {
    try {
      _session = await _sessionService.saveFromGoogleAccount(
        account,
        lastActiveListId: _activeListId ?? _session?.lastActiveListId,
      );
    } catch (_) {
      // Non-fatal session write failure.
    }
  }

  Future<void> continueAsGuest() async {
    _setLoading(true);
    _errorMessage = null;
    try {
      final session = await _sessionService.saveLocalGuest();
      _user = null;
      _needsReauth = false;
      _session = session;
      await _hydrateFromDatabase(session);
      if (_taskLists.isEmpty) {
        final defaultList = TaskListModel(
          id: 'local_default',
          title: 'My Tasks',
          updated: DateTime.now(),
        );
        _taskLists = [defaultList];
        _activeListId = defaultList.id;
        await _db.replaceTaskLists(
          session.userId,
          _taskLists,
          syncedAt: DateTime.now(),
        );
      }
      _notify();
    } finally {
      _setLoading(false);
    }
  }

  Future<bool> signIn({
    Future<LocalGuestDataResolution> Function(LocalGuestDataSummary summary)?
        onResolveLocalGuestData,
  }) async {
    _setLoading(true);
    _errorMessage = null;
    _lastMergedGuestItemCount = 0;
    try {
      final wasLocalGuest = isLocalGuest;
      final migrationService = LocalGuestMigrationService(db: _db);
      final guestSummary =
          wasLocalGuest ? await migrationService.inspect() : null;

      final account = await _authService.signIn();
      if (account == null) {
        return false;
      }

      if (wasLocalGuest &&
          guestSummary != null &&
          !guestSummary.isEmpty &&
          onResolveLocalGuestData != null) {
        // Release loading indicator while waiting for user input on the sheet.
        _setLoading(false);
        final resolution = await onResolveLocalGuestData(guestSummary);
        _setLoading(true);
        switch (resolution) {
          case LocalGuestDataResolution.cancel:
            // Keep the user in Local Mode without touching any local data.
            try {
              await _authService.signOut();
            } catch (_) {
              // Best-effort sign-out of the unused Google session.
            }
            return false;
          case LocalGuestDataResolution.merge:
            _lastMergedGuestItemCount =
                await migrationService.mergeIntoAccount(account.id);
          case LocalGuestDataResolution.discard:
            await migrationService.discardLocalGuestData();
        }
      }

      _user = account;
      _needsReauth = false;
      _session = await _sessionService.saveFromGoogleAccount(
        account,
        hasCalendarAccess: _authService.grantedScopes
            .contains(GoogleAuthService.calendarScope),
      );
      await _hydrateFromDatabase(_session!);
      // Incremental authorization: login only requests identity scopes
      // (openid, email, profile). Sync immediately when the backend is active
      // (does not require Google Tasks OAuth) or the user already granted the
      // tasks scope earlier.
      final hasTasksScope = await _authService.hasSilentAuthorization(
        const [GoogleAuthService.tasksScope],
      );
      if (hasTasksScope || _tasksService.isUsingBackend) {
        await refreshAll();
        unawaited(schedulePeriodicWidgetSync(_widgetConfig.syncIntervalMinutes));
      } else {
        _notify();
      }
      return true;
    } catch (e) {
      if (_isSignInCancelled(e)) {
        return false;
      }
      debugPrint('TasksController.signIn failed: $e');
      _errorMessage = _formatSignInError(e);
      return false;
    } finally {
      _setLoading(false);
    }
  }

  bool _isSignInCancelled(Object error) {
    if (error is GoogleSignInException) {
      return error.code == GoogleSignInExceptionCode.canceled ||
          error.code == GoogleSignInExceptionCode.interrupted;
    }
    if (error is PlatformException) {
      final text = error.toString();
      return error.code == 'sign_in_canceled' ||
          text.contains('ApiException: 12501');
    }
    return false;
  }

  String _formatSignInError(Object error) {
    if (error is GoogleSignInException) {
      return switch (error.code) {
        GoogleSignInExceptionCode.clientConfigurationError ||
        GoogleSignInExceptionCode.providerConfigurationError =>
          'Google Sign-In is misconfigured on this device. Please update the app or try again later.',
        GoogleSignInExceptionCode.uiUnavailable =>
          'Google Sign-In is temporarily unavailable. Please try again.',
        GoogleSignInExceptionCode.userMismatch =>
          'The selected Google account does not match your current session.',
        GoogleSignInExceptionCode.canceled ||
        GoogleSignInExceptionCode.interrupted =>
          'Sign-in was canceled.',
        _ => 'Unable to sign in with Google right now. Please try again.',
      };
    }
    final text = error.toString();
    if (error is PlatformException) {
      if (error.code == 'network_error' || text.contains('ApiException: 7')) {
        return 'Connection failed while signing in to Google. Check your internet connection, VPN/DNS, or emulator network and try again.';
      }
      if (text.contains('ApiException: 10')) {
        return 'Google Sign-In configuration error. Please check your OAuth setup and try again.';
      }
    }
    return 'Unable to sign in with Google right now. Please try again.';
  }

  Future<void> signOut({bool allDevices = false}) async {
    _setLoading(true);
    try {
      final previousUserId = currentUserId;
      final wasGuest = isLocalGuest;
      if (!wasGuest) {
        await _authService.signOut(allDevices: allDevices);
      }
      await _sessionService.clearSession(userId: previousUserId);
      NoteLockService.lockSession();
      _user = null;
      _session = null;
      _needsReauth = false;
      _taskLists = [];
      _tasks = [];
      _allListsTasks = [];
      _showAllLists = false;
      _trashedTasks = [];
      _focusListTasks = [];
      _quietFocusEntries = [];
      _activeListId = null;
      _taskListOrder = const [];
      _taskOrderByListId.clear();
      _lastSyncedAt = null;
      _pendingSyncCount = 0;
      _errorMessage = null;
      await _widgetBridge.clearWidgetOnSignOut(_widgetConfig);
      await _alarmService.cancelAll();
      _scheduledAlarms = const [];
    } finally {
      _setLoading(false);
    }
  }

  // ---------------------------------------------------------------------------
  // Search & Navigation
  // ---------------------------------------------------------------------------

  void setSearchQuery(String query) {
    _searchQuery = query;
    _notify();
  }

  Future<void> selectAllLists() async {
    if (_showAllLists) return;
    _showAllLists = true;
    await _loadAllListsTasksFromCache();
    _notify();

    final userId = currentUserId;
    if (isSignedIn && userId != null) {
      final listIds = _taskLists
          .where((l) => !l.isArchived)
          .map((l) => l.id)
          .toList(growable: false);
      if (listIds.isNotEmpty) {
        unawaited(_cacheOtherTaskLists(userId, listIds, DateTime.now()));
      }
    }
  }

  Future<void> _loadAllListsTasksFromCache() async {
    final userId = currentUserId;
    if (userId == null) {
      _allListsTasks = List<TaskItemModel>.of(_tasks);
      return;
    }
    try {
      final activeLists = _taskLists.where((l) => !l.isArchived).toList();
      final activeListIds = activeLists.map((l) => l.id).toSet();
      final listOrderIndex = <String, int>{
        for (var i = 0; i < activeLists.length; i++) activeLists[i].id: i,
      };
      final all = await _db.getAllTasks(userId);
      final byList = <String, List<TaskItemModel>>{};
      for (final task in all) {
        if (!activeListIds.contains(task.taskListId)) continue;
        byList
            .putIfAbsent(task.taskListId, () => <TaskItemModel>[])
            .add(task);
      }
      final combined = <TaskItemModel>[];
      final sortedIds = byList.keys.toList()
        ..sort(
          (a, b) => (listOrderIndex[a] ?? 999999)
              .compareTo(listOrderIndex[b] ?? 999999),
        );
      for (final listId in sortedIds) {
        final order = _taskOrderByListId[listId] ??
            await _db.getIdOrder(TasksController._taskOrderKey(userId, listId));
        _taskOrderByListId[listId] = order;
        combined.addAll(
          TasksController.applyTaskOrder(byList[listId]!, order),
        );
      }
      _allListsTasks = combined;
    } catch (_) {
      _allListsTasks = List<TaskItemModel>.of(_tasks);
    }
  }

  Future<void> selectTaskList(String listId) async {
    if (!_showAllLists && _activeListId == listId) return;
    _showAllLists = false;
    _activeListId = listId;

    final userId = currentUserId;
    if (userId != null) {
      // Load cached list immediately so tab/list switching feels instant.
      try {
        final order = _taskOrderByListId[listId] ??
            await _db.getIdOrder(TasksController._taskOrderKey(userId, listId));
        _taskOrderByListId[listId] = order;
        _tasks = TasksController.applyTaskOrder(
          await _db.getTasksForList(userId, listId),
          order,
        );
      } catch (_) {
        _tasks = [];
      }
      unawaited(_sessionService.setLastActiveList(userId, listId));
      _session = _session?.copyWith(lastActiveListId: listId);
    }
    _notify();

    await fetchActiveListTasks(silent: _tasks.isNotEmpty);
  }

  // ---------------------------------------------------------------------------
  // Sync & Task Lists CRUD
  // ---------------------------------------------------------------------------

  /// Replays any offline-queued task mutations for the active user.
  Future<OfflineSyncReplayResult> flushPendingMutations({
    bool silent = true,
  }) async {
    final userId = currentUserId;
    if (!isSignedIn || userId == null) {
      return const OfflineSyncReplayResult(replayedCount: 0, remainingCount: 0);
    }
    final service = silent ? _silentTasksService : _tasksService;
    final result = await OfflineSyncQueue.replay(
      db: _db,
      userId: userId,
      tasksService: service,
    );
    _pendingSyncCount = result.remainingCount;
    _notify();
    return result;
  }

  Future<void> refreshAll({bool silent = false}) async {
    if (!isSignedIn) return;
    if (ConnectivityService.instance.isOffline) {
      if (_isSyncing) {
        _isSyncing = false;
        _notify();
      }
      return;
    }
    _isSyncing = true;
    if (!silent) {
      _errorMessage = null;
    }
    _notify();

    try {
      final service = silent ? _silentTasksService : _tasksService;
      final userId = currentUserId;
      if (userId != null) {
        final replayResult = await OfflineSyncQueue.replay(
          db: _db,
          userId: userId,
          tasksService: service,
        );
        _pendingSyncCount = replayResult.remainingCount;
      }
      final fetchedLists = await service.fetchTaskLists();
      if (userId != null && _taskListOrder.isEmpty) {
        _taskListOrder =
            await _db.getIdOrder(TasksController._listOrderKey(userId));
      }
      _taskLists =
          TasksController.applyTaskListOrder(fetchedLists, _taskListOrder);

      final now = DateTime.now();
      if (userId != null) {
        // Await list persistence before writing tasks so ordering is deterministic.
        await _db.replaceTaskLists(userId, _taskLists, syncedAt: now);
      }

      final activeLists = _taskLists.where((l) => !l.isArchived).toList();
      if (activeLists.isEmpty) {
        _activeListId = null;
        _tasks = [];
        _allListsTasks = [];
      } else {
        final stillExists = activeLists.any((l) => l.id == _activeListId);
        if (!stillExists) {
          final preferred =
              _session?.lastActiveListId ?? _widgetConfig.selectedTaskListId;
          _activeListId = activeLists.any((l) => l.id == preferred)
              ? preferred
              : activeLists.first.id;
        }
        final activeId = _activeListId!;
        if (userId != null) {
          unawaited(_sessionService.setLastActiveList(userId, activeId));
          _session = _session?.copyWith(lastActiveListId: activeId);
        }

        final fetchedTasks = await service.fetchTasks(
          activeId,
          showCompleted: true,
        );
        final order = _taskOrderByListId[activeId] ??
            (userId != null
                ? await _db
                    .getIdOrder(TasksController._taskOrderKey(userId, activeId))
                : const <String>[]);
        _taskOrderByListId[activeId] = order;
        _tasks = TasksController.applyTaskOrder(fetchedTasks, order);
        if (userId != null) {
          unawaited(
            _db.replaceTasksForList(
              userId,
              activeId,
              fetchedTasks,
              syncedAt: now,
            ),
          );
          final otherListIds = activeLists
              .map((l) => l.id)
              .where((id) => id != activeId)
              .toList(growable: false);
          if (otherListIds.isNotEmpty) {
            unawaited(_cacheOtherTaskLists(userId, otherListIds, now));
          }
        }
      }
      if (_showAllLists) {
        await _loadAllListsTasksFromCache();
      }
      _lastSyncedAt = now;
      _errorMessage = null;
      _notify();

      unawaited(pushCurrentToWidget());
      unawaited(_syncAlarms());
    } catch (e) {
      final isOfflineError = OfflineSyncQueue.isRetryableNetworkError(e);
      if (!isOfflineError && (!silent || _tasks.isEmpty)) {
        _errorMessage = 'Could not sync with Google Tasks: $e';
      }
    } finally {
      _isSyncing = false;
      _notify();
    }
  }

  Future<void> _cacheOtherTaskLists(
    String userId,
    List<String> listIds,
    DateTime syncedAt,
  ) async {
    for (final listId in listIds) {
      try {
        final fetched = await _silentTasksService.fetchTasks(
          listId,
          showCompleted: true,
        );
        await _db.replaceTasksForList(
          userId,
          listId,
          fetched,
          syncedAt: syncedAt,
        );
      } catch (_) {
        // Best-effort offline cache warming; keep any existing cached rows.
      }
    }
    if (_showAllLists) {
      await _loadAllListsTasksFromCache();
      _notify();
    }
  }

  Future<void> fetchActiveListTasks({bool silent = false}) async {
    final listId = _activeListId;
    if (!isSignedIn || listId == null) return;
    _isSyncing = true;
    if (!silent) {
      _errorMessage = null;
    }
    _notify();

    try {
      final service = silent ? _silentTasksService : _tasksService;
      final fetched = await service.fetchTasks(
        listId,
        showCompleted: true,
      );
      if (_activeListId != listId) return;
      final now = DateTime.now();
      final userId = currentUserId;
      final order = _taskOrderByListId[listId] ??
          (userId != null
              ? await _db
                  .getIdOrder(TasksController._taskOrderKey(userId, listId))
              : const <String>[]);
      _taskOrderByListId[listId] = order;
      _tasks = TasksController.applyTaskOrder(fetched, order);
      _lastSyncedAt = now;
      _errorMessage = null;

      if (userId != null) {
        unawaited(
          _db.replaceTasksForList(userId, listId, fetched, syncedAt: now),
        );
      }

      if (_widgetConfig.selectedTaskListId == null ||
          _widgetConfig.selectedTaskListId == listId) {
        unawaited(pushCurrentToWidget());
      }
      unawaited(_syncAlarms());
    } catch (e) {
      final isOfflineError = OfflineSyncQueue.isRetryableNetworkError(e);
      if (!isOfflineError && (!silent || _tasks.isEmpty)) {
        _errorMessage = 'Failed to load tasks: $e';
      }
    } finally {
      _isSyncing = false;
      _notify();
    }
  }

  Future<void> createTaskList(String title, {String? icon}) async {
    final trimmed = title.trim();
    if (trimmed.isEmpty) return;

    final userId = currentUserId;
    final listId = (isLocalGuest && _taskLists.isEmpty && trimmed == 'My Tasks')
        ? 'local_default'
        : OfflineSyncQueue.newUuidV4();
    final optimisticList = TaskListModel(
      id: listId,
      title: trimmed,
      icon: icon,
      updated: DateTime.now(),
    );

    // 1. Optimistic UI + local state update immediately (no blocking spinner)
    _taskLists = [..._taskLists, optimisticList];
    if (_taskListOrder.isNotEmpty) {
      _taskListOrder = [..._taskListOrder, listId];
    }
    _showAllLists = false;
    _activeListId = listId;
    _tasks = [];
    _errorMessage = null;
    _notify();

    // 2. Persist locally right away
    if (userId != null) {
      await _db.upsertTaskList(userId, optimisticList);
      if (_taskListOrder.isNotEmpty) {
        unawaited(
          _db.setIdOrder(TasksController._listOrderKey(userId), _taskListOrder),
        );
      }
      unawaited(_sessionService.setLastActiveList(userId, listId));
      _session = _session?.copyWith(lastActiveListId: listId);
    }

    unawaited(pushCurrentToWidget());

    // 3. Local guest mode: purely local, no backend sync required
    if (isLocalGuest || !isSignedIn) {
      return;
    }

    // 4. Offline fast-path: queue immediately without waiting for HTTP timeout
    if (ConnectivityService.instance.isOffline) {
      if (userId != null) {
        await _enqueueCreateTaskListMutation(
          userId: userId,
          listId: listId,
          title: trimmed,
          icon: icon,
        );
      }
      return;
    }

    // 5. Background remote sync (tracked so concurrent addTask waits for list)
    final completer = Completer<bool>();
    _inFlightListCreates[listId] = completer.future;
    unawaited(
      _syncCreatedTaskListRemote(
        userId: userId,
        listId: listId,
        title: trimmed,
        icon: icon,
        completer: completer,
      ),
    );
  }

  Future<void> _enqueueCreateTaskListMutation({
    required String userId,
    required String listId,
    required String title,
    String? icon,
  }) async {
    await _db.enqueuePendingMutation(
      userId: userId,
      operation: 'create_list',
      entityId: listId,
      taskListId: listId,
      payload: <String, Object?>{
        'title': title,
        if (icon != null && icon.isNotEmpty) 'icon': icon,
      },
    );
    _pendingSyncCount = await _db.getPendingMutationCount(userId);
    _notify();
  }

  Future<void> _syncCreatedTaskListRemote({
    required String? userId,
    required String listId,
    required String title,
    required String? icon,
    required Completer<bool> completer,
  }) async {
    var syncedRemote = false;
    try {
      final created = await _tasksService.createTaskList(
        title,
        id: listId,
        icon: icon,
        idempotencyKey: OfflineSyncQueue.newUuidV4(),
      );
      syncedRemote = true;
      _taskLists = [
        for (final list in _taskLists) list.id == listId ? created : list,
      ];
      if (_activeListId == listId && created.id != listId) {
        _activeListId = created.id;
      }
      if (_taskListOrder.contains(listId) && created.id != listId) {
        _taskListOrder = [
          for (final id in _taskListOrder) id == listId ? created.id : id,
        ];
      }
      if (userId != null) {
        if (created.id != listId) {
          await _db.replaceLocalTaskListId(userId, listId, created);
        } else {
          await _db.upsertTaskList(userId, created);
        }
        unawaited(_sessionService.setLastActiveList(userId, created.id));
        _session = _session?.copyWith(lastActiveListId: created.id);
      }
      _lastSyncedAt = DateTime.now();
      _notify();
      unawaited(pushCurrentToWidget());
    } catch (e) {
      if (userId != null && OfflineSyncQueue.isRetryableNetworkError(e)) {
        await _enqueueCreateTaskListMutation(
          userId: userId,
          listId: listId,
          title: title,
          icon: icon,
        );
      } else {
        // Permanent failure: remove only this optimistic list
        _taskLists = _taskLists.where((l) => l.id != listId).toList();
        _taskListOrder = _taskListOrder.where((id) => id != listId).toList();
        if (_activeListId == listId) {
          final remaining = _taskLists.where((l) => !l.isArchived).toList();
          _activeListId = remaining.isNotEmpty ? remaining.first.id : null;
          if (_activeListId != null && userId != null) {
            _tasks = await _db.getTasksForList(userId, _activeListId!);
          } else {
            _tasks = [];
          }
        }
        if (userId != null) {
          await _db.deleteTaskListById(userId, listId);
        }
        _errorMessage = 'Failed to create list: $e';
        _notify();
        unawaited(pushCurrentToWidget());
      }
    } finally {
      _inFlightListCreates.remove(listId);
      if (!completer.isCompleted) {
        completer.complete(syncedRemote);
      }
    }
  }

  /// Applies a realtime `tasks.updated` WebSocket event incrementally when the
  /// payload contains a concrete entity delta, avoiding full `refreshAll()`
  /// round-trips (including echo storms after local creates/updates).
  ///
  /// Falls back to a debounced `refreshAll(silent: true)` for bulk sync events
  /// such as Google Tasks pulls or workspace restores.
  Future<void> applyRealtimeTaskEvent(Map<String, Object?> data) async {
    if (!isSignedIn || isLocalGuest) return;
    final action = data['action'] as String?;
    final userId = currentUserId;

    if (action == 'list_created' || action == 'list_updated') {
      final rawList = data['list'];
      if (rawList is Map) {
        final incoming = BackendWorkspaceClient.parseTaskList(rawList);
        final exists = _taskLists.any((l) => l.id == incoming.id);
        final updatedLists = exists
            ? [
                for (final l in _taskLists)
                  l.id == incoming.id ? incoming : l,
              ]
            : [..._taskLists, incoming];
        _taskLists =
            TasksController.applyTaskListOrder(updatedLists, _taskListOrder);
        if (userId != null) {
          unawaited(_db.upsertTaskList(userId, incoming));
        }
        if (_activeListId == incoming.id && incoming.isArchived) {
          final remaining = _taskLists.where((l) => !l.isArchived).toList();
          _activeListId = remaining.isNotEmpty ? remaining.first.id : null;
          if (_activeListId != null && userId != null) {
            _tasks = await _db.getTasksForList(userId, _activeListId!);
          } else {
            _tasks = [];
          }
        }
        _lastSyncedAt = DateTime.now();
        _notify();
        unawaited(pushCurrentToWidget());
        return;
      }
    }

    if (action == 'list_deleted') {
      final listId = data['taskListId'] as String?;
      if (listId != null && listId.isNotEmpty) {
        _taskLists = _taskLists.where((l) => l.id != listId).toList();
        _taskListOrder = _taskListOrder.where((id) => id != listId).toList();
        if (userId != null) {
          unawaited(_db.deleteTaskListById(userId, listId));
        }
        if (_activeListId == listId) {
          final remaining = _taskLists.where((l) => !l.isArchived).toList();
          _activeListId = remaining.isNotEmpty ? remaining.first.id : null;
          if (_activeListId != null && userId != null) {
            _tasks = await _db.getTasksForList(userId, _activeListId!);
          } else {
            _tasks = [];
          }
        }
        if (_showAllLists) {
          _allListsTasks =
              _allListsTasks.where((t) => t.taskListId != listId).toList();
        }
        _lastSyncedAt = DateTime.now();
        _notify();
        unawaited(pushCurrentToWidget());
        return;
      }
    }

    if (action == 'created' || action == 'updated') {
      final rawTask = data['task'];
      if (rawTask is Map) {
        final incoming = BackendWorkspaceClient.parseTask(rawTask);
        final existing = _findTaskInList(_tasks, incoming.id) ??
            _findTaskInList(_allListsTasks, incoming.id);
        final merged = existing != null && incoming.subtasks.isEmpty
            ? incoming.copyWith(subtasks: existing.subtasks)
            : incoming;
        if (userId != null) {
          unawaited(_db.upsertTask(userId, merged));
        }
        if (existing != null) {
          _replaceTaskInMemory(merged);
        } else {
          _insertTaskInMemory(merged);
        }
        _lastSyncedAt = DateTime.now();
        _notify();
        unawaited(pushCurrentToWidget());
        unawaited(_syncAlarms());
        return;
      }
    }

    if (action == 'deleted') {
      final taskId = data['taskId'] as String?;
      if (taskId != null && taskId.isNotEmpty) {
        final existing = _findTaskInList(_tasks, taskId) ??
            _findTaskInList(_allListsTasks, taskId);
        if (existing != null) {
          _removeTaskFromMemory(existing);
        }
        if (userId != null) {
          unawaited(_db.deleteTaskById(userId, taskId));
        }
        _lastSyncedAt = DateTime.now();
        _notify();
        unawaited(pushCurrentToWidget());
        unawaited(_syncAlarms());
        return;
      }
    }

    // Bulk sync (e.g. Google Tasks pull, backup restore) or unrecognized delta:
    // coalesce rapid bursts into a single silent refreshAll().
    _scheduleDebouncedRefreshAll();
  }

  void _scheduleDebouncedRefreshAll({
    Duration delay = const Duration(milliseconds: 500),
  }) {
    _realtimeRefreshDebounce?.cancel();
    _realtimeRefreshDebounce = Timer(delay, () {
      unawaited(refreshAll(silent: true));
    });
  }

  Future<void> renameTaskList(
    String listId,
    String newTitle, {
    String? icon,
  }) async {
    final trimmed = newTitle.trim();
    if (trimmed.isEmpty) return;
    final userId = currentUserId;
    try {
      final updated = await _tasksService.renameTaskList(
        listId,
        trimmed,
        icon: icon,
      );
      _taskLists = [
        for (final list in _taskLists) list.id == listId ? updated : list,
      ];
      if (userId != null) {
        unawaited(_db.upsertTaskList(userId, updated));
      }
      _notify();
      unawaited(pushCurrentToWidget());
    } catch (e) {
      if (userId != null && OfflineSyncQueue.isRetryableNetworkError(e)) {
        final existing = _taskLists.where((l) => l.id == listId).firstOrNull;
        final updated = TaskListModel(
          id: listId,
          title: trimmed,
          updated: DateTime.now(),
          isArchived: existing?.isArchived ?? false,
          icon: icon ?? existing?.icon,
        );
        _taskLists = [
          for (final list in _taskLists) list.id == listId ? updated : list,
        ];
        await _db.upsertTaskList(userId, updated);
        await _db.enqueuePendingMutation(
          userId: userId,
          operation: 'rename_list',
          entityId: listId,
          taskListId: listId,
          payload: <String, Object?>{
            'title': trimmed,
            if (icon != null) 'icon': icon,
            if (existing != null) 'previousTitle': existing.title,
          },
        );
        _pendingSyncCount = await _db.getPendingMutationCount(userId);
        _notify();
        unawaited(pushCurrentToWidget());
      } else {
        _errorMessage = 'Failed to rename list: $e';
        _notify();
      }
    }
  }

  Future<void> setTaskListArchived(String listId, bool isArchived) async {
    final existing = _taskLists.where((l) => l.id == listId).firstOrNull;
    if (existing == null || existing.isArchived == isArchived) return;

    final userId = currentUserId;
    final previousLists = _taskLists;
    final optimistic = existing.copyWith(
      isArchived: isArchived,
      updated: DateTime.now(),
    );

    Future<void> finalizeLocalArchiveState(TaskListModel updated) async {
      _taskLists = [
        for (final list in _taskLists) list.id == listId ? updated : list,
      ];
      if (userId != null) {
        await _db.upsertTaskList(userId, updated);
      }

      if (isArchived) {
        if (_widgetConfig.selectedTaskListId == listId) {
          _widgetConfig = _widgetConfig.copyWith(clearSelectedTaskList: true);
          await _widgetBridge.saveConfig(_widgetConfig);
        }
        if (_widgetConfig.focusTaskListId == listId) {
          _widgetConfig = _widgetConfig.copyWith(
            clearFocusTaskList: true,
            clearFocusTaskId: true,
          );
          _focusListTasks = [];
          await _widgetBridge.saveConfig(_widgetConfig);
        }
        if (_widgetConfig.quietFocusCategoryId == listId) {
          _widgetConfig = _widgetConfig.copyWith(clearQuietFocusCategory: true);
          _quietFocusEntries = [];
          await _widgetBridge.saveConfig(_widgetConfig);
        }
        if (_showAllLists || _allListsTasks.isNotEmpty) {
          _allListsTasks =
              _allListsTasks.where((t) => t.taskListId != listId).toList();
        }
        if (_activeListId == listId) {
          final remainingActive =
              _taskLists.where((l) => !l.isArchived).toList();
          if (remainingActive.isNotEmpty) {
            _activeListId = remainingActive.first.id;
            if (userId != null) {
              _tasks = await _db.getTasksForList(userId, _activeListId!);
              unawaited(
                _sessionService.setLastActiveList(userId, _activeListId!),
              );
              _session = _session?.copyWith(lastActiveListId: _activeListId);
            }
            _notify();
            unawaited(fetchActiveListTasks(silent: _tasks.isNotEmpty));
          } else {
            _activeListId = null;
            _tasks = [];
            _notify();
            unawaited(pushCurrentToWidget());
          }
          return;
        }
      } else if (_activeListId == null) {
        _activeListId = listId;
        if (userId != null) {
          _tasks = await _db.getTasksForList(userId, listId);
          unawaited(_sessionService.setLastActiveList(userId, listId));
          _session = _session?.copyWith(lastActiveListId: listId);
        }
        _notify();
        unawaited(fetchActiveListTasks(silent: _tasks.isNotEmpty));
        return;
      }

      _notify();
      unawaited(pushCurrentToWidget());
    }

    if (isLocalGuest) {
      await finalizeLocalArchiveState(optimistic);
      return;
    }

    _taskLists = [
      for (final list in _taskLists) list.id == listId ? optimistic : list,
    ];
    _notify();

    try {
      final updated = await _tasksService.setTaskListArchived(
        listId,
        isArchived,
      );
      await finalizeLocalArchiveState(updated);
    } catch (e) {
      if (userId != null && OfflineSyncQueue.isRetryableNetworkError(e)) {
        await _db.enqueuePendingMutation(
          userId: userId,
          operation: 'archive_list',
          entityId: listId,
          taskListId: listId,
          payload: <String, Object?>{'isArchived': isArchived},
        );
        _pendingSyncCount = await _db.getPendingMutationCount(userId);
        await finalizeLocalArchiveState(optimistic);
      } else {
        _taskLists = previousLists;
        _errorMessage = isArchived
            ? 'Failed to archive list: $e'
            : 'Failed to restore list: $e';
        _notify();
      }
    }
  }

  Future<void> reorderTaskLists(
    int oldIndex,
    int newIndex, {
    bool adjustNewIndex = true,
  }) async {
    final activeLists = _taskLists.where((l) => !l.isArchived).toList();
    final archivedLists = _taskLists.where((l) => l.isArchived).toList();
    if (oldIndex < 0 || oldIndex >= activeLists.length) return;
    if (adjustNewIndex && newIndex > oldIndex) {
      newIndex -= 1;
    }
    if (newIndex < 0 || newIndex >= activeLists.length || oldIndex == newIndex) {
      return;
    }

    final reorderedActive = List<TaskListModel>.of(activeLists);
    final moved = reorderedActive.removeAt(oldIndex);
    reorderedActive.insert(newIndex, moved);
    _taskLists = [...reorderedActive, ...archivedLists];
    _taskListOrder = _taskLists.map((l) => l.id).toList();
    _notify();

    final userId = currentUserId;
    if (userId != null) {
      unawaited(
        _db.setIdOrder(TasksController._listOrderKey(userId), _taskListOrder),
      );
      unawaited(_db.replaceTaskLists(userId, _taskLists));
    }
  }

  Future<void> reorderPendingTasks(
    int oldIndex,
    int newIndex, {
    bool adjustNewIndex = true,
  }) async {
    final listId = _activeListId;
    if (listId == null) return;
    final pending = _tasks.where((t) => !t.isCompleted).toList();
    if (oldIndex < 0 || oldIndex >= pending.length) return;
    if (adjustNewIndex && newIndex > oldIndex) {
      newIndex -= 1;
    }
    if (newIndex < 0 || newIndex >= pending.length || oldIndex == newIndex) {
      return;
    }

    final completed = _tasks.where((t) => t.isCompleted).toList();
    final moved = pending.removeAt(oldIndex);
    pending.insert(newIndex, moved);

    final previousId = newIndex > 0 ? pending[newIndex - 1].id : null;
    final newOrderIds = pending.map((t) => t.id).toList();

    _taskOrderByListId[listId] = newOrderIds;
    _tasks = [...pending, ...completed];
    _notify();

    final userId = currentUserId;
    if (userId != null) {
      unawaited(
        _db.setIdOrder(
          TasksController._taskOrderKey(userId, listId),
          newOrderIds,
        ),
      );
    }

    unawaited(pushCurrentToWidget());

    if (isSignedIn) {
      unawaited(
        _silentTasksService
            .moveTask(
              taskListId: listId,
              taskId: moved.id,
              previousTaskId: previousId,
            )
            .catchError((_) => moved),
      );
    }
  }

  Future<void> deleteTaskList(String listId) async {
    final target = _taskLists.where((l) => l.id == listId).firstOrNull;
    final activeCount = _taskLists.where((l) => !l.isArchived).length;
    if (target != null && !target.isArchived && activeCount <= 1) {
      _errorMessage = 'At least one task list must remain.';
      _notify();
      return;
    }
    final userId = currentUserId;

    Future<void> finalizeLocalDelete() async {
      _taskLists = _taskLists.where((l) => l.id != listId).toList();
      _taskListOrder = _taskListOrder.where((id) => id != listId).toList();
      _taskOrderByListId.remove(listId);
      if (userId != null) {
        await _db.deleteTaskListById(userId, listId);
        unawaited(
          _db.setIdOrder(TasksController._listOrderKey(userId), _taskListOrder),
        );
        unawaited(
          _db.deleteSyncMetaKey(TasksController._taskOrderKey(userId, listId)),
        );
      }
      if (_widgetConfig.selectedTaskListId == listId) {
        _widgetConfig = _widgetConfig.copyWith(clearSelectedTaskList: true);
        await _widgetBridge.saveConfig(_widgetConfig);
      }
      if (_widgetConfig.focusTaskListId == listId) {
        _widgetConfig = _widgetConfig.copyWith(
          clearFocusTaskList: true,
          clearFocusTaskId: true,
        );
        _focusListTasks = [];
        await _widgetBridge.saveConfig(_widgetConfig);
      }
      if (_widgetConfig.quietFocusCategoryId == listId) {
        _widgetConfig = _widgetConfig.copyWith(clearQuietFocusCategory: true);
        _quietFocusEntries = [];
        await _widgetBridge.saveConfig(_widgetConfig);
      }
      if (_showAllLists || _allListsTasks.isNotEmpty) {
        _allListsTasks =
            _allListsTasks.where((t) => t.taskListId != listId).toList();
      }
      if (_activeListId == listId) {
        final remainingActive = _taskLists.where((l) => !l.isArchived).toList();
        if (remainingActive.isNotEmpty) {
          _activeListId = remainingActive.first.id;
          if (userId != null) {
            _tasks = await _db.getTasksForList(userId, _activeListId!);
            unawaited(
              _sessionService.setLastActiveList(userId, _activeListId!),
            );
          }
          _notify();
          unawaited(fetchActiveListTasks(silent: _tasks.isNotEmpty));
        } else {
          _activeListId = null;
          _tasks = [];
          _notify();
          unawaited(pushCurrentToWidget());
        }
      } else {
        _notify();
        unawaited(pushCurrentToWidget());
      }
    }

    try {
      await _tasksService.deleteTaskList(listId);
      await finalizeLocalDelete();
    } catch (e) {
      if (userId != null && OfflineSyncQueue.isRetryableNetworkError(e)) {
        final isUnsyncedCreate = OfflineSyncQueue.isLocalId(listId) ||
            await _db.hasPendingCreateMutation(userId, listId);
        if (isUnsyncedCreate) {
          await _db.clearPendingMutationsForTaskList(userId, listId);
        } else {
          await _db.enqueuePendingMutation(
            userId: userId,
            operation: 'delete_list',
            entityId: listId,
            taskListId: listId,
            payload: const <String, Object?>{},
          );
        }
        _pendingSyncCount = await _db.getPendingMutationCount(userId);
        await finalizeLocalDelete();
      } else {
        _errorMessage = 'Failed to delete list: $e';
        _notify();
      }
    }
  }
}
