// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'hihuu';

  @override
  String get settingsTitle => 'Settings';

  @override
  String get settingsAppearanceSection => 'APPEARANCE';

  @override
  String get languageTitle => 'Language';

  @override
  String get languagePickerTitle => 'Choose language';

  @override
  String get languageSystem => 'System default';

  @override
  String get languageEnglish => 'English';

  @override
  String get languageIndonesian => 'Bahasa Indonesia';

  @override
  String get commonCancel => 'Cancel';

  @override
  String get commonSave => 'Save';

  @override
  String get commonDelete => 'Delete';

  @override
  String get commonClose => 'Close';

  @override
  String get commonOk => 'OK';

  @override
  String get commonCreate => 'Create';

  @override
  String get commonDone => 'Done';

  @override
  String get commonUndo => 'Undo';

  @override
  String get commonDismiss => 'Dismiss';

  @override
  String get commonSearch => 'Search';

  @override
  String get commonToday => 'Today';

  @override
  String get commonTomorrow => 'Tomorrow';

  @override
  String get commonYesterday => 'Yesterday';

  @override
  String get navTodo => 'Todo';

  @override
  String get navCalendar => 'Calendar';

  @override
  String get navFocus => 'Focus';

  @override
  String get navNotes => 'Notes';

  @override
  String get navSettings => 'Settings';

  @override
  String get syncSyncing => 'Syncing...';

  @override
  String syncPending(int count) {
    return '$count pending sync';
  }

  @override
  String get syncOffline => 'Offline';

  @override
  String get syncError => 'Sync error';

  @override
  String syncSyncedAt(String time) {
    return 'Synced $time';
  }

  @override
  String get syncLocal => 'Local';

  @override
  String get offlineBannerLocal => 'Offline · Local data';

  @override
  String offlineBannerPending(int count) {
    return 'Offline · $count pending sync';
  }

  @override
  String get offlineShowingLocal => 'You\'re offline — showing local data';

  @override
  String get homeTasksFallback => 'Tasks';

  @override
  String get homeSearchTasksHint => 'Search tasks...';

  @override
  String get homeSmartViewsTooltip => 'Smart views';

  @override
  String get homeCloseSearchTooltip => 'Close search';

  @override
  String get homeSyncNowTooltip => 'Sync now';

  @override
  String get homeNewList => 'New list';

  @override
  String get homeRenameList => 'Rename list';

  @override
  String get homeReorderLists => 'Reorder lists';

  @override
  String get homeDeleteList => 'Delete list';

  @override
  String get homeArchiveList => 'Archive list';

  @override
  String get homeUnarchiveList => 'Restore list';

  @override
  String homeArchivedListToast(String listTitle) {
    return 'Archived \"$listTitle\"';
  }

  @override
  String homeRestoredListToast(String listTitle) {
    return 'Restored \"$listTitle\"';
  }

  @override
  String get homeManageListsTooltip => 'Manage task lists';

  @override
  String get homeTaskListsDrawerTitle => 'Task lists';

  @override
  String get homeActiveListsTab => 'Active';

  @override
  String get homeArchivedListsTab => 'Archived';

  @override
  String get homeEmptyActiveListsTitle => 'No active task lists';

  @override
  String get homeEmptyActiveListsSubtitle =>
      'Create a new list or restore one from archive to organize your tasks.';

  @override
  String get homeEmptyArchivedListsTitle => 'No archived lists';

  @override
  String get homeEmptyArchivedListsSubtitle =>
      'Lists you archive will be stored safely here.';

  @override
  String get homeCreateListCta => 'Create list';

  @override
  String get homeDeleteListTitle => 'Delete list?';

  @override
  String homeDeleteListMessage(String listTitle) {
    return 'Tasks inside \"$listTitle\" will be permanently removed.';
  }

  @override
  String get homeListHint => 'Work, Personal, Errands';

  @override
  String homeMovedToList(String listTitle) {
    return 'Moved to \"$listTitle\"';
  }

  @override
  String homeSkippedDate(String date) {
    return 'Skipped $date';
  }

  @override
  String get homeStoppedRepeating => 'Stopped repeating from this date';

  @override
  String get homeCompletedSection => 'Completed';

  @override
  String get homeUpcomingSection => 'UPCOMING';

  @override
  String get homeEmptySearchTitle => 'No matching tasks';

  @override
  String get homeEmptySearchSubtitle => 'Try a different keyword.';

  @override
  String get homeEmptyTasksTitle => 'Nothing left to do';

  @override
  String get homeEmptyTasksSubtitle =>
      'Capture a task below to keep it on your widget.';

  @override
  String homeDoneNext(String date) {
    return 'Done · Next: $date';
  }

  @override
  String homeDeletedTask(String title) {
    return 'Deleted \"$title\"';
  }

  @override
  String get homeStarredChip => 'Starred';

  @override
  String get homeQuickAddHint => 'Add task (tomorrow 14:00 !p1 #work)';

  @override
  String get homeAddWithDetailsTooltip => 'Add with details';

  @override
  String get homeAddTaskTooltip => 'Add task';

  @override
  String get searchHint => 'Search tasks, notes, or events...';

  @override
  String get searchClearTooltip => 'Clear search';

  @override
  String get searchFilterToday => 'Today';

  @override
  String get searchFilterStarred => 'Starred';

  @override
  String get searchFilterAll => 'All Tasks';

  @override
  String get searchFilterNotes => 'Notes';

  @override
  String get searchEmptyView => 'No items in this view yet.';

  @override
  String searchEmptyQuery(String query) {
    return 'No results for \"$query\".';
  }

  @override
  String get searchSectionTasks => 'TASKS';

  @override
  String get searchSectionNotes => 'NOTES';

  @override
  String get searchSectionCalendar => 'CALENDAR';

  @override
  String get searchListFallback => 'List';

  @override
  String get commonRefresh => 'Refresh';

  @override
  String get commonRetry => 'Try again';

  @override
  String get commonUnlock => 'Unlock';

  @override
  String get settingsGoogleAccount => 'Google Account';

  @override
  String get settingsNotSignedIn => 'Not signed in';

  @override
  String get settingsConnected => 'Connected';

  @override
  String get settingsPermissionNeeded => 'Permission needed';

  @override
  String settingsCalendarCount(int count) {
    return '$count calendar';
  }

  @override
  String settingsCalendarsCount(int count) {
    return '$count calendars';
  }

  @override
  String get settingsThemeModeSystem => 'System';

  @override
  String get settingsThemeModeLight => 'Light';

  @override
  String get settingsThemeModeDark => 'Dark';

  @override
  String get settingsThemeTitle => 'Theme';

  @override
  String get settingsThemeCustomColors => 'Custom colors';

  @override
  String get settingsAppIconTitle => 'App icon';

  @override
  String get settingsAppIconSubtitle => 'Choose from 9 dino icon variations';

  @override
  String get settingsWidgetTitle => 'Widget';

  @override
  String get settingsWidgetSubtitle =>
      'Customize home screen widget look and size';

  @override
  String get settingsConnectedServicesSection => 'CONNECTED SERVICES';

  @override
  String get settingsSessionExpired =>
      'Google session expired. Reconnect to resume sync.';

  @override
  String get settingsReconnect => 'Reconnect';

  @override
  String get settingsConnect => 'Connect';

  @override
  String get settingsSyncTasksTooltip => 'Sync tasks';

  @override
  String get settingsSyncCalendarTooltip => 'Sync calendar';

  @override
  String get settingsActiveDevicesTitle => 'Active devices';

  @override
  String get settingsActiveDevicesSubtitle =>
      'Manage & revoke sessions on other devices';

  @override
  String get settingsRemindersSection => 'REMINDERS & ALARMS';

  @override
  String get settingsAlarmsTitle => 'Alarms & reminders';

  @override
  String settingsAlarmsOnCount(int count) {
    return 'On · $count upcoming';
  }

  @override
  String get settingsAlarmsOff => 'Off';

  @override
  String get settingsSyncSection => 'SYNC & PREFERENCES';

  @override
  String get settingsBackgroundSyncTitle => 'Background widget sync';

  @override
  String settingsEveryMinutes(int minutes) {
    return 'Every $minutes min';
  }

  @override
  String get settingsTaskListsTitle => 'Task lists';

  @override
  String get settingsSyncedCalendarsTitle => 'Synced calendars';

  @override
  String get settingsOfflineQueueTitle => 'Offline sync queue';

  @override
  String settingsPendingChanges(int count) {
    return '$count changes';
  }

  @override
  String get settingsDataBackupSection => 'DATA & BACKUP';

  @override
  String get settingsExportBackupTitle => 'Export backup (JSON)';

  @override
  String get settingsExportBackupSubtitle =>
      'Copy notes & focus sessions backup';

  @override
  String get settingsExportBackupCopied => 'Backup JSON copied to clipboard.';

  @override
  String get settingsImportBackupTitle => 'Import backup (JSON)';

  @override
  String get settingsImportBackupSubtitle => 'Restore from JSON text';

  @override
  String get settingsImportDialogTitle => 'Import Backup JSON';

  @override
  String get settingsImportDialogHint => 'Paste backup JSON here...';

  @override
  String get settingsImportAction => 'Import';

  @override
  String settingsImportSuccess(int notes, int sessions) {
    return 'Imported $notes notes & $sessions focus sessions.';
  }

  @override
  String settingsImportFailed(String error) {
    return 'Failed to import backup: $error';
  }

  @override
  String get settingsViewOnboardingTitle => 'View Onboarding';

  @override
  String get settingsViewOnboardingSubtitle => 'Quick guide to app features';

  @override
  String get settingsSignOut => 'Sign out';

  @override
  String get settingsSignOutTitle => 'Sign out?';

  @override
  String get settingsSignOutMessage =>
      'Your Google Tasks and Calendar data will stop syncing until you sign in again.';

  @override
  String get noteLockTitle => 'Notes PIN Lock';

  @override
  String get noteLockChecking => 'Checking status...';

  @override
  String get noteLockActiveBio => 'On · PIN & Biometrics';

  @override
  String get noteLockActivePin => 'On · Personal notes protected by PIN';

  @override
  String get noteLockInactive => 'Off · Lock personal notes with a PIN';

  @override
  String get noteLockDisabledMsg => 'Notes PIN Lock disabled.';

  @override
  String get noteLockEnabledMsg => 'Notes PIN Lock enabled.';

  @override
  String get noteLockBioTitle => 'Unlock with Biometrics';

  @override
  String get noteLockBioSubtitle =>
      'Fingerprint / face (PIN stays as fallback)';

  @override
  String get noteLockBioReason => 'Verify biometrics to enable this feature';

  @override
  String get noteLockBioFailed => 'Biometric verification canceled or failed.';

  @override
  String get noteLockBioEnabled => 'Unlock Notes with biometrics enabled.';

  @override
  String get noteLockBioDisabled => 'Unlock Notes with biometrics disabled.';

  @override
  String get cloudBackupTitle => 'Cloud Backup';

  @override
  String get cloudBackupNotConfigured => 'Cloud backend is not configured';

  @override
  String get cloudBackupChecking => 'Checking cloud backup...';

  @override
  String cloudBackupLastMeta(String time, int notes, String size) {
    return 'Last: $time · $notes notes · $size';
  }

  @override
  String get cloudBackupEmpty => 'No encrypted backup in cloud yet';

  @override
  String get cloudBackupRefreshTooltip => 'Refresh backup status';

  @override
  String get cloudBackupActionBackup => 'Backup';

  @override
  String get cloudBackupActionRestore => 'Restore';

  @override
  String cloudBackupUploadSuccess(int notes, String size) {
    return 'Encrypted backup saved to cloud ($notes notes, $size).';
  }

  @override
  String cloudBackupUploadFailed(String error) {
    return 'Failed to upload cloud backup: $error';
  }

  @override
  String get cloudBackupRestoreTitle => 'Restore from cloud?';

  @override
  String get cloudBackupRestoreMessage =>
      'Notes and focus sessions from your cloud backup will be merged into this device.';

  @override
  String cloudBackupRestoreSuccess(int notes, int sessions) {
    return 'Restored $notes notes & $sessions focus sessions.';
  }

  @override
  String cloudBackupRestoreFailed(String error) {
    return 'Failed to restore cloud backup: $error';
  }

  @override
  String get cloudBackupDeleteTitle => 'Delete cloud backup?';

  @override
  String get cloudBackupDeleteMessage =>
      'Your backup copy in the cloud will be permanently deleted. Local data remains safe.';

  @override
  String get cloudBackupDeleteSuccess => 'Cloud backup deleted.';

  @override
  String cloudBackupDeleteFailed(String error) {
    return 'Failed to delete cloud backup: $error';
  }

  @override
  String get pinSetTitle => 'Set Notes PIN';

  @override
  String get pinNewHint => 'At least 4 digits';

  @override
  String get pinNewLabel => 'New PIN';

  @override
  String get pinConfirmHint => 'Repeat PIN';

  @override
  String get pinConfirmLabel => 'Confirm PIN';

  @override
  String get pinMinDigitsError => 'PIN must be at least 4 digits.';

  @override
  String get pinMismatchError => 'PIN confirmation does not match.';

  @override
  String get pinVerifyTitle => 'Enter Notes PIN';

  @override
  String get pinEnterHint => 'Enter PIN';

  @override
  String pinLockedOutError(int seconds) {
    return 'Too many attempts. Try again in $seconds seconds.';
  }

  @override
  String pinWrongRemainingError(int remaining) {
    return 'Wrong PIN. Attempts remaining: $remaining.';
  }

  @override
  String get pinWrongError => 'Wrong PIN. Try again.';

  @override
  String get pinUseBiometricsTooltip => 'Use biometrics';

  @override
  String get onboardingSkip => 'Skip';

  @override
  String get onboardingStart => 'Get Started';

  @override
  String get onboardingNext => 'Next';

  @override
  String get onboardingSlide1Title => 'Todo & Calendar';

  @override
  String get onboardingSlide1Desc =>
      'Plan tasks, subtasks, and priorities right beside your calendar schedule, with interactive home screen widgets.';

  @override
  String get onboardingSlide2Title => 'Notes, Checklist & Links';

  @override
  String get onboardingSlide2Desc =>
      'Capture ideas with checklists, rich text formatting, and link notes directly to related tasks.';

  @override
  String get onboardingSlide3Title => 'Focus & Productivity Streak';

  @override
  String get onboardingSlide3Desc =>
      'Run a Pomodoro timer for any task, track daily focus minutes, and keep your productivity streak alive.';

  @override
  String get sessionsTitle => 'Active Devices';

  @override
  String sessionsLoadFailed(String error) {
    return 'Failed to load devices: $error';
  }

  @override
  String get sessionsRevokeTitle => 'Revoke device session?';

  @override
  String sessionsRevokeMessage(String label) {
    return 'Device \"$label\" will be signed out and will need to sign in again.';
  }

  @override
  String get sessionsRevokeAction => 'Revoke';

  @override
  String sessionsRevokedMsg(String label) {
    return 'Session \"$label\" revoked.';
  }

  @override
  String sessionsRevokeFailed(String error) {
    return 'Failed to revoke session: $error';
  }

  @override
  String get sessionsSignOutAllTitle => 'Sign out from all devices?';

  @override
  String get sessionsSignOutAllMessage =>
      'All active sessions (including this device) will be revoked and you will need to sign in again.';

  @override
  String get sessionsSignOutAllAction => 'Sign Out All';

  @override
  String get sessionsSignOutAllButton => 'Sign out from all devices';

  @override
  String get sessionsEmpty => 'No active sessions found.';

  @override
  String sessionsLastActive(String time) {
    return 'Last active $time';
  }

  @override
  String get sessionsThisDevice => 'This device';

  @override
  String get notesEmptyTrashTitle => 'Empty Trash?';

  @override
  String notesEmptyTrashMessage(int count) {
    return 'All $count trashed note(s) will be permanently deleted.';
  }

  @override
  String get notesEmptyTrashAction => 'Empty';

  @override
  String get notesUnpin => 'Unpin';

  @override
  String get notesPinToTop => 'Pin to top';

  @override
  String get notesCopyText => 'Copy note';

  @override
  String get notesCopyAsTitle => 'Copy note as...';

  @override
  String get notesCopyMarkdownTitle => 'Markdown';

  @override
  String get notesCopyMarkdownSubtitle =>
      'Keeps # headings, **bold**, *italic*, and - [ ] checklists';

  @override
  String get notesCopyPlainTextTitle => 'Plain text';

  @override
  String get notesCopyPlainTextSubtitle =>
      'Clean text without Markdown symbols';

  @override
  String get notesCopiedMarkdown => 'Note copied as Markdown';

  @override
  String get notesCopiedPlainText => 'Note copied as plain text';

  @override
  String get notesCopiedClipboard => 'Note copied to clipboard';

  @override
  String get notesExportGoogleDocs => 'Export to Google Docs';

  @override
  String get notesExportingGoogleDocs => 'Exporting to Google Docs...';

  @override
  String notesExportedGoogleDocs(String name) {
    return 'Exported \"$name\" to Google Docs';
  }

  @override
  String get notesCopyLink => 'Copy link';

  @override
  String get notesDuplicate => 'Duplicate';

  @override
  String get notesUnarchive => 'Unarchive';

  @override
  String get notesArchive => 'Archive';

  @override
  String get notesArchived => 'Note archived';

  @override
  String get notesRestored => 'Note restored';

  @override
  String get notesMoveToTrash => 'Move to Trash';

  @override
  String get notesMovedToTrash => 'Moved to Trash';

  @override
  String get notesRestore => 'Restore note';

  @override
  String get notesDeleteForever => 'Delete forever';

  @override
  String get notesNewTextNote => 'New text note';

  @override
  String get notesNewChecklist => 'New checklist';

  @override
  String get notesLockedTitle => 'Notes Locked';

  @override
  String get notesLockedSubtitle =>
      'Enter your PIN to view your private notes.';

  @override
  String get notesUnlockButton => 'Unlock Notes';

  @override
  String get notesUnlockWithPinButton => 'Unlock with PIN';

  @override
  String get notesLockTooltip => 'Lock Notes';

  @override
  String get notesSearchHint => 'Search notes, tags, items...';

  @override
  String get notesSearchTooltip => 'Search notes';

  @override
  String get notesListViewTooltip => 'List view';

  @override
  String get notesGridViewTooltip => 'Grid view';

  @override
  String get notesSortTooltip => 'Sort notes';

  @override
  String notesTrashBanner(int count) {
    return '$count item(s) in Trash';
  }

  @override
  String get notesPinnedSection => 'PINNED';

  @override
  String get notesOthersSection => 'OTHERS';

  @override
  String get notesFabTooltip => 'New note (long-press for checklist)';

  @override
  String get notesEmptyMatchTitle => 'No matching notes';

  @override
  String get notesEmptyMatchSubtitle =>
      'Try a different keyword or clear your active filters.';

  @override
  String get notesEmptyAllTitle => 'No notes yet';

  @override
  String get notesEmptyAllSubtitle =>
      'Capture quick thoughts, meeting summaries, or checklists offline.';

  @override
  String get notesEmptyPinnedTitle => 'No pinned notes';

  @override
  String get notesEmptyPinnedSubtitle =>
      'Pin important notes to keep them right at the top.';

  @override
  String get notesEmptyChecklistTitle => 'No checklists yet';

  @override
  String get notesEmptyChecklistSubtitle =>
      'Add checklist items inside any note to track steps.';

  @override
  String get notesEmptyArchiveTitle => 'Archive is empty';

  @override
  String get notesEmptyArchiveSubtitle =>
      'Archived notes stay out of your way until you need them.';

  @override
  String get notesEmptyTrashStateTitle => 'Trash is empty';

  @override
  String get notesEmptyTrashStateSubtitle =>
      'Notes you delete appear here so you can restore them anytime.';

  @override
  String get notesClearFilters => 'Clear filters';

  @override
  String get notesCreateNote => 'Create note';

  @override
  String get noteEditorAddTagTitle => 'Add tag';

  @override
  String get noteEditorTagHint => 'work, ideas, reading';

  @override
  String get noteEditorAddAction => 'Add';

  @override
  String get noteEditorOpenListFirst =>
      'Open a task list first to create a task.';

  @override
  String get noteEditorAddedToTodo => 'Added to your Todo list';

  @override
  String get noteEditorAddContentFirst => 'Add content before exporting.';

  @override
  String get noteEditorDuplicated => 'Note duplicated';

  @override
  String get noteEditorDeleteForeverTitle => 'Delete forever?';

  @override
  String get noteEditorDeleteForeverMessage =>
      'This note cannot be recovered after deletion.';

  @override
  String get noteEditorBackTooltip => 'Back';

  @override
  String get noteEditorPinTooltip => 'Pin note';

  @override
  String get noteEditorMoreTooltip => 'More options';

  @override
  String get noteEditorSendToTodo => 'Send to Todo';

  @override
  String get noteEditorTitleHint => 'Title';

  @override
  String get noteEditorChecklistHint => 'Add checklist item';

  @override
  String get noteEditorLinkTooltip => 'Link Task / Note';

  @override
  String get noteEditorColorTooltip => 'Note color';

  @override
  String get noteEditorListItemHint => 'List item';

  @override
  String get noteEditorRemoveItemTooltip => 'Remove item';

  @override
  String get calendarNoWritable => 'No writable Google Calendar available.';

  @override
  String get calendarTitle => 'Calendars';

  @override
  String get calendarNoSynced => 'No calendars synced yet.';

  @override
  String calendarEventSingular(int count) {
    return '$count event';
  }

  @override
  String calendarEventPlural(int count) {
    return '$count events';
  }

  @override
  String calendarTaskSingular(int count) {
    return '$count task';
  }

  @override
  String calendarTaskPlural(int count) {
    return '$count tasks';
  }

  @override
  String get calendarFilterTooltip => 'Filter calendars';

  @override
  String calendarLayersVisibleCount(int visible, int total) {
    return '$visible of $total shown';
  }

  @override
  String get calendarLayersSelectAll => 'Select all';

  @override
  String get calendarLayersClearAll => 'Uncheck all';

  @override
  String get calendarSyncTooltip => 'Sync calendar';

  @override
  String get calendarNewEventTooltip => 'New event';

  @override
  String get calendarToday => 'Today';

  @override
  String get calendarTodayBadge => 'TODAY';

  @override
  String get calendarPrevMonthTooltip => 'Previous month';

  @override
  String get calendarNextMonthTooltip => 'Next month';

  @override
  String get calendarConnectTitle => 'Connect Google Calendar';

  @override
  String get calendarConnectSubtitle =>
      'Grant calendar access to view, create, and sync events with your Google account.';

  @override
  String get calendarGrantAccess => 'Grant Calendar access';

  @override
  String get calendarEmptyTitle => 'Nothing scheduled';

  @override
  String get calendarEmptySubtitle => 'No events or due tasks on this date.';

  @override
  String get calendarAddEvent => 'Add event';

  @override
  String get calendarTasksDueSection => 'TASKS DUE';

  @override
  String get focusPickTaskTitle => 'Choose Task to Focus';

  @override
  String get focusNoActiveTasks => 'No active tasks right now.';

  @override
  String get focusDurationDialogTitle => 'Timer Duration';

  @override
  String get focusModeFocus => 'Focus';

  @override
  String get focusModeShortBreak => 'Short Break';

  @override
  String get focusModeLongBreak => 'Long Break';

  @override
  String get focusTitle => 'Focus & Stats';

  @override
  String get focusDurationTooltip => 'Set durations';

  @override
  String get focusLinkTask => 'Link a task';

  @override
  String get focusResetTooltip => 'Reset';

  @override
  String get focusPause => 'Pause';

  @override
  String get focusStart => 'Start';

  @override
  String get focusSkipTooltip => 'Skip session';

  @override
  String get focusStatsHeader => 'Stats & Streak';

  @override
  String focusDaysValue(int count) {
    return '$count days';
  }

  @override
  String get focusCurrentStreak => 'Current Streak';

  @override
  String get focusBestStreak => 'Best Streak';

  @override
  String focusMinutesShort(int count) {
    return '$count min';
  }

  @override
  String get focusTodayMinutes => 'Focus Today';

  @override
  String focusTasksShort(int count) {
    return '$count tasks';
  }

  @override
  String get focusCompletedToday => 'Done Today';

  @override
  String get focusLast7Days => 'Last 7 Days';

  @override
  String get focusChartFocus => 'Focus';

  @override
  String get focusChartTask => 'Tasks';

  @override
  String focusWeekMinutesTotal(int minutes) {
    return 'This week: $minutes min';
  }

  @override
  String focusWeekTasksTotal(int count) {
    return 'This week: $count tasks completed';
  }

  @override
  String get focusRecentSessions => 'Recent Focus Sessions';

  @override
  String get focusFreeSession => 'Free focus session';

  @override
  String get focusNoWeekData => 'No data for this week yet.';

  @override
  String get focusShieldTitle => 'Focus Shield';

  @override
  String get focusShieldSubtitleOff => 'Off · Tap to configure app blocking';

  @override
  String get focusShieldSubtitleNeedsPermission =>
      'Permissions required to activate';

  @override
  String get focusShieldSubtitleActive => 'Active · Protecting your focus now';

  @override
  String focusShieldSubtitleReadyBlacklist(int count) {
    return 'Ready · $count apps blocked';
  }

  @override
  String focusShieldSubtitleReadyWhitelist(int count) {
    return 'Ready · $count apps allowed';
  }

  @override
  String get focusShieldSheetSubtitle =>
      'Prevent opening distracting apps while a focus session is running.';

  @override
  String get focusShieldEnableLabel => 'Enable Focus Shield';

  @override
  String get focusShieldPermissionsHeader => 'Required Permissions';

  @override
  String get focusShieldUsageStatsTitle => 'Usage Access';

  @override
  String get focusShieldUsageStatsDesc =>
      'Detects which app is opened during focus mode.';

  @override
  String get focusShieldOverlayTitle => 'Display Over Other Apps';

  @override
  String get focusShieldOverlayDesc =>
      'Shows the focus blocker screen and countdown.';

  @override
  String get focusShieldGrant => 'Allow';

  @override
  String get focusShieldGranted => 'Granted';

  @override
  String get focusShieldModeHeader => 'Block Mode';

  @override
  String get focusShieldModeBlacklist => 'Block Selected';

  @override
  String get focusShieldModeWhitelist => 'Block All';

  @override
  String get focusShieldModeBlacklistHint =>
      'Only checked apps are blocked during focus sessions.';

  @override
  String get focusShieldModeWhitelistHint =>
      'All apps are blocked except essential system apps and checked ones.';

  @override
  String get focusShieldSearchAppsHint => 'Search apps...';

  @override
  String get focusShieldNoAppsFound => 'No apps found.';

  @override
  String focusShieldSelectedCount(int count) {
    return '$count selected';
  }

  @override
  String get focusShieldEmergencyNote =>
      'On the blocker screen, hold the exit button for 3 seconds for an emergency exit.';

  @override
  String get recurringDeleteTitle => 'Delete recurring task';

  @override
  String get recurringDeleteOnlyThis => 'Only this occurrence';

  @override
  String recurringDeleteOnlyThisSubtitle(String date) {
    return 'Skip $date and keep the rest of the series.';
  }

  @override
  String get recurringDeleteThisAndFollowing => 'This and following';

  @override
  String recurringDeleteThisAndFollowingSubtitle(String date) {
    return 'Stop repeating from $date onward. Keep past history.';
  }

  @override
  String get recurringDeleteAll => 'All (including previous & future)';

  @override
  String get recurringDeleteAllSubtitle =>
      'Permanently delete the entire recurring task.';

  @override
  String get linksCannotOpenUrl => 'Unable to open link.';

  @override
  String linksNoteNotFound(String title) {
    return 'Note \"$title\" was not found.';
  }

  @override
  String linksTaskNotFound(String title) {
    return 'Task \"$title\" was not found in active lists.';
  }

  @override
  String get linksPickerTitle => 'Link Note or Task';

  @override
  String get linksPickerSearchHint => 'Search notes or tasks...';

  @override
  String get linksPickerEmpty => 'No items available to link.';

  @override
  String get linksTypeNote => 'Note';

  @override
  String get linksTypeTask => 'Task';

  @override
  String noteCardMoreChecklist(int count) {
    return '+$count more';
  }

  @override
  String get noteCardUntitledItem => 'Untitled item';

  @override
  String get timeJustNow => 'Just now';

  @override
  String timeMinutesAgo(int count) {
    return '${count}m ago';
  }

  @override
  String get timeYesterday => 'Yesterday';

  @override
  String taskTileNextDue(String due) {
    return 'Next: $due';
  }

  @override
  String get taskTileCollapseSubtasks => 'Collapse subtasks';

  @override
  String get taskTileSubtasksTooltip => 'Subtasks';

  @override
  String get taskTileAddSubtaskHint => 'Add a subtask...';

  @override
  String get taskTileAddSubtaskButton => 'Add subtask';

  @override
  String get dateToday => 'Today';

  @override
  String get dateTomorrow => 'Tomorrow';

  @override
  String get authHeadline => 'Your whole day,\nquietly in sync.';

  @override
  String get authSubtitle => 'One calm space for your day.';

  @override
  String get authContinueWithGoogle => 'Continue with Google';

  @override
  String get authPrivacyNote =>
      'Your workspace stays private and encrypted in transit.';

  @override
  String get authTeaserTask1 => 'Send Q4 roadmap notes';

  @override
  String get authTeaserTask2 => 'Book dentist appointment';

  @override
  String get authTeaserTask3 => 'Order pour-over filters';

  @override
  String get authTeaserDayThu => 'Thu';

  @override
  String get calendarEventDetailsTitle => 'Event details';

  @override
  String get calendarEventEditTitle => 'Edit event';

  @override
  String get calendarEventNewTitle => 'New event';

  @override
  String get calendarEventDeleteTooltip => 'Delete event';

  @override
  String get calendarEventTitleHint => 'Event title';

  @override
  String get calendarEventAllDay => 'All day';

  @override
  String get calendarEventStarts => 'Starts';

  @override
  String get calendarEventEnds => 'Ends';

  @override
  String get calendarEventCalendarSection => 'CALENDAR';

  @override
  String get calendarEventCalendarLabel => 'Calendar';

  @override
  String get calendarEventLocationHint => 'Location (optional)';

  @override
  String get calendarEventNotesHint => 'Notes (optional)';

  @override
  String get calendarEventSaveChanges => 'Save changes';

  @override
  String get calendarEventCreate => 'Create event';

  @override
  String get taskEditorEditTitle => 'Edit task';

  @override
  String get taskEditorNewTitle => 'New task';

  @override
  String get taskEditorTitleHint => 'What needs to be done?';

  @override
  String get taskEditorNotesHint => 'Notes (optional)';

  @override
  String get taskEditorLinkAction => 'Link Note / Task';

  @override
  String get taskEditorListSection => 'LIST';

  @override
  String get taskEditorListLabel => 'List';

  @override
  String get taskEditorPrioritySection => 'PRIORITY';

  @override
  String get taskEditorDateTimeSection => 'DATE & TIME';

  @override
  String get taskEditorNoDate => 'No date';

  @override
  String get taskEditorTime => 'Time';

  @override
  String get taskEditorClearTimeTooltip => 'Clear time';

  @override
  String get taskEditorClearDateTooltip => 'Clear date';

  @override
  String taskEditorReminderSet(String time) {
    return 'Reminder set for $time';
  }

  @override
  String get taskEditorReminderDefault =>
      'Uses your default alarm time (Settings)';

  @override
  String get taskEditorStarredTitle => 'Starred task';

  @override
  String get taskEditorStarredSubtitle => 'Highlight & show timer on Focus Pin';

  @override
  String get taskEditorCountdownLabel => 'Show countdown before deadline';

  @override
  String get taskEditorWindowAlways => 'Always';

  @override
  String get taskEditorSaveChanges => 'Save changes';

  @override
  String get taskEditorAddTask => 'Add task';

  @override
  String get taskEditorRepeatSection => 'REPEAT';

  @override
  String get taskEditorRepeatDaily => 'Daily';

  @override
  String get taskEditorRepeatMonFri => 'Mon–Fri';

  @override
  String get taskEditorRepeatOff => 'Off';

  @override
  String get taskEditorRepeatFreqDay => 'Day';

  @override
  String get taskEditorRepeatFreqWeek => 'Week';

  @override
  String get taskEditorRepeatFreqMonth => 'Month';

  @override
  String get taskEditorRepeatFreqYear => 'Year';

  @override
  String get taskEditorRepeatEvery => 'Every';

  @override
  String get taskEditorRepeatOnDay => 'On day';

  @override
  String get taskEditorRepeatOfMonth => 'of the month';

  @override
  String get taskEditorRepeatStart => 'Start';

  @override
  String get taskEditorRepeatSetStart => 'Set start';

  @override
  String get taskEditorRepeatEnds => 'Ends';

  @override
  String get taskEditorRepeatNever => 'Never';

  @override
  String get taskEditorRepeatOnDate => 'On date';

  @override
  String get taskEditorRepeatAfter => 'After';

  @override
  String get taskEditorRepeatPickEndDate => 'Pick end date';

  @override
  String get taskEditorRepeatOccurrenceOne => 'occurrence';

  @override
  String get taskEditorRepeatOccurrenceMany => 'occurrences';

  @override
  String get taskViewEdit => 'Edit';

  @override
  String get taskViewStatusCompleted => 'Completed';

  @override
  String get taskViewStatusOverdue => 'Overdue';

  @override
  String get taskViewStatusActive => 'Active';

  @override
  String get taskViewNotesLabel => 'Notes';

  @override
  String get taskViewDueLabel => 'Due';

  @override
  String get taskViewRepeatLabel => 'Repeat';

  @override
  String get taskViewPriorityLabel => 'Priority';

  @override
  String get taskViewFocusPinLabel => 'Focus Pin';

  @override
  String get taskViewDeleteTitle => 'Delete task?';

  @override
  String taskViewDeleteMessage(String title) {
    return '\"$title\" will be permanently deleted.';
  }

  @override
  String get nicknamePromptTitle => 'What should we call you?';

  @override
  String get nicknamePromptSubtitle =>
      'We\'ll use your nickname for fresh daily greetings every time you open the app.';

  @override
  String get nicknameEditTitle => 'Nickname';

  @override
  String get nicknameEditSubtitle =>
      'Used for your daily greeting on the Home screen.';

  @override
  String get nicknameInputHint => 'Enter your nickname';

  @override
  String get nicknameSkip => 'Skip';

  @override
  String get nicknameNotSet => 'Not set';

  @override
  String get nicknameSavedFeedback => 'Nickname saved';

  @override
  String get nicknameClearedFeedback => 'Nickname removed';

  @override
  String nicknameUseSuggestion(String name) {
    return 'Use \"$name\"';
  }

  @override
  String get alarmSettingsTitle => 'Alarms & reminders';

  @override
  String get alarmTaskAlarms => 'Task alarms';

  @override
  String alarmUpcomingScheduled(int count) {
    return '$count upcoming scheduled';
  }

  @override
  String get alarmPaused => 'Paused';

  @override
  String get alarmScheduleDefaultsSection => 'SCHEDULE DEFAULTS';

  @override
  String get alarmNotifyBeforeDeadline => 'Notify before deadline';

  @override
  String get alarmLeadAtTime => 'At time';

  @override
  String get alarmAllDayTimeTitle => 'All-day task alarm time';

  @override
  String get alarmAllDayTimeSubtitle =>
      'Used for tasks with a due date and no time';

  @override
  String get alarmOnlyTimedTitle => 'Only tasks with time';

  @override
  String get alarmOnlyTimedSubtitle => 'Skip date-only tasks';

  @override
  String get alarmBehaviorSection => 'BEHAVIOR';

  @override
  String get alarmSnoozeDuration => 'Snooze duration';

  @override
  String get alarmExactModeTitle => 'Exact alarm clock mode';

  @override
  String get alarmExactModeSubtitle => 'Wakes device reliably during Doze';

  @override
  String get alarmTestSent => 'Test alarm notification sent';

  @override
  String get alarmSendTest => 'Send test alarm';

  @override
  String alarmUpcomingSection(int count) {
    return 'UPCOMING ($count)';
  }

  @override
  String get alarmNotifPermTitle => 'Notification permission required';

  @override
  String get alarmExactPermTitle => 'Exact alarm permission needed';

  @override
  String get alarmNotifPermSubtitle =>
      'Allow notifications so task reminders can alert you.';

  @override
  String get alarmExactPermSubtitle =>
      'Allow exact alarms so reminders ring on time.';

  @override
  String get alarmAllowAction => 'Allow';

  @override
  String get alarmOpenSettingsAction => 'Open settings';

  @override
  String get appIconTitle => 'App Icon';

  @override
  String get appIconIntro =>
      'Choose your favorite app icon. The change will apply to your home screen once the launcher refreshes.';

  @override
  String appIconChanged(String label) {
    return 'App icon changed to \"$label\". Your launcher may take a few seconds to refresh.';
  }

  @override
  String get appIconChangeFailed => 'Failed to change app icon.';

  @override
  String get themeTitle => 'Theme';

  @override
  String get themePreviewSection => 'PREVIEW';

  @override
  String get themeCustomizeColorsCustomized => 'Customize colors (Customized)';

  @override
  String get themeCustomizeColors => 'Customize colors';

  @override
  String get themeAppearanceModeSection => 'APPEARANCE MODE';

  @override
  String get themeModeSystem => 'System';

  @override
  String get themeModeLight => 'Light';

  @override
  String get themeModeDark => 'Dark';

  @override
  String themeShapesSection(int count) {
    return '$count THEME SHAPES';
  }

  @override
  String get themeTapToPreview => 'Tap to preview';

  @override
  String get themeMascotSection => 'MASCOT';

  @override
  String get themeDinoMascotTitle => 'Misa Mascot';

  @override
  String get themeDinoMascotSubtitle =>
      'Show the Misa character in empty states, focus timer, dynamic indicators & widgets';

  @override
  String themeCustomizerTitle(String name) {
    return 'Customize $name';
  }

  @override
  String get themeCustomizerReset => 'Reset';

  @override
  String get themeCustomizerLivePreviewSection => 'LIVE PREVIEW';

  @override
  String get themeCustomizerAccentSection => 'ACCENT COLOR';

  @override
  String get themeCustomizerAccentLabel => 'Accent color';

  @override
  String get themeCustomizerCurrentAccent => 'Current accent';

  @override
  String get themeCustomizerSurfacesSection => 'SURFACES & BORDERS';

  @override
  String get themeCustomizerCanvasBg => 'Canvas background';

  @override
  String get themeCustomizerCardSurface => 'Card surface';

  @override
  String get themeCustomizerBorderColor => 'Border color';

  @override
  String get themeCustomizerThemeDefault => 'Theme default';

  @override
  String get themeCustomizerQuickCanvas => 'Quick canvas tones';

  @override
  String get themeCustomizerResetAll => 'Reset theme colors to default';

  @override
  String get themeCustomizerDefault => 'Default';

  @override
  String get themeCustomizerResetTooltip => 'Reset to theme default';

  @override
  String get themeCustomizerHexLabel => 'Hex color';

  @override
  String get themeCustomizerApply => 'Apply';

  @override
  String get widgetGalleryTitle => 'Widget Gallery';

  @override
  String get widgetGallerySyncTooltip => 'Sync all widgets now';

  @override
  String get widgetGallerySynced => 'All widgets synced';

  @override
  String get widgetGalleryIntro =>
      'Tap a widget to customize background, opacity, and display.';

  @override
  String get widgetCategoryAll => 'All';

  @override
  String get widgetCategoryProductivity => 'Productivity';

  @override
  String get widgetCategoryClockMusic => 'Clock & Music';

  @override
  String get widgetCategorySummary => 'Summary';

  @override
  String get widgetDefaultListTitle => 'My Tasks';

  @override
  String get widgetCustomSyncTooltip => 'Sync widget now';

  @override
  String get widgetCustomSynced => 'Widget synced';

  @override
  String widgetCustomPinPrompt(String title) {
    return 'Follow the prompt to pin $title.';
  }

  @override
  String widgetCustomPinFallback(String title) {
    return 'Add \"hihuu $title\" from your launcher widgets.';
  }

  @override
  String widgetCustomPinButton(String title) {
    return 'Pin $title to home screen';
  }

  @override
  String get widgetCustomBgSection => 'BACKGROUND';

  @override
  String get widgetCustomBgColor => 'Background color';

  @override
  String get widgetCustomBgAuto => 'AUTO';

  @override
  String get widgetCustomHexTooltip => 'Custom hex color';

  @override
  String get widgetCustomOpacity => 'Opacity';

  @override
  String get widgetCustomAppearanceSection => 'APPEARANCE';

  @override
  String get widgetCustomBaseTheme => 'Base theme';

  @override
  String get widgetCustomAutoContrast => 'Auto contrast active';

  @override
  String get widgetCustomAccentColor => 'Accent color';

  @override
  String get widgetCustomQuietFocusSection => 'QUIET FOCUS';

  @override
  String get widgetCustomCategory => 'Category';

  @override
  String get widgetCustomAllCategories => 'All Categories';

  @override
  String get widgetCustomCountdownTrigger => 'Countdown trigger';

  @override
  String get widgetCustomCountdownFormat => 'Countdown format';

  @override
  String get widgetCustomQuietDisplaySection => 'QUIET DISPLAY';

  @override
  String get widgetCustomAlignment => 'Alignment';

  @override
  String get widgetCustomTypography => 'Typography';

  @override
  String get widgetCustomShowCategoryTitle => 'Show category label';

  @override
  String get widgetCustomShowCategorySubtitle =>
      'Display list name next to the countdown';

  @override
  String get widgetCustomFocusPinSection => 'FOCUS PIN (AUTO-ADVANCE QUEUE)';

  @override
  String get widgetCustomListToMonitor => 'List to monitor';

  @override
  String get widgetCustomPinnedTaskLabel =>
      'Pinned task (shows urgent red when overdue)';

  @override
  String get widgetCustomPinnedTaskSheet => 'Pinned task';

  @override
  String get widgetCustomNoneSelected => 'None selected';

  @override
  String get widgetCustomTypographySection => 'TYPOGRAPHY';

  @override
  String get widgetCustomClockFont => 'Clock font';

  @override
  String get widgetCustomSourceListSection => 'SOURCE LIST';

  @override
  String get widgetCustomSourceListSheet => 'Source list';

  @override
  String get widgetCustomFollowActiveList => 'Follow active list';

  @override
  String get widgetCustomDisplaySection => 'DISPLAY';

  @override
  String get widgetCustomCompactTitle => 'Compact density';

  @override
  String get widgetCustomCompactSubtitle => 'Show more tasks in less space';

  @override
  String get widgetCustomDueDates => 'Due dates';

  @override
  String get widgetCustomPriorityRings => 'Priority rings';

  @override
  String get widgetCustomCompletedTasks => 'Completed tasks';

  @override
  String get widgetCustomSyncIntervalSection => 'SYNC INTERVAL';

  @override
  String get widgetCustomBgTitle => 'Custom background';

  @override
  String get widgetCustomHexColorLabel => 'Hex color';

  @override
  String get widgetCustomAutoFollowTheme => 'Auto (follow base theme)';

  @override
  String get widgetCustomUrgentBadge => 'URGENT';

  @override
  String get widgetCustomHoursBeforeDue => 'Hours before due';

  @override
  String get widgetCustomMinutesBeforeDue => 'Minutes before due';

  @override
  String get widgetCustomUnitMin => 'min';

  @override
  String get widgetCustomUnitHr => 'hr';

  @override
  String get navHome => 'Home';

  @override
  String get navHabits => 'Habits';

  @override
  String get navbarSettingsTitle => 'Navigation Bar';

  @override
  String get navbarSettingsSubtitle => 'Reorder tabs and toggle optional Focus';

  @override
  String get navbarResetDefault => 'Reset';

  @override
  String get navbarPreviewSection => 'PREVIEW';

  @override
  String get navbarShowFocusTitle => 'Show Focus in navbar';

  @override
  String get navbarShowFocusSubtitle =>
      'When hidden, Focus is still reachable from Home';

  @override
  String get navbarShowLabelsTitle => 'Show labels in navbar';

  @override
  String get navbarShowLabelsSubtitle =>
      'Display tab names below icons in the navigation bar';

  @override
  String get navbarOrderSection => 'TAB ORDER';

  @override
  String get navbarHomePinnedSubtitle => 'Always pinned on the far left';

  @override
  String get navbarReorderHint =>
      'Drag the handle on the right to reorder tabs.';

  @override
  String get dashboardGreetingMorning => 'Good Morning';

  @override
  String get dashboardGreetingAfternoon => 'Good Afternoon';

  @override
  String get dashboardGreetingEvening => 'Good Evening';

  @override
  String get dashboardGreetingNight => 'Good Night';

  @override
  String get dashboardToday => 'Today';

  @override
  String get dashboardPreviousWeek => 'Previous week';

  @override
  String get dashboardNextWeek => 'Next week';

  @override
  String get dashboardFocusTitle => 'Deep Focus';

  @override
  String dashboardFocusSubtitle(int minutes) {
    return 'Ready for a $minutes min session';
  }

  @override
  String get dashboardFocusRunning => 'Session in progress';

  @override
  String get dashboardFocusPaused => 'Session paused';

  @override
  String get dashboardFocusPause => 'Pause';

  @override
  String get dashboardFocusResume => 'Resume';

  @override
  String get dashboardStartFocus => 'Start Focus';

  @override
  String get dashboardSeeAll => 'See all';

  @override
  String get dashboardNoTodos => 'No tasks for this day';

  @override
  String dashboardMoreItems(int count) {
    return '+$count more';
  }

  @override
  String get dashboardNoHabits => 'No habits scheduled';

  @override
  String get dashboardAddHabit => 'Add habit';

  @override
  String get dashboardRecentNotes => 'Recent Notes';

  @override
  String get dashboardNoNotes => 'No notes yet';

  @override
  String get dashboardNotesLocked => 'Notes are locked. Tap to unlock.';

  @override
  String get dashboardUntitledNote => 'Untitled note';

  @override
  String get dashboardNewTodoTooltip => 'New todo';

  @override
  String get habitsTitle => 'Habits';

  @override
  String get habitsTodayProgressTitle => 'Today\'s progress';

  @override
  String habitsProgressCount(int done, int total) {
    return '$done/$total done';
  }

  @override
  String get habitsShowActive => 'Show active habits';

  @override
  String get habitsShowArchived => 'Show archived habits';

  @override
  String get habitsArchivedBanner => 'ARCHIVED HABITS';

  @override
  String get habitsEmptyTitle => 'No habits yet';

  @override
  String get habitsEmptySubtitle =>
      'Build small daily routines and track your streaks.';

  @override
  String get habitsEmptyArchived => 'No archived habits';

  @override
  String habitsStreakDays(int days) {
    return '${days}d';
  }

  @override
  String get habitNewTitle => 'New Habit';

  @override
  String get habitEditTitle => 'Edit Habit';

  @override
  String get habitTitleLabel => 'Habit name';

  @override
  String get habitTitleHint => 'e.g. Drink water, Read 20 mins';

  @override
  String get habitDescriptionLabel => 'Description (optional)';

  @override
  String get habitDescriptionHint => 'Short motivation or reminder';

  @override
  String get habitIconLabel => 'ICON';

  @override
  String get habitColorLabel => 'COLOR';

  @override
  String get habitFrequencyLabel => 'FREQUENCY';

  @override
  String get habitFrequencyDaily => 'Every day';

  @override
  String get habitFrequencySpecificDays => 'Specific days';

  @override
  String get habitTargetCountLabel => 'Daily target';

  @override
  String get habitTargetCountHint => 'Times to complete per day';

  @override
  String get habitArchive => 'Archive habit';

  @override
  String get habitUnarchive => 'Unarchive habit';

  @override
  String get habitDeleteConfirmTitle => 'Delete habit?';

  @override
  String habitDeleteConfirmMessage(String title) {
    return 'This will delete \"$title\" and its history.';
  }

  @override
  String get notesFilterLocked => 'Locked';

  @override
  String get notesLockNote => 'Lock note';

  @override
  String get notesUnlockNote => 'Unlock note';

  @override
  String get noteEditorBodyHint => 'Write a note...';

  @override
  String noteEditorChecklistHeader(int done, int total) {
    return 'CHECKLIST  $done/$total';
  }

  @override
  String get noteEditorExistingTags => 'EXISTING';

  @override
  String get noteEditorTrashBanner =>
      'This note is in Trash. Restore it to make edits.';

  @override
  String get backupRestoreTitle => 'Backup & Restore';

  @override
  String get backupRestoreSubtitle =>
      'Cloud backup, export & import JSON files';

  @override
  String get backupSaveSuccess => 'Backup file saved successfully.';

  @override
  String backupSaveFailed(String error) {
    return 'Failed to save backup file: $error';
  }

  @override
  String backupReadFailed(String error) {
    return 'Failed to read backup file: $error';
  }

  @override
  String get backupSignInAgain => 'Sign in again';

  @override
  String get backupExportSection => 'Export';

  @override
  String get backupExportFileTitle => 'Export to File (.json)';

  @override
  String get backupExportFileSubtitle => 'Save a backup copy to device storage';

  @override
  String get backupImportSection => 'Import';

  @override
  String get backupImportFileTitle => 'Import from File (.json)';

  @override
  String get backupImportFileSubtitle =>
      'Select a backup file from device storage';

  @override
  String get authContinueLocal => 'Continue without account';

  @override
  String get authContinueLocalBadge => 'Local only';

  @override
  String get settingsLocalModeBadge => 'Local Mode (Offline)';

  @override
  String get settingsConnectGoogle => 'Connect Google';

  @override
  String get backupAutoDailyTitle => 'Daily auto-backup';

  @override
  String get backupAutoDailySubtitle =>
      'Upload encrypted snapshot once a day when online';

  @override
  String get backupHistoryTitle => 'SNAPSHOT HISTORY';

  @override
  String backupHistoryItemMeta(int notes, int habits, String size) {
    return '$notes notes · $habits habits · $size';
  }

  @override
  String get habitFrequencyWeeklyTarget => 'Weekly target';

  @override
  String get habitWeeklyTargetLabel => 'Days per week';

  @override
  String get habitReminderLabel => 'Reminder';

  @override
  String get habitReminderNone => 'No reminder set';

  @override
  String get habitReminderSet => 'Set time';

  @override
  String habitBestStreakLabel(int days) {
    return 'Best: ${days}d';
  }

  @override
  String get habitSkipToday => 'Skip / Freeze today';

  @override
  String get habitUnskipToday => 'Undo skip today';

  @override
  String get habitSkippedBadge => 'Skipped';

  @override
  String get focusAutoStartBreakTitle => 'Auto-start break';

  @override
  String get focusAutoStartBreakSubtitle =>
      'Automatically start break when focus ends';

  @override
  String get focusCompleteLinkedTask => 'Complete linked task';

  @override
  String get focusTaskCompletedToast => 'Linked task completed!';

  @override
  String get dashboardNoEvents => 'No events for this day';

  @override
  String get dashboardConnectCalendar => 'Connect Calendar';

  @override
  String get dashboardSpeedDialHabit => 'New habit';

  @override
  String get dashboardSpeedDialNote => 'New note';

  @override
  String get dashboardSpeedDialEvent => 'New event';

  @override
  String get calendarViewMonth => 'Month';

  @override
  String get calendarViewWeek => 'Week';

  @override
  String get calendarAgendaList => 'Agenda list';

  @override
  String get calendarAgendaTimeline => 'Hourly timeline';

  @override
  String get calendarPermissionNeededForEvent =>
      'Grant Calendar access first to create events.';

  @override
  String habitsSelectedDayProgressTitle(String date) {
    return 'Progress for $date';
  }

  @override
  String get habitsBackToToday => 'Today';

  @override
  String get homeQuickChipToday => 'today';

  @override
  String get homeQuickChipTomorrow => 'tomorrow';

  @override
  String get homeQuickChipTag => '#work';

  @override
  String get onboardingSlide4Title => 'Focus, Sync & Offline';

  @override
  String get onboardingSlide4Desc =>
      'Stay deep with Pomodoro & Focus Shield, work offline in Local Mode, and keep your data synced across devices.';

  @override
  String get onboardingSlide2NewTitle => 'Habits & Streaks';

  @override
  String get onboardingSlide2NewDesc =>
      'Build daily routines with weekly targets, gentle reminders, and streak freeze to keep momentum steady.';

  @override
  String get onboardingSlide3NewTitle => 'Notes & Journaling';

  @override
  String get onboardingSlide3NewDesc =>
      'Write Markdown notes with [[wikilinks]] and PIN lock, or reflect daily with guided journal templates and mood tracking.';

  @override
  String get onboardingLanguageTitle => 'Choose your language';

  @override
  String get onboardingLanguageSubtitle =>
      'Pick the language that feels most like home. You can always switch it later in Settings.';

  @override
  String get onboardingIntroTitle => 'Hey, I\'m Misa!';

  @override
  String get onboardingIntroDesc =>
      'Your dino buddy, full name Misaurus. Ooh, what\'s that in your hand? hihuu...';

  @override
  String get authDeckTodo => 'Todo';

  @override
  String get authDeckCalendar => 'Calendar';

  @override
  String get authDeckHabits => 'Habits';

  @override
  String get authDeckNotes => 'Notes';

  @override
  String get authDeckJournal => 'Journal';

  @override
  String get authDeckEvent1 => 'Product design sync';

  @override
  String get authDeckEvent2 => 'Deep work block';

  @override
  String get authDeckEvent3 => 'Evening walk';

  @override
  String get authDeckHabit1 => 'Read 20 pages';

  @override
  String get authDeckHabit2 => 'Morning stretch';

  @override
  String get authDeckNoteTitle => 'Weekly plan';

  @override
  String get authDeckNoteLine1 => 'Finalize launch checklist';

  @override
  String get authDeckNoteTag => '[[Launch]]';

  @override
  String get authDeckJournalTitle => 'Daily reflection';

  @override
  String get authDeckJournalBody =>
      'Kept focus calm today. One small habit at a time adds up.';

  @override
  String get authDeckJournalMood => 'Calm';

  @override
  String get settingsGeneralSection => 'GENERAL & REMINDERS';

  @override
  String get settingsSecuritySection => 'SECURITY & PRIVACY';

  @override
  String get settingsAboutSection => 'ABOUT & HELP';

  @override
  String get settingsSyncOverviewSection => 'SYNC & SERVICES';

  @override
  String get settingsAppVersionTitle => 'Version';

  @override
  String get settingsSyncIntervalShort => 'Interval';

  @override
  String get settingsListsShort => 'Lists';

  @override
  String get settingsCalendarsShort => 'Calendars';

  @override
  String settingsMinutesShort(int minutes) {
    return '${minutes}m';
  }

  @override
  String get settingsFontTitle => 'Font';

  @override
  String get settingsFontPickerTitle => 'Choose font';

  @override
  String get settingsFontPreviewLabel => 'PREVIEW';

  @override
  String get settingsFontPreviewHeading => 'Plan your day calmly';

  @override
  String get settingsFontPreviewBody =>
      'Finish the sprint review, pick up groceries, and read 20 pages tonight.';

  @override
  String get settingsFontApply => 'Apply font';

  @override
  String get settingsFontSystemName => 'System Default';

  @override
  String get settingsFontCategorySystem => 'System';

  @override
  String get settingsFontCategorySans => 'Sans Serif';

  @override
  String get settingsFontCategoryRounded => 'Rounded';

  @override
  String get settingsFontCategoryGeometric => 'Geometric';

  @override
  String get settingsFontCategorySerif => 'Serif';

  @override
  String get settingsFontCategoryMono => 'Monospace';

  @override
  String get habitTimeOfDayLabel => 'TIME OF DAY';

  @override
  String get habitTimeOfDayMorning => 'Morning';

  @override
  String get habitTimeOfDayAfternoon => 'Afternoon';

  @override
  String get habitTimeOfDayEvening => 'Evening';

  @override
  String get habitTimeOfDayNight => 'Night';

  @override
  String get habitTimeOfDayAnytime => 'Anytime';

  @override
  String habitsStreakWeeks(int weeks) {
    return '${weeks}w';
  }

  @override
  String habitBestStreakWeeksLabel(int weeks) {
    return 'Best: ${weeks}w';
  }

  @override
  String habitsRestDaySectionTitle(int count) {
    return 'Rest day ($count)';
  }

  @override
  String get habitsRestDayBadge => 'Rest day';

  @override
  String get habitsReorderTooltip => 'Reorder habits';

  @override
  String get habitsReorderDone => 'Done';

  @override
  String get habitsReorderBanner => 'Drag handles to change habit order';

  @override
  String get habitsSwipeCompleteLabel => 'Complete';

  @override
  String get habitsSwipeIncrementLabel => '+1';

  @override
  String get habitsSwipeSkipLabel => 'Skip';

  @override
  String get habitsSwipeUnskipLabel => 'Unskip';

  @override
  String get habitsUndoAction => 'Undo';

  @override
  String habitsCompletedSnackbar(String title) {
    return 'Completed \"$title\"';
  }

  @override
  String habitsIncrementedSnackbar(String title, int count, int target) {
    return '\"$title\" ($count/$target)';
  }

  @override
  String habitsSkippedSnackbar(String title) {
    return 'Skipped \"$title\"';
  }

  @override
  String habitsUnskippedSnackbar(String title) {
    return 'Removed skip for \"$title\"';
  }

  @override
  String get habitsDecrementTooltip => 'Decrease count';

  @override
  String habitsSummary7d(int percent) {
    return '7d: $percent%';
  }

  @override
  String habitsSummary30d(int percent) {
    return '30d: $percent%';
  }

  @override
  String get habitDetailCurrentStreak => 'Current streak';

  @override
  String get habitDetailBestStreak => 'Best streak';

  @override
  String get habitDetailRate30d => '30-day rate';

  @override
  String get habitDetailTotalDone => 'Total done';

  @override
  String habitDetailTotalUnits(int units) {
    return '$units total';
  }

  @override
  String get habitDetailConsistencyTitle => 'Consistency';

  @override
  String get habitDetailRate7dLabel => 'Last 7 days';

  @override
  String get habitDetailRate30dLabel => 'Last 30 days';

  @override
  String get habitDetailRateAllLabel => 'All time';

  @override
  String get habitDetailHeatmapTitle => 'Activity heatmap';

  @override
  String get habitDetailHeatmapLegendLess => 'Less';

  @override
  String get habitDetailHeatmapLegendMore => 'More';

  @override
  String get habitDetailMonthlyLogTitle => 'Monthly log';

  @override
  String get habitDetailWeekdayPatternTitle => 'Day-of-week pattern';

  @override
  String get habitDetailWeekdayPatternHint =>
      'Completion rate by day (last 90 days)';

  @override
  String get habitDetailNotesTitle => 'Check-in notes';

  @override
  String get habitDetailNotesEmpty =>
      'No notes yet. Tap any day above to add a reflection.';

  @override
  String get habitDetailDayStatusDone => 'Completed';

  @override
  String habitDetailDayStatusPartial(int count, int target) {
    return 'Partial ($count/$target)';
  }

  @override
  String get habitDetailDayStatusSkipped => 'Skipped';

  @override
  String get habitDetailDayStatusMissed => 'Not completed';

  @override
  String get habitDetailNoteLabel => 'Reflection note';

  @override
  String get habitDetailNoteHint => 'How did it go today?';

  @override
  String get habitDetailMarkDone => 'Mark done';

  @override
  String get habitDetailMarkUndone => 'Reset';

  @override
  String get habitDetailSkipDay => 'Skip / Freeze';

  @override
  String get habitDetailUnskipDay => 'Undo skip';

  @override
  String get habitDetailFrequencyDailyShort => 'Daily';

  @override
  String habitDetailFrequencyWeeklyShort(int count) {
    return '${count}x / week';
  }

  @override
  String habitDetailFrequencySpecificShort(int count) {
    return '${count}d / week';
  }

  @override
  String get habitDetailFutureDayHint =>
      'Future date — you can log it once the day arrives.';

  @override
  String get habitTemplatesLabel => 'Quick templates';

  @override
  String get habitTypeBuild => 'Build habit';

  @override
  String get habitTypeQuit => 'Quit bad habit';

  @override
  String get habitQuitBadge => 'Quit';

  @override
  String get habitCategoryLabel => 'Category';

  @override
  String get habitCategoryCustomLabel => 'Custom category (optional)';

  @override
  String get habitCategoryHint => 'e.g. Health, Study, Work';

  @override
  String get habitsCategoryAll => 'All';

  @override
  String get habitTargetFieldLabel => 'Target';

  @override
  String get habitUnitLabel => 'Unit';

  @override
  String get habitUnitHint => 'ml, min, p';

  @override
  String get habitStepLabel => 'Step (+)';

  @override
  String get habitFocusTimerLabel => 'Link Focus Timer';

  @override
  String get habitFocusTimerOff => 'Off';

  @override
  String habitStartFocusTooltip(int minutes) {
    return 'Start ${minutes}m focus session';
  }

  @override
  String get habitMilestoneTitle => 'Milestone reached!';

  @override
  String habitMilestoneBody(String title, String streak) {
    return 'Awesome consistency on \"$title\" — you hit $streak!';
  }

  @override
  String get habitMilestoneButton => 'Keep going';

  @override
  String get calendarHabitsLayerTitle => 'HABITS';

  @override
  String get calendarHabitsShow => 'Show';

  @override
  String get calendarHabitsHide => 'Hide';

  @override
  String get searchFilterHabits => 'Habits';

  @override
  String get searchSectionHabits => 'Habits';

  @override
  String get soundSettingsTitle => 'Notification Sounds';

  @override
  String get soundSettingsSubtitle =>
      'Customize sounds for Todo, Habit & Journal';

  @override
  String get soundCategorySection => 'DEFAULT SOUNDS BY CATEGORY';

  @override
  String get soundCategoryTodo => 'Todo';

  @override
  String get soundCategoryTodoSubtitle => 'Task alarms & reminders';

  @override
  String get soundCategoryHabit => 'Habit';

  @override
  String get soundCategoryHabitSubtitle => 'Daily habit reminders';

  @override
  String get soundCategoryJournal => 'Journal';

  @override
  String get soundCategoryJournalSubtitle => 'Daily reflection reminder';

  @override
  String soundPickerTitle(String category) {
    return 'Sound for $category';
  }

  @override
  String get soundTestTooltip => 'Send test notification';

  @override
  String soundTestSent(String category) {
    return 'Test notification sent for $category';
  }

  @override
  String get soundJournalReminderSection => 'JOURNAL REMINDER';

  @override
  String get soundJournalReminderTitle => 'Daily journal reminder';

  @override
  String get soundJournalReminderSubtitle =>
      'Get a gentle daily nudge to write your reflection';

  @override
  String get soundJournalReminderTime => 'Reminder time';

  @override
  String soundImportedSection(int count) {
    return 'IMPORTED SOUNDS ($count)';
  }

  @override
  String get soundImportAction => 'Import';

  @override
  String get soundImportedEmpty =>
      'No custom sounds yet. Import MP3, WAV, OGG, M4A, AAC, or FLAC files (max 10 MB).';

  @override
  String soundImportedFeedback(String name) {
    return 'Imported \"$name\"';
  }

  @override
  String get soundImportFailed =>
      'Could not import audio file. Make sure it is under 10 MB.';

  @override
  String soundLibrarySection(int count) {
    return 'DEFAULT LIBRARY ($count SOUNDS)';
  }

  @override
  String get soundCustomTag => 'Custom';

  @override
  String get soundSystemTag => 'System';

  @override
  String get soundAssignAction => 'Set as default';

  @override
  String get soundRenameAction => 'Rename';

  @override
  String get soundRenameTitle => 'Rename sound';

  @override
  String get soundRenameHint => 'Sound name';

  @override
  String get soundDeleteTitle => 'Delete custom sound?';

  @override
  String soundDeleteMessage(String name) {
    return 'Remove \"$name\"? Any category using it will revert to its default built-in sound.';
  }

  @override
  String get soundDeletedFeedback => 'Custom sound deleted';

  @override
  String get soundResetTitle => 'Reset notification sounds?';

  @override
  String get soundResetMessage =>
      'Restore Todo, Habit, and Journal to their default built-in notification sounds?';

  @override
  String get soundResetAction => 'Reset';

  @override
  String get soundResetFeedback => 'Notification sounds reset to defaults';

  @override
  String get soundSetAsDefaultPrompt =>
      'Choose which category should use this sound as its default:';

  @override
  String get soundSetForAll => 'Set for all categories';

  @override
  String soundAssignedFeedback(String name, String category) {
    return 'Set \"$name\" as default for $category';
  }

  @override
  String soundAssignedAllFeedback(String name) {
    return 'Set \"$name\" as default for Todo, Habit & Journal';
  }

  @override
  String get wrappedTitle => 'Hihuu Wrapped';

  @override
  String get wrappedWeekly => 'Weekly';

  @override
  String get wrappedMonthly => 'Monthly';

  @override
  String get wrappedEntryTitle => 'Hihuu Wrapped';

  @override
  String get wrappedEntrySubtitle => 'See your weekly & monthly recap';

  @override
  String get wrappedWeeklyBannerTitle => 'Your Weekly Wrapped is ready';

  @override
  String get wrappedWeeklyBannerSubtitle =>
      'Look back at your progress, habits, and best focus moments this week.';

  @override
  String get wrappedMonthlyBannerTitle => 'Your Monthly Wrapped is ready';

  @override
  String get wrappedMonthlyBannerSubtitle =>
      'Celebrate your consistency and biggest wins across the month.';

  @override
  String get wrappedBannerBadgeNew => 'NEW';

  @override
  String get wrappedBannerCta => 'Open';

  @override
  String get wrappedSettingsSubtitle =>
      'Weekly and monthly productivity recaps';

  @override
  String get wrappedViewStory => 'Story mode';

  @override
  String get wrappedViewOverview => 'Full overview';

  @override
  String get wrappedThisWeek => 'This Week';

  @override
  String get wrappedThisMonth => 'This Month';

  @override
  String get wrappedIntroHeadlineWeekly => 'What a week!';

  @override
  String get wrappedIntroHeadlineMonthly => 'What a month!';

  @override
  String wrappedActiveDays(int active, int total) {
    return '$active of $total active days';
  }

  @override
  String get wrappedTasksAndFocusTitle => 'Tasks & Focus';

  @override
  String get wrappedTasksCompleted => 'Tasks completed';

  @override
  String get wrappedFocusTime => 'Focus time';

  @override
  String wrappedFocusSessions(int count) {
    return '$count focus sessions';
  }

  @override
  String wrappedLongestSession(int minutes) {
    return 'Longest session: ${minutes}m';
  }

  @override
  String wrappedVsPrevious(String delta) {
    return '$delta vs previous period';
  }

  @override
  String get wrappedSameAsPrevious => 'Same as previous period';

  @override
  String get wrappedHabitsTitle => 'Habit Journey';

  @override
  String wrappedHabitsCompleted(int done, int total) {
    return '$done of $total scheduled completed';
  }

  @override
  String get wrappedTopHabit => 'Top habit';

  @override
  String wrappedBestStreak(int days) {
    return 'Best streak: $days days';
  }

  @override
  String get wrappedNoHabits => 'No active habits in this period yet.';

  @override
  String get wrappedRhythmTitle => 'Activity Rhythm';

  @override
  String get wrappedMostProductiveDay => 'Most productive day';

  @override
  String get wrappedConsistency => 'Consistency';

  @override
  String get wrappedNoActivityYet => 'No activity logged yet';

  @override
  String get wrappedJournalTitle => 'Journal & Mood';

  @override
  String get wrappedJournalEntries => 'Journal entries';

  @override
  String get wrappedDominantMood => 'Dominant mood';

  @override
  String get wrappedNotesTouched => 'Notes updated';

  @override
  String get wrappedCalendarEvents => 'Calendar events';

  @override
  String get wrappedTopTags => 'Top tags';

  @override
  String get wrappedNoJournalMood => 'No moods logged yet';

  @override
  String get wrappedSummaryTitle => 'Wrapped Summary';

  @override
  String get wrappedCopySummary => 'Copy summary';

  @override
  String get wrappedCopied => 'Hihuu Wrapped summary copied';

  @override
  String get wrappedEmptyTitle => 'No data in this period yet';

  @override
  String get wrappedEmptySubtitle =>
      'Complete tasks, habits, focus sessions, or write a journal to unlock your recap.';

  @override
  String get wrappedArchetypeFocusMaster => 'Focus Master';

  @override
  String get wrappedArchetypeFocusMasterDesc =>
      'You thrived in deep, distraction-free focus sessions.';

  @override
  String get wrappedArchetypeHabitBuilder => 'Habit Builder';

  @override
  String get wrappedArchetypeHabitBuilderDesc =>
      'Your consistency keeps turning small actions into lasting habits.';

  @override
  String get wrappedArchetypeTaskCrusher => 'Task Crusher';

  @override
  String get wrappedArchetypeTaskCrusherDesc =>
      'You cleared your to-do list one satisfying win at a time.';

  @override
  String get wrappedArchetypeReflectiveSoul => 'Reflective Soul';

  @override
  String get wrappedArchetypeReflectiveSoulDesc =>
      'You made space to reflect and capture your thoughts in journals.';

  @override
  String get wrappedArchetypeAllRounder => 'All-Rounder';

  @override
  String get wrappedArchetypeAllRounderDesc =>
      'Tasks, focus, habits, and reflection all moved in harmony!';

  @override
  String get wrappedArchetypeStarter => 'Fresh Start';

  @override
  String get wrappedArchetypeStarterDesc =>
      'Every great journey begins with one small step.';

  @override
  String get taskStatusTodo => 'To Do';

  @override
  String get taskStatusInProgress => 'In Progress';

  @override
  String get taskStatusBlocked => 'Blocked';

  @override
  String get taskStatusDone => 'Done';

  @override
  String get taskStatusPickerTitle => 'Change progress';

  @override
  String get taskStatusChangeTooltip => 'Change progress';

  @override
  String get taskEditorStatusSection => 'PROGRESS';

  @override
  String get homeFilterAll => 'All';

  @override
  String get homeViewListTooltip => 'List view';

  @override
  String get homeViewBoardTooltip => 'Board view';

  @override
  String get homeBoardDragHint => 'Hold & drag cards to move';

  @override
  String get homeBoardEmptyColumn => 'No tasks here';

  @override
  String get homeBoardDropHere => 'Drop to move here';

  @override
  String homeBoardAddInColumn(String status) {
    return 'Add task in $status';
  }

  @override
  String homeEmptyStatusFilter(String status) {
    return 'No tasks in $status';
  }

  @override
  String get trashTitle => 'Trash';

  @override
  String get trashSettingsSubtitle =>
      'Deleted items are kept for 30 days before permanent removal';

  @override
  String trashSettingsCount(int count) {
    return '$count items';
  }

  @override
  String get trashSettingsEmpty => 'Empty';

  @override
  String get trashRetentionBanner =>
      'Items in Trash are automatically deleted permanently after 30 days.';

  @override
  String get trashChipAll => 'All';

  @override
  String get trashChipNotes => 'Notes';

  @override
  String get trashChipTodos => 'Todo';

  @override
  String get trashChipHabits => 'Habits';

  @override
  String get trashChipJournals => 'Journal';

  @override
  String trashDaysLeft(int days) {
    return '${days}d left';
  }

  @override
  String get trashRestore => 'Restore';

  @override
  String get trashDeleteForever => 'Delete forever';

  @override
  String get trashEmptyAction => 'Empty';

  @override
  String get trashEmptyAllTitle => 'Empty Trash?';

  @override
  String trashEmptyCategoryTitle(String category) {
    return 'Empty $category?';
  }

  @override
  String trashEmptyConfirmMessage(int count) {
    return 'Permanently delete $count item(s)? This cannot be undone.';
  }

  @override
  String get trashDeleteOneTitle => 'Delete permanently?';

  @override
  String trashDeleteOneMessage(String title) {
    return 'Permanently delete \"$title\"? This cannot be undone.';
  }

  @override
  String trashRestoredFeedback(String title) {
    return '\"$title\" restored';
  }

  @override
  String trashMovedToTrashFeedback(String title) {
    return '\"$title\" moved to Trash (30 days)';
  }

  @override
  String get trashDeletedForeverFeedback => 'Deleted permanently';

  @override
  String get trashEmptiedFeedback => 'Trash emptied';

  @override
  String get trashEmptyStateTitle => 'Trash is empty';

  @override
  String trashEmptyStateCategoryTitle(String category) {
    return 'No trashed $category';
  }

  @override
  String get trashEmptyStateSubtitle =>
      'Deleted notes, todos, habits, and journals stay here for 30 days before being permanently removed.';

  @override
  String get trashOpenFullTrash => 'Open Trash Bin';

  @override
  String get habitMoveToTrashConfirmTitle => 'Move habit to Trash?';

  @override
  String habitMoveToTrashConfirmMessage(String title) {
    return '\"$title\" will be moved to Trash for 30 days. Your streak history will be kept if restored.';
  }

  @override
  String get breakGamesSectionTitle => 'Break Mini-Games';

  @override
  String get breakGamesSectionSubtitle =>
      'Quick, light games to recharge during your break';

  @override
  String get breakGameDinoJumpTitle => 'Dino Jump';

  @override
  String get breakGameDinoJumpSubtitle => 'Tap to leap over cacti & rocks';

  @override
  String get breakGameDinoJumpHint => 'Tap anywhere to jump';

  @override
  String get breakGameWhackMeteorTitle => 'Whack-a-Meteor';

  @override
  String get breakGameWhackMeteorSubtitle =>
      'Tap meteors & golden stars for 45s';

  @override
  String get breakGameWhackMeteorHint =>
      'Tap falling meteors before they reach Dino. Golden stars give +3!';

  @override
  String get breakGameScore => 'Score';

  @override
  String get breakGameBest => 'Best';

  @override
  String get breakGameTapToJump => 'Tap to jump';

  @override
  String get breakGameStart => 'Start';

  @override
  String get breakGamePlayAgain => 'Play again';

  @override
  String get breakGameGameOver => 'Game Over';

  @override
  String get breakGameRoundDone => 'Time\'s Up!';

  @override
  String get breakGameNewBest => 'New Best Score!';

  @override
  String breakGameScoreSummary(int score, int best) {
    return 'Score $score  •  Best $best';
  }

  @override
  String breakGameBestBadge(int best) {
    return 'Best $best';
  }

  @override
  String get breakGameBreakOverTitle => 'Break is over!';

  @override
  String get breakGameBreakOverSubtitle =>
      'Nice recharge. Ready to jump back into your focus session?';

  @override
  String get breakGameBackToFocus => 'Back to Focus';

  @override
  String get breakGameKeepPlaying => 'Stay here';

  @override
  String get breakGame2048Title => '2048';

  @override
  String get breakGame2048Subtitle => 'Relaxed puzzle • progress auto-saves';

  @override
  String get breakGame2048Hint =>
      'Swipe in any direction to merge matching numbers';

  @override
  String get breakGame2048WonTitle => 'You reached 2048!';

  @override
  String get breakGameUndo => 'Undo';

  @override
  String get breakGameNewGame => 'New Game';

  @override
  String get coachFocusTitle => 'Focus Coach';

  @override
  String get coachHabitsTitle => 'Habit Coach';

  @override
  String get coachOfflineBadge => 'On-device';

  @override
  String get coachSlotMorning => 'Morning (05–11)';

  @override
  String get coachSlotAfternoon => 'Afternoon (12–16)';

  @override
  String get coachSlotEvening => 'Evening (17–20)';

  @override
  String get coachSlotNight => 'Night (21–04)';

  @override
  String get coachSlotShortMorning => 'Morning';

  @override
  String get coachSlotShortAfternoon => 'Afternoon';

  @override
  String get coachSlotShortEvening => 'Evening';

  @override
  String get coachSlotShortNight => 'Night';

  @override
  String coachFocusEmptyHint(int count) {
    return 'Complete at least $count focus sessions to unlock your peak window and adaptive duration tips.';
  }

  @override
  String coachFocusPeakLabel(String slot) {
    return 'Peak window: $slot';
  }

  @override
  String coachFocusPeakSummary(int minutes, int sessions) {
    return '$minutes min across $sessions sessions';
  }

  @override
  String coachFocusTrendUp(int percent) {
    return 'Up $percent% vs last week';
  }

  @override
  String coachFocusTrendDown(int percent) {
    return 'Down $percent% vs last week';
  }

  @override
  String get coachFocusTrendSteady => 'Steady pace vs last week';

  @override
  String coachFocusTrendFirstWeek(int minutes) {
    return '$minutes min in the last 7 days';
  }

  @override
  String coachFocusAdviceShorter(int minutes) {
    return 'Momentum dipped recently. Try a lighter $minutes-min block to rebuild flow.';
  }

  @override
  String coachFocusAdviceLonger(int minutes) {
    return 'You\'ve been consistently strong! Try stepping up to $minutes-min deep focus blocks.';
  }

  @override
  String coachFocusAdviceKeep(int minutes) {
    return 'Your $minutes-min focus rhythm looks balanced. Keep it up!';
  }

  @override
  String coachFocusApplyMinutes(int minutes) {
    return 'Use ${minutes}m';
  }

  @override
  String coachFocusAppliedSnackbar(int minutes) {
    return 'Focus duration updated to $minutes min.';
  }

  @override
  String coachHabitStreakAtRiskTitle(int streak) {
    return 'Protect your $streak-day streak';
  }

  @override
  String coachHabitStreakAtRiskBody(String title) {
    return '\"$title\" hasn\'t been checked off today yet.';
  }

  @override
  String get coachHabitWeeklyRiskTitle => 'Weekly target at risk';

  @override
  String coachHabitWeeklyRiskBody(
      String title, int completed, int target, int days) {
    return '\"$title\" is $completed/$target this week with $days day(s) left.';
  }

  @override
  String get coachHabitDropTitle => 'Consistency dipped';

  @override
  String coachHabitDropBody(String title, int prev, int recent) {
    return '\"$title\" dropped from $prev% to $recent% over the last 14 days.';
  }

  @override
  String get coachHabitSlotShiftTitle => 'Better time slot found';

  @override
  String coachHabitSlotShiftBody(String title, String slot, int count) {
    return 'You usually complete \"$title\" in the $slot ($count check-ins).';
  }

  @override
  String get coachHabitActionCheckIn => 'Check in';

  @override
  String get coachHabitActionStartFocus => 'Focus';

  @override
  String coachHabitActionMoveSlot(String slot) {
    return 'Move to $slot';
  }

  @override
  String coachHabitSlotMovedSnackbar(String title, String slot) {
    return 'Moved \"$title\" to $slot.';
  }

  @override
  String get dashboardActivitiesTitle => 'Activities';

  @override
  String get dashboardWritingsTitle => 'Writings';

  @override
  String get dashboardFilterAll => 'All';

  @override
  String get dashboardFilterEvents => 'Events';

  @override
  String get dashboardFilterJournal => 'Journal';

  @override
  String get dashboardNoActivities => 'No activities for this day';

  @override
  String get dashboardNoActivitiesHint =>
      'Tap the + button below to add an event, task, or habit.';

  @override
  String get dashboardNoWritings => 'No notes or journal entries yet';

  @override
  String get dashboardNoWritingsHint =>
      'Tap the + button below to start writing.';

  @override
  String get dashboardJournalLocked => 'Journal locked';

  @override
  String get dashboardNoJournalForDate => 'No journal entry for this date';

  @override
  String get dashboardWriteJournal => 'Write';

  @override
  String get hapticSettingsTitle => 'Haptic Feedback';

  @override
  String get hapticSettingsSubtitle => 'Touch vibrations and tactile patterns';

  @override
  String get hapticStatusOff => 'Off';

  @override
  String hapticStatusOn(String intensity) {
    return 'On · $intensity';
  }

  @override
  String get hapticMasterToggleTitle => 'Enable Haptic Feedback';

  @override
  String get hapticMasterToggleSubtitle =>
      'Play subtle tactile feedback for taps, completions, and alerts';

  @override
  String get hapticIntensitySection => 'Strength';

  @override
  String get hapticIntensityLight => 'Light';

  @override
  String get hapticIntensityMedium => 'Medium';

  @override
  String get hapticIntensityHeavy => 'Heavy';

  @override
  String get hapticIntensityHint =>
      'Scales impact strength across all categories. Tap a level to feel it.';

  @override
  String get hapticCategoriesSection => 'Feedback by Interaction';

  @override
  String get hapticCategoriesHint =>
      'Choose a different vibration pattern for each action type.';

  @override
  String get hapticCategoryNavigation => 'Navigation';

  @override
  String get hapticCategoryNavigationDesc =>
      'Switching tabs, dates, and drawers';

  @override
  String get hapticCategorySelection => 'Selection & Toggles';

  @override
  String get hapticCategorySelectionDesc =>
      'Chips, pickers, locks, and editor options';

  @override
  String get hapticCategoryCompletion => 'Completions';

  @override
  String get hapticCategoryCompletionDesc =>
      'Finishing tasks, habits, and focus sessions';

  @override
  String get hapticCategoryAction => 'Actions & Drag';

  @override
  String get hapticCategoryActionDesc =>
      'Creating items, reordering, and quick actions';

  @override
  String get hapticCategoryWarning => 'Warnings & Errors';

  @override
  String get hapticCategoryWarningDesc =>
      'Wrong PIN, invalid actions, and destructive alerts';

  @override
  String get hapticCategoryGame => 'Mini-Games';

  @override
  String get hapticCategoryGameDesc =>
      'Dino Jump, 2048, and Whack Meteor feedback';

  @override
  String hapticPatternPickerTitle(String category) {
    return 'Choose pattern for $category';
  }

  @override
  String get hapticPatternNone => 'None';

  @override
  String get hapticPatternNoneDesc => 'No vibration for this interaction';

  @override
  String get hapticPatternSwipe => 'Soft Swipe';

  @override
  String get hapticPatternSwipeDesc => 'Silky whoosh sound with a light sweep';

  @override
  String get hapticPatternSelectionClick => 'Selection Click';

  @override
  String get hapticPatternSelectionClickDesc => 'Crisp, ultra-light tick';

  @override
  String get hapticPatternLightImpact => 'Light Tap';

  @override
  String get hapticPatternLightImpactDesc => 'Soft and gentle bump';

  @override
  String get hapticPatternMediumImpact => 'Medium Pulse';

  @override
  String get hapticPatternMediumImpactDesc => 'Balanced tactile tap';

  @override
  String get hapticPatternHeavyImpact => 'Heavy Thump';

  @override
  String get hapticPatternHeavyImpactDesc => 'Strong, solid bump';

  @override
  String get hapticPatternVibrate => 'Classic Buzz';

  @override
  String get hapticPatternVibrateDesc => 'Standard short vibration';

  @override
  String get hapticPatternDoubleTap => 'Double Tap';

  @override
  String get hapticPatternDoubleTapDesc => 'Two quick gentle taps';

  @override
  String get hapticPatternSuccess => 'Success Pulse';

  @override
  String get hapticPatternSuccessDesc => 'Light tap followed by medium pop';

  @override
  String get hapticPatternWarning => 'Warning Double';

  @override
  String get hapticPatternWarningDesc => 'Two firm attention taps';

  @override
  String get hapticPatternError => 'Error Buzz';

  @override
  String get hapticPatternErrorDesc => 'Descending triple pulse alert';

  @override
  String get hapticResetDefaults => 'Reset to Defaults';

  @override
  String get hapticResetFeedback => 'Haptic settings reset to defaults';

  @override
  String get hapticPreviewTooltip => 'Preview pattern';

  @override
  String get hapticVibrationToggleTitle => 'Vibration';

  @override
  String get hapticVibrationToggleSubtitle =>
      'Native vibration motor feedback for each interaction';

  @override
  String get hapticSoundToggleTitle => 'Sound Effects';

  @override
  String get hapticSoundToggleSubtitle =>
      'Subtle click, pop, and chime sounds for feedback';

  @override
  String get dateYesterday => 'Yesterday';

  @override
  String taskTileCompletedOn(String when) {
    return 'Done $when';
  }

  @override
  String get todoFilterTooltip => 'Filter & sort';

  @override
  String get todoFilterTitle => 'Filter Tasks';

  @override
  String get todoFilterReset => 'Reset';

  @override
  String get todoFilterApply => 'Apply';

  @override
  String get todoFilterShowDatesTitle => 'Show dates on tasks';

  @override
  String get todoFilterShowDatesSubtitle =>
      'Display due dates and check-off dates';

  @override
  String get todoFilterDateBasisSection => 'Date basis';

  @override
  String get todoFilterDateBasisAny => 'Auto';

  @override
  String get todoFilterDateBasisDue => 'Due date';

  @override
  String get todoFilterDateBasisCompleted => 'Completed date';

  @override
  String get todoFilterDateSection => 'Date';

  @override
  String get todoFilterDateAll => 'All dates';

  @override
  String get todoFilterDateLast7Days => 'Last 7 days';

  @override
  String get todoFilterDateThisMonth => 'This month';

  @override
  String get todoFilterDateOverdue => 'Overdue';

  @override
  String get todoFilterDateNoDate => 'No date';

  @override
  String get todoFilterDatePick => 'Pick date';

  @override
  String get todoFilterDateRange => 'Date range';

  @override
  String get todoFilterStatusSection => 'Status';

  @override
  String get todoFilterPrioritySection => 'Priority';

  @override
  String get todoFilterAttributesSection => 'More';

  @override
  String get todoFilterRecurring => 'Recurring';

  @override
  String get todoFilterHasSubtasks => 'Has subtasks';

  @override
  String get todoFilterSortSection => 'Sort by';

  @override
  String get todoFilterSortDefault => 'Default';

  @override
  String get todoFilterSortDueSoonest => 'Due soonest';

  @override
  String get todoFilterSortPriority => 'Highest priority';

  @override
  String get todoFilterSortCompletedNewest => 'Completed newest';

  @override
  String get todoFilterSortCompletedOldest => 'Completed oldest';

  @override
  String get todoFilterSortTitleAZ => 'Title A–Z';

  @override
  String get todoFilterEmptyTitle => 'No matching tasks';

  @override
  String get todoFilterEmptySubtitle =>
      'Try adjusting or clearing your filters.';
}
