import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' show GlobalMaterialLocalizations;
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_id.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
      : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegates.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
    delegate,
    ...GlobalMaterialLocalizations.delegates,
  ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('id')
  ];

  /// The application title
  ///
  /// In en, this message translates to:
  /// **'hihuu'**
  String get appTitle;

  /// Title of the Settings screen
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settingsTitle;

  /// Section header for appearance settings
  ///
  /// In en, this message translates to:
  /// **'APPEARANCE'**
  String get settingsAppearanceSection;

  /// Title for the language picker setting
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get languageTitle;

  /// Title of the language picker dialog
  ///
  /// In en, this message translates to:
  /// **'Choose language'**
  String get languagePickerTitle;

  /// Option to follow the device system language
  ///
  /// In en, this message translates to:
  /// **'System default'**
  String get languageSystem;

  /// English language option
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get languageEnglish;

  /// Indonesian language option
  ///
  /// In en, this message translates to:
  /// **'Bahasa Indonesia'**
  String get languageIndonesian;

  /// No description provided for @commonCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get commonCancel;

  /// No description provided for @commonSave.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get commonSave;

  /// No description provided for @commonDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get commonDelete;

  /// No description provided for @commonClose.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get commonClose;

  /// No description provided for @commonOk.
  ///
  /// In en, this message translates to:
  /// **'OK'**
  String get commonOk;

  /// No description provided for @commonCreate.
  ///
  /// In en, this message translates to:
  /// **'Create'**
  String get commonCreate;

  /// No description provided for @commonDone.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get commonDone;

  /// No description provided for @commonUndo.
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get commonUndo;

  /// No description provided for @commonDismiss.
  ///
  /// In en, this message translates to:
  /// **'Dismiss'**
  String get commonDismiss;

  /// No description provided for @commonSearch.
  ///
  /// In en, this message translates to:
  /// **'Search'**
  String get commonSearch;

  /// No description provided for @commonToday.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get commonToday;

  /// No description provided for @commonTomorrow.
  ///
  /// In en, this message translates to:
  /// **'Tomorrow'**
  String get commonTomorrow;

  /// No description provided for @commonYesterday.
  ///
  /// In en, this message translates to:
  /// **'Yesterday'**
  String get commonYesterday;

  /// No description provided for @navTodo.
  ///
  /// In en, this message translates to:
  /// **'Todo'**
  String get navTodo;

  /// No description provided for @navCalendar.
  ///
  /// In en, this message translates to:
  /// **'Calendar'**
  String get navCalendar;

  /// No description provided for @navFocus.
  ///
  /// In en, this message translates to:
  /// **'Focus'**
  String get navFocus;

  /// No description provided for @navNotes.
  ///
  /// In en, this message translates to:
  /// **'Notes'**
  String get navNotes;

  /// No description provided for @navSettings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get navSettings;

  /// No description provided for @syncSyncing.
  ///
  /// In en, this message translates to:
  /// **'Syncing...'**
  String get syncSyncing;

  /// No description provided for @syncPending.
  ///
  /// In en, this message translates to:
  /// **'{count} pending sync'**
  String syncPending(int count);

  /// No description provided for @syncOffline.
  ///
  /// In en, this message translates to:
  /// **'Offline'**
  String get syncOffline;

  /// No description provided for @syncError.
  ///
  /// In en, this message translates to:
  /// **'Sync error'**
  String get syncError;

  /// No description provided for @syncSyncedAt.
  ///
  /// In en, this message translates to:
  /// **'Synced {time}'**
  String syncSyncedAt(String time);

  /// No description provided for @syncLocal.
  ///
  /// In en, this message translates to:
  /// **'Local'**
  String get syncLocal;

  /// No description provided for @offlineBannerLocal.
  ///
  /// In en, this message translates to:
  /// **'Offline · Local data'**
  String get offlineBannerLocal;

  /// No description provided for @offlineBannerPending.
  ///
  /// In en, this message translates to:
  /// **'Offline · {count} pending sync'**
  String offlineBannerPending(int count);

  /// No description provided for @offlineShowingLocal.
  ///
  /// In en, this message translates to:
  /// **'You\'re offline — showing local data'**
  String get offlineShowingLocal;

  /// No description provided for @homeTasksFallback.
  ///
  /// In en, this message translates to:
  /// **'Tasks'**
  String get homeTasksFallback;

  /// No description provided for @homeSearchTasksHint.
  ///
  /// In en, this message translates to:
  /// **'Search tasks...'**
  String get homeSearchTasksHint;

  /// No description provided for @homeSmartViewsTooltip.
  ///
  /// In en, this message translates to:
  /// **'Smart views'**
  String get homeSmartViewsTooltip;

  /// No description provided for @homeCloseSearchTooltip.
  ///
  /// In en, this message translates to:
  /// **'Close search'**
  String get homeCloseSearchTooltip;

  /// No description provided for @homeSyncNowTooltip.
  ///
  /// In en, this message translates to:
  /// **'Sync now'**
  String get homeSyncNowTooltip;

  /// No description provided for @homeNewList.
  ///
  /// In en, this message translates to:
  /// **'New list'**
  String get homeNewList;

  /// No description provided for @homeRenameList.
  ///
  /// In en, this message translates to:
  /// **'Rename list'**
  String get homeRenameList;

  /// No description provided for @homeReorderLists.
  ///
  /// In en, this message translates to:
  /// **'Reorder lists'**
  String get homeReorderLists;

  /// No description provided for @homeDeleteList.
  ///
  /// In en, this message translates to:
  /// **'Delete list'**
  String get homeDeleteList;

  /// No description provided for @homeArchiveList.
  ///
  /// In en, this message translates to:
  /// **'Archive list'**
  String get homeArchiveList;

  /// No description provided for @homeUnarchiveList.
  ///
  /// In en, this message translates to:
  /// **'Restore list'**
  String get homeUnarchiveList;

  /// No description provided for @homeArchivedListToast.
  ///
  /// In en, this message translates to:
  /// **'Archived \"{listTitle}\"'**
  String homeArchivedListToast(String listTitle);

  /// No description provided for @homeRestoredListToast.
  ///
  /// In en, this message translates to:
  /// **'Restored \"{listTitle}\"'**
  String homeRestoredListToast(String listTitle);

  /// No description provided for @homeManageListsTooltip.
  ///
  /// In en, this message translates to:
  /// **'Manage task lists'**
  String get homeManageListsTooltip;

  /// No description provided for @homeTaskListsDrawerTitle.
  ///
  /// In en, this message translates to:
  /// **'Task lists'**
  String get homeTaskListsDrawerTitle;

  /// No description provided for @homeActiveListsTab.
  ///
  /// In en, this message translates to:
  /// **'Active'**
  String get homeActiveListsTab;

  /// No description provided for @homeArchivedListsTab.
  ///
  /// In en, this message translates to:
  /// **'Archived'**
  String get homeArchivedListsTab;

  /// No description provided for @homeEmptyActiveListsTitle.
  ///
  /// In en, this message translates to:
  /// **'No active task lists'**
  String get homeEmptyActiveListsTitle;

  /// No description provided for @homeEmptyActiveListsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Create a new list or restore one from archive to organize your tasks.'**
  String get homeEmptyActiveListsSubtitle;

  /// No description provided for @homeEmptyArchivedListsTitle.
  ///
  /// In en, this message translates to:
  /// **'No archived lists'**
  String get homeEmptyArchivedListsTitle;

  /// No description provided for @homeEmptyArchivedListsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Lists you archive will be stored safely here.'**
  String get homeEmptyArchivedListsSubtitle;

  /// No description provided for @homeCreateListCta.
  ///
  /// In en, this message translates to:
  /// **'Create list'**
  String get homeCreateListCta;

  /// No description provided for @homeDeleteListTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete list?'**
  String get homeDeleteListTitle;

  /// No description provided for @homeDeleteListMessage.
  ///
  /// In en, this message translates to:
  /// **'Tasks inside \"{listTitle}\" will be permanently removed.'**
  String homeDeleteListMessage(String listTitle);

  /// No description provided for @homeListHint.
  ///
  /// In en, this message translates to:
  /// **'Work, Personal, Errands'**
  String get homeListHint;

  /// No description provided for @homeMovedToList.
  ///
  /// In en, this message translates to:
  /// **'Moved to \"{listTitle}\"'**
  String homeMovedToList(String listTitle);

  /// No description provided for @homeSkippedDate.
  ///
  /// In en, this message translates to:
  /// **'Skipped {date}'**
  String homeSkippedDate(String date);

  /// No description provided for @homeStoppedRepeating.
  ///
  /// In en, this message translates to:
  /// **'Stopped repeating from this date'**
  String get homeStoppedRepeating;

  /// No description provided for @homeCompletedSection.
  ///
  /// In en, this message translates to:
  /// **'Completed'**
  String get homeCompletedSection;

  /// No description provided for @homeUpcomingSection.
  ///
  /// In en, this message translates to:
  /// **'UPCOMING'**
  String get homeUpcomingSection;

  /// No description provided for @homeEmptySearchTitle.
  ///
  /// In en, this message translates to:
  /// **'No matching tasks'**
  String get homeEmptySearchTitle;

  /// No description provided for @homeEmptySearchSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Try a different keyword.'**
  String get homeEmptySearchSubtitle;

  /// No description provided for @homeEmptyTasksTitle.
  ///
  /// In en, this message translates to:
  /// **'Nothing left to do'**
  String get homeEmptyTasksTitle;

  /// No description provided for @homeEmptyTasksSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Capture a task below to keep it on your widget.'**
  String get homeEmptyTasksSubtitle;

  /// No description provided for @homeDoneNext.
  ///
  /// In en, this message translates to:
  /// **'Done · Next: {date}'**
  String homeDoneNext(String date);

  /// No description provided for @homeDeletedTask.
  ///
  /// In en, this message translates to:
  /// **'Deleted \"{title}\"'**
  String homeDeletedTask(String title);

  /// No description provided for @homeStarredChip.
  ///
  /// In en, this message translates to:
  /// **'Starred'**
  String get homeStarredChip;

  /// No description provided for @homeQuickAddHint.
  ///
  /// In en, this message translates to:
  /// **'Add task (tomorrow 14:00 !p1 #work)'**
  String get homeQuickAddHint;

  /// No description provided for @homeAddWithDetailsTooltip.
  ///
  /// In en, this message translates to:
  /// **'Add with details'**
  String get homeAddWithDetailsTooltip;

  /// No description provided for @homeAddTaskTooltip.
  ///
  /// In en, this message translates to:
  /// **'Add task'**
  String get homeAddTaskTooltip;

  /// No description provided for @searchHint.
  ///
  /// In en, this message translates to:
  /// **'Search tasks, notes, or events...'**
  String get searchHint;

  /// No description provided for @searchClearTooltip.
  ///
  /// In en, this message translates to:
  /// **'Clear search'**
  String get searchClearTooltip;

  /// No description provided for @searchFilterToday.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get searchFilterToday;

  /// No description provided for @searchFilterStarred.
  ///
  /// In en, this message translates to:
  /// **'Starred'**
  String get searchFilterStarred;

  /// No description provided for @searchFilterAll.
  ///
  /// In en, this message translates to:
  /// **'All Tasks'**
  String get searchFilterAll;

  /// No description provided for @searchFilterNotes.
  ///
  /// In en, this message translates to:
  /// **'Notes'**
  String get searchFilterNotes;

  /// No description provided for @searchEmptyView.
  ///
  /// In en, this message translates to:
  /// **'No items in this view yet.'**
  String get searchEmptyView;

  /// No description provided for @searchEmptyQuery.
  ///
  /// In en, this message translates to:
  /// **'No results for \"{query}\".'**
  String searchEmptyQuery(String query);

  /// No description provided for @searchSectionTasks.
  ///
  /// In en, this message translates to:
  /// **'TASKS'**
  String get searchSectionTasks;

  /// No description provided for @searchSectionNotes.
  ///
  /// In en, this message translates to:
  /// **'NOTES'**
  String get searchSectionNotes;

  /// No description provided for @searchSectionCalendar.
  ///
  /// In en, this message translates to:
  /// **'CALENDAR'**
  String get searchSectionCalendar;

  /// No description provided for @searchListFallback.
  ///
  /// In en, this message translates to:
  /// **'List'**
  String get searchListFallback;

  /// No description provided for @commonRefresh.
  ///
  /// In en, this message translates to:
  /// **'Refresh'**
  String get commonRefresh;

  /// No description provided for @commonRetry.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get commonRetry;

  /// No description provided for @commonUnlock.
  ///
  /// In en, this message translates to:
  /// **'Unlock'**
  String get commonUnlock;

  /// No description provided for @settingsGoogleAccount.
  ///
  /// In en, this message translates to:
  /// **'Google Account'**
  String get settingsGoogleAccount;

  /// No description provided for @settingsNotSignedIn.
  ///
  /// In en, this message translates to:
  /// **'Not signed in'**
  String get settingsNotSignedIn;

  /// No description provided for @settingsConnected.
  ///
  /// In en, this message translates to:
  /// **'Connected'**
  String get settingsConnected;

  /// No description provided for @settingsPermissionNeeded.
  ///
  /// In en, this message translates to:
  /// **'Permission needed'**
  String get settingsPermissionNeeded;

  /// No description provided for @settingsCalendarCount.
  ///
  /// In en, this message translates to:
  /// **'{count} calendar'**
  String settingsCalendarCount(int count);

  /// No description provided for @settingsCalendarsCount.
  ///
  /// In en, this message translates to:
  /// **'{count} calendars'**
  String settingsCalendarsCount(int count);

  /// No description provided for @settingsThemeModeSystem.
  ///
  /// In en, this message translates to:
  /// **'System'**
  String get settingsThemeModeSystem;

  /// No description provided for @settingsThemeModeLight.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get settingsThemeModeLight;

  /// No description provided for @settingsThemeModeDark.
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get settingsThemeModeDark;

  /// No description provided for @settingsThemeTitle.
  ///
  /// In en, this message translates to:
  /// **'Theme'**
  String get settingsThemeTitle;

  /// No description provided for @settingsThemeCustomColors.
  ///
  /// In en, this message translates to:
  /// **'Custom colors'**
  String get settingsThemeCustomColors;

  /// No description provided for @settingsAppIconTitle.
  ///
  /// In en, this message translates to:
  /// **'App icon'**
  String get settingsAppIconTitle;

  /// No description provided for @settingsAppIconSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Choose from 9 dino icon variations'**
  String get settingsAppIconSubtitle;

  /// No description provided for @settingsWidgetTitle.
  ///
  /// In en, this message translates to:
  /// **'Widget'**
  String get settingsWidgetTitle;

  /// No description provided for @settingsWidgetSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Customize home screen widget look and size'**
  String get settingsWidgetSubtitle;

  /// No description provided for @settingsConnectedServicesSection.
  ///
  /// In en, this message translates to:
  /// **'CONNECTED SERVICES'**
  String get settingsConnectedServicesSection;

  /// No description provided for @settingsSessionExpired.
  ///
  /// In en, this message translates to:
  /// **'Google session expired. Reconnect to resume sync.'**
  String get settingsSessionExpired;

  /// No description provided for @settingsReconnect.
  ///
  /// In en, this message translates to:
  /// **'Reconnect'**
  String get settingsReconnect;

  /// No description provided for @settingsConnect.
  ///
  /// In en, this message translates to:
  /// **'Connect'**
  String get settingsConnect;

  /// No description provided for @settingsSyncTasksTooltip.
  ///
  /// In en, this message translates to:
  /// **'Sync tasks'**
  String get settingsSyncTasksTooltip;

  /// No description provided for @settingsSyncCalendarTooltip.
  ///
  /// In en, this message translates to:
  /// **'Sync calendar'**
  String get settingsSyncCalendarTooltip;

  /// No description provided for @settingsActiveDevicesTitle.
  ///
  /// In en, this message translates to:
  /// **'Active devices'**
  String get settingsActiveDevicesTitle;

  /// No description provided for @settingsActiveDevicesSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Manage & revoke sessions on other devices'**
  String get settingsActiveDevicesSubtitle;

  /// No description provided for @settingsRemindersSection.
  ///
  /// In en, this message translates to:
  /// **'REMINDERS & ALARMS'**
  String get settingsRemindersSection;

  /// No description provided for @settingsAlarmsTitle.
  ///
  /// In en, this message translates to:
  /// **'Alarms & reminders'**
  String get settingsAlarmsTitle;

  /// No description provided for @settingsAlarmsOnCount.
  ///
  /// In en, this message translates to:
  /// **'On · {count} upcoming'**
  String settingsAlarmsOnCount(int count);

  /// No description provided for @settingsAlarmsOff.
  ///
  /// In en, this message translates to:
  /// **'Off'**
  String get settingsAlarmsOff;

  /// No description provided for @settingsSyncSection.
  ///
  /// In en, this message translates to:
  /// **'SYNC & PREFERENCES'**
  String get settingsSyncSection;

  /// No description provided for @settingsBackgroundSyncTitle.
  ///
  /// In en, this message translates to:
  /// **'Background widget sync'**
  String get settingsBackgroundSyncTitle;

  /// No description provided for @settingsEveryMinutes.
  ///
  /// In en, this message translates to:
  /// **'Every {minutes} min'**
  String settingsEveryMinutes(int minutes);

  /// No description provided for @settingsTaskListsTitle.
  ///
  /// In en, this message translates to:
  /// **'Task lists'**
  String get settingsTaskListsTitle;

  /// No description provided for @settingsSyncedCalendarsTitle.
  ///
  /// In en, this message translates to:
  /// **'Synced calendars'**
  String get settingsSyncedCalendarsTitle;

  /// No description provided for @settingsOfflineQueueTitle.
  ///
  /// In en, this message translates to:
  /// **'Offline sync queue'**
  String get settingsOfflineQueueTitle;

  /// No description provided for @settingsPendingChanges.
  ///
  /// In en, this message translates to:
  /// **'{count} changes'**
  String settingsPendingChanges(int count);

  /// No description provided for @settingsDataBackupSection.
  ///
  /// In en, this message translates to:
  /// **'DATA & BACKUP'**
  String get settingsDataBackupSection;

  /// No description provided for @settingsExportBackupTitle.
  ///
  /// In en, this message translates to:
  /// **'Export backup (JSON)'**
  String get settingsExportBackupTitle;

  /// No description provided for @settingsExportBackupSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Copy notes & focus sessions backup'**
  String get settingsExportBackupSubtitle;

  /// No description provided for @settingsExportBackupCopied.
  ///
  /// In en, this message translates to:
  /// **'Backup JSON copied to clipboard.'**
  String get settingsExportBackupCopied;

  /// No description provided for @settingsImportBackupTitle.
  ///
  /// In en, this message translates to:
  /// **'Import backup (JSON)'**
  String get settingsImportBackupTitle;

  /// No description provided for @settingsImportBackupSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Restore from JSON text'**
  String get settingsImportBackupSubtitle;

  /// No description provided for @settingsImportDialogTitle.
  ///
  /// In en, this message translates to:
  /// **'Import Backup JSON'**
  String get settingsImportDialogTitle;

  /// No description provided for @settingsImportDialogHint.
  ///
  /// In en, this message translates to:
  /// **'Paste backup JSON here...'**
  String get settingsImportDialogHint;

  /// No description provided for @settingsImportAction.
  ///
  /// In en, this message translates to:
  /// **'Import'**
  String get settingsImportAction;

  /// No description provided for @settingsImportSuccess.
  ///
  /// In en, this message translates to:
  /// **'Imported {notes} notes & {sessions} focus sessions.'**
  String settingsImportSuccess(int notes, int sessions);

  /// No description provided for @settingsImportFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed to import backup: {error}'**
  String settingsImportFailed(String error);

  /// No description provided for @settingsViewOnboardingTitle.
  ///
  /// In en, this message translates to:
  /// **'View Onboarding'**
  String get settingsViewOnboardingTitle;

  /// No description provided for @settingsViewOnboardingSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Quick guide to app features'**
  String get settingsViewOnboardingSubtitle;

  /// No description provided for @settingsSignOut.
  ///
  /// In en, this message translates to:
  /// **'Sign out'**
  String get settingsSignOut;

  /// No description provided for @settingsSignOutTitle.
  ///
  /// In en, this message translates to:
  /// **'Sign out?'**
  String get settingsSignOutTitle;

  /// No description provided for @settingsSignOutMessage.
  ///
  /// In en, this message translates to:
  /// **'Your Google Tasks and Calendar data will stop syncing until you sign in again.'**
  String get settingsSignOutMessage;

  /// No description provided for @noteLockTitle.
  ///
  /// In en, this message translates to:
  /// **'Notes PIN Lock'**
  String get noteLockTitle;

  /// No description provided for @noteLockChecking.
  ///
  /// In en, this message translates to:
  /// **'Checking status...'**
  String get noteLockChecking;

  /// No description provided for @noteLockActiveBio.
  ///
  /// In en, this message translates to:
  /// **'On · PIN & Biometrics'**
  String get noteLockActiveBio;

  /// No description provided for @noteLockActivePin.
  ///
  /// In en, this message translates to:
  /// **'On · Personal notes protected by PIN'**
  String get noteLockActivePin;

  /// No description provided for @noteLockInactive.
  ///
  /// In en, this message translates to:
  /// **'Off · Lock personal notes with a PIN'**
  String get noteLockInactive;

  /// No description provided for @noteLockDisabledMsg.
  ///
  /// In en, this message translates to:
  /// **'Notes PIN Lock disabled.'**
  String get noteLockDisabledMsg;

  /// No description provided for @noteLockEnabledMsg.
  ///
  /// In en, this message translates to:
  /// **'Notes PIN Lock enabled.'**
  String get noteLockEnabledMsg;

  /// No description provided for @noteLockBioTitle.
  ///
  /// In en, this message translates to:
  /// **'Unlock with Biometrics'**
  String get noteLockBioTitle;

  /// No description provided for @noteLockBioSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Fingerprint / face (PIN stays as fallback)'**
  String get noteLockBioSubtitle;

  /// No description provided for @noteLockBioReason.
  ///
  /// In en, this message translates to:
  /// **'Verify biometrics to enable this feature'**
  String get noteLockBioReason;

  /// No description provided for @noteLockBioFailed.
  ///
  /// In en, this message translates to:
  /// **'Biometric verification canceled or failed.'**
  String get noteLockBioFailed;

  /// No description provided for @noteLockBioEnabled.
  ///
  /// In en, this message translates to:
  /// **'Unlock Notes with biometrics enabled.'**
  String get noteLockBioEnabled;

  /// No description provided for @noteLockBioDisabled.
  ///
  /// In en, this message translates to:
  /// **'Unlock Notes with biometrics disabled.'**
  String get noteLockBioDisabled;

  /// No description provided for @cloudBackupTitle.
  ///
  /// In en, this message translates to:
  /// **'Cloud Backup'**
  String get cloudBackupTitle;

  /// No description provided for @cloudBackupNotConfigured.
  ///
  /// In en, this message translates to:
  /// **'Cloud backend is not configured'**
  String get cloudBackupNotConfigured;

  /// No description provided for @cloudBackupChecking.
  ///
  /// In en, this message translates to:
  /// **'Checking cloud backup...'**
  String get cloudBackupChecking;

  /// No description provided for @cloudBackupLastMeta.
  ///
  /// In en, this message translates to:
  /// **'Last: {time} · {notes} notes · {size}'**
  String cloudBackupLastMeta(String time, int notes, String size);

  /// No description provided for @cloudBackupEmpty.
  ///
  /// In en, this message translates to:
  /// **'No encrypted backup in cloud yet'**
  String get cloudBackupEmpty;

  /// No description provided for @cloudBackupRefreshTooltip.
  ///
  /// In en, this message translates to:
  /// **'Refresh backup status'**
  String get cloudBackupRefreshTooltip;

  /// No description provided for @cloudBackupActionBackup.
  ///
  /// In en, this message translates to:
  /// **'Backup'**
  String get cloudBackupActionBackup;

  /// No description provided for @cloudBackupActionRestore.
  ///
  /// In en, this message translates to:
  /// **'Restore'**
  String get cloudBackupActionRestore;

  /// No description provided for @cloudBackupUploadSuccess.
  ///
  /// In en, this message translates to:
  /// **'Encrypted backup saved to cloud ({notes} notes, {size}).'**
  String cloudBackupUploadSuccess(int notes, String size);

  /// No description provided for @cloudBackupUploadFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed to upload cloud backup: {error}'**
  String cloudBackupUploadFailed(String error);

  /// No description provided for @cloudBackupRestoreTitle.
  ///
  /// In en, this message translates to:
  /// **'Restore from cloud?'**
  String get cloudBackupRestoreTitle;

  /// No description provided for @cloudBackupRestoreMessage.
  ///
  /// In en, this message translates to:
  /// **'Notes and focus sessions from your cloud backup will be merged into this device.'**
  String get cloudBackupRestoreMessage;

  /// No description provided for @cloudBackupRestoreSuccess.
  ///
  /// In en, this message translates to:
  /// **'Restored {notes} notes & {sessions} focus sessions.'**
  String cloudBackupRestoreSuccess(int notes, int sessions);

  /// No description provided for @cloudBackupRestoreFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed to restore cloud backup: {error}'**
  String cloudBackupRestoreFailed(String error);

  /// No description provided for @cloudBackupDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete cloud backup?'**
  String get cloudBackupDeleteTitle;

  /// No description provided for @cloudBackupDeleteMessage.
  ///
  /// In en, this message translates to:
  /// **'Your backup copy in the cloud will be permanently deleted. Local data remains safe.'**
  String get cloudBackupDeleteMessage;

  /// No description provided for @cloudBackupDeleteSuccess.
  ///
  /// In en, this message translates to:
  /// **'Cloud backup deleted.'**
  String get cloudBackupDeleteSuccess;

  /// No description provided for @cloudBackupDeleteFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed to delete cloud backup: {error}'**
  String cloudBackupDeleteFailed(String error);

  /// No description provided for @pinSetTitle.
  ///
  /// In en, this message translates to:
  /// **'Set Notes PIN'**
  String get pinSetTitle;

  /// No description provided for @pinNewHint.
  ///
  /// In en, this message translates to:
  /// **'At least 4 digits'**
  String get pinNewHint;

  /// No description provided for @pinNewLabel.
  ///
  /// In en, this message translates to:
  /// **'New PIN'**
  String get pinNewLabel;

  /// No description provided for @pinConfirmHint.
  ///
  /// In en, this message translates to:
  /// **'Repeat PIN'**
  String get pinConfirmHint;

  /// No description provided for @pinConfirmLabel.
  ///
  /// In en, this message translates to:
  /// **'Confirm PIN'**
  String get pinConfirmLabel;

  /// No description provided for @pinMinDigitsError.
  ///
  /// In en, this message translates to:
  /// **'PIN must be at least 4 digits.'**
  String get pinMinDigitsError;

  /// No description provided for @pinMismatchError.
  ///
  /// In en, this message translates to:
  /// **'PIN confirmation does not match.'**
  String get pinMismatchError;

  /// No description provided for @pinVerifyTitle.
  ///
  /// In en, this message translates to:
  /// **'Enter Notes PIN'**
  String get pinVerifyTitle;

  /// No description provided for @pinEnterHint.
  ///
  /// In en, this message translates to:
  /// **'Enter PIN'**
  String get pinEnterHint;

  /// No description provided for @pinLockedOutError.
  ///
  /// In en, this message translates to:
  /// **'Too many attempts. Try again in {seconds} seconds.'**
  String pinLockedOutError(int seconds);

  /// No description provided for @pinWrongRemainingError.
  ///
  /// In en, this message translates to:
  /// **'Wrong PIN. Attempts remaining: {remaining}.'**
  String pinWrongRemainingError(int remaining);

  /// No description provided for @pinWrongError.
  ///
  /// In en, this message translates to:
  /// **'Wrong PIN. Try again.'**
  String get pinWrongError;

  /// No description provided for @pinUseBiometricsTooltip.
  ///
  /// In en, this message translates to:
  /// **'Use biometrics'**
  String get pinUseBiometricsTooltip;

  /// No description provided for @onboardingSkip.
  ///
  /// In en, this message translates to:
  /// **'Skip'**
  String get onboardingSkip;

  /// No description provided for @onboardingStart.
  ///
  /// In en, this message translates to:
  /// **'Get Started'**
  String get onboardingStart;

  /// No description provided for @onboardingNext.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get onboardingNext;

  /// No description provided for @onboardingSlide1Title.
  ///
  /// In en, this message translates to:
  /// **'Todo & Calendar'**
  String get onboardingSlide1Title;

  /// No description provided for @onboardingSlide1Desc.
  ///
  /// In en, this message translates to:
  /// **'Plan tasks, subtasks, and priorities right beside your calendar schedule, with interactive home screen widgets.'**
  String get onboardingSlide1Desc;

  /// No description provided for @onboardingSlide2Title.
  ///
  /// In en, this message translates to:
  /// **'Notes, Checklist & Links'**
  String get onboardingSlide2Title;

  /// No description provided for @onboardingSlide2Desc.
  ///
  /// In en, this message translates to:
  /// **'Capture ideas with checklists, rich text formatting, and link notes directly to related tasks.'**
  String get onboardingSlide2Desc;

  /// No description provided for @onboardingSlide3Title.
  ///
  /// In en, this message translates to:
  /// **'Focus & Productivity Streak'**
  String get onboardingSlide3Title;

  /// No description provided for @onboardingSlide3Desc.
  ///
  /// In en, this message translates to:
  /// **'Run a Pomodoro timer for any task, track daily focus minutes, and keep your productivity streak alive.'**
  String get onboardingSlide3Desc;

  /// No description provided for @sessionsTitle.
  ///
  /// In en, this message translates to:
  /// **'Active Devices'**
  String get sessionsTitle;

  /// No description provided for @sessionsLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed to load devices: {error}'**
  String sessionsLoadFailed(String error);

  /// No description provided for @sessionsRevokeTitle.
  ///
  /// In en, this message translates to:
  /// **'Revoke device session?'**
  String get sessionsRevokeTitle;

  /// No description provided for @sessionsRevokeMessage.
  ///
  /// In en, this message translates to:
  /// **'Device \"{label}\" will be signed out and will need to sign in again.'**
  String sessionsRevokeMessage(String label);

  /// No description provided for @sessionsRevokeAction.
  ///
  /// In en, this message translates to:
  /// **'Revoke'**
  String get sessionsRevokeAction;

  /// No description provided for @sessionsRevokedMsg.
  ///
  /// In en, this message translates to:
  /// **'Session \"{label}\" revoked.'**
  String sessionsRevokedMsg(String label);

  /// No description provided for @sessionsRevokeFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed to revoke session: {error}'**
  String sessionsRevokeFailed(String error);

  /// No description provided for @sessionsSignOutAllTitle.
  ///
  /// In en, this message translates to:
  /// **'Sign out from all devices?'**
  String get sessionsSignOutAllTitle;

  /// No description provided for @sessionsSignOutAllMessage.
  ///
  /// In en, this message translates to:
  /// **'All active sessions (including this device) will be revoked and you will need to sign in again.'**
  String get sessionsSignOutAllMessage;

  /// No description provided for @sessionsSignOutAllAction.
  ///
  /// In en, this message translates to:
  /// **'Sign Out All'**
  String get sessionsSignOutAllAction;

  /// No description provided for @sessionsSignOutAllButton.
  ///
  /// In en, this message translates to:
  /// **'Sign out from all devices'**
  String get sessionsSignOutAllButton;

  /// No description provided for @sessionsEmpty.
  ///
  /// In en, this message translates to:
  /// **'No active sessions found.'**
  String get sessionsEmpty;

  /// No description provided for @sessionsLastActive.
  ///
  /// In en, this message translates to:
  /// **'Last active {time}'**
  String sessionsLastActive(String time);

  /// No description provided for @sessionsThisDevice.
  ///
  /// In en, this message translates to:
  /// **'This device'**
  String get sessionsThisDevice;

  /// No description provided for @notesEmptyTrashTitle.
  ///
  /// In en, this message translates to:
  /// **'Empty Trash?'**
  String get notesEmptyTrashTitle;

  /// No description provided for @notesEmptyTrashMessage.
  ///
  /// In en, this message translates to:
  /// **'All {count} trashed note(s) will be permanently deleted.'**
  String notesEmptyTrashMessage(int count);

  /// No description provided for @notesEmptyTrashAction.
  ///
  /// In en, this message translates to:
  /// **'Empty'**
  String get notesEmptyTrashAction;

  /// No description provided for @notesUnpin.
  ///
  /// In en, this message translates to:
  /// **'Unpin'**
  String get notesUnpin;

  /// No description provided for @notesPinToTop.
  ///
  /// In en, this message translates to:
  /// **'Pin to top'**
  String get notesPinToTop;

  /// No description provided for @notesCopyText.
  ///
  /// In en, this message translates to:
  /// **'Copy note'**
  String get notesCopyText;

  /// No description provided for @notesCopyAsTitle.
  ///
  /// In en, this message translates to:
  /// **'Copy note as...'**
  String get notesCopyAsTitle;

  /// No description provided for @notesCopyMarkdownTitle.
  ///
  /// In en, this message translates to:
  /// **'Markdown'**
  String get notesCopyMarkdownTitle;

  /// No description provided for @notesCopyMarkdownSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Keeps # headings, **bold**, *italic*, and - [ ] checklists'**
  String get notesCopyMarkdownSubtitle;

  /// No description provided for @notesCopyPlainTextTitle.
  ///
  /// In en, this message translates to:
  /// **'Plain text'**
  String get notesCopyPlainTextTitle;

  /// No description provided for @notesCopyPlainTextSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Clean text without Markdown symbols'**
  String get notesCopyPlainTextSubtitle;

  /// No description provided for @notesCopiedMarkdown.
  ///
  /// In en, this message translates to:
  /// **'Note copied as Markdown'**
  String get notesCopiedMarkdown;

  /// No description provided for @notesCopiedPlainText.
  ///
  /// In en, this message translates to:
  /// **'Note copied as plain text'**
  String get notesCopiedPlainText;

  /// No description provided for @notesCopiedClipboard.
  ///
  /// In en, this message translates to:
  /// **'Note copied to clipboard'**
  String get notesCopiedClipboard;

  /// No description provided for @notesExportGoogleDocs.
  ///
  /// In en, this message translates to:
  /// **'Export to Google Docs'**
  String get notesExportGoogleDocs;

  /// No description provided for @notesExportingGoogleDocs.
  ///
  /// In en, this message translates to:
  /// **'Exporting to Google Docs...'**
  String get notesExportingGoogleDocs;

  /// No description provided for @notesExportedGoogleDocs.
  ///
  /// In en, this message translates to:
  /// **'Exported \"{name}\" to Google Docs'**
  String notesExportedGoogleDocs(String name);

  /// No description provided for @notesCopyLink.
  ///
  /// In en, this message translates to:
  /// **'Copy link'**
  String get notesCopyLink;

  /// No description provided for @notesDuplicate.
  ///
  /// In en, this message translates to:
  /// **'Duplicate'**
  String get notesDuplicate;

  /// No description provided for @notesUnarchive.
  ///
  /// In en, this message translates to:
  /// **'Unarchive'**
  String get notesUnarchive;

  /// No description provided for @notesArchive.
  ///
  /// In en, this message translates to:
  /// **'Archive'**
  String get notesArchive;

  /// No description provided for @notesArchived.
  ///
  /// In en, this message translates to:
  /// **'Note archived'**
  String get notesArchived;

  /// No description provided for @notesRestored.
  ///
  /// In en, this message translates to:
  /// **'Note restored'**
  String get notesRestored;

  /// No description provided for @notesMoveToTrash.
  ///
  /// In en, this message translates to:
  /// **'Move to Trash'**
  String get notesMoveToTrash;

  /// No description provided for @notesMovedToTrash.
  ///
  /// In en, this message translates to:
  /// **'Moved to Trash'**
  String get notesMovedToTrash;

  /// No description provided for @notesRestore.
  ///
  /// In en, this message translates to:
  /// **'Restore note'**
  String get notesRestore;

  /// No description provided for @notesDeleteForever.
  ///
  /// In en, this message translates to:
  /// **'Delete forever'**
  String get notesDeleteForever;

  /// No description provided for @notesNewTextNote.
  ///
  /// In en, this message translates to:
  /// **'New text note'**
  String get notesNewTextNote;

  /// No description provided for @notesNewChecklist.
  ///
  /// In en, this message translates to:
  /// **'New checklist'**
  String get notesNewChecklist;

  /// No description provided for @notesLockedTitle.
  ///
  /// In en, this message translates to:
  /// **'Notes Locked'**
  String get notesLockedTitle;

  /// No description provided for @notesLockedSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Enter your PIN to view your private notes.'**
  String get notesLockedSubtitle;

  /// No description provided for @notesUnlockButton.
  ///
  /// In en, this message translates to:
  /// **'Unlock Notes'**
  String get notesUnlockButton;

  /// No description provided for @notesUnlockWithPinButton.
  ///
  /// In en, this message translates to:
  /// **'Unlock with PIN'**
  String get notesUnlockWithPinButton;

  /// No description provided for @notesLockTooltip.
  ///
  /// In en, this message translates to:
  /// **'Lock Notes'**
  String get notesLockTooltip;

  /// No description provided for @notesSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search notes, tags, items...'**
  String get notesSearchHint;

  /// No description provided for @notesSearchTooltip.
  ///
  /// In en, this message translates to:
  /// **'Search notes'**
  String get notesSearchTooltip;

  /// No description provided for @notesListViewTooltip.
  ///
  /// In en, this message translates to:
  /// **'List view'**
  String get notesListViewTooltip;

  /// No description provided for @notesGridViewTooltip.
  ///
  /// In en, this message translates to:
  /// **'Grid view'**
  String get notesGridViewTooltip;

  /// No description provided for @notesSortTooltip.
  ///
  /// In en, this message translates to:
  /// **'Sort notes'**
  String get notesSortTooltip;

  /// No description provided for @notesTrashBanner.
  ///
  /// In en, this message translates to:
  /// **'{count} item(s) in Trash'**
  String notesTrashBanner(int count);

  /// No description provided for @notesPinnedSection.
  ///
  /// In en, this message translates to:
  /// **'PINNED'**
  String get notesPinnedSection;

  /// No description provided for @notesOthersSection.
  ///
  /// In en, this message translates to:
  /// **'OTHERS'**
  String get notesOthersSection;

  /// No description provided for @notesFabTooltip.
  ///
  /// In en, this message translates to:
  /// **'New note (long-press for checklist)'**
  String get notesFabTooltip;

  /// No description provided for @notesEmptyMatchTitle.
  ///
  /// In en, this message translates to:
  /// **'No matching notes'**
  String get notesEmptyMatchTitle;

  /// No description provided for @notesEmptyMatchSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Try a different keyword or clear your active filters.'**
  String get notesEmptyMatchSubtitle;

  /// No description provided for @notesEmptyAllTitle.
  ///
  /// In en, this message translates to:
  /// **'No notes yet'**
  String get notesEmptyAllTitle;

  /// No description provided for @notesEmptyAllSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Capture quick thoughts, meeting summaries, or checklists offline.'**
  String get notesEmptyAllSubtitle;

  /// No description provided for @notesEmptyPinnedTitle.
  ///
  /// In en, this message translates to:
  /// **'No pinned notes'**
  String get notesEmptyPinnedTitle;

  /// No description provided for @notesEmptyPinnedSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Pin important notes to keep them right at the top.'**
  String get notesEmptyPinnedSubtitle;

  /// No description provided for @notesEmptyChecklistTitle.
  ///
  /// In en, this message translates to:
  /// **'No checklists yet'**
  String get notesEmptyChecklistTitle;

  /// No description provided for @notesEmptyChecklistSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Add checklist items inside any note to track steps.'**
  String get notesEmptyChecklistSubtitle;

  /// No description provided for @notesEmptyArchiveTitle.
  ///
  /// In en, this message translates to:
  /// **'Archive is empty'**
  String get notesEmptyArchiveTitle;

  /// No description provided for @notesEmptyArchiveSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Archived notes stay out of your way until you need them.'**
  String get notesEmptyArchiveSubtitle;

  /// No description provided for @notesEmptyTrashStateTitle.
  ///
  /// In en, this message translates to:
  /// **'Trash is empty'**
  String get notesEmptyTrashStateTitle;

  /// No description provided for @notesEmptyTrashStateSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Notes you delete appear here so you can restore them anytime.'**
  String get notesEmptyTrashStateSubtitle;

  /// No description provided for @notesClearFilters.
  ///
  /// In en, this message translates to:
  /// **'Clear filters'**
  String get notesClearFilters;

  /// No description provided for @notesCreateNote.
  ///
  /// In en, this message translates to:
  /// **'Create note'**
  String get notesCreateNote;

  /// No description provided for @noteEditorAddTagTitle.
  ///
  /// In en, this message translates to:
  /// **'Add tag'**
  String get noteEditorAddTagTitle;

  /// No description provided for @noteEditorTagHint.
  ///
  /// In en, this message translates to:
  /// **'work, ideas, reading'**
  String get noteEditorTagHint;

  /// No description provided for @noteEditorAddAction.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get noteEditorAddAction;

  /// No description provided for @noteEditorOpenListFirst.
  ///
  /// In en, this message translates to:
  /// **'Open a task list first to create a task.'**
  String get noteEditorOpenListFirst;

  /// No description provided for @noteEditorAddedToTodo.
  ///
  /// In en, this message translates to:
  /// **'Added to your Todo list'**
  String get noteEditorAddedToTodo;

  /// No description provided for @noteEditorAddContentFirst.
  ///
  /// In en, this message translates to:
  /// **'Add content before exporting.'**
  String get noteEditorAddContentFirst;

  /// No description provided for @noteEditorDuplicated.
  ///
  /// In en, this message translates to:
  /// **'Note duplicated'**
  String get noteEditorDuplicated;

  /// No description provided for @noteEditorDeleteForeverTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete forever?'**
  String get noteEditorDeleteForeverTitle;

  /// No description provided for @noteEditorDeleteForeverMessage.
  ///
  /// In en, this message translates to:
  /// **'This note cannot be recovered after deletion.'**
  String get noteEditorDeleteForeverMessage;

  /// No description provided for @noteEditorBackTooltip.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get noteEditorBackTooltip;

  /// No description provided for @noteEditorPinTooltip.
  ///
  /// In en, this message translates to:
  /// **'Pin note'**
  String get noteEditorPinTooltip;

  /// No description provided for @noteEditorMoreTooltip.
  ///
  /// In en, this message translates to:
  /// **'More options'**
  String get noteEditorMoreTooltip;

  /// No description provided for @noteEditorSendToTodo.
  ///
  /// In en, this message translates to:
  /// **'Send to Todo'**
  String get noteEditorSendToTodo;

  /// No description provided for @noteEditorTitleHint.
  ///
  /// In en, this message translates to:
  /// **'Title'**
  String get noteEditorTitleHint;

  /// No description provided for @noteEditorChecklistHint.
  ///
  /// In en, this message translates to:
  /// **'Add checklist item'**
  String get noteEditorChecklistHint;

  /// No description provided for @noteEditorLinkTooltip.
  ///
  /// In en, this message translates to:
  /// **'Link Task / Note'**
  String get noteEditorLinkTooltip;

  /// No description provided for @noteEditorColorTooltip.
  ///
  /// In en, this message translates to:
  /// **'Note color'**
  String get noteEditorColorTooltip;

  /// No description provided for @noteEditorListItemHint.
  ///
  /// In en, this message translates to:
  /// **'List item'**
  String get noteEditorListItemHint;

  /// No description provided for @noteEditorRemoveItemTooltip.
  ///
  /// In en, this message translates to:
  /// **'Remove item'**
  String get noteEditorRemoveItemTooltip;

  /// No description provided for @calendarNoWritable.
  ///
  /// In en, this message translates to:
  /// **'No writable Google Calendar available.'**
  String get calendarNoWritable;

  /// No description provided for @calendarTitle.
  ///
  /// In en, this message translates to:
  /// **'Calendars'**
  String get calendarTitle;

  /// No description provided for @calendarNoSynced.
  ///
  /// In en, this message translates to:
  /// **'No calendars synced yet.'**
  String get calendarNoSynced;

  /// No description provided for @calendarEventSingular.
  ///
  /// In en, this message translates to:
  /// **'{count} event'**
  String calendarEventSingular(int count);

  /// No description provided for @calendarEventPlural.
  ///
  /// In en, this message translates to:
  /// **'{count} events'**
  String calendarEventPlural(int count);

  /// No description provided for @calendarTaskSingular.
  ///
  /// In en, this message translates to:
  /// **'{count} task'**
  String calendarTaskSingular(int count);

  /// No description provided for @calendarTaskPlural.
  ///
  /// In en, this message translates to:
  /// **'{count} tasks'**
  String calendarTaskPlural(int count);

  /// No description provided for @calendarFilterTooltip.
  ///
  /// In en, this message translates to:
  /// **'Filter calendars'**
  String get calendarFilterTooltip;

  /// No description provided for @calendarLayersVisibleCount.
  ///
  /// In en, this message translates to:
  /// **'{visible} of {total} shown'**
  String calendarLayersVisibleCount(int visible, int total);

  /// No description provided for @calendarLayersSelectAll.
  ///
  /// In en, this message translates to:
  /// **'Select all'**
  String get calendarLayersSelectAll;

  /// No description provided for @calendarLayersClearAll.
  ///
  /// In en, this message translates to:
  /// **'Uncheck all'**
  String get calendarLayersClearAll;

  /// No description provided for @calendarSyncTooltip.
  ///
  /// In en, this message translates to:
  /// **'Sync calendar'**
  String get calendarSyncTooltip;

  /// No description provided for @calendarNewEventTooltip.
  ///
  /// In en, this message translates to:
  /// **'New event'**
  String get calendarNewEventTooltip;

  /// No description provided for @calendarToday.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get calendarToday;

  /// No description provided for @calendarTodayBadge.
  ///
  /// In en, this message translates to:
  /// **'TODAY'**
  String get calendarTodayBadge;

  /// No description provided for @calendarPrevMonthTooltip.
  ///
  /// In en, this message translates to:
  /// **'Previous month'**
  String get calendarPrevMonthTooltip;

  /// No description provided for @calendarNextMonthTooltip.
  ///
  /// In en, this message translates to:
  /// **'Next month'**
  String get calendarNextMonthTooltip;

  /// No description provided for @calendarConnectTitle.
  ///
  /// In en, this message translates to:
  /// **'Connect Google Calendar'**
  String get calendarConnectTitle;

  /// No description provided for @calendarConnectSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Grant calendar access to view, create, and sync events with your Google account.'**
  String get calendarConnectSubtitle;

  /// No description provided for @calendarGrantAccess.
  ///
  /// In en, this message translates to:
  /// **'Grant Calendar access'**
  String get calendarGrantAccess;

  /// No description provided for @calendarEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'Nothing scheduled'**
  String get calendarEmptyTitle;

  /// No description provided for @calendarEmptySubtitle.
  ///
  /// In en, this message translates to:
  /// **'No events or due tasks on this date.'**
  String get calendarEmptySubtitle;

  /// No description provided for @calendarAddEvent.
  ///
  /// In en, this message translates to:
  /// **'Add event'**
  String get calendarAddEvent;

  /// No description provided for @calendarTasksDueSection.
  ///
  /// In en, this message translates to:
  /// **'TASKS DUE'**
  String get calendarTasksDueSection;

  /// No description provided for @focusPickTaskTitle.
  ///
  /// In en, this message translates to:
  /// **'Choose Task to Focus'**
  String get focusPickTaskTitle;

  /// No description provided for @focusNoActiveTasks.
  ///
  /// In en, this message translates to:
  /// **'No active tasks right now.'**
  String get focusNoActiveTasks;

  /// No description provided for @focusDurationDialogTitle.
  ///
  /// In en, this message translates to:
  /// **'Timer Duration'**
  String get focusDurationDialogTitle;

  /// No description provided for @focusModeFocus.
  ///
  /// In en, this message translates to:
  /// **'Focus'**
  String get focusModeFocus;

  /// No description provided for @focusModeShortBreak.
  ///
  /// In en, this message translates to:
  /// **'Short Break'**
  String get focusModeShortBreak;

  /// No description provided for @focusModeLongBreak.
  ///
  /// In en, this message translates to:
  /// **'Long Break'**
  String get focusModeLongBreak;

  /// No description provided for @focusTitle.
  ///
  /// In en, this message translates to:
  /// **'Focus & Stats'**
  String get focusTitle;

  /// No description provided for @focusDurationTooltip.
  ///
  /// In en, this message translates to:
  /// **'Set durations'**
  String get focusDurationTooltip;

  /// No description provided for @focusLinkTask.
  ///
  /// In en, this message translates to:
  /// **'Link a task'**
  String get focusLinkTask;

  /// No description provided for @focusResetTooltip.
  ///
  /// In en, this message translates to:
  /// **'Reset'**
  String get focusResetTooltip;

  /// No description provided for @focusPause.
  ///
  /// In en, this message translates to:
  /// **'Pause'**
  String get focusPause;

  /// No description provided for @focusStart.
  ///
  /// In en, this message translates to:
  /// **'Start'**
  String get focusStart;

  /// No description provided for @focusSkipTooltip.
  ///
  /// In en, this message translates to:
  /// **'Skip session'**
  String get focusSkipTooltip;

  /// No description provided for @focusStatsHeader.
  ///
  /// In en, this message translates to:
  /// **'Stats & Streak'**
  String get focusStatsHeader;

  /// No description provided for @focusDaysValue.
  ///
  /// In en, this message translates to:
  /// **'{count} days'**
  String focusDaysValue(int count);

  /// No description provided for @focusCurrentStreak.
  ///
  /// In en, this message translates to:
  /// **'Current Streak'**
  String get focusCurrentStreak;

  /// No description provided for @focusBestStreak.
  ///
  /// In en, this message translates to:
  /// **'Best Streak'**
  String get focusBestStreak;

  /// No description provided for @focusMinutesShort.
  ///
  /// In en, this message translates to:
  /// **'{count} min'**
  String focusMinutesShort(int count);

  /// No description provided for @focusTodayMinutes.
  ///
  /// In en, this message translates to:
  /// **'Focus Today'**
  String get focusTodayMinutes;

  /// No description provided for @focusTasksShort.
  ///
  /// In en, this message translates to:
  /// **'{count} tasks'**
  String focusTasksShort(int count);

  /// No description provided for @focusCompletedToday.
  ///
  /// In en, this message translates to:
  /// **'Done Today'**
  String get focusCompletedToday;

  /// No description provided for @focusLast7Days.
  ///
  /// In en, this message translates to:
  /// **'Last 7 Days'**
  String get focusLast7Days;

  /// No description provided for @focusChartFocus.
  ///
  /// In en, this message translates to:
  /// **'Focus'**
  String get focusChartFocus;

  /// No description provided for @focusChartTask.
  ///
  /// In en, this message translates to:
  /// **'Tasks'**
  String get focusChartTask;

  /// No description provided for @focusWeekMinutesTotal.
  ///
  /// In en, this message translates to:
  /// **'This week: {minutes} min'**
  String focusWeekMinutesTotal(int minutes);

  /// No description provided for @focusWeekTasksTotal.
  ///
  /// In en, this message translates to:
  /// **'This week: {count} tasks completed'**
  String focusWeekTasksTotal(int count);

  /// No description provided for @focusRecentSessions.
  ///
  /// In en, this message translates to:
  /// **'Recent Focus Sessions'**
  String get focusRecentSessions;

  /// No description provided for @focusFreeSession.
  ///
  /// In en, this message translates to:
  /// **'Free focus session'**
  String get focusFreeSession;

  /// No description provided for @focusNoWeekData.
  ///
  /// In en, this message translates to:
  /// **'No data for this week yet.'**
  String get focusNoWeekData;

  /// No description provided for @focusShieldTitle.
  ///
  /// In en, this message translates to:
  /// **'Focus Shield'**
  String get focusShieldTitle;

  /// No description provided for @focusShieldSubtitleOff.
  ///
  /// In en, this message translates to:
  /// **'Off · Tap to configure app blocking'**
  String get focusShieldSubtitleOff;

  /// No description provided for @focusShieldSubtitleNeedsPermission.
  ///
  /// In en, this message translates to:
  /// **'Permissions required to activate'**
  String get focusShieldSubtitleNeedsPermission;

  /// No description provided for @focusShieldSubtitleActive.
  ///
  /// In en, this message translates to:
  /// **'Active · Protecting your focus now'**
  String get focusShieldSubtitleActive;

  /// No description provided for @focusShieldSubtitleReadyBlacklist.
  ///
  /// In en, this message translates to:
  /// **'Ready · {count} apps blocked'**
  String focusShieldSubtitleReadyBlacklist(int count);

  /// No description provided for @focusShieldSubtitleReadyWhitelist.
  ///
  /// In en, this message translates to:
  /// **'Ready · {count} apps allowed'**
  String focusShieldSubtitleReadyWhitelist(int count);

  /// No description provided for @focusShieldSheetSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Prevent opening distracting apps while a focus session is running.'**
  String get focusShieldSheetSubtitle;

  /// No description provided for @focusShieldEnableLabel.
  ///
  /// In en, this message translates to:
  /// **'Enable Focus Shield'**
  String get focusShieldEnableLabel;

  /// No description provided for @focusShieldPermissionsHeader.
  ///
  /// In en, this message translates to:
  /// **'Required Permissions'**
  String get focusShieldPermissionsHeader;

  /// No description provided for @focusShieldUsageStatsTitle.
  ///
  /// In en, this message translates to:
  /// **'Usage Access'**
  String get focusShieldUsageStatsTitle;

  /// No description provided for @focusShieldUsageStatsDesc.
  ///
  /// In en, this message translates to:
  /// **'Detects which app is opened during focus mode.'**
  String get focusShieldUsageStatsDesc;

  /// No description provided for @focusShieldOverlayTitle.
  ///
  /// In en, this message translates to:
  /// **'Display Over Other Apps'**
  String get focusShieldOverlayTitle;

  /// No description provided for @focusShieldOverlayDesc.
  ///
  /// In en, this message translates to:
  /// **'Shows the focus blocker screen and countdown.'**
  String get focusShieldOverlayDesc;

  /// No description provided for @focusShieldGrant.
  ///
  /// In en, this message translates to:
  /// **'Allow'**
  String get focusShieldGrant;

  /// No description provided for @focusShieldGranted.
  ///
  /// In en, this message translates to:
  /// **'Granted'**
  String get focusShieldGranted;

  /// No description provided for @focusShieldModeHeader.
  ///
  /// In en, this message translates to:
  /// **'Block Mode'**
  String get focusShieldModeHeader;

  /// No description provided for @focusShieldModeBlacklist.
  ///
  /// In en, this message translates to:
  /// **'Block Selected'**
  String get focusShieldModeBlacklist;

  /// No description provided for @focusShieldModeWhitelist.
  ///
  /// In en, this message translates to:
  /// **'Block All'**
  String get focusShieldModeWhitelist;

  /// No description provided for @focusShieldModeBlacklistHint.
  ///
  /// In en, this message translates to:
  /// **'Only checked apps are blocked during focus sessions.'**
  String get focusShieldModeBlacklistHint;

  /// No description provided for @focusShieldModeWhitelistHint.
  ///
  /// In en, this message translates to:
  /// **'All apps are blocked except essential system apps and checked ones.'**
  String get focusShieldModeWhitelistHint;

  /// No description provided for @focusShieldSearchAppsHint.
  ///
  /// In en, this message translates to:
  /// **'Search apps...'**
  String get focusShieldSearchAppsHint;

  /// No description provided for @focusShieldNoAppsFound.
  ///
  /// In en, this message translates to:
  /// **'No apps found.'**
  String get focusShieldNoAppsFound;

  /// No description provided for @focusShieldSelectedCount.
  ///
  /// In en, this message translates to:
  /// **'{count} selected'**
  String focusShieldSelectedCount(int count);

  /// No description provided for @focusShieldEmergencyNote.
  ///
  /// In en, this message translates to:
  /// **'On the blocker screen, hold the exit button for 3 seconds for an emergency exit.'**
  String get focusShieldEmergencyNote;

  /// No description provided for @recurringDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete recurring task'**
  String get recurringDeleteTitle;

  /// No description provided for @recurringDeleteOnlyThis.
  ///
  /// In en, this message translates to:
  /// **'Only this occurrence'**
  String get recurringDeleteOnlyThis;

  /// No description provided for @recurringDeleteOnlyThisSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Skip {date} and keep the rest of the series.'**
  String recurringDeleteOnlyThisSubtitle(String date);

  /// No description provided for @recurringDeleteThisAndFollowing.
  ///
  /// In en, this message translates to:
  /// **'This and following'**
  String get recurringDeleteThisAndFollowing;

  /// No description provided for @recurringDeleteThisAndFollowingSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Stop repeating from {date} onward. Keep past history.'**
  String recurringDeleteThisAndFollowingSubtitle(String date);

  /// No description provided for @recurringDeleteAll.
  ///
  /// In en, this message translates to:
  /// **'All (including previous & future)'**
  String get recurringDeleteAll;

  /// No description provided for @recurringDeleteAllSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Permanently delete the entire recurring task.'**
  String get recurringDeleteAllSubtitle;

  /// No description provided for @linksCannotOpenUrl.
  ///
  /// In en, this message translates to:
  /// **'Unable to open link.'**
  String get linksCannotOpenUrl;

  /// No description provided for @linksNoteNotFound.
  ///
  /// In en, this message translates to:
  /// **'Note \"{title}\" was not found.'**
  String linksNoteNotFound(String title);

  /// No description provided for @linksTaskNotFound.
  ///
  /// In en, this message translates to:
  /// **'Task \"{title}\" was not found in active lists.'**
  String linksTaskNotFound(String title);

  /// No description provided for @linksPickerTitle.
  ///
  /// In en, this message translates to:
  /// **'Link Note or Task'**
  String get linksPickerTitle;

  /// No description provided for @linksPickerSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search notes or tasks...'**
  String get linksPickerSearchHint;

  /// No description provided for @linksPickerEmpty.
  ///
  /// In en, this message translates to:
  /// **'No items available to link.'**
  String get linksPickerEmpty;

  /// No description provided for @linksTypeNote.
  ///
  /// In en, this message translates to:
  /// **'Note'**
  String get linksTypeNote;

  /// No description provided for @linksTypeTask.
  ///
  /// In en, this message translates to:
  /// **'Task'**
  String get linksTypeTask;

  /// No description provided for @noteCardMoreChecklist.
  ///
  /// In en, this message translates to:
  /// **'+{count} more'**
  String noteCardMoreChecklist(int count);

  /// No description provided for @noteCardUntitledItem.
  ///
  /// In en, this message translates to:
  /// **'Untitled item'**
  String get noteCardUntitledItem;

  /// No description provided for @timeJustNow.
  ///
  /// In en, this message translates to:
  /// **'Just now'**
  String get timeJustNow;

  /// No description provided for @timeMinutesAgo.
  ///
  /// In en, this message translates to:
  /// **'{count}m ago'**
  String timeMinutesAgo(int count);

  /// No description provided for @timeYesterday.
  ///
  /// In en, this message translates to:
  /// **'Yesterday'**
  String get timeYesterday;

  /// No description provided for @taskTileNextDue.
  ///
  /// In en, this message translates to:
  /// **'Next: {due}'**
  String taskTileNextDue(String due);

  /// No description provided for @taskTileCollapseSubtasks.
  ///
  /// In en, this message translates to:
  /// **'Collapse subtasks'**
  String get taskTileCollapseSubtasks;

  /// No description provided for @taskTileSubtasksTooltip.
  ///
  /// In en, this message translates to:
  /// **'Subtasks'**
  String get taskTileSubtasksTooltip;

  /// No description provided for @taskTileAddSubtaskHint.
  ///
  /// In en, this message translates to:
  /// **'Add a subtask...'**
  String get taskTileAddSubtaskHint;

  /// No description provided for @taskTileAddSubtaskButton.
  ///
  /// In en, this message translates to:
  /// **'Add subtask'**
  String get taskTileAddSubtaskButton;

  /// No description provided for @dateToday.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get dateToday;

  /// No description provided for @dateTomorrow.
  ///
  /// In en, this message translates to:
  /// **'Tomorrow'**
  String get dateTomorrow;

  /// No description provided for @authHeadline.
  ///
  /// In en, this message translates to:
  /// **'Your whole day,\nquietly in sync.'**
  String get authHeadline;

  /// No description provided for @authSubtitle.
  ///
  /// In en, this message translates to:
  /// **'One calm space for your day.'**
  String get authSubtitle;

  /// No description provided for @authContinueWithGoogle.
  ///
  /// In en, this message translates to:
  /// **'Continue with Google'**
  String get authContinueWithGoogle;

  /// No description provided for @authPrivacyNote.
  ///
  /// In en, this message translates to:
  /// **'Your workspace stays private and encrypted in transit.'**
  String get authPrivacyNote;

  /// No description provided for @authTeaserTask1.
  ///
  /// In en, this message translates to:
  /// **'Send Q4 roadmap notes'**
  String get authTeaserTask1;

  /// No description provided for @authTeaserTask2.
  ///
  /// In en, this message translates to:
  /// **'Book dentist appointment'**
  String get authTeaserTask2;

  /// No description provided for @authTeaserTask3.
  ///
  /// In en, this message translates to:
  /// **'Order pour-over filters'**
  String get authTeaserTask3;

  /// No description provided for @authTeaserDayThu.
  ///
  /// In en, this message translates to:
  /// **'Thu'**
  String get authTeaserDayThu;

  /// No description provided for @calendarEventDetailsTitle.
  ///
  /// In en, this message translates to:
  /// **'Event details'**
  String get calendarEventDetailsTitle;

  /// No description provided for @calendarEventEditTitle.
  ///
  /// In en, this message translates to:
  /// **'Edit event'**
  String get calendarEventEditTitle;

  /// No description provided for @calendarEventNewTitle.
  ///
  /// In en, this message translates to:
  /// **'New event'**
  String get calendarEventNewTitle;

  /// No description provided for @calendarEventDeleteTooltip.
  ///
  /// In en, this message translates to:
  /// **'Delete event'**
  String get calendarEventDeleteTooltip;

  /// No description provided for @calendarEventTitleHint.
  ///
  /// In en, this message translates to:
  /// **'Event title'**
  String get calendarEventTitleHint;

  /// No description provided for @calendarEventAllDay.
  ///
  /// In en, this message translates to:
  /// **'All day'**
  String get calendarEventAllDay;

  /// No description provided for @calendarEventStarts.
  ///
  /// In en, this message translates to:
  /// **'Starts'**
  String get calendarEventStarts;

  /// No description provided for @calendarEventEnds.
  ///
  /// In en, this message translates to:
  /// **'Ends'**
  String get calendarEventEnds;

  /// No description provided for @calendarEventCalendarSection.
  ///
  /// In en, this message translates to:
  /// **'CALENDAR'**
  String get calendarEventCalendarSection;

  /// No description provided for @calendarEventCalendarLabel.
  ///
  /// In en, this message translates to:
  /// **'Calendar'**
  String get calendarEventCalendarLabel;

  /// No description provided for @calendarEventLocationHint.
  ///
  /// In en, this message translates to:
  /// **'Location (optional)'**
  String get calendarEventLocationHint;

  /// No description provided for @calendarEventNotesHint.
  ///
  /// In en, this message translates to:
  /// **'Notes (optional)'**
  String get calendarEventNotesHint;

  /// No description provided for @calendarEventSaveChanges.
  ///
  /// In en, this message translates to:
  /// **'Save changes'**
  String get calendarEventSaveChanges;

  /// No description provided for @calendarEventCreate.
  ///
  /// In en, this message translates to:
  /// **'Create event'**
  String get calendarEventCreate;

  /// No description provided for @taskEditorEditTitle.
  ///
  /// In en, this message translates to:
  /// **'Edit task'**
  String get taskEditorEditTitle;

  /// No description provided for @taskEditorNewTitle.
  ///
  /// In en, this message translates to:
  /// **'New task'**
  String get taskEditorNewTitle;

  /// No description provided for @taskEditorTitleHint.
  ///
  /// In en, this message translates to:
  /// **'What needs to be done?'**
  String get taskEditorTitleHint;

  /// No description provided for @taskEditorNotesHint.
  ///
  /// In en, this message translates to:
  /// **'Notes (optional)'**
  String get taskEditorNotesHint;

  /// No description provided for @taskEditorLinkAction.
  ///
  /// In en, this message translates to:
  /// **'Link Note / Task'**
  String get taskEditorLinkAction;

  /// No description provided for @taskEditorListSection.
  ///
  /// In en, this message translates to:
  /// **'LIST'**
  String get taskEditorListSection;

  /// No description provided for @taskEditorListLabel.
  ///
  /// In en, this message translates to:
  /// **'List'**
  String get taskEditorListLabel;

  /// No description provided for @taskEditorPrioritySection.
  ///
  /// In en, this message translates to:
  /// **'PRIORITY'**
  String get taskEditorPrioritySection;

  /// No description provided for @taskEditorDateTimeSection.
  ///
  /// In en, this message translates to:
  /// **'DATE & TIME'**
  String get taskEditorDateTimeSection;

  /// No description provided for @taskEditorNoDate.
  ///
  /// In en, this message translates to:
  /// **'No date'**
  String get taskEditorNoDate;

  /// No description provided for @taskEditorTime.
  ///
  /// In en, this message translates to:
  /// **'Time'**
  String get taskEditorTime;

  /// No description provided for @taskEditorClearTimeTooltip.
  ///
  /// In en, this message translates to:
  /// **'Clear time'**
  String get taskEditorClearTimeTooltip;

  /// No description provided for @taskEditorClearDateTooltip.
  ///
  /// In en, this message translates to:
  /// **'Clear date'**
  String get taskEditorClearDateTooltip;

  /// No description provided for @taskEditorReminderSet.
  ///
  /// In en, this message translates to:
  /// **'Reminder set for {time}'**
  String taskEditorReminderSet(String time);

  /// No description provided for @taskEditorReminderDefault.
  ///
  /// In en, this message translates to:
  /// **'Uses your default alarm time (Settings)'**
  String get taskEditorReminderDefault;

  /// No description provided for @taskEditorStarredTitle.
  ///
  /// In en, this message translates to:
  /// **'Starred task'**
  String get taskEditorStarredTitle;

  /// No description provided for @taskEditorStarredSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Highlight & show timer on Focus Pin'**
  String get taskEditorStarredSubtitle;

  /// No description provided for @taskEditorCountdownLabel.
  ///
  /// In en, this message translates to:
  /// **'Show countdown before deadline'**
  String get taskEditorCountdownLabel;

  /// No description provided for @taskEditorWindowAlways.
  ///
  /// In en, this message translates to:
  /// **'Always'**
  String get taskEditorWindowAlways;

  /// No description provided for @taskEditorSaveChanges.
  ///
  /// In en, this message translates to:
  /// **'Save changes'**
  String get taskEditorSaveChanges;

  /// No description provided for @taskEditorAddTask.
  ///
  /// In en, this message translates to:
  /// **'Add task'**
  String get taskEditorAddTask;

  /// No description provided for @taskEditorRepeatSection.
  ///
  /// In en, this message translates to:
  /// **'REPEAT'**
  String get taskEditorRepeatSection;

  /// No description provided for @taskEditorRepeatDaily.
  ///
  /// In en, this message translates to:
  /// **'Daily'**
  String get taskEditorRepeatDaily;

  /// No description provided for @taskEditorRepeatMonFri.
  ///
  /// In en, this message translates to:
  /// **'Mon–Fri'**
  String get taskEditorRepeatMonFri;

  /// No description provided for @taskEditorRepeatOff.
  ///
  /// In en, this message translates to:
  /// **'Off'**
  String get taskEditorRepeatOff;

  /// No description provided for @taskEditorRepeatFreqDay.
  ///
  /// In en, this message translates to:
  /// **'Day'**
  String get taskEditorRepeatFreqDay;

  /// No description provided for @taskEditorRepeatFreqWeek.
  ///
  /// In en, this message translates to:
  /// **'Week'**
  String get taskEditorRepeatFreqWeek;

  /// No description provided for @taskEditorRepeatFreqMonth.
  ///
  /// In en, this message translates to:
  /// **'Month'**
  String get taskEditorRepeatFreqMonth;

  /// No description provided for @taskEditorRepeatFreqYear.
  ///
  /// In en, this message translates to:
  /// **'Year'**
  String get taskEditorRepeatFreqYear;

  /// No description provided for @taskEditorRepeatEvery.
  ///
  /// In en, this message translates to:
  /// **'Every'**
  String get taskEditorRepeatEvery;

  /// No description provided for @taskEditorRepeatOnDay.
  ///
  /// In en, this message translates to:
  /// **'On day'**
  String get taskEditorRepeatOnDay;

  /// No description provided for @taskEditorRepeatOfMonth.
  ///
  /// In en, this message translates to:
  /// **'of the month'**
  String get taskEditorRepeatOfMonth;

  /// No description provided for @taskEditorRepeatStart.
  ///
  /// In en, this message translates to:
  /// **'Start'**
  String get taskEditorRepeatStart;

  /// No description provided for @taskEditorRepeatSetStart.
  ///
  /// In en, this message translates to:
  /// **'Set start'**
  String get taskEditorRepeatSetStart;

  /// No description provided for @taskEditorRepeatEnds.
  ///
  /// In en, this message translates to:
  /// **'Ends'**
  String get taskEditorRepeatEnds;

  /// No description provided for @taskEditorRepeatNever.
  ///
  /// In en, this message translates to:
  /// **'Never'**
  String get taskEditorRepeatNever;

  /// No description provided for @taskEditorRepeatOnDate.
  ///
  /// In en, this message translates to:
  /// **'On date'**
  String get taskEditorRepeatOnDate;

  /// No description provided for @taskEditorRepeatAfter.
  ///
  /// In en, this message translates to:
  /// **'After'**
  String get taskEditorRepeatAfter;

  /// No description provided for @taskEditorRepeatPickEndDate.
  ///
  /// In en, this message translates to:
  /// **'Pick end date'**
  String get taskEditorRepeatPickEndDate;

  /// No description provided for @taskEditorRepeatOccurrenceOne.
  ///
  /// In en, this message translates to:
  /// **'occurrence'**
  String get taskEditorRepeatOccurrenceOne;

  /// No description provided for @taskEditorRepeatOccurrenceMany.
  ///
  /// In en, this message translates to:
  /// **'occurrences'**
  String get taskEditorRepeatOccurrenceMany;

  /// No description provided for @taskViewEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get taskViewEdit;

  /// No description provided for @taskViewStatusCompleted.
  ///
  /// In en, this message translates to:
  /// **'Completed'**
  String get taskViewStatusCompleted;

  /// No description provided for @taskViewStatusOverdue.
  ///
  /// In en, this message translates to:
  /// **'Overdue'**
  String get taskViewStatusOverdue;

  /// No description provided for @taskViewStatusActive.
  ///
  /// In en, this message translates to:
  /// **'Active'**
  String get taskViewStatusActive;

  /// No description provided for @taskViewNotesLabel.
  ///
  /// In en, this message translates to:
  /// **'Notes'**
  String get taskViewNotesLabel;

  /// No description provided for @taskViewDueLabel.
  ///
  /// In en, this message translates to:
  /// **'Due'**
  String get taskViewDueLabel;

  /// No description provided for @taskViewRepeatLabel.
  ///
  /// In en, this message translates to:
  /// **'Repeat'**
  String get taskViewRepeatLabel;

  /// No description provided for @taskViewPriorityLabel.
  ///
  /// In en, this message translates to:
  /// **'Priority'**
  String get taskViewPriorityLabel;

  /// No description provided for @taskViewFocusPinLabel.
  ///
  /// In en, this message translates to:
  /// **'Focus Pin'**
  String get taskViewFocusPinLabel;

  /// No description provided for @taskViewDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete task?'**
  String get taskViewDeleteTitle;

  /// No description provided for @taskViewDeleteMessage.
  ///
  /// In en, this message translates to:
  /// **'\"{title}\" will be permanently deleted.'**
  String taskViewDeleteMessage(String title);

  /// No description provided for @nicknamePromptTitle.
  ///
  /// In en, this message translates to:
  /// **'What should we call you?'**
  String get nicknamePromptTitle;

  /// No description provided for @nicknamePromptSubtitle.
  ///
  /// In en, this message translates to:
  /// **'We\'ll use your nickname for fresh daily greetings every time you open the app.'**
  String get nicknamePromptSubtitle;

  /// No description provided for @nicknameEditTitle.
  ///
  /// In en, this message translates to:
  /// **'Nickname'**
  String get nicknameEditTitle;

  /// No description provided for @nicknameEditSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Used for your daily greeting on the Home screen.'**
  String get nicknameEditSubtitle;

  /// No description provided for @nicknameInputHint.
  ///
  /// In en, this message translates to:
  /// **'Enter your nickname'**
  String get nicknameInputHint;

  /// No description provided for @nicknameSkip.
  ///
  /// In en, this message translates to:
  /// **'Skip'**
  String get nicknameSkip;

  /// No description provided for @nicknameNotSet.
  ///
  /// In en, this message translates to:
  /// **'Not set'**
  String get nicknameNotSet;

  /// No description provided for @nicknameSavedFeedback.
  ///
  /// In en, this message translates to:
  /// **'Nickname saved'**
  String get nicknameSavedFeedback;

  /// No description provided for @nicknameClearedFeedback.
  ///
  /// In en, this message translates to:
  /// **'Nickname removed'**
  String get nicknameClearedFeedback;

  /// No description provided for @nicknameUseSuggestion.
  ///
  /// In en, this message translates to:
  /// **'Use \"{name}\"'**
  String nicknameUseSuggestion(String name);

  /// No description provided for @alarmSettingsTitle.
  ///
  /// In en, this message translates to:
  /// **'Alarms & reminders'**
  String get alarmSettingsTitle;

  /// No description provided for @alarmTaskAlarms.
  ///
  /// In en, this message translates to:
  /// **'Task alarms'**
  String get alarmTaskAlarms;

  /// No description provided for @alarmUpcomingScheduled.
  ///
  /// In en, this message translates to:
  /// **'{count} upcoming scheduled'**
  String alarmUpcomingScheduled(int count);

  /// No description provided for @alarmPaused.
  ///
  /// In en, this message translates to:
  /// **'Paused'**
  String get alarmPaused;

  /// No description provided for @alarmScheduleDefaultsSection.
  ///
  /// In en, this message translates to:
  /// **'SCHEDULE DEFAULTS'**
  String get alarmScheduleDefaultsSection;

  /// No description provided for @alarmNotifyBeforeDeadline.
  ///
  /// In en, this message translates to:
  /// **'Notify before deadline'**
  String get alarmNotifyBeforeDeadline;

  /// No description provided for @alarmLeadAtTime.
  ///
  /// In en, this message translates to:
  /// **'At time'**
  String get alarmLeadAtTime;

  /// No description provided for @alarmAllDayTimeTitle.
  ///
  /// In en, this message translates to:
  /// **'All-day task alarm time'**
  String get alarmAllDayTimeTitle;

  /// No description provided for @alarmAllDayTimeSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Used for tasks with a due date and no time'**
  String get alarmAllDayTimeSubtitle;

  /// No description provided for @alarmOnlyTimedTitle.
  ///
  /// In en, this message translates to:
  /// **'Only tasks with time'**
  String get alarmOnlyTimedTitle;

  /// No description provided for @alarmOnlyTimedSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Skip date-only tasks'**
  String get alarmOnlyTimedSubtitle;

  /// No description provided for @alarmBehaviorSection.
  ///
  /// In en, this message translates to:
  /// **'BEHAVIOR'**
  String get alarmBehaviorSection;

  /// No description provided for @alarmSnoozeDuration.
  ///
  /// In en, this message translates to:
  /// **'Snooze duration'**
  String get alarmSnoozeDuration;

  /// No description provided for @alarmExactModeTitle.
  ///
  /// In en, this message translates to:
  /// **'Exact alarm clock mode'**
  String get alarmExactModeTitle;

  /// No description provided for @alarmExactModeSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Wakes device reliably during Doze'**
  String get alarmExactModeSubtitle;

  /// No description provided for @alarmTestSent.
  ///
  /// In en, this message translates to:
  /// **'Test alarm notification sent'**
  String get alarmTestSent;

  /// No description provided for @alarmSendTest.
  ///
  /// In en, this message translates to:
  /// **'Send test alarm'**
  String get alarmSendTest;

  /// No description provided for @alarmUpcomingSection.
  ///
  /// In en, this message translates to:
  /// **'UPCOMING ({count})'**
  String alarmUpcomingSection(int count);

  /// No description provided for @alarmNotifPermTitle.
  ///
  /// In en, this message translates to:
  /// **'Notification permission required'**
  String get alarmNotifPermTitle;

  /// No description provided for @alarmExactPermTitle.
  ///
  /// In en, this message translates to:
  /// **'Exact alarm permission needed'**
  String get alarmExactPermTitle;

  /// No description provided for @alarmNotifPermSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Allow notifications so task reminders can alert you.'**
  String get alarmNotifPermSubtitle;

  /// No description provided for @alarmExactPermSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Allow exact alarms so reminders ring on time.'**
  String get alarmExactPermSubtitle;

  /// No description provided for @alarmAllowAction.
  ///
  /// In en, this message translates to:
  /// **'Allow'**
  String get alarmAllowAction;

  /// No description provided for @alarmOpenSettingsAction.
  ///
  /// In en, this message translates to:
  /// **'Open settings'**
  String get alarmOpenSettingsAction;

  /// No description provided for @appIconTitle.
  ///
  /// In en, this message translates to:
  /// **'App Icon'**
  String get appIconTitle;

  /// No description provided for @appIconIntro.
  ///
  /// In en, this message translates to:
  /// **'Choose your favorite app icon. The change will apply to your home screen once the launcher refreshes.'**
  String get appIconIntro;

  /// No description provided for @appIconChanged.
  ///
  /// In en, this message translates to:
  /// **'App icon changed to \"{label}\". Your launcher may take a few seconds to refresh.'**
  String appIconChanged(String label);

  /// No description provided for @appIconChangeFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed to change app icon.'**
  String get appIconChangeFailed;

  /// No description provided for @themeTitle.
  ///
  /// In en, this message translates to:
  /// **'Theme'**
  String get themeTitle;

  /// No description provided for @themePreviewSection.
  ///
  /// In en, this message translates to:
  /// **'PREVIEW'**
  String get themePreviewSection;

  /// No description provided for @themeCustomizeColorsCustomized.
  ///
  /// In en, this message translates to:
  /// **'Customize colors (Customized)'**
  String get themeCustomizeColorsCustomized;

  /// No description provided for @themeCustomizeColors.
  ///
  /// In en, this message translates to:
  /// **'Customize colors'**
  String get themeCustomizeColors;

  /// No description provided for @themeAppearanceModeSection.
  ///
  /// In en, this message translates to:
  /// **'APPEARANCE MODE'**
  String get themeAppearanceModeSection;

  /// No description provided for @themeModeSystem.
  ///
  /// In en, this message translates to:
  /// **'System'**
  String get themeModeSystem;

  /// No description provided for @themeModeLight.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get themeModeLight;

  /// No description provided for @themeModeDark.
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get themeModeDark;

  /// No description provided for @themeShapesSection.
  ///
  /// In en, this message translates to:
  /// **'{count} THEME SHAPES'**
  String themeShapesSection(int count);

  /// No description provided for @themeTapToPreview.
  ///
  /// In en, this message translates to:
  /// **'Tap to preview'**
  String get themeTapToPreview;

  /// No description provided for @themeMascotSection.
  ///
  /// In en, this message translates to:
  /// **'MASCOT'**
  String get themeMascotSection;

  /// No description provided for @themeDinoMascotTitle.
  ///
  /// In en, this message translates to:
  /// **'Misa Mascot'**
  String get themeDinoMascotTitle;

  /// No description provided for @themeDinoMascotSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Show the Misa character in empty states, focus timer, dynamic indicators & widgets'**
  String get themeDinoMascotSubtitle;

  /// No description provided for @themeCustomizerTitle.
  ///
  /// In en, this message translates to:
  /// **'Customize {name}'**
  String themeCustomizerTitle(String name);

  /// No description provided for @themeCustomizerReset.
  ///
  /// In en, this message translates to:
  /// **'Reset'**
  String get themeCustomizerReset;

  /// No description provided for @themeCustomizerLivePreviewSection.
  ///
  /// In en, this message translates to:
  /// **'LIVE PREVIEW'**
  String get themeCustomizerLivePreviewSection;

  /// No description provided for @themeCustomizerAccentSection.
  ///
  /// In en, this message translates to:
  /// **'ACCENT COLOR'**
  String get themeCustomizerAccentSection;

  /// No description provided for @themeCustomizerAccentLabel.
  ///
  /// In en, this message translates to:
  /// **'Accent color'**
  String get themeCustomizerAccentLabel;

  /// No description provided for @themeCustomizerCurrentAccent.
  ///
  /// In en, this message translates to:
  /// **'Current accent'**
  String get themeCustomizerCurrentAccent;

  /// No description provided for @themeCustomizerSurfacesSection.
  ///
  /// In en, this message translates to:
  /// **'SURFACES & BORDERS'**
  String get themeCustomizerSurfacesSection;

  /// No description provided for @themeCustomizerCanvasBg.
  ///
  /// In en, this message translates to:
  /// **'Canvas background'**
  String get themeCustomizerCanvasBg;

  /// No description provided for @themeCustomizerCardSurface.
  ///
  /// In en, this message translates to:
  /// **'Card surface'**
  String get themeCustomizerCardSurface;

  /// No description provided for @themeCustomizerBorderColor.
  ///
  /// In en, this message translates to:
  /// **'Border color'**
  String get themeCustomizerBorderColor;

  /// No description provided for @themeCustomizerThemeDefault.
  ///
  /// In en, this message translates to:
  /// **'Theme default'**
  String get themeCustomizerThemeDefault;

  /// No description provided for @themeCustomizerQuickCanvas.
  ///
  /// In en, this message translates to:
  /// **'Quick canvas tones'**
  String get themeCustomizerQuickCanvas;

  /// No description provided for @themeCustomizerResetAll.
  ///
  /// In en, this message translates to:
  /// **'Reset theme colors to default'**
  String get themeCustomizerResetAll;

  /// No description provided for @themeCustomizerDefault.
  ///
  /// In en, this message translates to:
  /// **'Default'**
  String get themeCustomizerDefault;

  /// No description provided for @themeCustomizerResetTooltip.
  ///
  /// In en, this message translates to:
  /// **'Reset to theme default'**
  String get themeCustomizerResetTooltip;

  /// No description provided for @themeCustomizerHexLabel.
  ///
  /// In en, this message translates to:
  /// **'Hex color'**
  String get themeCustomizerHexLabel;

  /// No description provided for @themeCustomizerApply.
  ///
  /// In en, this message translates to:
  /// **'Apply'**
  String get themeCustomizerApply;

  /// No description provided for @widgetGalleryTitle.
  ///
  /// In en, this message translates to:
  /// **'Widget Gallery'**
  String get widgetGalleryTitle;

  /// No description provided for @widgetGallerySyncTooltip.
  ///
  /// In en, this message translates to:
  /// **'Sync all widgets now'**
  String get widgetGallerySyncTooltip;

  /// No description provided for @widgetGallerySynced.
  ///
  /// In en, this message translates to:
  /// **'All widgets synced'**
  String get widgetGallerySynced;

  /// No description provided for @widgetGalleryIntro.
  ///
  /// In en, this message translates to:
  /// **'Tap a widget to customize background, opacity, and display.'**
  String get widgetGalleryIntro;

  /// No description provided for @widgetCategoryAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get widgetCategoryAll;

  /// No description provided for @widgetCategoryProductivity.
  ///
  /// In en, this message translates to:
  /// **'Productivity'**
  String get widgetCategoryProductivity;

  /// No description provided for @widgetCategoryClockMusic.
  ///
  /// In en, this message translates to:
  /// **'Clock & Music'**
  String get widgetCategoryClockMusic;

  /// No description provided for @widgetCategorySummary.
  ///
  /// In en, this message translates to:
  /// **'Summary'**
  String get widgetCategorySummary;

  /// No description provided for @widgetDefaultListTitle.
  ///
  /// In en, this message translates to:
  /// **'My Tasks'**
  String get widgetDefaultListTitle;

  /// No description provided for @widgetCustomSyncTooltip.
  ///
  /// In en, this message translates to:
  /// **'Sync widget now'**
  String get widgetCustomSyncTooltip;

  /// No description provided for @widgetCustomSynced.
  ///
  /// In en, this message translates to:
  /// **'Widget synced'**
  String get widgetCustomSynced;

  /// No description provided for @widgetCustomPinPrompt.
  ///
  /// In en, this message translates to:
  /// **'Follow the prompt to pin {title}.'**
  String widgetCustomPinPrompt(String title);

  /// No description provided for @widgetCustomPinFallback.
  ///
  /// In en, this message translates to:
  /// **'Add \"hihuu {title}\" from your launcher widgets.'**
  String widgetCustomPinFallback(String title);

  /// No description provided for @widgetCustomPinButton.
  ///
  /// In en, this message translates to:
  /// **'Pin {title} to home screen'**
  String widgetCustomPinButton(String title);

  /// No description provided for @widgetCustomBgSection.
  ///
  /// In en, this message translates to:
  /// **'BACKGROUND'**
  String get widgetCustomBgSection;

  /// No description provided for @widgetCustomBgColor.
  ///
  /// In en, this message translates to:
  /// **'Background color'**
  String get widgetCustomBgColor;

  /// No description provided for @widgetCustomBgAuto.
  ///
  /// In en, this message translates to:
  /// **'AUTO'**
  String get widgetCustomBgAuto;

  /// No description provided for @widgetCustomHexTooltip.
  ///
  /// In en, this message translates to:
  /// **'Custom hex color'**
  String get widgetCustomHexTooltip;

  /// No description provided for @widgetCustomOpacity.
  ///
  /// In en, this message translates to:
  /// **'Opacity'**
  String get widgetCustomOpacity;

  /// No description provided for @widgetCustomAppearanceSection.
  ///
  /// In en, this message translates to:
  /// **'APPEARANCE'**
  String get widgetCustomAppearanceSection;

  /// No description provided for @widgetCustomBaseTheme.
  ///
  /// In en, this message translates to:
  /// **'Base theme'**
  String get widgetCustomBaseTheme;

  /// No description provided for @widgetCustomAutoContrast.
  ///
  /// In en, this message translates to:
  /// **'Auto contrast active'**
  String get widgetCustomAutoContrast;

  /// No description provided for @widgetCustomAccentColor.
  ///
  /// In en, this message translates to:
  /// **'Accent color'**
  String get widgetCustomAccentColor;

  /// No description provided for @widgetCustomQuietFocusSection.
  ///
  /// In en, this message translates to:
  /// **'QUIET FOCUS'**
  String get widgetCustomQuietFocusSection;

  /// No description provided for @widgetCustomCategory.
  ///
  /// In en, this message translates to:
  /// **'Category'**
  String get widgetCustomCategory;

  /// No description provided for @widgetCustomAllCategories.
  ///
  /// In en, this message translates to:
  /// **'All Categories'**
  String get widgetCustomAllCategories;

  /// No description provided for @widgetCustomCountdownTrigger.
  ///
  /// In en, this message translates to:
  /// **'Countdown trigger'**
  String get widgetCustomCountdownTrigger;

  /// No description provided for @widgetCustomCountdownFormat.
  ///
  /// In en, this message translates to:
  /// **'Countdown format'**
  String get widgetCustomCountdownFormat;

  /// No description provided for @widgetCustomQuietDisplaySection.
  ///
  /// In en, this message translates to:
  /// **'QUIET DISPLAY'**
  String get widgetCustomQuietDisplaySection;

  /// No description provided for @widgetCustomAlignment.
  ///
  /// In en, this message translates to:
  /// **'Alignment'**
  String get widgetCustomAlignment;

  /// No description provided for @widgetCustomTypography.
  ///
  /// In en, this message translates to:
  /// **'Typography'**
  String get widgetCustomTypography;

  /// No description provided for @widgetCustomShowCategoryTitle.
  ///
  /// In en, this message translates to:
  /// **'Show category label'**
  String get widgetCustomShowCategoryTitle;

  /// No description provided for @widgetCustomShowCategorySubtitle.
  ///
  /// In en, this message translates to:
  /// **'Display list name next to the countdown'**
  String get widgetCustomShowCategorySubtitle;

  /// No description provided for @widgetCustomFocusPinSection.
  ///
  /// In en, this message translates to:
  /// **'FOCUS PIN (AUTO-ADVANCE QUEUE)'**
  String get widgetCustomFocusPinSection;

  /// No description provided for @widgetCustomListToMonitor.
  ///
  /// In en, this message translates to:
  /// **'List to monitor'**
  String get widgetCustomListToMonitor;

  /// No description provided for @widgetCustomPinnedTaskLabel.
  ///
  /// In en, this message translates to:
  /// **'Pinned task (shows urgent red when overdue)'**
  String get widgetCustomPinnedTaskLabel;

  /// No description provided for @widgetCustomPinnedTaskSheet.
  ///
  /// In en, this message translates to:
  /// **'Pinned task'**
  String get widgetCustomPinnedTaskSheet;

  /// No description provided for @widgetCustomNoneSelected.
  ///
  /// In en, this message translates to:
  /// **'None selected'**
  String get widgetCustomNoneSelected;

  /// No description provided for @widgetCustomTypographySection.
  ///
  /// In en, this message translates to:
  /// **'TYPOGRAPHY'**
  String get widgetCustomTypographySection;

  /// No description provided for @widgetCustomClockFont.
  ///
  /// In en, this message translates to:
  /// **'Clock font'**
  String get widgetCustomClockFont;

  /// No description provided for @widgetCustomSourceListSection.
  ///
  /// In en, this message translates to:
  /// **'SOURCE LIST'**
  String get widgetCustomSourceListSection;

  /// No description provided for @widgetCustomSourceListSheet.
  ///
  /// In en, this message translates to:
  /// **'Source list'**
  String get widgetCustomSourceListSheet;

  /// No description provided for @widgetCustomFollowActiveList.
  ///
  /// In en, this message translates to:
  /// **'Follow active list'**
  String get widgetCustomFollowActiveList;

  /// No description provided for @widgetCustomDisplaySection.
  ///
  /// In en, this message translates to:
  /// **'DISPLAY'**
  String get widgetCustomDisplaySection;

  /// No description provided for @widgetCustomCompactTitle.
  ///
  /// In en, this message translates to:
  /// **'Compact density'**
  String get widgetCustomCompactTitle;

  /// No description provided for @widgetCustomCompactSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Show more tasks in less space'**
  String get widgetCustomCompactSubtitle;

  /// No description provided for @widgetCustomDueDates.
  ///
  /// In en, this message translates to:
  /// **'Due dates'**
  String get widgetCustomDueDates;

  /// No description provided for @widgetCustomPriorityRings.
  ///
  /// In en, this message translates to:
  /// **'Priority rings'**
  String get widgetCustomPriorityRings;

  /// No description provided for @widgetCustomCompletedTasks.
  ///
  /// In en, this message translates to:
  /// **'Completed tasks'**
  String get widgetCustomCompletedTasks;

  /// No description provided for @widgetCustomSyncIntervalSection.
  ///
  /// In en, this message translates to:
  /// **'SYNC INTERVAL'**
  String get widgetCustomSyncIntervalSection;

  /// No description provided for @widgetCustomBgTitle.
  ///
  /// In en, this message translates to:
  /// **'Custom background'**
  String get widgetCustomBgTitle;

  /// No description provided for @widgetCustomHexColorLabel.
  ///
  /// In en, this message translates to:
  /// **'Hex color'**
  String get widgetCustomHexColorLabel;

  /// No description provided for @widgetCustomAutoFollowTheme.
  ///
  /// In en, this message translates to:
  /// **'Auto (follow base theme)'**
  String get widgetCustomAutoFollowTheme;

  /// No description provided for @widgetCustomUrgentBadge.
  ///
  /// In en, this message translates to:
  /// **'URGENT'**
  String get widgetCustomUrgentBadge;

  /// No description provided for @widgetCustomHoursBeforeDue.
  ///
  /// In en, this message translates to:
  /// **'Hours before due'**
  String get widgetCustomHoursBeforeDue;

  /// No description provided for @widgetCustomMinutesBeforeDue.
  ///
  /// In en, this message translates to:
  /// **'Minutes before due'**
  String get widgetCustomMinutesBeforeDue;

  /// No description provided for @widgetCustomUnitMin.
  ///
  /// In en, this message translates to:
  /// **'min'**
  String get widgetCustomUnitMin;

  /// No description provided for @widgetCustomUnitHr.
  ///
  /// In en, this message translates to:
  /// **'hr'**
  String get widgetCustomUnitHr;

  /// No description provided for @navHome.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get navHome;

  /// No description provided for @navHabits.
  ///
  /// In en, this message translates to:
  /// **'Habits'**
  String get navHabits;

  /// No description provided for @navbarSettingsTitle.
  ///
  /// In en, this message translates to:
  /// **'Navigation Bar'**
  String get navbarSettingsTitle;

  /// No description provided for @navbarSettingsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Reorder tabs and toggle optional Focus'**
  String get navbarSettingsSubtitle;

  /// No description provided for @navbarResetDefault.
  ///
  /// In en, this message translates to:
  /// **'Reset'**
  String get navbarResetDefault;

  /// No description provided for @navbarPreviewSection.
  ///
  /// In en, this message translates to:
  /// **'PREVIEW'**
  String get navbarPreviewSection;

  /// No description provided for @navbarShowFocusTitle.
  ///
  /// In en, this message translates to:
  /// **'Show Focus in navbar'**
  String get navbarShowFocusTitle;

  /// No description provided for @navbarShowFocusSubtitle.
  ///
  /// In en, this message translates to:
  /// **'When hidden, Focus is still reachable from Home'**
  String get navbarShowFocusSubtitle;

  /// No description provided for @navbarShowLabelsTitle.
  ///
  /// In en, this message translates to:
  /// **'Show labels in navbar'**
  String get navbarShowLabelsTitle;

  /// No description provided for @navbarShowLabelsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Display tab names below icons in the navigation bar'**
  String get navbarShowLabelsSubtitle;

  /// No description provided for @navbarOrderSection.
  ///
  /// In en, this message translates to:
  /// **'TAB ORDER'**
  String get navbarOrderSection;

  /// No description provided for @navbarHomePinnedSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Always pinned on the far left'**
  String get navbarHomePinnedSubtitle;

  /// No description provided for @navbarReorderHint.
  ///
  /// In en, this message translates to:
  /// **'Drag the handle on the right to reorder tabs.'**
  String get navbarReorderHint;

  /// No description provided for @dashboardGreetingMorning.
  ///
  /// In en, this message translates to:
  /// **'Good Morning'**
  String get dashboardGreetingMorning;

  /// No description provided for @dashboardGreetingAfternoon.
  ///
  /// In en, this message translates to:
  /// **'Good Afternoon'**
  String get dashboardGreetingAfternoon;

  /// No description provided for @dashboardGreetingEvening.
  ///
  /// In en, this message translates to:
  /// **'Good Evening'**
  String get dashboardGreetingEvening;

  /// No description provided for @dashboardGreetingNight.
  ///
  /// In en, this message translates to:
  /// **'Good Night'**
  String get dashboardGreetingNight;

  /// No description provided for @dashboardToday.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get dashboardToday;

  /// No description provided for @dashboardPreviousWeek.
  ///
  /// In en, this message translates to:
  /// **'Previous week'**
  String get dashboardPreviousWeek;

  /// No description provided for @dashboardNextWeek.
  ///
  /// In en, this message translates to:
  /// **'Next week'**
  String get dashboardNextWeek;

  /// No description provided for @dashboardFocusTitle.
  ///
  /// In en, this message translates to:
  /// **'Deep Focus'**
  String get dashboardFocusTitle;

  /// No description provided for @dashboardFocusSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Ready for a {minutes} min session'**
  String dashboardFocusSubtitle(int minutes);

  /// No description provided for @dashboardFocusRunning.
  ///
  /// In en, this message translates to:
  /// **'Session in progress'**
  String get dashboardFocusRunning;

  /// No description provided for @dashboardFocusPaused.
  ///
  /// In en, this message translates to:
  /// **'Session paused'**
  String get dashboardFocusPaused;

  /// No description provided for @dashboardFocusPause.
  ///
  /// In en, this message translates to:
  /// **'Pause'**
  String get dashboardFocusPause;

  /// No description provided for @dashboardFocusResume.
  ///
  /// In en, this message translates to:
  /// **'Resume'**
  String get dashboardFocusResume;

  /// No description provided for @dashboardStartFocus.
  ///
  /// In en, this message translates to:
  /// **'Start Focus'**
  String get dashboardStartFocus;

  /// No description provided for @dashboardSeeAll.
  ///
  /// In en, this message translates to:
  /// **'See all'**
  String get dashboardSeeAll;

  /// No description provided for @dashboardNoTodos.
  ///
  /// In en, this message translates to:
  /// **'No tasks for this day'**
  String get dashboardNoTodos;

  /// No description provided for @dashboardMoreItems.
  ///
  /// In en, this message translates to:
  /// **'+{count} more'**
  String dashboardMoreItems(int count);

  /// No description provided for @dashboardNoHabits.
  ///
  /// In en, this message translates to:
  /// **'No habits scheduled'**
  String get dashboardNoHabits;

  /// No description provided for @dashboardAddHabit.
  ///
  /// In en, this message translates to:
  /// **'Add habit'**
  String get dashboardAddHabit;

  /// No description provided for @dashboardRecentNotes.
  ///
  /// In en, this message translates to:
  /// **'Recent Notes'**
  String get dashboardRecentNotes;

  /// No description provided for @dashboardNoNotes.
  ///
  /// In en, this message translates to:
  /// **'No notes yet'**
  String get dashboardNoNotes;

  /// No description provided for @dashboardNotesLocked.
  ///
  /// In en, this message translates to:
  /// **'Notes are locked. Tap to unlock.'**
  String get dashboardNotesLocked;

  /// No description provided for @dashboardUntitledNote.
  ///
  /// In en, this message translates to:
  /// **'Untitled note'**
  String get dashboardUntitledNote;

  /// No description provided for @dashboardNewTodoTooltip.
  ///
  /// In en, this message translates to:
  /// **'New todo'**
  String get dashboardNewTodoTooltip;

  /// No description provided for @habitsTitle.
  ///
  /// In en, this message translates to:
  /// **'Habits'**
  String get habitsTitle;

  /// No description provided for @habitsTodayProgressTitle.
  ///
  /// In en, this message translates to:
  /// **'Today\'s progress'**
  String get habitsTodayProgressTitle;

  /// No description provided for @habitsProgressCount.
  ///
  /// In en, this message translates to:
  /// **'{done}/{total} done'**
  String habitsProgressCount(int done, int total);

  /// No description provided for @habitsShowActive.
  ///
  /// In en, this message translates to:
  /// **'Show active habits'**
  String get habitsShowActive;

  /// No description provided for @habitsShowArchived.
  ///
  /// In en, this message translates to:
  /// **'Show archived habits'**
  String get habitsShowArchived;

  /// No description provided for @habitsArchivedBanner.
  ///
  /// In en, this message translates to:
  /// **'ARCHIVED HABITS'**
  String get habitsArchivedBanner;

  /// No description provided for @habitsEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No habits yet'**
  String get habitsEmptyTitle;

  /// No description provided for @habitsEmptySubtitle.
  ///
  /// In en, this message translates to:
  /// **'Build small daily routines and track your streaks.'**
  String get habitsEmptySubtitle;

  /// No description provided for @habitsEmptyArchived.
  ///
  /// In en, this message translates to:
  /// **'No archived habits'**
  String get habitsEmptyArchived;

  /// No description provided for @habitsStreakDays.
  ///
  /// In en, this message translates to:
  /// **'{days}d'**
  String habitsStreakDays(int days);

  /// No description provided for @habitNewTitle.
  ///
  /// In en, this message translates to:
  /// **'New Habit'**
  String get habitNewTitle;

  /// No description provided for @habitEditTitle.
  ///
  /// In en, this message translates to:
  /// **'Edit Habit'**
  String get habitEditTitle;

  /// No description provided for @habitTitleLabel.
  ///
  /// In en, this message translates to:
  /// **'Habit name'**
  String get habitTitleLabel;

  /// No description provided for @habitTitleHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. Drink water, Read 20 mins'**
  String get habitTitleHint;

  /// No description provided for @habitDescriptionLabel.
  ///
  /// In en, this message translates to:
  /// **'Description (optional)'**
  String get habitDescriptionLabel;

  /// No description provided for @habitDescriptionHint.
  ///
  /// In en, this message translates to:
  /// **'Short motivation or reminder'**
  String get habitDescriptionHint;

  /// No description provided for @habitIconLabel.
  ///
  /// In en, this message translates to:
  /// **'ICON'**
  String get habitIconLabel;

  /// No description provided for @habitColorLabel.
  ///
  /// In en, this message translates to:
  /// **'COLOR'**
  String get habitColorLabel;

  /// No description provided for @habitFrequencyLabel.
  ///
  /// In en, this message translates to:
  /// **'FREQUENCY'**
  String get habitFrequencyLabel;

  /// No description provided for @habitFrequencyDaily.
  ///
  /// In en, this message translates to:
  /// **'Every day'**
  String get habitFrequencyDaily;

  /// No description provided for @habitFrequencySpecificDays.
  ///
  /// In en, this message translates to:
  /// **'Specific days'**
  String get habitFrequencySpecificDays;

  /// No description provided for @habitTargetCountLabel.
  ///
  /// In en, this message translates to:
  /// **'Daily target'**
  String get habitTargetCountLabel;

  /// No description provided for @habitTargetCountHint.
  ///
  /// In en, this message translates to:
  /// **'Times to complete per day'**
  String get habitTargetCountHint;

  /// No description provided for @habitArchive.
  ///
  /// In en, this message translates to:
  /// **'Archive habit'**
  String get habitArchive;

  /// No description provided for @habitUnarchive.
  ///
  /// In en, this message translates to:
  /// **'Unarchive habit'**
  String get habitUnarchive;

  /// No description provided for @habitDeleteConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete habit?'**
  String get habitDeleteConfirmTitle;

  /// No description provided for @habitDeleteConfirmMessage.
  ///
  /// In en, this message translates to:
  /// **'This will delete \"{title}\" and its history.'**
  String habitDeleteConfirmMessage(String title);

  /// No description provided for @notesFilterLocked.
  ///
  /// In en, this message translates to:
  /// **'Locked'**
  String get notesFilterLocked;

  /// No description provided for @notesLockNote.
  ///
  /// In en, this message translates to:
  /// **'Lock note'**
  String get notesLockNote;

  /// No description provided for @notesUnlockNote.
  ///
  /// In en, this message translates to:
  /// **'Unlock note'**
  String get notesUnlockNote;

  /// No description provided for @noteEditorBodyHint.
  ///
  /// In en, this message translates to:
  /// **'Write a note...'**
  String get noteEditorBodyHint;

  /// No description provided for @noteEditorChecklistHeader.
  ///
  /// In en, this message translates to:
  /// **'CHECKLIST  {done}/{total}'**
  String noteEditorChecklistHeader(int done, int total);

  /// No description provided for @noteEditorExistingTags.
  ///
  /// In en, this message translates to:
  /// **'EXISTING'**
  String get noteEditorExistingTags;

  /// No description provided for @noteEditorTrashBanner.
  ///
  /// In en, this message translates to:
  /// **'This note is in Trash. Restore it to make edits.'**
  String get noteEditorTrashBanner;

  /// No description provided for @backupRestoreTitle.
  ///
  /// In en, this message translates to:
  /// **'Backup & Restore'**
  String get backupRestoreTitle;

  /// No description provided for @backupRestoreSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Cloud backup, export & import JSON files'**
  String get backupRestoreSubtitle;

  /// No description provided for @backupSaveSuccess.
  ///
  /// In en, this message translates to:
  /// **'Backup file saved successfully.'**
  String get backupSaveSuccess;

  /// No description provided for @backupSaveFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed to save backup file: {error}'**
  String backupSaveFailed(String error);

  /// No description provided for @backupReadFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed to read backup file: {error}'**
  String backupReadFailed(String error);

  /// No description provided for @backupSignInAgain.
  ///
  /// In en, this message translates to:
  /// **'Sign in again'**
  String get backupSignInAgain;

  /// No description provided for @backupExportSection.
  ///
  /// In en, this message translates to:
  /// **'Export'**
  String get backupExportSection;

  /// No description provided for @backupExportFileTitle.
  ///
  /// In en, this message translates to:
  /// **'Export to File (.json)'**
  String get backupExportFileTitle;

  /// No description provided for @backupExportFileSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Save a backup copy to device storage'**
  String get backupExportFileSubtitle;

  /// No description provided for @backupImportSection.
  ///
  /// In en, this message translates to:
  /// **'Import'**
  String get backupImportSection;

  /// No description provided for @backupImportFileTitle.
  ///
  /// In en, this message translates to:
  /// **'Import from File (.json)'**
  String get backupImportFileTitle;

  /// No description provided for @backupImportFileSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Select a backup file from device storage'**
  String get backupImportFileSubtitle;

  /// No description provided for @authContinueLocal.
  ///
  /// In en, this message translates to:
  /// **'Continue without account'**
  String get authContinueLocal;

  /// No description provided for @authContinueLocalBadge.
  ///
  /// In en, this message translates to:
  /// **'Local only'**
  String get authContinueLocalBadge;

  /// No description provided for @settingsLocalModeBadge.
  ///
  /// In en, this message translates to:
  /// **'Local Mode (Offline)'**
  String get settingsLocalModeBadge;

  /// No description provided for @settingsConnectGoogle.
  ///
  /// In en, this message translates to:
  /// **'Connect Google'**
  String get settingsConnectGoogle;

  /// No description provided for @backupAutoDailyTitle.
  ///
  /// In en, this message translates to:
  /// **'Daily auto-backup'**
  String get backupAutoDailyTitle;

  /// No description provided for @backupAutoDailySubtitle.
  ///
  /// In en, this message translates to:
  /// **'Upload encrypted snapshot once a day when online'**
  String get backupAutoDailySubtitle;

  /// No description provided for @backupHistoryTitle.
  ///
  /// In en, this message translates to:
  /// **'SNAPSHOT HISTORY'**
  String get backupHistoryTitle;

  /// No description provided for @backupHistoryItemMeta.
  ///
  /// In en, this message translates to:
  /// **'{notes} notes · {habits} habits · {size}'**
  String backupHistoryItemMeta(int notes, int habits, String size);

  /// No description provided for @habitFrequencyWeeklyTarget.
  ///
  /// In en, this message translates to:
  /// **'Weekly target'**
  String get habitFrequencyWeeklyTarget;

  /// No description provided for @habitWeeklyTargetLabel.
  ///
  /// In en, this message translates to:
  /// **'Days per week'**
  String get habitWeeklyTargetLabel;

  /// No description provided for @habitReminderLabel.
  ///
  /// In en, this message translates to:
  /// **'Reminder'**
  String get habitReminderLabel;

  /// No description provided for @habitReminderNone.
  ///
  /// In en, this message translates to:
  /// **'No reminder set'**
  String get habitReminderNone;

  /// No description provided for @habitReminderSet.
  ///
  /// In en, this message translates to:
  /// **'Set time'**
  String get habitReminderSet;

  /// No description provided for @habitBestStreakLabel.
  ///
  /// In en, this message translates to:
  /// **'Best: {days}d'**
  String habitBestStreakLabel(int days);

  /// No description provided for @habitSkipToday.
  ///
  /// In en, this message translates to:
  /// **'Skip / Freeze today'**
  String get habitSkipToday;

  /// No description provided for @habitUnskipToday.
  ///
  /// In en, this message translates to:
  /// **'Undo skip today'**
  String get habitUnskipToday;

  /// No description provided for @habitSkippedBadge.
  ///
  /// In en, this message translates to:
  /// **'Skipped'**
  String get habitSkippedBadge;

  /// No description provided for @focusAutoStartBreakTitle.
  ///
  /// In en, this message translates to:
  /// **'Auto-start break'**
  String get focusAutoStartBreakTitle;

  /// No description provided for @focusAutoStartBreakSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Automatically start break when focus ends'**
  String get focusAutoStartBreakSubtitle;

  /// No description provided for @focusCompleteLinkedTask.
  ///
  /// In en, this message translates to:
  /// **'Complete linked task'**
  String get focusCompleteLinkedTask;

  /// No description provided for @focusTaskCompletedToast.
  ///
  /// In en, this message translates to:
  /// **'Linked task completed!'**
  String get focusTaskCompletedToast;

  /// No description provided for @dashboardNoEvents.
  ///
  /// In en, this message translates to:
  /// **'No events for this day'**
  String get dashboardNoEvents;

  /// No description provided for @dashboardConnectCalendar.
  ///
  /// In en, this message translates to:
  /// **'Connect Calendar'**
  String get dashboardConnectCalendar;

  /// No description provided for @dashboardSpeedDialHabit.
  ///
  /// In en, this message translates to:
  /// **'New habit'**
  String get dashboardSpeedDialHabit;

  /// No description provided for @dashboardSpeedDialNote.
  ///
  /// In en, this message translates to:
  /// **'New note'**
  String get dashboardSpeedDialNote;

  /// No description provided for @dashboardSpeedDialEvent.
  ///
  /// In en, this message translates to:
  /// **'New event'**
  String get dashboardSpeedDialEvent;

  /// No description provided for @calendarViewMonth.
  ///
  /// In en, this message translates to:
  /// **'Month'**
  String get calendarViewMonth;

  /// No description provided for @calendarViewWeek.
  ///
  /// In en, this message translates to:
  /// **'Week'**
  String get calendarViewWeek;

  /// No description provided for @calendarAgendaList.
  ///
  /// In en, this message translates to:
  /// **'Agenda list'**
  String get calendarAgendaList;

  /// No description provided for @calendarAgendaTimeline.
  ///
  /// In en, this message translates to:
  /// **'Hourly timeline'**
  String get calendarAgendaTimeline;

  /// No description provided for @calendarPermissionNeededForEvent.
  ///
  /// In en, this message translates to:
  /// **'Grant Calendar access first to create events.'**
  String get calendarPermissionNeededForEvent;

  /// No description provided for @habitsSelectedDayProgressTitle.
  ///
  /// In en, this message translates to:
  /// **'Progress for {date}'**
  String habitsSelectedDayProgressTitle(String date);

  /// No description provided for @habitsBackToToday.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get habitsBackToToday;

  /// No description provided for @homeQuickChipToday.
  ///
  /// In en, this message translates to:
  /// **'today'**
  String get homeQuickChipToday;

  /// No description provided for @homeQuickChipTomorrow.
  ///
  /// In en, this message translates to:
  /// **'tomorrow'**
  String get homeQuickChipTomorrow;

  /// No description provided for @homeQuickChipTag.
  ///
  /// In en, this message translates to:
  /// **'#work'**
  String get homeQuickChipTag;

  /// No description provided for @onboardingSlide4Title.
  ///
  /// In en, this message translates to:
  /// **'Focus, Sync & Offline'**
  String get onboardingSlide4Title;

  /// No description provided for @onboardingSlide4Desc.
  ///
  /// In en, this message translates to:
  /// **'Stay deep with Pomodoro & Focus Shield, work offline in Local Mode, and keep your data synced across devices.'**
  String get onboardingSlide4Desc;

  /// No description provided for @onboardingSlide2NewTitle.
  ///
  /// In en, this message translates to:
  /// **'Habits & Streaks'**
  String get onboardingSlide2NewTitle;

  /// No description provided for @onboardingSlide2NewDesc.
  ///
  /// In en, this message translates to:
  /// **'Build daily routines with weekly targets, gentle reminders, and streak freeze to keep momentum steady.'**
  String get onboardingSlide2NewDesc;

  /// No description provided for @onboardingSlide3NewTitle.
  ///
  /// In en, this message translates to:
  /// **'Notes & Journaling'**
  String get onboardingSlide3NewTitle;

  /// No description provided for @onboardingSlide3NewDesc.
  ///
  /// In en, this message translates to:
  /// **'Write Markdown notes with [[wikilinks]] and PIN lock, or reflect daily with guided journal templates and mood tracking.'**
  String get onboardingSlide3NewDesc;

  /// No description provided for @onboardingLanguageTitle.
  ///
  /// In en, this message translates to:
  /// **'Choose your language'**
  String get onboardingLanguageTitle;

  /// No description provided for @onboardingLanguageSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Pick the language that feels most like home. You can always switch it later in Settings.'**
  String get onboardingLanguageSubtitle;

  /// No description provided for @onboardingIntroTitle.
  ///
  /// In en, this message translates to:
  /// **'Hey, I\'m Misa!'**
  String get onboardingIntroTitle;

  /// No description provided for @onboardingIntroDesc.
  ///
  /// In en, this message translates to:
  /// **'Your dino buddy, full name Misaurus. Ooh, what\'s that in your hand? hihuu...'**
  String get onboardingIntroDesc;

  /// No description provided for @authDeckTodo.
  ///
  /// In en, this message translates to:
  /// **'Todo'**
  String get authDeckTodo;

  /// No description provided for @authDeckCalendar.
  ///
  /// In en, this message translates to:
  /// **'Calendar'**
  String get authDeckCalendar;

  /// No description provided for @authDeckHabits.
  ///
  /// In en, this message translates to:
  /// **'Habits'**
  String get authDeckHabits;

  /// No description provided for @authDeckNotes.
  ///
  /// In en, this message translates to:
  /// **'Notes'**
  String get authDeckNotes;

  /// No description provided for @authDeckJournal.
  ///
  /// In en, this message translates to:
  /// **'Journal'**
  String get authDeckJournal;

  /// No description provided for @authDeckEvent1.
  ///
  /// In en, this message translates to:
  /// **'Product design sync'**
  String get authDeckEvent1;

  /// No description provided for @authDeckEvent2.
  ///
  /// In en, this message translates to:
  /// **'Deep work block'**
  String get authDeckEvent2;

  /// No description provided for @authDeckEvent3.
  ///
  /// In en, this message translates to:
  /// **'Evening walk'**
  String get authDeckEvent3;

  /// No description provided for @authDeckHabit1.
  ///
  /// In en, this message translates to:
  /// **'Read 20 pages'**
  String get authDeckHabit1;

  /// No description provided for @authDeckHabit2.
  ///
  /// In en, this message translates to:
  /// **'Morning stretch'**
  String get authDeckHabit2;

  /// No description provided for @authDeckNoteTitle.
  ///
  /// In en, this message translates to:
  /// **'Weekly plan'**
  String get authDeckNoteTitle;

  /// No description provided for @authDeckNoteLine1.
  ///
  /// In en, this message translates to:
  /// **'Finalize launch checklist'**
  String get authDeckNoteLine1;

  /// No description provided for @authDeckNoteTag.
  ///
  /// In en, this message translates to:
  /// **'[[Launch]]'**
  String get authDeckNoteTag;

  /// No description provided for @authDeckJournalTitle.
  ///
  /// In en, this message translates to:
  /// **'Daily reflection'**
  String get authDeckJournalTitle;

  /// No description provided for @authDeckJournalBody.
  ///
  /// In en, this message translates to:
  /// **'Kept focus calm today. One small habit at a time adds up.'**
  String get authDeckJournalBody;

  /// No description provided for @authDeckJournalMood.
  ///
  /// In en, this message translates to:
  /// **'Calm'**
  String get authDeckJournalMood;

  /// No description provided for @settingsGeneralSection.
  ///
  /// In en, this message translates to:
  /// **'GENERAL & REMINDERS'**
  String get settingsGeneralSection;

  /// No description provided for @settingsSecuritySection.
  ///
  /// In en, this message translates to:
  /// **'SECURITY & PRIVACY'**
  String get settingsSecuritySection;

  /// No description provided for @settingsAboutSection.
  ///
  /// In en, this message translates to:
  /// **'ABOUT & HELP'**
  String get settingsAboutSection;

  /// No description provided for @settingsSyncOverviewSection.
  ///
  /// In en, this message translates to:
  /// **'SYNC & SERVICES'**
  String get settingsSyncOverviewSection;

  /// No description provided for @settingsAppVersionTitle.
  ///
  /// In en, this message translates to:
  /// **'Version'**
  String get settingsAppVersionTitle;

  /// No description provided for @settingsSyncIntervalShort.
  ///
  /// In en, this message translates to:
  /// **'Interval'**
  String get settingsSyncIntervalShort;

  /// No description provided for @settingsListsShort.
  ///
  /// In en, this message translates to:
  /// **'Lists'**
  String get settingsListsShort;

  /// No description provided for @settingsCalendarsShort.
  ///
  /// In en, this message translates to:
  /// **'Calendars'**
  String get settingsCalendarsShort;

  /// No description provided for @settingsMinutesShort.
  ///
  /// In en, this message translates to:
  /// **'{minutes}m'**
  String settingsMinutesShort(int minutes);

  /// No description provided for @settingsFontTitle.
  ///
  /// In en, this message translates to:
  /// **'Font'**
  String get settingsFontTitle;

  /// No description provided for @settingsFontPickerTitle.
  ///
  /// In en, this message translates to:
  /// **'Choose font'**
  String get settingsFontPickerTitle;

  /// No description provided for @settingsFontPreviewLabel.
  ///
  /// In en, this message translates to:
  /// **'PREVIEW'**
  String get settingsFontPreviewLabel;

  /// No description provided for @settingsFontPreviewHeading.
  ///
  /// In en, this message translates to:
  /// **'Plan your day calmly'**
  String get settingsFontPreviewHeading;

  /// No description provided for @settingsFontPreviewBody.
  ///
  /// In en, this message translates to:
  /// **'Finish the sprint review, pick up groceries, and read 20 pages tonight.'**
  String get settingsFontPreviewBody;

  /// No description provided for @settingsFontApply.
  ///
  /// In en, this message translates to:
  /// **'Apply font'**
  String get settingsFontApply;

  /// No description provided for @settingsFontSystemName.
  ///
  /// In en, this message translates to:
  /// **'System Default'**
  String get settingsFontSystemName;

  /// No description provided for @settingsFontCategorySystem.
  ///
  /// In en, this message translates to:
  /// **'System'**
  String get settingsFontCategorySystem;

  /// No description provided for @settingsFontCategorySans.
  ///
  /// In en, this message translates to:
  /// **'Sans Serif'**
  String get settingsFontCategorySans;

  /// No description provided for @settingsFontCategoryRounded.
  ///
  /// In en, this message translates to:
  /// **'Rounded'**
  String get settingsFontCategoryRounded;

  /// No description provided for @settingsFontCategoryGeometric.
  ///
  /// In en, this message translates to:
  /// **'Geometric'**
  String get settingsFontCategoryGeometric;

  /// No description provided for @settingsFontCategorySerif.
  ///
  /// In en, this message translates to:
  /// **'Serif'**
  String get settingsFontCategorySerif;

  /// No description provided for @settingsFontCategoryMono.
  ///
  /// In en, this message translates to:
  /// **'Monospace'**
  String get settingsFontCategoryMono;

  /// No description provided for @habitTimeOfDayLabel.
  ///
  /// In en, this message translates to:
  /// **'TIME OF DAY'**
  String get habitTimeOfDayLabel;

  /// No description provided for @habitTimeOfDayMorning.
  ///
  /// In en, this message translates to:
  /// **'Morning'**
  String get habitTimeOfDayMorning;

  /// No description provided for @habitTimeOfDayAfternoon.
  ///
  /// In en, this message translates to:
  /// **'Afternoon'**
  String get habitTimeOfDayAfternoon;

  /// No description provided for @habitTimeOfDayEvening.
  ///
  /// In en, this message translates to:
  /// **'Evening'**
  String get habitTimeOfDayEvening;

  /// No description provided for @habitTimeOfDayNight.
  ///
  /// In en, this message translates to:
  /// **'Night'**
  String get habitTimeOfDayNight;

  /// No description provided for @habitTimeOfDayAnytime.
  ///
  /// In en, this message translates to:
  /// **'Anytime'**
  String get habitTimeOfDayAnytime;

  /// No description provided for @habitsStreakWeeks.
  ///
  /// In en, this message translates to:
  /// **'{weeks}w'**
  String habitsStreakWeeks(int weeks);

  /// No description provided for @habitBestStreakWeeksLabel.
  ///
  /// In en, this message translates to:
  /// **'Best: {weeks}w'**
  String habitBestStreakWeeksLabel(int weeks);

  /// No description provided for @habitsRestDaySectionTitle.
  ///
  /// In en, this message translates to:
  /// **'Rest day ({count})'**
  String habitsRestDaySectionTitle(int count);

  /// No description provided for @habitsRestDayBadge.
  ///
  /// In en, this message translates to:
  /// **'Rest day'**
  String get habitsRestDayBadge;

  /// No description provided for @habitsReorderTooltip.
  ///
  /// In en, this message translates to:
  /// **'Reorder habits'**
  String get habitsReorderTooltip;

  /// No description provided for @habitsReorderDone.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get habitsReorderDone;

  /// No description provided for @habitsReorderBanner.
  ///
  /// In en, this message translates to:
  /// **'Drag handles to change habit order'**
  String get habitsReorderBanner;

  /// No description provided for @habitsSwipeCompleteLabel.
  ///
  /// In en, this message translates to:
  /// **'Complete'**
  String get habitsSwipeCompleteLabel;

  /// No description provided for @habitsSwipeIncrementLabel.
  ///
  /// In en, this message translates to:
  /// **'+1'**
  String get habitsSwipeIncrementLabel;

  /// No description provided for @habitsSwipeSkipLabel.
  ///
  /// In en, this message translates to:
  /// **'Skip'**
  String get habitsSwipeSkipLabel;

  /// No description provided for @habitsSwipeUnskipLabel.
  ///
  /// In en, this message translates to:
  /// **'Unskip'**
  String get habitsSwipeUnskipLabel;

  /// No description provided for @habitsUndoAction.
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get habitsUndoAction;

  /// No description provided for @habitsCompletedSnackbar.
  ///
  /// In en, this message translates to:
  /// **'Completed \"{title}\"'**
  String habitsCompletedSnackbar(String title);

  /// No description provided for @habitsIncrementedSnackbar.
  ///
  /// In en, this message translates to:
  /// **'\"{title}\" ({count}/{target})'**
  String habitsIncrementedSnackbar(String title, int count, int target);

  /// No description provided for @habitsSkippedSnackbar.
  ///
  /// In en, this message translates to:
  /// **'Skipped \"{title}\"'**
  String habitsSkippedSnackbar(String title);

  /// No description provided for @habitsUnskippedSnackbar.
  ///
  /// In en, this message translates to:
  /// **'Removed skip for \"{title}\"'**
  String habitsUnskippedSnackbar(String title);

  /// No description provided for @habitsDecrementTooltip.
  ///
  /// In en, this message translates to:
  /// **'Decrease count'**
  String get habitsDecrementTooltip;

  /// No description provided for @habitsSummary7d.
  ///
  /// In en, this message translates to:
  /// **'7d: {percent}%'**
  String habitsSummary7d(int percent);

  /// No description provided for @habitsSummary30d.
  ///
  /// In en, this message translates to:
  /// **'30d: {percent}%'**
  String habitsSummary30d(int percent);

  /// No description provided for @habitDetailCurrentStreak.
  ///
  /// In en, this message translates to:
  /// **'Current streak'**
  String get habitDetailCurrentStreak;

  /// No description provided for @habitDetailBestStreak.
  ///
  /// In en, this message translates to:
  /// **'Best streak'**
  String get habitDetailBestStreak;

  /// No description provided for @habitDetailRate30d.
  ///
  /// In en, this message translates to:
  /// **'30-day rate'**
  String get habitDetailRate30d;

  /// No description provided for @habitDetailTotalDone.
  ///
  /// In en, this message translates to:
  /// **'Total done'**
  String get habitDetailTotalDone;

  /// No description provided for @habitDetailTotalUnits.
  ///
  /// In en, this message translates to:
  /// **'{units} total'**
  String habitDetailTotalUnits(int units);

  /// No description provided for @habitDetailConsistencyTitle.
  ///
  /// In en, this message translates to:
  /// **'Consistency'**
  String get habitDetailConsistencyTitle;

  /// No description provided for @habitDetailRate7dLabel.
  ///
  /// In en, this message translates to:
  /// **'Last 7 days'**
  String get habitDetailRate7dLabel;

  /// No description provided for @habitDetailRate30dLabel.
  ///
  /// In en, this message translates to:
  /// **'Last 30 days'**
  String get habitDetailRate30dLabel;

  /// No description provided for @habitDetailRateAllLabel.
  ///
  /// In en, this message translates to:
  /// **'All time'**
  String get habitDetailRateAllLabel;

  /// No description provided for @habitDetailHeatmapTitle.
  ///
  /// In en, this message translates to:
  /// **'Activity heatmap'**
  String get habitDetailHeatmapTitle;

  /// No description provided for @habitDetailHeatmapLegendLess.
  ///
  /// In en, this message translates to:
  /// **'Less'**
  String get habitDetailHeatmapLegendLess;

  /// No description provided for @habitDetailHeatmapLegendMore.
  ///
  /// In en, this message translates to:
  /// **'More'**
  String get habitDetailHeatmapLegendMore;

  /// No description provided for @habitDetailMonthlyLogTitle.
  ///
  /// In en, this message translates to:
  /// **'Monthly log'**
  String get habitDetailMonthlyLogTitle;

  /// No description provided for @habitDetailWeekdayPatternTitle.
  ///
  /// In en, this message translates to:
  /// **'Day-of-week pattern'**
  String get habitDetailWeekdayPatternTitle;

  /// No description provided for @habitDetailWeekdayPatternHint.
  ///
  /// In en, this message translates to:
  /// **'Completion rate by day (last 90 days)'**
  String get habitDetailWeekdayPatternHint;

  /// No description provided for @habitDetailNotesTitle.
  ///
  /// In en, this message translates to:
  /// **'Check-in notes'**
  String get habitDetailNotesTitle;

  /// No description provided for @habitDetailNotesEmpty.
  ///
  /// In en, this message translates to:
  /// **'No notes yet. Tap any day above to add a reflection.'**
  String get habitDetailNotesEmpty;

  /// No description provided for @habitDetailDayStatusDone.
  ///
  /// In en, this message translates to:
  /// **'Completed'**
  String get habitDetailDayStatusDone;

  /// No description provided for @habitDetailDayStatusPartial.
  ///
  /// In en, this message translates to:
  /// **'Partial ({count}/{target})'**
  String habitDetailDayStatusPartial(int count, int target);

  /// No description provided for @habitDetailDayStatusSkipped.
  ///
  /// In en, this message translates to:
  /// **'Skipped'**
  String get habitDetailDayStatusSkipped;

  /// No description provided for @habitDetailDayStatusMissed.
  ///
  /// In en, this message translates to:
  /// **'Not completed'**
  String get habitDetailDayStatusMissed;

  /// No description provided for @habitDetailNoteLabel.
  ///
  /// In en, this message translates to:
  /// **'Reflection note'**
  String get habitDetailNoteLabel;

  /// No description provided for @habitDetailNoteHint.
  ///
  /// In en, this message translates to:
  /// **'How did it go today?'**
  String get habitDetailNoteHint;

  /// No description provided for @habitDetailMarkDone.
  ///
  /// In en, this message translates to:
  /// **'Mark done'**
  String get habitDetailMarkDone;

  /// No description provided for @habitDetailMarkUndone.
  ///
  /// In en, this message translates to:
  /// **'Reset'**
  String get habitDetailMarkUndone;

  /// No description provided for @habitDetailSkipDay.
  ///
  /// In en, this message translates to:
  /// **'Skip / Freeze'**
  String get habitDetailSkipDay;

  /// No description provided for @habitDetailUnskipDay.
  ///
  /// In en, this message translates to:
  /// **'Undo skip'**
  String get habitDetailUnskipDay;

  /// No description provided for @habitDetailFrequencyDailyShort.
  ///
  /// In en, this message translates to:
  /// **'Daily'**
  String get habitDetailFrequencyDailyShort;

  /// No description provided for @habitDetailFrequencyWeeklyShort.
  ///
  /// In en, this message translates to:
  /// **'{count}x / week'**
  String habitDetailFrequencyWeeklyShort(int count);

  /// No description provided for @habitDetailFrequencySpecificShort.
  ///
  /// In en, this message translates to:
  /// **'{count}d / week'**
  String habitDetailFrequencySpecificShort(int count);

  /// No description provided for @habitDetailFutureDayHint.
  ///
  /// In en, this message translates to:
  /// **'Future date — you can log it once the day arrives.'**
  String get habitDetailFutureDayHint;

  /// No description provided for @habitTemplatesLabel.
  ///
  /// In en, this message translates to:
  /// **'Quick templates'**
  String get habitTemplatesLabel;

  /// No description provided for @habitTypeBuild.
  ///
  /// In en, this message translates to:
  /// **'Build habit'**
  String get habitTypeBuild;

  /// No description provided for @habitTypeQuit.
  ///
  /// In en, this message translates to:
  /// **'Quit bad habit'**
  String get habitTypeQuit;

  /// No description provided for @habitQuitBadge.
  ///
  /// In en, this message translates to:
  /// **'Quit'**
  String get habitQuitBadge;

  /// No description provided for @habitCategoryLabel.
  ///
  /// In en, this message translates to:
  /// **'Category'**
  String get habitCategoryLabel;

  /// No description provided for @habitCategoryCustomLabel.
  ///
  /// In en, this message translates to:
  /// **'Custom category (optional)'**
  String get habitCategoryCustomLabel;

  /// No description provided for @habitCategoryHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. Health, Study, Work'**
  String get habitCategoryHint;

  /// No description provided for @habitsCategoryAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get habitsCategoryAll;

  /// No description provided for @habitTargetFieldLabel.
  ///
  /// In en, this message translates to:
  /// **'Target'**
  String get habitTargetFieldLabel;

  /// No description provided for @habitUnitLabel.
  ///
  /// In en, this message translates to:
  /// **'Unit'**
  String get habitUnitLabel;

  /// No description provided for @habitUnitHint.
  ///
  /// In en, this message translates to:
  /// **'ml, min, p'**
  String get habitUnitHint;

  /// No description provided for @habitStepLabel.
  ///
  /// In en, this message translates to:
  /// **'Step (+)'**
  String get habitStepLabel;

  /// No description provided for @habitFocusTimerLabel.
  ///
  /// In en, this message translates to:
  /// **'Link Focus Timer'**
  String get habitFocusTimerLabel;

  /// No description provided for @habitFocusTimerOff.
  ///
  /// In en, this message translates to:
  /// **'Off'**
  String get habitFocusTimerOff;

  /// No description provided for @habitStartFocusTooltip.
  ///
  /// In en, this message translates to:
  /// **'Start {minutes}m focus session'**
  String habitStartFocusTooltip(int minutes);

  /// No description provided for @habitMilestoneTitle.
  ///
  /// In en, this message translates to:
  /// **'Milestone reached!'**
  String get habitMilestoneTitle;

  /// No description provided for @habitMilestoneBody.
  ///
  /// In en, this message translates to:
  /// **'Awesome consistency on \"{title}\" — you hit {streak}!'**
  String habitMilestoneBody(String title, String streak);

  /// No description provided for @habitMilestoneButton.
  ///
  /// In en, this message translates to:
  /// **'Keep going'**
  String get habitMilestoneButton;

  /// No description provided for @calendarHabitsLayerTitle.
  ///
  /// In en, this message translates to:
  /// **'HABITS'**
  String get calendarHabitsLayerTitle;

  /// No description provided for @calendarHabitsShow.
  ///
  /// In en, this message translates to:
  /// **'Show'**
  String get calendarHabitsShow;

  /// No description provided for @calendarHabitsHide.
  ///
  /// In en, this message translates to:
  /// **'Hide'**
  String get calendarHabitsHide;

  /// No description provided for @searchFilterHabits.
  ///
  /// In en, this message translates to:
  /// **'Habits'**
  String get searchFilterHabits;

  /// No description provided for @searchSectionHabits.
  ///
  /// In en, this message translates to:
  /// **'Habits'**
  String get searchSectionHabits;

  /// No description provided for @soundSettingsTitle.
  ///
  /// In en, this message translates to:
  /// **'Notification Sounds'**
  String get soundSettingsTitle;

  /// No description provided for @soundSettingsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Customize sounds for Todo, Habit & Journal'**
  String get soundSettingsSubtitle;

  /// No description provided for @soundCategorySection.
  ///
  /// In en, this message translates to:
  /// **'DEFAULT SOUNDS BY CATEGORY'**
  String get soundCategorySection;

  /// No description provided for @soundCategoryTodo.
  ///
  /// In en, this message translates to:
  /// **'Todo'**
  String get soundCategoryTodo;

  /// No description provided for @soundCategoryTodoSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Task alarms & reminders'**
  String get soundCategoryTodoSubtitle;

  /// No description provided for @soundCategoryHabit.
  ///
  /// In en, this message translates to:
  /// **'Habit'**
  String get soundCategoryHabit;

  /// No description provided for @soundCategoryHabitSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Daily habit reminders'**
  String get soundCategoryHabitSubtitle;

  /// No description provided for @soundCategoryJournal.
  ///
  /// In en, this message translates to:
  /// **'Journal'**
  String get soundCategoryJournal;

  /// No description provided for @soundCategoryJournalSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Daily reflection reminder'**
  String get soundCategoryJournalSubtitle;

  /// No description provided for @soundPickerTitle.
  ///
  /// In en, this message translates to:
  /// **'Sound for {category}'**
  String soundPickerTitle(String category);

  /// No description provided for @soundTestTooltip.
  ///
  /// In en, this message translates to:
  /// **'Send test notification'**
  String get soundTestTooltip;

  /// No description provided for @soundTestSent.
  ///
  /// In en, this message translates to:
  /// **'Test notification sent for {category}'**
  String soundTestSent(String category);

  /// No description provided for @soundJournalReminderSection.
  ///
  /// In en, this message translates to:
  /// **'JOURNAL REMINDER'**
  String get soundJournalReminderSection;

  /// No description provided for @soundJournalReminderTitle.
  ///
  /// In en, this message translates to:
  /// **'Daily journal reminder'**
  String get soundJournalReminderTitle;

  /// No description provided for @soundJournalReminderSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Get a gentle daily nudge to write your reflection'**
  String get soundJournalReminderSubtitle;

  /// No description provided for @soundJournalReminderTime.
  ///
  /// In en, this message translates to:
  /// **'Reminder time'**
  String get soundJournalReminderTime;

  /// No description provided for @soundImportedSection.
  ///
  /// In en, this message translates to:
  /// **'IMPORTED SOUNDS ({count})'**
  String soundImportedSection(int count);

  /// No description provided for @soundImportAction.
  ///
  /// In en, this message translates to:
  /// **'Import'**
  String get soundImportAction;

  /// No description provided for @soundImportedEmpty.
  ///
  /// In en, this message translates to:
  /// **'No custom sounds yet. Import MP3, WAV, OGG, M4A, AAC, or FLAC files (max 10 MB).'**
  String get soundImportedEmpty;

  /// No description provided for @soundImportedFeedback.
  ///
  /// In en, this message translates to:
  /// **'Imported \"{name}\"'**
  String soundImportedFeedback(String name);

  /// No description provided for @soundImportFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not import audio file. Make sure it is under 10 MB.'**
  String get soundImportFailed;

  /// No description provided for @soundLibrarySection.
  ///
  /// In en, this message translates to:
  /// **'DEFAULT LIBRARY ({count} SOUNDS)'**
  String soundLibrarySection(int count);

  /// No description provided for @soundCustomTag.
  ///
  /// In en, this message translates to:
  /// **'Custom'**
  String get soundCustomTag;

  /// No description provided for @soundSystemTag.
  ///
  /// In en, this message translates to:
  /// **'System'**
  String get soundSystemTag;

  /// No description provided for @soundAssignAction.
  ///
  /// In en, this message translates to:
  /// **'Set as default'**
  String get soundAssignAction;

  /// No description provided for @soundRenameAction.
  ///
  /// In en, this message translates to:
  /// **'Rename'**
  String get soundRenameAction;

  /// No description provided for @soundRenameTitle.
  ///
  /// In en, this message translates to:
  /// **'Rename sound'**
  String get soundRenameTitle;

  /// No description provided for @soundRenameHint.
  ///
  /// In en, this message translates to:
  /// **'Sound name'**
  String get soundRenameHint;

  /// No description provided for @soundDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete custom sound?'**
  String get soundDeleteTitle;

  /// No description provided for @soundDeleteMessage.
  ///
  /// In en, this message translates to:
  /// **'Remove \"{name}\"? Any category using it will revert to its default built-in sound.'**
  String soundDeleteMessage(String name);

  /// No description provided for @soundDeletedFeedback.
  ///
  /// In en, this message translates to:
  /// **'Custom sound deleted'**
  String get soundDeletedFeedback;

  /// No description provided for @soundResetTitle.
  ///
  /// In en, this message translates to:
  /// **'Reset notification sounds?'**
  String get soundResetTitle;

  /// No description provided for @soundResetMessage.
  ///
  /// In en, this message translates to:
  /// **'Restore Todo, Habit, and Journal to their default built-in notification sounds?'**
  String get soundResetMessage;

  /// No description provided for @soundResetAction.
  ///
  /// In en, this message translates to:
  /// **'Reset'**
  String get soundResetAction;

  /// No description provided for @soundResetFeedback.
  ///
  /// In en, this message translates to:
  /// **'Notification sounds reset to defaults'**
  String get soundResetFeedback;

  /// No description provided for @soundSetAsDefaultPrompt.
  ///
  /// In en, this message translates to:
  /// **'Choose which category should use this sound as its default:'**
  String get soundSetAsDefaultPrompt;

  /// No description provided for @soundSetForAll.
  ///
  /// In en, this message translates to:
  /// **'Set for all categories'**
  String get soundSetForAll;

  /// No description provided for @soundAssignedFeedback.
  ///
  /// In en, this message translates to:
  /// **'Set \"{name}\" as default for {category}'**
  String soundAssignedFeedback(String name, String category);

  /// No description provided for @soundAssignedAllFeedback.
  ///
  /// In en, this message translates to:
  /// **'Set \"{name}\" as default for Todo, Habit & Journal'**
  String soundAssignedAllFeedback(String name);

  /// No description provided for @wrappedTitle.
  ///
  /// In en, this message translates to:
  /// **'Hihuu Wrapped'**
  String get wrappedTitle;

  /// No description provided for @wrappedWeekly.
  ///
  /// In en, this message translates to:
  /// **'Weekly'**
  String get wrappedWeekly;

  /// No description provided for @wrappedMonthly.
  ///
  /// In en, this message translates to:
  /// **'Monthly'**
  String get wrappedMonthly;

  /// No description provided for @wrappedEntryTitle.
  ///
  /// In en, this message translates to:
  /// **'Hihuu Wrapped'**
  String get wrappedEntryTitle;

  /// No description provided for @wrappedEntrySubtitle.
  ///
  /// In en, this message translates to:
  /// **'See your weekly & monthly recap'**
  String get wrappedEntrySubtitle;

  /// No description provided for @wrappedWeeklyBannerTitle.
  ///
  /// In en, this message translates to:
  /// **'Your Weekly Wrapped is ready'**
  String get wrappedWeeklyBannerTitle;

  /// No description provided for @wrappedWeeklyBannerSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Look back at your progress, habits, and best focus moments this week.'**
  String get wrappedWeeklyBannerSubtitle;

  /// No description provided for @wrappedMonthlyBannerTitle.
  ///
  /// In en, this message translates to:
  /// **'Your Monthly Wrapped is ready'**
  String get wrappedMonthlyBannerTitle;

  /// No description provided for @wrappedMonthlyBannerSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Celebrate your consistency and biggest wins across the month.'**
  String get wrappedMonthlyBannerSubtitle;

  /// No description provided for @wrappedBannerBadgeNew.
  ///
  /// In en, this message translates to:
  /// **'NEW'**
  String get wrappedBannerBadgeNew;

  /// No description provided for @wrappedBannerCta.
  ///
  /// In en, this message translates to:
  /// **'Open'**
  String get wrappedBannerCta;

  /// No description provided for @wrappedSettingsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Weekly and monthly productivity recaps'**
  String get wrappedSettingsSubtitle;

  /// No description provided for @wrappedViewStory.
  ///
  /// In en, this message translates to:
  /// **'Story mode'**
  String get wrappedViewStory;

  /// No description provided for @wrappedViewOverview.
  ///
  /// In en, this message translates to:
  /// **'Full overview'**
  String get wrappedViewOverview;

  /// No description provided for @wrappedThisWeek.
  ///
  /// In en, this message translates to:
  /// **'This Week'**
  String get wrappedThisWeek;

  /// No description provided for @wrappedThisMonth.
  ///
  /// In en, this message translates to:
  /// **'This Month'**
  String get wrappedThisMonth;

  /// No description provided for @wrappedIntroHeadlineWeekly.
  ///
  /// In en, this message translates to:
  /// **'What a week!'**
  String get wrappedIntroHeadlineWeekly;

  /// No description provided for @wrappedIntroHeadlineMonthly.
  ///
  /// In en, this message translates to:
  /// **'What a month!'**
  String get wrappedIntroHeadlineMonthly;

  /// No description provided for @wrappedActiveDays.
  ///
  /// In en, this message translates to:
  /// **'{active} of {total} active days'**
  String wrappedActiveDays(int active, int total);

  /// No description provided for @wrappedTasksAndFocusTitle.
  ///
  /// In en, this message translates to:
  /// **'Tasks & Focus'**
  String get wrappedTasksAndFocusTitle;

  /// No description provided for @wrappedTasksCompleted.
  ///
  /// In en, this message translates to:
  /// **'Tasks completed'**
  String get wrappedTasksCompleted;

  /// No description provided for @wrappedFocusTime.
  ///
  /// In en, this message translates to:
  /// **'Focus time'**
  String get wrappedFocusTime;

  /// No description provided for @wrappedFocusSessions.
  ///
  /// In en, this message translates to:
  /// **'{count} focus sessions'**
  String wrappedFocusSessions(int count);

  /// No description provided for @wrappedLongestSession.
  ///
  /// In en, this message translates to:
  /// **'Longest session: {minutes}m'**
  String wrappedLongestSession(int minutes);

  /// No description provided for @wrappedVsPrevious.
  ///
  /// In en, this message translates to:
  /// **'{delta} vs previous period'**
  String wrappedVsPrevious(String delta);

  /// No description provided for @wrappedSameAsPrevious.
  ///
  /// In en, this message translates to:
  /// **'Same as previous period'**
  String get wrappedSameAsPrevious;

  /// No description provided for @wrappedHabitsTitle.
  ///
  /// In en, this message translates to:
  /// **'Habit Journey'**
  String get wrappedHabitsTitle;

  /// No description provided for @wrappedHabitsCompleted.
  ///
  /// In en, this message translates to:
  /// **'{done} of {total} scheduled completed'**
  String wrappedHabitsCompleted(int done, int total);

  /// No description provided for @wrappedTopHabit.
  ///
  /// In en, this message translates to:
  /// **'Top habit'**
  String get wrappedTopHabit;

  /// No description provided for @wrappedBestStreak.
  ///
  /// In en, this message translates to:
  /// **'Best streak: {days} days'**
  String wrappedBestStreak(int days);

  /// No description provided for @wrappedNoHabits.
  ///
  /// In en, this message translates to:
  /// **'No active habits in this period yet.'**
  String get wrappedNoHabits;

  /// No description provided for @wrappedRhythmTitle.
  ///
  /// In en, this message translates to:
  /// **'Activity Rhythm'**
  String get wrappedRhythmTitle;

  /// No description provided for @wrappedMostProductiveDay.
  ///
  /// In en, this message translates to:
  /// **'Most productive day'**
  String get wrappedMostProductiveDay;

  /// No description provided for @wrappedConsistency.
  ///
  /// In en, this message translates to:
  /// **'Consistency'**
  String get wrappedConsistency;

  /// No description provided for @wrappedNoActivityYet.
  ///
  /// In en, this message translates to:
  /// **'No activity logged yet'**
  String get wrappedNoActivityYet;

  /// No description provided for @wrappedJournalTitle.
  ///
  /// In en, this message translates to:
  /// **'Journal & Mood'**
  String get wrappedJournalTitle;

  /// No description provided for @wrappedJournalEntries.
  ///
  /// In en, this message translates to:
  /// **'Journal entries'**
  String get wrappedJournalEntries;

  /// No description provided for @wrappedDominantMood.
  ///
  /// In en, this message translates to:
  /// **'Dominant mood'**
  String get wrappedDominantMood;

  /// No description provided for @wrappedNotesTouched.
  ///
  /// In en, this message translates to:
  /// **'Notes updated'**
  String get wrappedNotesTouched;

  /// No description provided for @wrappedCalendarEvents.
  ///
  /// In en, this message translates to:
  /// **'Calendar events'**
  String get wrappedCalendarEvents;

  /// No description provided for @wrappedTopTags.
  ///
  /// In en, this message translates to:
  /// **'Top tags'**
  String get wrappedTopTags;

  /// No description provided for @wrappedNoJournalMood.
  ///
  /// In en, this message translates to:
  /// **'No moods logged yet'**
  String get wrappedNoJournalMood;

  /// No description provided for @wrappedSummaryTitle.
  ///
  /// In en, this message translates to:
  /// **'Wrapped Summary'**
  String get wrappedSummaryTitle;

  /// No description provided for @wrappedCopySummary.
  ///
  /// In en, this message translates to:
  /// **'Copy summary'**
  String get wrappedCopySummary;

  /// No description provided for @wrappedCopied.
  ///
  /// In en, this message translates to:
  /// **'Hihuu Wrapped summary copied'**
  String get wrappedCopied;

  /// No description provided for @wrappedEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No data in this period yet'**
  String get wrappedEmptyTitle;

  /// No description provided for @wrappedEmptySubtitle.
  ///
  /// In en, this message translates to:
  /// **'Complete tasks, habits, focus sessions, or write a journal to unlock your recap.'**
  String get wrappedEmptySubtitle;

  /// No description provided for @wrappedArchetypeFocusMaster.
  ///
  /// In en, this message translates to:
  /// **'Focus Master'**
  String get wrappedArchetypeFocusMaster;

  /// No description provided for @wrappedArchetypeFocusMasterDesc.
  ///
  /// In en, this message translates to:
  /// **'You thrived in deep, distraction-free focus sessions.'**
  String get wrappedArchetypeFocusMasterDesc;

  /// No description provided for @wrappedArchetypeHabitBuilder.
  ///
  /// In en, this message translates to:
  /// **'Habit Builder'**
  String get wrappedArchetypeHabitBuilder;

  /// No description provided for @wrappedArchetypeHabitBuilderDesc.
  ///
  /// In en, this message translates to:
  /// **'Your consistency keeps turning small actions into lasting habits.'**
  String get wrappedArchetypeHabitBuilderDesc;

  /// No description provided for @wrappedArchetypeTaskCrusher.
  ///
  /// In en, this message translates to:
  /// **'Task Crusher'**
  String get wrappedArchetypeTaskCrusher;

  /// No description provided for @wrappedArchetypeTaskCrusherDesc.
  ///
  /// In en, this message translates to:
  /// **'You cleared your to-do list one satisfying win at a time.'**
  String get wrappedArchetypeTaskCrusherDesc;

  /// No description provided for @wrappedArchetypeReflectiveSoul.
  ///
  /// In en, this message translates to:
  /// **'Reflective Soul'**
  String get wrappedArchetypeReflectiveSoul;

  /// No description provided for @wrappedArchetypeReflectiveSoulDesc.
  ///
  /// In en, this message translates to:
  /// **'You made space to reflect and capture your thoughts in journals.'**
  String get wrappedArchetypeReflectiveSoulDesc;

  /// No description provided for @wrappedArchetypeAllRounder.
  ///
  /// In en, this message translates to:
  /// **'All-Rounder'**
  String get wrappedArchetypeAllRounder;

  /// No description provided for @wrappedArchetypeAllRounderDesc.
  ///
  /// In en, this message translates to:
  /// **'Tasks, focus, habits, and reflection all moved in harmony!'**
  String get wrappedArchetypeAllRounderDesc;

  /// No description provided for @wrappedArchetypeStarter.
  ///
  /// In en, this message translates to:
  /// **'Fresh Start'**
  String get wrappedArchetypeStarter;

  /// No description provided for @wrappedArchetypeStarterDesc.
  ///
  /// In en, this message translates to:
  /// **'Every great journey begins with one small step.'**
  String get wrappedArchetypeStarterDesc;

  /// No description provided for @taskStatusTodo.
  ///
  /// In en, this message translates to:
  /// **'To Do'**
  String get taskStatusTodo;

  /// No description provided for @taskStatusInProgress.
  ///
  /// In en, this message translates to:
  /// **'In Progress'**
  String get taskStatusInProgress;

  /// No description provided for @taskStatusBlocked.
  ///
  /// In en, this message translates to:
  /// **'Blocked'**
  String get taskStatusBlocked;

  /// No description provided for @taskStatusDone.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get taskStatusDone;

  /// No description provided for @taskStatusPickerTitle.
  ///
  /// In en, this message translates to:
  /// **'Change progress'**
  String get taskStatusPickerTitle;

  /// No description provided for @taskStatusChangeTooltip.
  ///
  /// In en, this message translates to:
  /// **'Change progress'**
  String get taskStatusChangeTooltip;

  /// No description provided for @taskEditorStatusSection.
  ///
  /// In en, this message translates to:
  /// **'PROGRESS'**
  String get taskEditorStatusSection;

  /// No description provided for @homeFilterAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get homeFilterAll;

  /// No description provided for @homeViewListTooltip.
  ///
  /// In en, this message translates to:
  /// **'List view'**
  String get homeViewListTooltip;

  /// No description provided for @homeViewBoardTooltip.
  ///
  /// In en, this message translates to:
  /// **'Board view'**
  String get homeViewBoardTooltip;

  /// No description provided for @homeBoardDragHint.
  ///
  /// In en, this message translates to:
  /// **'Hold & drag cards to move'**
  String get homeBoardDragHint;

  /// No description provided for @homeBoardEmptyColumn.
  ///
  /// In en, this message translates to:
  /// **'No tasks here'**
  String get homeBoardEmptyColumn;

  /// No description provided for @homeBoardDropHere.
  ///
  /// In en, this message translates to:
  /// **'Drop to move here'**
  String get homeBoardDropHere;

  /// No description provided for @homeBoardAddInColumn.
  ///
  /// In en, this message translates to:
  /// **'Add task in {status}'**
  String homeBoardAddInColumn(String status);

  /// No description provided for @homeEmptyStatusFilter.
  ///
  /// In en, this message translates to:
  /// **'No tasks in {status}'**
  String homeEmptyStatusFilter(String status);

  /// No description provided for @trashTitle.
  ///
  /// In en, this message translates to:
  /// **'Trash'**
  String get trashTitle;

  /// No description provided for @trashSettingsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Deleted items are kept for 30 days before permanent removal'**
  String get trashSettingsSubtitle;

  /// No description provided for @trashSettingsCount.
  ///
  /// In en, this message translates to:
  /// **'{count} items'**
  String trashSettingsCount(int count);

  /// No description provided for @trashSettingsEmpty.
  ///
  /// In en, this message translates to:
  /// **'Empty'**
  String get trashSettingsEmpty;

  /// No description provided for @trashRetentionBanner.
  ///
  /// In en, this message translates to:
  /// **'Items in Trash are automatically deleted permanently after 30 days.'**
  String get trashRetentionBanner;

  /// No description provided for @trashChipAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get trashChipAll;

  /// No description provided for @trashChipNotes.
  ///
  /// In en, this message translates to:
  /// **'Notes'**
  String get trashChipNotes;

  /// No description provided for @trashChipTodos.
  ///
  /// In en, this message translates to:
  /// **'Todo'**
  String get trashChipTodos;

  /// No description provided for @trashChipHabits.
  ///
  /// In en, this message translates to:
  /// **'Habits'**
  String get trashChipHabits;

  /// No description provided for @trashChipJournals.
  ///
  /// In en, this message translates to:
  /// **'Journal'**
  String get trashChipJournals;

  /// No description provided for @trashDaysLeft.
  ///
  /// In en, this message translates to:
  /// **'{days}d left'**
  String trashDaysLeft(int days);

  /// No description provided for @trashRestore.
  ///
  /// In en, this message translates to:
  /// **'Restore'**
  String get trashRestore;

  /// No description provided for @trashDeleteForever.
  ///
  /// In en, this message translates to:
  /// **'Delete forever'**
  String get trashDeleteForever;

  /// No description provided for @trashEmptyAction.
  ///
  /// In en, this message translates to:
  /// **'Empty'**
  String get trashEmptyAction;

  /// No description provided for @trashEmptyAllTitle.
  ///
  /// In en, this message translates to:
  /// **'Empty Trash?'**
  String get trashEmptyAllTitle;

  /// No description provided for @trashEmptyCategoryTitle.
  ///
  /// In en, this message translates to:
  /// **'Empty {category}?'**
  String trashEmptyCategoryTitle(String category);

  /// No description provided for @trashEmptyConfirmMessage.
  ///
  /// In en, this message translates to:
  /// **'Permanently delete {count} item(s)? This cannot be undone.'**
  String trashEmptyConfirmMessage(int count);

  /// No description provided for @trashDeleteOneTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete permanently?'**
  String get trashDeleteOneTitle;

  /// No description provided for @trashDeleteOneMessage.
  ///
  /// In en, this message translates to:
  /// **'Permanently delete \"{title}\"? This cannot be undone.'**
  String trashDeleteOneMessage(String title);

  /// No description provided for @trashRestoredFeedback.
  ///
  /// In en, this message translates to:
  /// **'\"{title}\" restored'**
  String trashRestoredFeedback(String title);

  /// No description provided for @trashMovedToTrashFeedback.
  ///
  /// In en, this message translates to:
  /// **'\"{title}\" moved to Trash (30 days)'**
  String trashMovedToTrashFeedback(String title);

  /// No description provided for @trashDeletedForeverFeedback.
  ///
  /// In en, this message translates to:
  /// **'Deleted permanently'**
  String get trashDeletedForeverFeedback;

  /// No description provided for @trashEmptiedFeedback.
  ///
  /// In en, this message translates to:
  /// **'Trash emptied'**
  String get trashEmptiedFeedback;

  /// No description provided for @trashEmptyStateTitle.
  ///
  /// In en, this message translates to:
  /// **'Trash is empty'**
  String get trashEmptyStateTitle;

  /// No description provided for @trashEmptyStateCategoryTitle.
  ///
  /// In en, this message translates to:
  /// **'No trashed {category}'**
  String trashEmptyStateCategoryTitle(String category);

  /// No description provided for @trashEmptyStateSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Deleted notes, todos, habits, and journals stay here for 30 days before being permanently removed.'**
  String get trashEmptyStateSubtitle;

  /// No description provided for @trashOpenFullTrash.
  ///
  /// In en, this message translates to:
  /// **'Open Trash Bin'**
  String get trashOpenFullTrash;

  /// No description provided for @habitMoveToTrashConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Move habit to Trash?'**
  String get habitMoveToTrashConfirmTitle;

  /// No description provided for @habitMoveToTrashConfirmMessage.
  ///
  /// In en, this message translates to:
  /// **'\"{title}\" will be moved to Trash for 30 days. Your streak history will be kept if restored.'**
  String habitMoveToTrashConfirmMessage(String title);

  /// No description provided for @breakGamesSectionTitle.
  ///
  /// In en, this message translates to:
  /// **'Break Mini-Games'**
  String get breakGamesSectionTitle;

  /// No description provided for @breakGamesSectionSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Quick, light games to recharge during your break'**
  String get breakGamesSectionSubtitle;

  /// No description provided for @breakGameDinoJumpTitle.
  ///
  /// In en, this message translates to:
  /// **'Dino Jump'**
  String get breakGameDinoJumpTitle;

  /// No description provided for @breakGameDinoJumpSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Tap to leap over cacti & rocks'**
  String get breakGameDinoJumpSubtitle;

  /// No description provided for @breakGameDinoJumpHint.
  ///
  /// In en, this message translates to:
  /// **'Tap anywhere to jump'**
  String get breakGameDinoJumpHint;

  /// No description provided for @breakGameWhackMeteorTitle.
  ///
  /// In en, this message translates to:
  /// **'Whack-a-Meteor'**
  String get breakGameWhackMeteorTitle;

  /// No description provided for @breakGameWhackMeteorSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Tap meteors & golden stars for 45s'**
  String get breakGameWhackMeteorSubtitle;

  /// No description provided for @breakGameWhackMeteorHint.
  ///
  /// In en, this message translates to:
  /// **'Tap falling meteors before they reach Dino. Golden stars give +3!'**
  String get breakGameWhackMeteorHint;

  /// No description provided for @breakGameScore.
  ///
  /// In en, this message translates to:
  /// **'Score'**
  String get breakGameScore;

  /// No description provided for @breakGameBest.
  ///
  /// In en, this message translates to:
  /// **'Best'**
  String get breakGameBest;

  /// No description provided for @breakGameTapToJump.
  ///
  /// In en, this message translates to:
  /// **'Tap to jump'**
  String get breakGameTapToJump;

  /// No description provided for @breakGameStart.
  ///
  /// In en, this message translates to:
  /// **'Start'**
  String get breakGameStart;

  /// No description provided for @breakGamePlayAgain.
  ///
  /// In en, this message translates to:
  /// **'Play again'**
  String get breakGamePlayAgain;

  /// No description provided for @breakGameGameOver.
  ///
  /// In en, this message translates to:
  /// **'Game Over'**
  String get breakGameGameOver;

  /// No description provided for @breakGameRoundDone.
  ///
  /// In en, this message translates to:
  /// **'Time\'s Up!'**
  String get breakGameRoundDone;

  /// No description provided for @breakGameNewBest.
  ///
  /// In en, this message translates to:
  /// **'New Best Score!'**
  String get breakGameNewBest;

  /// No description provided for @breakGameScoreSummary.
  ///
  /// In en, this message translates to:
  /// **'Score {score}  •  Best {best}'**
  String breakGameScoreSummary(int score, int best);

  /// No description provided for @breakGameBestBadge.
  ///
  /// In en, this message translates to:
  /// **'Best {best}'**
  String breakGameBestBadge(int best);

  /// No description provided for @breakGameBreakOverTitle.
  ///
  /// In en, this message translates to:
  /// **'Break is over!'**
  String get breakGameBreakOverTitle;

  /// No description provided for @breakGameBreakOverSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Nice recharge. Ready to jump back into your focus session?'**
  String get breakGameBreakOverSubtitle;

  /// No description provided for @breakGameBackToFocus.
  ///
  /// In en, this message translates to:
  /// **'Back to Focus'**
  String get breakGameBackToFocus;

  /// No description provided for @breakGameKeepPlaying.
  ///
  /// In en, this message translates to:
  /// **'Stay here'**
  String get breakGameKeepPlaying;

  /// No description provided for @breakGame2048Title.
  ///
  /// In en, this message translates to:
  /// **'2048'**
  String get breakGame2048Title;

  /// No description provided for @breakGame2048Subtitle.
  ///
  /// In en, this message translates to:
  /// **'Relaxed puzzle • progress auto-saves'**
  String get breakGame2048Subtitle;

  /// No description provided for @breakGame2048Hint.
  ///
  /// In en, this message translates to:
  /// **'Swipe in any direction to merge matching numbers'**
  String get breakGame2048Hint;

  /// No description provided for @breakGame2048WonTitle.
  ///
  /// In en, this message translates to:
  /// **'You reached 2048!'**
  String get breakGame2048WonTitle;

  /// No description provided for @breakGameUndo.
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get breakGameUndo;

  /// No description provided for @breakGameNewGame.
  ///
  /// In en, this message translates to:
  /// **'New Game'**
  String get breakGameNewGame;

  /// No description provided for @coachFocusTitle.
  ///
  /// In en, this message translates to:
  /// **'Focus Coach'**
  String get coachFocusTitle;

  /// No description provided for @coachHabitsTitle.
  ///
  /// In en, this message translates to:
  /// **'Habit Coach'**
  String get coachHabitsTitle;

  /// No description provided for @coachOfflineBadge.
  ///
  /// In en, this message translates to:
  /// **'On-device'**
  String get coachOfflineBadge;

  /// No description provided for @coachSlotMorning.
  ///
  /// In en, this message translates to:
  /// **'Morning (05–11)'**
  String get coachSlotMorning;

  /// No description provided for @coachSlotAfternoon.
  ///
  /// In en, this message translates to:
  /// **'Afternoon (12–16)'**
  String get coachSlotAfternoon;

  /// No description provided for @coachSlotEvening.
  ///
  /// In en, this message translates to:
  /// **'Evening (17–20)'**
  String get coachSlotEvening;

  /// No description provided for @coachSlotNight.
  ///
  /// In en, this message translates to:
  /// **'Night (21–04)'**
  String get coachSlotNight;

  /// No description provided for @coachSlotShortMorning.
  ///
  /// In en, this message translates to:
  /// **'Morning'**
  String get coachSlotShortMorning;

  /// No description provided for @coachSlotShortAfternoon.
  ///
  /// In en, this message translates to:
  /// **'Afternoon'**
  String get coachSlotShortAfternoon;

  /// No description provided for @coachSlotShortEvening.
  ///
  /// In en, this message translates to:
  /// **'Evening'**
  String get coachSlotShortEvening;

  /// No description provided for @coachSlotShortNight.
  ///
  /// In en, this message translates to:
  /// **'Night'**
  String get coachSlotShortNight;

  /// No description provided for @coachFocusEmptyHint.
  ///
  /// In en, this message translates to:
  /// **'Complete at least {count} focus sessions to unlock your peak window and adaptive duration tips.'**
  String coachFocusEmptyHint(int count);

  /// No description provided for @coachFocusPeakLabel.
  ///
  /// In en, this message translates to:
  /// **'Peak window: {slot}'**
  String coachFocusPeakLabel(String slot);

  /// No description provided for @coachFocusPeakSummary.
  ///
  /// In en, this message translates to:
  /// **'{minutes} min across {sessions} sessions'**
  String coachFocusPeakSummary(int minutes, int sessions);

  /// No description provided for @coachFocusTrendUp.
  ///
  /// In en, this message translates to:
  /// **'Up {percent}% vs last week'**
  String coachFocusTrendUp(int percent);

  /// No description provided for @coachFocusTrendDown.
  ///
  /// In en, this message translates to:
  /// **'Down {percent}% vs last week'**
  String coachFocusTrendDown(int percent);

  /// No description provided for @coachFocusTrendSteady.
  ///
  /// In en, this message translates to:
  /// **'Steady pace vs last week'**
  String get coachFocusTrendSteady;

  /// No description provided for @coachFocusTrendFirstWeek.
  ///
  /// In en, this message translates to:
  /// **'{minutes} min in the last 7 days'**
  String coachFocusTrendFirstWeek(int minutes);

  /// No description provided for @coachFocusAdviceShorter.
  ///
  /// In en, this message translates to:
  /// **'Momentum dipped recently. Try a lighter {minutes}-min block to rebuild flow.'**
  String coachFocusAdviceShorter(int minutes);

  /// No description provided for @coachFocusAdviceLonger.
  ///
  /// In en, this message translates to:
  /// **'You\'ve been consistently strong! Try stepping up to {minutes}-min deep focus blocks.'**
  String coachFocusAdviceLonger(int minutes);

  /// No description provided for @coachFocusAdviceKeep.
  ///
  /// In en, this message translates to:
  /// **'Your {minutes}-min focus rhythm looks balanced. Keep it up!'**
  String coachFocusAdviceKeep(int minutes);

  /// No description provided for @coachFocusApplyMinutes.
  ///
  /// In en, this message translates to:
  /// **'Use {minutes}m'**
  String coachFocusApplyMinutes(int minutes);

  /// No description provided for @coachFocusAppliedSnackbar.
  ///
  /// In en, this message translates to:
  /// **'Focus duration updated to {minutes} min.'**
  String coachFocusAppliedSnackbar(int minutes);

  /// No description provided for @coachHabitStreakAtRiskTitle.
  ///
  /// In en, this message translates to:
  /// **'Protect your {streak}-day streak'**
  String coachHabitStreakAtRiskTitle(int streak);

  /// No description provided for @coachHabitStreakAtRiskBody.
  ///
  /// In en, this message translates to:
  /// **'\"{title}\" hasn\'t been checked off today yet.'**
  String coachHabitStreakAtRiskBody(String title);

  /// No description provided for @coachHabitWeeklyRiskTitle.
  ///
  /// In en, this message translates to:
  /// **'Weekly target at risk'**
  String get coachHabitWeeklyRiskTitle;

  /// No description provided for @coachHabitWeeklyRiskBody.
  ///
  /// In en, this message translates to:
  /// **'\"{title}\" is {completed}/{target} this week with {days} day(s) left.'**
  String coachHabitWeeklyRiskBody(
      String title, int completed, int target, int days);

  /// No description provided for @coachHabitDropTitle.
  ///
  /// In en, this message translates to:
  /// **'Consistency dipped'**
  String get coachHabitDropTitle;

  /// No description provided for @coachHabitDropBody.
  ///
  /// In en, this message translates to:
  /// **'\"{title}\" dropped from {prev}% to {recent}% over the last 14 days.'**
  String coachHabitDropBody(String title, int prev, int recent);

  /// No description provided for @coachHabitSlotShiftTitle.
  ///
  /// In en, this message translates to:
  /// **'Better time slot found'**
  String get coachHabitSlotShiftTitle;

  /// No description provided for @coachHabitSlotShiftBody.
  ///
  /// In en, this message translates to:
  /// **'You usually complete \"{title}\" in the {slot} ({count} check-ins).'**
  String coachHabitSlotShiftBody(String title, String slot, int count);

  /// No description provided for @coachHabitActionCheckIn.
  ///
  /// In en, this message translates to:
  /// **'Check in'**
  String get coachHabitActionCheckIn;

  /// No description provided for @coachHabitActionStartFocus.
  ///
  /// In en, this message translates to:
  /// **'Focus'**
  String get coachHabitActionStartFocus;

  /// No description provided for @coachHabitActionMoveSlot.
  ///
  /// In en, this message translates to:
  /// **'Move to {slot}'**
  String coachHabitActionMoveSlot(String slot);

  /// No description provided for @coachHabitSlotMovedSnackbar.
  ///
  /// In en, this message translates to:
  /// **'Moved \"{title}\" to {slot}.'**
  String coachHabitSlotMovedSnackbar(String title, String slot);

  /// No description provided for @dashboardActivitiesTitle.
  ///
  /// In en, this message translates to:
  /// **'Activities'**
  String get dashboardActivitiesTitle;

  /// No description provided for @dashboardWritingsTitle.
  ///
  /// In en, this message translates to:
  /// **'Writings'**
  String get dashboardWritingsTitle;

  /// No description provided for @dashboardFilterAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get dashboardFilterAll;

  /// No description provided for @dashboardFilterEvents.
  ///
  /// In en, this message translates to:
  /// **'Events'**
  String get dashboardFilterEvents;

  /// No description provided for @dashboardFilterJournal.
  ///
  /// In en, this message translates to:
  /// **'Journal'**
  String get dashboardFilterJournal;

  /// No description provided for @dashboardNoActivities.
  ///
  /// In en, this message translates to:
  /// **'No activities for this day'**
  String get dashboardNoActivities;

  /// No description provided for @dashboardNoActivitiesHint.
  ///
  /// In en, this message translates to:
  /// **'Tap the + button below to add an event, task, or habit.'**
  String get dashboardNoActivitiesHint;

  /// No description provided for @dashboardNoWritings.
  ///
  /// In en, this message translates to:
  /// **'No notes or journal entries yet'**
  String get dashboardNoWritings;

  /// No description provided for @dashboardNoWritingsHint.
  ///
  /// In en, this message translates to:
  /// **'Tap the + button below to start writing.'**
  String get dashboardNoWritingsHint;

  /// No description provided for @dashboardJournalLocked.
  ///
  /// In en, this message translates to:
  /// **'Journal locked'**
  String get dashboardJournalLocked;

  /// No description provided for @dashboardNoJournalForDate.
  ///
  /// In en, this message translates to:
  /// **'No journal entry for this date'**
  String get dashboardNoJournalForDate;

  /// No description provided for @dashboardWriteJournal.
  ///
  /// In en, this message translates to:
  /// **'Write'**
  String get dashboardWriteJournal;

  /// No description provided for @hapticSettingsTitle.
  ///
  /// In en, this message translates to:
  /// **'Haptic Feedback'**
  String get hapticSettingsTitle;

  /// No description provided for @hapticSettingsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Touch vibrations and tactile patterns'**
  String get hapticSettingsSubtitle;

  /// No description provided for @hapticStatusOff.
  ///
  /// In en, this message translates to:
  /// **'Off'**
  String get hapticStatusOff;

  /// No description provided for @hapticStatusOn.
  ///
  /// In en, this message translates to:
  /// **'On · {intensity}'**
  String hapticStatusOn(String intensity);

  /// No description provided for @hapticMasterToggleTitle.
  ///
  /// In en, this message translates to:
  /// **'Enable Haptic Feedback'**
  String get hapticMasterToggleTitle;

  /// No description provided for @hapticMasterToggleSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Play subtle tactile feedback for taps, completions, and alerts'**
  String get hapticMasterToggleSubtitle;

  /// No description provided for @hapticIntensitySection.
  ///
  /// In en, this message translates to:
  /// **'Strength'**
  String get hapticIntensitySection;

  /// No description provided for @hapticIntensityLight.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get hapticIntensityLight;

  /// No description provided for @hapticIntensityMedium.
  ///
  /// In en, this message translates to:
  /// **'Medium'**
  String get hapticIntensityMedium;

  /// No description provided for @hapticIntensityHeavy.
  ///
  /// In en, this message translates to:
  /// **'Heavy'**
  String get hapticIntensityHeavy;

  /// No description provided for @hapticIntensityHint.
  ///
  /// In en, this message translates to:
  /// **'Scales impact strength across all categories. Tap a level to feel it.'**
  String get hapticIntensityHint;

  /// No description provided for @hapticCategoriesSection.
  ///
  /// In en, this message translates to:
  /// **'Feedback by Interaction'**
  String get hapticCategoriesSection;

  /// No description provided for @hapticCategoriesHint.
  ///
  /// In en, this message translates to:
  /// **'Choose a different vibration pattern for each action type.'**
  String get hapticCategoriesHint;

  /// No description provided for @hapticCategoryNavigation.
  ///
  /// In en, this message translates to:
  /// **'Navigation'**
  String get hapticCategoryNavigation;

  /// No description provided for @hapticCategoryNavigationDesc.
  ///
  /// In en, this message translates to:
  /// **'Switching tabs, dates, and drawers'**
  String get hapticCategoryNavigationDesc;

  /// No description provided for @hapticCategorySelection.
  ///
  /// In en, this message translates to:
  /// **'Selection & Toggles'**
  String get hapticCategorySelection;

  /// No description provided for @hapticCategorySelectionDesc.
  ///
  /// In en, this message translates to:
  /// **'Chips, pickers, locks, and editor options'**
  String get hapticCategorySelectionDesc;

  /// No description provided for @hapticCategoryCompletion.
  ///
  /// In en, this message translates to:
  /// **'Completions'**
  String get hapticCategoryCompletion;

  /// No description provided for @hapticCategoryCompletionDesc.
  ///
  /// In en, this message translates to:
  /// **'Finishing tasks, habits, and focus sessions'**
  String get hapticCategoryCompletionDesc;

  /// No description provided for @hapticCategoryAction.
  ///
  /// In en, this message translates to:
  /// **'Actions & Drag'**
  String get hapticCategoryAction;

  /// No description provided for @hapticCategoryActionDesc.
  ///
  /// In en, this message translates to:
  /// **'Creating items, reordering, and quick actions'**
  String get hapticCategoryActionDesc;

  /// No description provided for @hapticCategoryWarning.
  ///
  /// In en, this message translates to:
  /// **'Warnings & Errors'**
  String get hapticCategoryWarning;

  /// No description provided for @hapticCategoryWarningDesc.
  ///
  /// In en, this message translates to:
  /// **'Wrong PIN, invalid actions, and destructive alerts'**
  String get hapticCategoryWarningDesc;

  /// No description provided for @hapticCategoryGame.
  ///
  /// In en, this message translates to:
  /// **'Mini-Games'**
  String get hapticCategoryGame;

  /// No description provided for @hapticCategoryGameDesc.
  ///
  /// In en, this message translates to:
  /// **'Dino Jump, 2048, and Whack Meteor feedback'**
  String get hapticCategoryGameDesc;

  /// No description provided for @hapticPatternPickerTitle.
  ///
  /// In en, this message translates to:
  /// **'Choose pattern for {category}'**
  String hapticPatternPickerTitle(String category);

  /// No description provided for @hapticPatternNone.
  ///
  /// In en, this message translates to:
  /// **'None'**
  String get hapticPatternNone;

  /// No description provided for @hapticPatternNoneDesc.
  ///
  /// In en, this message translates to:
  /// **'No vibration for this interaction'**
  String get hapticPatternNoneDesc;

  /// No description provided for @hapticPatternSwipe.
  ///
  /// In en, this message translates to:
  /// **'Soft Swipe'**
  String get hapticPatternSwipe;

  /// No description provided for @hapticPatternSwipeDesc.
  ///
  /// In en, this message translates to:
  /// **'Silky whoosh sound with a light sweep'**
  String get hapticPatternSwipeDesc;

  /// No description provided for @hapticPatternSelectionClick.
  ///
  /// In en, this message translates to:
  /// **'Selection Click'**
  String get hapticPatternSelectionClick;

  /// No description provided for @hapticPatternSelectionClickDesc.
  ///
  /// In en, this message translates to:
  /// **'Crisp, ultra-light tick'**
  String get hapticPatternSelectionClickDesc;

  /// No description provided for @hapticPatternLightImpact.
  ///
  /// In en, this message translates to:
  /// **'Light Tap'**
  String get hapticPatternLightImpact;

  /// No description provided for @hapticPatternLightImpactDesc.
  ///
  /// In en, this message translates to:
  /// **'Soft and gentle bump'**
  String get hapticPatternLightImpactDesc;

  /// No description provided for @hapticPatternMediumImpact.
  ///
  /// In en, this message translates to:
  /// **'Medium Pulse'**
  String get hapticPatternMediumImpact;

  /// No description provided for @hapticPatternMediumImpactDesc.
  ///
  /// In en, this message translates to:
  /// **'Balanced tactile tap'**
  String get hapticPatternMediumImpactDesc;

  /// No description provided for @hapticPatternHeavyImpact.
  ///
  /// In en, this message translates to:
  /// **'Heavy Thump'**
  String get hapticPatternHeavyImpact;

  /// No description provided for @hapticPatternHeavyImpactDesc.
  ///
  /// In en, this message translates to:
  /// **'Strong, solid bump'**
  String get hapticPatternHeavyImpactDesc;

  /// No description provided for @hapticPatternVibrate.
  ///
  /// In en, this message translates to:
  /// **'Classic Buzz'**
  String get hapticPatternVibrate;

  /// No description provided for @hapticPatternVibrateDesc.
  ///
  /// In en, this message translates to:
  /// **'Standard short vibration'**
  String get hapticPatternVibrateDesc;

  /// No description provided for @hapticPatternDoubleTap.
  ///
  /// In en, this message translates to:
  /// **'Double Tap'**
  String get hapticPatternDoubleTap;

  /// No description provided for @hapticPatternDoubleTapDesc.
  ///
  /// In en, this message translates to:
  /// **'Two quick gentle taps'**
  String get hapticPatternDoubleTapDesc;

  /// No description provided for @hapticPatternSuccess.
  ///
  /// In en, this message translates to:
  /// **'Success Pulse'**
  String get hapticPatternSuccess;

  /// No description provided for @hapticPatternSuccessDesc.
  ///
  /// In en, this message translates to:
  /// **'Light tap followed by medium pop'**
  String get hapticPatternSuccessDesc;

  /// No description provided for @hapticPatternWarning.
  ///
  /// In en, this message translates to:
  /// **'Warning Double'**
  String get hapticPatternWarning;

  /// No description provided for @hapticPatternWarningDesc.
  ///
  /// In en, this message translates to:
  /// **'Two firm attention taps'**
  String get hapticPatternWarningDesc;

  /// No description provided for @hapticPatternError.
  ///
  /// In en, this message translates to:
  /// **'Error Buzz'**
  String get hapticPatternError;

  /// No description provided for @hapticPatternErrorDesc.
  ///
  /// In en, this message translates to:
  /// **'Descending triple pulse alert'**
  String get hapticPatternErrorDesc;

  /// No description provided for @hapticResetDefaults.
  ///
  /// In en, this message translates to:
  /// **'Reset to Defaults'**
  String get hapticResetDefaults;

  /// No description provided for @hapticResetFeedback.
  ///
  /// In en, this message translates to:
  /// **'Haptic settings reset to defaults'**
  String get hapticResetFeedback;

  /// No description provided for @hapticPreviewTooltip.
  ///
  /// In en, this message translates to:
  /// **'Preview pattern'**
  String get hapticPreviewTooltip;

  /// No description provided for @hapticVibrationToggleTitle.
  ///
  /// In en, this message translates to:
  /// **'Vibration'**
  String get hapticVibrationToggleTitle;

  /// No description provided for @hapticVibrationToggleSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Native vibration motor feedback for each interaction'**
  String get hapticVibrationToggleSubtitle;

  /// No description provided for @hapticSoundToggleTitle.
  ///
  /// In en, this message translates to:
  /// **'Sound Effects'**
  String get hapticSoundToggleTitle;

  /// No description provided for @hapticSoundToggleSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Subtle click, pop, and chime sounds for feedback'**
  String get hapticSoundToggleSubtitle;

  /// No description provided for @dateYesterday.
  ///
  /// In en, this message translates to:
  /// **'Yesterday'**
  String get dateYesterday;

  /// No description provided for @taskTileCompletedOn.
  ///
  /// In en, this message translates to:
  /// **'Done {when}'**
  String taskTileCompletedOn(String when);

  /// No description provided for @todoFilterTooltip.
  ///
  /// In en, this message translates to:
  /// **'Filter & sort'**
  String get todoFilterTooltip;

  /// No description provided for @todoFilterTitle.
  ///
  /// In en, this message translates to:
  /// **'Filter Tasks'**
  String get todoFilterTitle;

  /// No description provided for @todoFilterReset.
  ///
  /// In en, this message translates to:
  /// **'Reset'**
  String get todoFilterReset;

  /// No description provided for @todoFilterApply.
  ///
  /// In en, this message translates to:
  /// **'Apply'**
  String get todoFilterApply;

  /// No description provided for @todoFilterShowDatesTitle.
  ///
  /// In en, this message translates to:
  /// **'Show dates on tasks'**
  String get todoFilterShowDatesTitle;

  /// No description provided for @todoFilterShowDatesSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Display due dates and check-off dates'**
  String get todoFilterShowDatesSubtitle;

  /// No description provided for @todoFilterDateBasisSection.
  ///
  /// In en, this message translates to:
  /// **'Date basis'**
  String get todoFilterDateBasisSection;

  /// No description provided for @todoFilterDateBasisAny.
  ///
  /// In en, this message translates to:
  /// **'Auto'**
  String get todoFilterDateBasisAny;

  /// No description provided for @todoFilterDateBasisDue.
  ///
  /// In en, this message translates to:
  /// **'Due date'**
  String get todoFilterDateBasisDue;

  /// No description provided for @todoFilterDateBasisCompleted.
  ///
  /// In en, this message translates to:
  /// **'Completed date'**
  String get todoFilterDateBasisCompleted;

  /// No description provided for @todoFilterDateSection.
  ///
  /// In en, this message translates to:
  /// **'Date'**
  String get todoFilterDateSection;

  /// No description provided for @todoFilterDateAll.
  ///
  /// In en, this message translates to:
  /// **'All dates'**
  String get todoFilterDateAll;

  /// No description provided for @todoFilterDateLast7Days.
  ///
  /// In en, this message translates to:
  /// **'Last 7 days'**
  String get todoFilterDateLast7Days;

  /// No description provided for @todoFilterDateThisMonth.
  ///
  /// In en, this message translates to:
  /// **'This month'**
  String get todoFilterDateThisMonth;

  /// No description provided for @todoFilterDateOverdue.
  ///
  /// In en, this message translates to:
  /// **'Overdue'**
  String get todoFilterDateOverdue;

  /// No description provided for @todoFilterDateNoDate.
  ///
  /// In en, this message translates to:
  /// **'No date'**
  String get todoFilterDateNoDate;

  /// No description provided for @todoFilterDatePick.
  ///
  /// In en, this message translates to:
  /// **'Pick date'**
  String get todoFilterDatePick;

  /// No description provided for @todoFilterDateRange.
  ///
  /// In en, this message translates to:
  /// **'Date range'**
  String get todoFilterDateRange;

  /// No description provided for @todoFilterStatusSection.
  ///
  /// In en, this message translates to:
  /// **'Status'**
  String get todoFilterStatusSection;

  /// No description provided for @todoFilterPrioritySection.
  ///
  /// In en, this message translates to:
  /// **'Priority'**
  String get todoFilterPrioritySection;

  /// No description provided for @todoFilterAttributesSection.
  ///
  /// In en, this message translates to:
  /// **'More'**
  String get todoFilterAttributesSection;

  /// No description provided for @todoFilterRecurring.
  ///
  /// In en, this message translates to:
  /// **'Recurring'**
  String get todoFilterRecurring;

  /// No description provided for @todoFilterHasSubtasks.
  ///
  /// In en, this message translates to:
  /// **'Has subtasks'**
  String get todoFilterHasSubtasks;

  /// No description provided for @todoFilterSortSection.
  ///
  /// In en, this message translates to:
  /// **'Sort by'**
  String get todoFilterSortSection;

  /// No description provided for @todoFilterSortDefault.
  ///
  /// In en, this message translates to:
  /// **'Default'**
  String get todoFilterSortDefault;

  /// No description provided for @todoFilterSortDueSoonest.
  ///
  /// In en, this message translates to:
  /// **'Due soonest'**
  String get todoFilterSortDueSoonest;

  /// No description provided for @todoFilterSortPriority.
  ///
  /// In en, this message translates to:
  /// **'Highest priority'**
  String get todoFilterSortPriority;

  /// No description provided for @todoFilterSortCompletedNewest.
  ///
  /// In en, this message translates to:
  /// **'Completed newest'**
  String get todoFilterSortCompletedNewest;

  /// No description provided for @todoFilterSortCompletedOldest.
  ///
  /// In en, this message translates to:
  /// **'Completed oldest'**
  String get todoFilterSortCompletedOldest;

  /// No description provided for @todoFilterSortTitleAZ.
  ///
  /// In en, this message translates to:
  /// **'Title A–Z'**
  String get todoFilterSortTitleAZ;

  /// No description provided for @todoFilterEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No matching tasks'**
  String get todoFilterEmptyTitle;

  /// No description provided for @todoFilterEmptySubtitle.
  ///
  /// In en, this message translates to:
  /// **'Try adjusting or clearing your filters.'**
  String get todoFilterEmptySubtitle;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'id'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'id':
      return AppLocalizationsId();
  }

  throw FlutterError(
      'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
      'an issue with the localizations generation tool. Please file an issue '
      'on GitHub with a reproducible sample app and the gen-l10n configuration '
      'that was used.');
}
