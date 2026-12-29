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
  /// **'COMPLETED'**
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
  /// **'Cloud Backup (Cloudflare)'**
  String get cloudBackupTitle;

  /// No description provided for @cloudBackupNotConfigured.
  ///
  /// In en, this message translates to:
  /// **'Cloudflare backend is not configured'**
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
  /// **'No encrypted backup on Cloudflare yet'**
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
  /// **'Encrypted backup saved to Cloudflare ({notes} notes, {size}).'**
  String cloudBackupUploadSuccess(int notes, String size);

  /// No description provided for @cloudBackupUploadFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed to upload cloud backup: {error}'**
  String cloudBackupUploadFailed(String error);

  /// No description provided for @cloudBackupRestoreTitle.
  ///
  /// In en, this message translates to:
  /// **'Restore from Cloudflare?'**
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
  /// **'Your backup copy on Cloudflare Worker will be permanently deleted. Local data remains safe.'**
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
  /// **'Todo & Home Widget'**
  String get onboardingSlide1Title;

  /// No description provided for @onboardingSlide1Desc.
  ///
  /// In en, this message translates to:
  /// **'Manage tasks, subtasks, priorities, and tags across lists with Google Tasks sync and an interactive home screen widget.'**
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
  /// **'Copy text'**
  String get notesCopyText;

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
