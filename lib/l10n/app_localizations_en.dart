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
  String get homeCompletedSection => 'COMPLETED';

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
  String get cloudBackupTitle => 'Cloud Backup (Cloudflare)';

  @override
  String get cloudBackupNotConfigured => 'Cloudflare backend is not configured';

  @override
  String get cloudBackupChecking => 'Checking cloud backup...';

  @override
  String cloudBackupLastMeta(String time, int notes, String size) {
    return 'Last: $time · $notes notes · $size';
  }

  @override
  String get cloudBackupEmpty => 'No encrypted backup on Cloudflare yet';

  @override
  String get cloudBackupRefreshTooltip => 'Refresh backup status';

  @override
  String get cloudBackupActionBackup => 'Backup';

  @override
  String get cloudBackupActionRestore => 'Restore';

  @override
  String cloudBackupUploadSuccess(int notes, String size) {
    return 'Encrypted backup saved to Cloudflare ($notes notes, $size).';
  }

  @override
  String cloudBackupUploadFailed(String error) {
    return 'Failed to upload cloud backup: $error';
  }

  @override
  String get cloudBackupRestoreTitle => 'Restore from Cloudflare?';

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
      'Your backup copy on Cloudflare Worker will be permanently deleted. Local data remains safe.';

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
  String get onboardingSlide1Title => 'Todo & Home Widget';

  @override
  String get onboardingSlide1Desc =>
      'Manage tasks, subtasks, priorities, and tags across lists with Google Tasks sync and an interactive home screen widget.';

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
  String get notesCopyText => 'Copy text';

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
}
