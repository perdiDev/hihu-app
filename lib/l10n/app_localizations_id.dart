// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Indonesian (`id`).
class AppLocalizationsId extends AppLocalizations {
  AppLocalizationsId([String locale = 'id']) : super(locale);

  @override
  String get appTitle => 'hihuu';

  @override
  String get settingsTitle => 'Pengaturan';

  @override
  String get settingsAppearanceSection => 'TAMPILAN';

  @override
  String get languageTitle => 'Bahasa';

  @override
  String get languagePickerTitle => 'Pilih bahasa';

  @override
  String get languageSystem => 'Ikuti sistem';

  @override
  String get languageEnglish => 'English';

  @override
  String get languageIndonesian => 'Bahasa Indonesia';

  @override
  String get commonCancel => 'Batal';

  @override
  String get commonSave => 'Simpan';

  @override
  String get commonDelete => 'Hapus';

  @override
  String get commonClose => 'Tutup';

  @override
  String get commonOk => 'OK';

  @override
  String get commonCreate => 'Buat';

  @override
  String get commonDone => 'Selesai';

  @override
  String get commonUndo => 'Urungkan';

  @override
  String get commonDismiss => 'Tutup';

  @override
  String get commonSearch => 'Cari';

  @override
  String get commonToday => 'Hari ini';

  @override
  String get commonTomorrow => 'Besok';

  @override
  String get commonYesterday => 'Kemarin';

  @override
  String get navTodo => 'Todo';

  @override
  String get navCalendar => 'Kalender';

  @override
  String get navFocus => 'Fokus';

  @override
  String get navNotes => 'Catatan';

  @override
  String get navSettings => 'Setelan';

  @override
  String get syncSyncing => 'Menyinkronkan...';

  @override
  String syncPending(int count) {
    return '$count menunggu sync';
  }

  @override
  String get syncOffline => 'Offline';

  @override
  String get syncError => 'Gagal sync';

  @override
  String syncSyncedAt(String time) {
    return 'Tersinkron $time';
  }

  @override
  String get syncLocal => 'Lokal';

  @override
  String get offlineBannerLocal => 'Offline · Data lokal';

  @override
  String offlineBannerPending(int count) {
    return 'Offline · $count menunggu sync';
  }

  @override
  String get offlineShowingLocal => 'Sedang offline — menampilkan data lokal';

  @override
  String get homeTasksFallback => 'Tugas';

  @override
  String get homeSearchTasksHint => 'Cari tugas...';

  @override
  String get homeSmartViewsTooltip => 'Tampilan pintar';

  @override
  String get homeCloseSearchTooltip => 'Tutup pencarian';

  @override
  String get homeSyncNowTooltip => 'Sinkronkan sekarang';

  @override
  String get homeNewList => 'Daftar baru';

  @override
  String get homeRenameList => 'Ubah nama daftar';

  @override
  String get homeReorderLists => 'Urutkan daftar';

  @override
  String get homeDeleteList => 'Hapus daftar';

  @override
  String get homeArchiveList => 'Arsipkan daftar';

  @override
  String get homeUnarchiveList => 'Pulihkan daftar';

  @override
  String homeArchivedListToast(String listTitle) {
    return '\"$listTitle\" diarsipkan';
  }

  @override
  String homeRestoredListToast(String listTitle) {
    return '\"$listTitle\" dipulihkan';
  }

  @override
  String get homeManageListsTooltip => 'Kelola daftar tugas';

  @override
  String get homeTaskListsDrawerTitle => 'Daftar tugas';

  @override
  String get homeActiveListsTab => 'Aktif';

  @override
  String get homeArchivedListsTab => 'Arsip';

  @override
  String get homeEmptyActiveListsTitle => 'Belum ada daftar aktif';

  @override
  String get homeEmptyActiveListsSubtitle =>
      'Buat daftar baru atau pulihkan dari arsip untuk mengatur tugasmu.';

  @override
  String get homeEmptyArchivedListsTitle => 'Belum ada daftar diarsipkan';

  @override
  String get homeEmptyArchivedListsSubtitle =>
      'Daftar yang kamu arsipkan akan tersimpan rapi di sini.';

  @override
  String get homeCreateListCta => 'Buat daftar';

  @override
  String get homeDeleteListTitle => 'Hapus daftar?';

  @override
  String homeDeleteListMessage(String listTitle) {
    return 'Tugas di dalam \"$listTitle\" akan dihapus permanen.';
  }

  @override
  String get homeListHint => 'Kerja, Pribadi, Belanja';

  @override
  String homeMovedToList(String listTitle) {
    return 'Dipindahkan ke \"$listTitle\"';
  }

  @override
  String homeSkippedDate(String date) {
    return 'Dilewati $date';
  }

  @override
  String get homeStoppedRepeating => 'Pengulangan dihentikan mulai tanggal ini';

  @override
  String get homeCompletedSection => 'Selesai';

  @override
  String get homeUpcomingSection => 'MENDATANG';

  @override
  String get homeEmptySearchTitle => 'Tidak ada tugas yang cocok';

  @override
  String get homeEmptySearchSubtitle => 'Coba kata kunci lain.';

  @override
  String get homeEmptyTasksTitle => 'Semua beres';

  @override
  String get homeEmptyTasksSubtitle =>
      'Tambahkan tugas di bawah agar tampil di widget.';

  @override
  String homeDoneNext(String date) {
    return 'Selesai · Berikutnya: $date';
  }

  @override
  String homeDeletedTask(String title) {
    return '\"$title\" dihapus';
  }

  @override
  String get homeStarredChip => 'Berbintang';

  @override
  String get homeQuickAddHint => 'Tambah tugas (besok 14:00 !p1 #kerja)';

  @override
  String get homeAddWithDetailsTooltip => 'Tambah dengan detail';

  @override
  String get homeAddTaskTooltip => 'Tambah tugas';

  @override
  String get searchHint => 'Cari task, note, atau event...';

  @override
  String get searchClearTooltip => 'Hapus pencarian';

  @override
  String get searchFilterToday => 'Hari Ini';

  @override
  String get searchFilterStarred => 'Berbintang';

  @override
  String get searchFilterAll => 'Semua Tugas';

  @override
  String get searchFilterNotes => 'Catatan';

  @override
  String get searchEmptyView => 'Belum ada item pada tampilan ini.';

  @override
  String searchEmptyQuery(String query) {
    return 'Tidak ada hasil untuk \"$query\".';
  }

  @override
  String get searchSectionTasks => 'TUGAS';

  @override
  String get searchSectionNotes => 'CATATAN';

  @override
  String get searchSectionCalendar => 'KALENDER';

  @override
  String get searchListFallback => 'Daftar';

  @override
  String get commonRefresh => 'Segarkan';

  @override
  String get commonRetry => 'Coba lagi';

  @override
  String get commonUnlock => 'Buka';

  @override
  String get settingsGoogleAccount => 'Akun Google';

  @override
  String get settingsNotSignedIn => 'Belum masuk';

  @override
  String get settingsConnected => 'Terhubung';

  @override
  String get settingsPermissionNeeded => 'Perlu izin';

  @override
  String settingsCalendarCount(int count) {
    return '$count kalender';
  }

  @override
  String settingsCalendarsCount(int count) {
    return '$count kalender';
  }

  @override
  String get settingsThemeModeSystem => 'Sistem';

  @override
  String get settingsThemeModeLight => 'Terang';

  @override
  String get settingsThemeModeDark => 'Gelap';

  @override
  String get settingsThemeTitle => 'Tema';

  @override
  String get settingsThemeCustomColors => 'Warna kustom';

  @override
  String get settingsAppIconTitle => 'Ikon aplikasi';

  @override
  String get settingsAppIconSubtitle => 'Pilih 9 variasi ikon dino';

  @override
  String get settingsWidgetTitle => 'Widget';

  @override
  String get settingsWidgetSubtitle =>
      'Atur tampilan dan ukuran widget layar utama';

  @override
  String get settingsConnectedServicesSection => 'LAYANAN TERHUBUNG';

  @override
  String get settingsSessionExpired =>
      'Sesi Google berakhir. Hubungkan ulang untuk melanjutkan sinkronisasi.';

  @override
  String get settingsReconnect => 'Hubungkan ulang';

  @override
  String get settingsConnect => 'Hubungkan';

  @override
  String get settingsSyncTasksTooltip => 'Sinkronkan tugas';

  @override
  String get settingsSyncCalendarTooltip => 'Sinkronkan kalender';

  @override
  String get settingsActiveDevicesTitle => 'Perangkat aktif';

  @override
  String get settingsActiveDevicesSubtitle =>
      'Kelola & cabut sesi login perangkat lain';

  @override
  String get settingsRemindersSection => 'PENGINGAT & ALARM';

  @override
  String get settingsAlarmsTitle => 'Alarm & pengingat';

  @override
  String settingsAlarmsOnCount(int count) {
    return 'Aktif · $count mendatang';
  }

  @override
  String get settingsAlarmsOff => 'Nonaktif';

  @override
  String get settingsSyncSection => 'SINKRONISASI & PREFERENSI';

  @override
  String get settingsBackgroundSyncTitle =>
      'Sinkronisasi widget latar belakang';

  @override
  String settingsEveryMinutes(int minutes) {
    return 'Setiap $minutes mnt';
  }

  @override
  String get settingsTaskListsTitle => 'Daftar tugas';

  @override
  String get settingsSyncedCalendarsTitle => 'Kalender tersinkron';

  @override
  String get settingsOfflineQueueTitle => 'Antrean sync offline';

  @override
  String settingsPendingChanges(int count) {
    return '$count perubahan';
  }

  @override
  String get settingsDataBackupSection => 'DATA & BACKUP';

  @override
  String get settingsExportBackupTitle => 'Export backup (JSON)';

  @override
  String get settingsExportBackupSubtitle => 'Salin backup notes & sesi fokus';

  @override
  String get settingsExportBackupCopied => 'Backup JSON disalin ke clipboard.';

  @override
  String get settingsImportBackupTitle => 'Import backup (JSON)';

  @override
  String get settingsImportBackupSubtitle => 'Pulihkan dari teks JSON';

  @override
  String get settingsImportDialogTitle => 'Import Backup JSON';

  @override
  String get settingsImportDialogHint => 'Tempel JSON backup di sini...';

  @override
  String get settingsImportAction => 'Import';

  @override
  String settingsImportSuccess(int notes, int sessions) {
    return 'Berhasil import $notes note & $sessions sesi fokus.';
  }

  @override
  String settingsImportFailed(String error) {
    return 'Gagal import backup: $error';
  }

  @override
  String get settingsViewOnboardingTitle => 'Lihat Onboarding';

  @override
  String get settingsViewOnboardingSubtitle => 'Panduan singkat fitur aplikasi';

  @override
  String get settingsSignOut => 'Keluar';

  @override
  String get settingsSignOutTitle => 'Keluar akun?';

  @override
  String get settingsSignOutMessage =>
      'Sinkronisasi Google Tasks dan Calendar akan berhenti hingga Anda masuk kembali.';

  @override
  String get noteLockTitle => 'PIN Lock Notes';

  @override
  String get noteLockChecking => 'Memeriksa status...';

  @override
  String get noteLockActiveBio => 'Aktif · PIN & Biometrik';

  @override
  String get noteLockActivePin => 'Aktif · Catatan pribadi terlindungi PIN';

  @override
  String get noteLockInactive => 'Nonaktif · Kunci catatan pribadi dengan PIN';

  @override
  String get noteLockDisabledMsg => 'PIN Lock Notes dinonaktifkan.';

  @override
  String get noteLockEnabledMsg => 'PIN Lock Notes berhasil diaktifkan.';

  @override
  String get noteLockBioTitle => 'Buka dengan Biometrik';

  @override
  String get noteLockBioSubtitle =>
      'Sidik jari / wajah (PIN tetap sebagai cadangan)';

  @override
  String get noteLockBioReason =>
      'Verifikasi biometrik untuk mengaktifkan fitur ini';

  @override
  String get noteLockBioFailed => 'Verifikasi biometrik dibatalkan atau gagal.';

  @override
  String get noteLockBioEnabled => 'Buka Notes dengan biometrik diaktifkan.';

  @override
  String get noteLockBioDisabled =>
      'Buka Notes dengan biometrik dinonaktifkan.';

  @override
  String get cloudBackupTitle => 'Backup Cloud';

  @override
  String get cloudBackupNotConfigured => 'Backend cloud belum dikonfigurasi';

  @override
  String get cloudBackupChecking => 'Memeriksa backup cloud...';

  @override
  String cloudBackupLastMeta(String time, int notes, String size) {
    return 'Terakhir: $time · $notes note · $size';
  }

  @override
  String get cloudBackupEmpty => 'Belum ada backup terenkripsi di cloud';

  @override
  String get cloudBackupRefreshTooltip => 'Segarkan status backup';

  @override
  String get cloudBackupActionBackup => 'Backup';

  @override
  String get cloudBackupActionRestore => 'Pulihkan';

  @override
  String cloudBackupUploadSuccess(int notes, String size) {
    return 'Backup terenkripsi tersimpan di cloud ($notes note, $size).';
  }

  @override
  String cloudBackupUploadFailed(String error) {
    return 'Gagal upload backup cloud: $error';
  }

  @override
  String get cloudBackupRestoreTitle => 'Pulihkan dari cloud?';

  @override
  String get cloudBackupRestoreMessage =>
      'Notes dan sesi fokus dari backup cloud akan digabungkan ke perangkat ini.';

  @override
  String cloudBackupRestoreSuccess(int notes, int sessions) {
    return 'Berhasil pulihkan $notes note & $sessions sesi fokus.';
  }

  @override
  String cloudBackupRestoreFailed(String error) {
    return 'Gagal memulihkan backup cloud: $error';
  }

  @override
  String get cloudBackupDeleteTitle => 'Hapus backup cloud?';

  @override
  String get cloudBackupDeleteMessage =>
      'Salinan backup di cloud akan dihapus permanen. Data lokal tetap aman.';

  @override
  String get cloudBackupDeleteSuccess => 'Backup cloud dihapus.';

  @override
  String cloudBackupDeleteFailed(String error) {
    return 'Gagal menghapus backup cloud: $error';
  }

  @override
  String get pinSetTitle => 'Atur PIN Notes';

  @override
  String get pinNewHint => 'Minimal 4 digit angka';

  @override
  String get pinNewLabel => 'PIN baru';

  @override
  String get pinConfirmHint => 'Ulangi PIN';

  @override
  String get pinConfirmLabel => 'Konfirmasi PIN';

  @override
  String get pinMinDigitsError => 'PIN minimal 4 digit angka.';

  @override
  String get pinMismatchError => 'Konfirmasi PIN tidak cocok.';

  @override
  String get pinVerifyTitle => 'Masukkan PIN Notes';

  @override
  String get pinEnterHint => 'Masukkan PIN';

  @override
  String pinLockedOutError(int seconds) {
    return 'Terlalu banyak percobaan. Coba lagi dalam $seconds detik.';
  }

  @override
  String pinWrongRemainingError(int remaining) {
    return 'PIN salah. Sisa percobaan: $remaining.';
  }

  @override
  String get pinWrongError => 'PIN salah. Coba lagi.';

  @override
  String get pinUseBiometricsTooltip => 'Gunakan biometrik';

  @override
  String get onboardingSkip => 'Lewati';

  @override
  String get onboardingStart => 'Mulai Sekarang';

  @override
  String get onboardingNext => 'Lanjut';

  @override
  String get onboardingSlide1Title => 'Todo & Kalender';

  @override
  String get onboardingSlide1Desc =>
      'Atur tugas, subtask, dan prioritas berdampingan dengan jadwal kalender, lengkap dengan widget layar utama.';

  @override
  String get onboardingSlide2Title => 'Notes, Checklist & Link';

  @override
  String get onboardingSlide2Desc =>
      'Catat ide lengkap dengan checklist, format teks rapi, dan tautkan catatan langsung ke task terkait.';

  @override
  String get onboardingSlide3Title => 'Focus & Streak Produktivitas';

  @override
  String get onboardingSlide3Desc =>
      'Jalankan Pomodoro timer untuk setiap task, pantau menit fokus harian, dan jaga streak produktivitasmu.';

  @override
  String get sessionsTitle => 'Perangkat Aktif';

  @override
  String sessionsLoadFailed(String error) {
    return 'Gagal memuat daftar perangkat: $error';
  }

  @override
  String get sessionsRevokeTitle => 'Cabut sesi perangkat?';

  @override
  String sessionsRevokeMessage(String label) {
    return 'Perangkat \"$label\" akan otomatis keluar dan perlu login ulang.';
  }

  @override
  String get sessionsRevokeAction => 'Cabut';

  @override
  String sessionsRevokedMsg(String label) {
    return 'Sesi \"$label\" dicabut.';
  }

  @override
  String sessionsRevokeFailed(String error) {
    return 'Gagal mencabut sesi: $error';
  }

  @override
  String get sessionsSignOutAllTitle => 'Keluar dari semua perangkat?';

  @override
  String get sessionsSignOutAllMessage =>
      'Semua sesi aktif (termasuk perangkat ini) akan dicabut dan Anda perlu login ulang.';

  @override
  String get sessionsSignOutAllAction => 'Keluar Semua';

  @override
  String get sessionsSignOutAllButton => 'Keluar dari semua perangkat';

  @override
  String get sessionsEmpty => 'Tidak ada sesi aktif ditemukan.';

  @override
  String sessionsLastActive(String time) {
    return 'Terakhir aktif $time';
  }

  @override
  String get sessionsThisDevice => 'Perangkat ini';

  @override
  String get notesEmptyTrashTitle => 'Kosongkan Sampah?';

  @override
  String notesEmptyTrashMessage(int count) {
    return 'Semua $count catatan di sampah akan dihapus permanen.';
  }

  @override
  String get notesEmptyTrashAction => 'Kosongkan';

  @override
  String get notesUnpin => 'Lepas sematan';

  @override
  String get notesPinToTop => 'Sematkan di atas';

  @override
  String get notesCopyText => 'Salin catatan';

  @override
  String get notesCopyAsTitle => 'Salin catatan sebagai...';

  @override
  String get notesCopyMarkdownTitle => 'Markdown';

  @override
  String get notesCopyMarkdownSubtitle =>
      'Mempertahankan # judul, **tebal**, *miring*, dan - [ ] checklist';

  @override
  String get notesCopyPlainTextTitle => 'Teks biasa';

  @override
  String get notesCopyPlainTextSubtitle => 'Teks bersih tanpa simbol Markdown';

  @override
  String get notesCopiedMarkdown => 'Catatan disalin sebagai Markdown';

  @override
  String get notesCopiedPlainText => 'Catatan disalin sebagai teks biasa';

  @override
  String get notesCopiedClipboard => 'Catatan disalin ke clipboard';

  @override
  String get notesExportGoogleDocs => 'Export ke Google Docs';

  @override
  String get notesExportingGoogleDocs => 'Mengexport ke Google Docs...';

  @override
  String notesExportedGoogleDocs(String name) {
    return '\"$name\" diekspor ke Google Docs';
  }

  @override
  String get notesCopyLink => 'Salin tautan';

  @override
  String get notesDuplicate => 'Duplikat';

  @override
  String get notesUnarchive => 'Keluarkan dari arsip';

  @override
  String get notesArchive => 'Arsipkan';

  @override
  String get notesArchived => 'Catatan diarsipkan';

  @override
  String get notesRestored => 'Catatan dipulihkan';

  @override
  String get notesMoveToTrash => 'Pindahkan ke Sampah';

  @override
  String get notesMovedToTrash => 'Dipindahkan ke Sampah';

  @override
  String get notesRestore => 'Pulihkan catatan';

  @override
  String get notesDeleteForever => 'Hapus permanen';

  @override
  String get notesNewTextNote => 'Catatan teks baru';

  @override
  String get notesNewChecklist => 'Checklist baru';

  @override
  String get notesLockedTitle => 'Notes Terkunci';

  @override
  String get notesLockedSubtitle =>
      'Masukkan PIN untuk melihat catatan pribadi Anda.';

  @override
  String get notesUnlockButton => 'Buka Notes';

  @override
  String get notesUnlockWithPinButton => 'Buka dengan PIN';

  @override
  String get notesLockTooltip => 'Kunci Notes';

  @override
  String get notesSearchHint => 'Cari catatan, tag, item...';

  @override
  String get notesSearchTooltip => 'Cari catatan';

  @override
  String get notesListViewTooltip => 'Tampilan daftar';

  @override
  String get notesGridViewTooltip => 'Tampilan grid';

  @override
  String get notesSortTooltip => 'Urutkan catatan';

  @override
  String notesTrashBanner(int count) {
    return '$count item di Sampah';
  }

  @override
  String get notesPinnedSection => 'DISEMATKAN';

  @override
  String get notesOthersSection => 'LAINNYA';

  @override
  String get notesFabTooltip => 'Catatan baru (tahan untuk checklist)';

  @override
  String get notesEmptyMatchTitle => 'Tidak ada catatan yang cocok';

  @override
  String get notesEmptyMatchSubtitle =>
      'Coba kata kunci lain atau hapus filter aktif.';

  @override
  String get notesEmptyAllTitle => 'Belum ada catatan';

  @override
  String get notesEmptyAllSubtitle =>
      'Simpan ide cepat, rangkuman rapat, atau checklist secara offline.';

  @override
  String get notesEmptyPinnedTitle => 'Belum ada catatan disematkan';

  @override
  String get notesEmptyPinnedSubtitle =>
      'Sematkan catatan penting agar tetap di paling atas.';

  @override
  String get notesEmptyChecklistTitle => 'Belum ada checklist';

  @override
  String get notesEmptyChecklistSubtitle =>
      'Tambahkan item checklist di dalam catatan untuk melacak langkah.';

  @override
  String get notesEmptyArchiveTitle => 'Arsip kosong';

  @override
  String get notesEmptyArchiveSubtitle =>
      'Catatan yang diarsipkan tersimpan rapi hingga Anda membutuhkannya.';

  @override
  String get notesEmptyTrashStateTitle => 'Sampah kosong';

  @override
  String get notesEmptyTrashStateSubtitle =>
      'Catatan yang dihapus muncul di sini agar bisa dipulihkan kapan saja.';

  @override
  String get notesClearFilters => 'Hapus filter';

  @override
  String get notesCreateNote => 'Buat catatan';

  @override
  String get noteEditorAddTagTitle => 'Tambah tag';

  @override
  String get noteEditorTagHint => 'kerja, ide, bacaan';

  @override
  String get noteEditorAddAction => 'Tambah';

  @override
  String get noteEditorOpenListFirst =>
      'Buka daftar tugas terlebih dahulu untuk membuat tugas.';

  @override
  String get noteEditorAddedToTodo => 'Ditambahkan ke daftar Todo';

  @override
  String get noteEditorAddContentFirst => 'Tambahkan isi sebelum mengekspor.';

  @override
  String get noteEditorDuplicated => 'Catatan diduplikat';

  @override
  String get noteEditorDeleteForeverTitle => 'Hapus permanen?';

  @override
  String get noteEditorDeleteForeverMessage =>
      'Catatan ini tidak dapat dipulihkan setelah dihapus.';

  @override
  String get noteEditorBackTooltip => 'Kembali';

  @override
  String get noteEditorPinTooltip => 'Sematkan catatan';

  @override
  String get noteEditorMoreTooltip => 'Opsi lainnya';

  @override
  String get noteEditorSendToTodo => 'Kirim ke Todo';

  @override
  String get noteEditorTitleHint => 'Judul';

  @override
  String get noteEditorChecklistHint => 'Tambah item checklist';

  @override
  String get noteEditorLinkTooltip => 'Tautkan Task / Note';

  @override
  String get noteEditorColorTooltip => 'Warna catatan';

  @override
  String get noteEditorListItemHint => 'Item daftar';

  @override
  String get noteEditorRemoveItemTooltip => 'Hapus item';

  @override
  String get calendarNoWritable =>
      'Tidak ada Google Calendar yang dapat diedit.';

  @override
  String get calendarTitle => 'Kalender';

  @override
  String get calendarNoSynced => 'Belum ada kalender tersinkron.';

  @override
  String calendarEventSingular(int count) {
    return '$count acara';
  }

  @override
  String calendarEventPlural(int count) {
    return '$count acara';
  }

  @override
  String calendarTaskSingular(int count) {
    return '$count tugas';
  }

  @override
  String calendarTaskPlural(int count) {
    return '$count tugas';
  }

  @override
  String get calendarFilterTooltip => 'Filter kalender';

  @override
  String calendarLayersVisibleCount(int visible, int total) {
    return '$visible dari $total ditampilkan';
  }

  @override
  String get calendarLayersSelectAll => 'Centang semua';

  @override
  String get calendarLayersClearAll => 'Hapus centang';

  @override
  String get calendarSyncTooltip => 'Sinkronkan kalender';

  @override
  String get calendarNewEventTooltip => 'Acara baru';

  @override
  String get calendarToday => 'Hari Ini';

  @override
  String get calendarTodayBadge => 'HARI INI';

  @override
  String get calendarPrevMonthTooltip => 'Bulan sebelumnya';

  @override
  String get calendarNextMonthTooltip => 'Bulan berikutnya';

  @override
  String get calendarConnectTitle => 'Hubungkan Google Calendar';

  @override
  String get calendarConnectSubtitle =>
      'Berikan akses kalender untuk melihat, membuat, dan menyinkronkan acara dengan akun Google Anda.';

  @override
  String get calendarGrantAccess => 'Berikan akses Kalender';

  @override
  String get calendarEmptyTitle => 'Tidak ada jadwal';

  @override
  String get calendarEmptySubtitle =>
      'Tidak ada acara atau tugas pada tanggal ini.';

  @override
  String get calendarAddEvent => 'Tambah acara';

  @override
  String get calendarTasksDueSection => 'TUGAS JATUH TEMPO';

  @override
  String get focusPickTaskTitle => 'Pilih Task untuk Fokus';

  @override
  String get focusNoActiveTasks => 'Tidak ada task aktif saat ini.';

  @override
  String get focusDurationDialogTitle => 'Durasi Timer';

  @override
  String get focusModeFocus => 'Fokus';

  @override
  String get focusModeShortBreak => 'Istirahat Pendek';

  @override
  String get focusModeLongBreak => 'Istirahat Panjang';

  @override
  String get focusTitle => 'Focus & Statistik';

  @override
  String get focusDurationTooltip => 'Atur durasi';

  @override
  String get focusLinkTask => 'Tautkan task';

  @override
  String get focusResetTooltip => 'Reset';

  @override
  String get focusPause => 'Jeda';

  @override
  String get focusStart => 'Mulai';

  @override
  String get focusSkipTooltip => 'Lewati sesi';

  @override
  String get focusStatsHeader => 'Statistik & Streak';

  @override
  String focusDaysValue(int count) {
    return '$count hari';
  }

  @override
  String get focusCurrentStreak => 'Streak Saat Ini';

  @override
  String get focusBestStreak => 'Streak Terbaik';

  @override
  String focusMinutesShort(int count) {
    return '$count mnt';
  }

  @override
  String get focusTodayMinutes => 'Fokus Hari Ini';

  @override
  String focusTasksShort(int count) {
    return '$count task';
  }

  @override
  String get focusCompletedToday => 'Selesai Hari Ini';

  @override
  String get focusLast7Days => '7 Hari Terakhir';

  @override
  String get focusChartFocus => 'Fokus';

  @override
  String get focusChartTask => 'Task';

  @override
  String focusWeekMinutesTotal(int minutes) {
    return 'Total minggu ini: $minutes menit';
  }

  @override
  String focusWeekTasksTotal(int count) {
    return 'Total minggu ini: $count task selesai';
  }

  @override
  String get focusRecentSessions => 'Sesi Fokus Terakhir';

  @override
  String get focusFreeSession => 'Sesi fokus bebas';

  @override
  String get focusNoWeekData => 'Belum ada data minggu ini.';

  @override
  String get focusShieldTitle => 'Focus Shield';

  @override
  String get focusShieldSubtitleOff =>
      'Nonaktif · Ketuk untuk atur blokir aplikasi';

  @override
  String get focusShieldSubtitleNeedsPermission =>
      'Perlu izin akses & overlay untuk aktif';

  @override
  String get focusShieldSubtitleActive => 'Aktif · Menjaga fokusmu sekarang';

  @override
  String focusShieldSubtitleReadyBlacklist(int count) {
    return 'Siap · $count aplikasi diblokir';
  }

  @override
  String focusShieldSubtitleReadyWhitelist(int count) {
    return 'Siap · $count aplikasi diizinkan';
  }

  @override
  String get focusShieldSheetSubtitle =>
      'Cegah membuka aplikasi lain selama sesi fokus berjalan.';

  @override
  String get focusShieldEnableLabel => 'Aktifkan Focus Shield';

  @override
  String get focusShieldPermissionsHeader => 'Izin yang Diperlukan';

  @override
  String get focusShieldUsageStatsTitle => 'Akses Penggunaan Aplikasi';

  @override
  String get focusShieldUsageStatsDesc =>
      'Untuk mendeteksi aplikasi yang dibuka saat fokus.';

  @override
  String get focusShieldOverlayTitle => 'Tampilkan di Atas Aplikasi Lain';

  @override
  String get focusShieldOverlayDesc =>
      'Untuk menampilkan layar blokir & hitung mundur.';

  @override
  String get focusShieldGrant => 'Izinkan';

  @override
  String get focusShieldGranted => 'Aktif';

  @override
  String get focusShieldModeHeader => 'Mode Blokir';

  @override
  String get focusShieldModeBlacklist => 'Blokir Pilihan';

  @override
  String get focusShieldModeWhitelist => 'Blokir Semua';

  @override
  String get focusShieldModeBlacklistHint =>
      'Hanya aplikasi yang dicentang yang diblokir saat fokus.';

  @override
  String get focusShieldModeWhitelistHint =>
      'Semua aplikasi diblokir kecuali sistem penting & yang dicentang.';

  @override
  String get focusShieldSearchAppsHint => 'Cari aplikasi...';

  @override
  String get focusShieldNoAppsFound => 'Tidak ada aplikasi ditemukan.';

  @override
  String focusShieldSelectedCount(int count) {
    return '$count dipilih';
  }

  @override
  String get focusShieldEmergencyNote =>
      'Saat layar blokir muncul, tahan tombol keluar selama 3 detik untuk membuka sementara.';

  @override
  String get recurringDeleteTitle => 'Hapus tugas berulang';

  @override
  String get recurringDeleteOnlyThis => 'Hanya kejadian ini';

  @override
  String recurringDeleteOnlyThisSubtitle(String date) {
    return 'Lewati $date dan pertahankan sisa jadwal.';
  }

  @override
  String get recurringDeleteThisAndFollowing => 'Ini dan seterusnya';

  @override
  String recurringDeleteThisAndFollowingSubtitle(String date) {
    return 'Berhenti mengulang mulai $date. Riwayat sebelumnya tetap disimpan.';
  }

  @override
  String get recurringDeleteAll => 'Semua (termasuk sebelumnya & mendatang)';

  @override
  String get recurringDeleteAllSubtitle =>
      'Hapus permanen seluruh tugas berulang ini.';

  @override
  String get linksCannotOpenUrl => 'Tidak dapat membuka tautan.';

  @override
  String linksNoteNotFound(String title) {
    return 'Catatan \"$title\" tidak ditemukan.';
  }

  @override
  String linksTaskNotFound(String title) {
    return 'Task \"$title\" tidak ditemukan di list aktif.';
  }

  @override
  String get linksPickerTitle => 'Tautkan Note atau Task';

  @override
  String get linksPickerSearchHint => 'Cari note atau task...';

  @override
  String get linksPickerEmpty => 'Belum ada item untuk ditautkan.';

  @override
  String get linksTypeNote => 'Note';

  @override
  String get linksTypeTask => 'Task';

  @override
  String noteCardMoreChecklist(int count) {
    return '+$count lainnya';
  }

  @override
  String get noteCardUntitledItem => 'Item tanpa judul';

  @override
  String get timeJustNow => 'Baru saja';

  @override
  String timeMinutesAgo(int count) {
    return '$count mnt lalu';
  }

  @override
  String get timeYesterday => 'Kemarin';

  @override
  String taskTileNextDue(String due) {
    return 'Berikutnya: $due';
  }

  @override
  String get taskTileCollapseSubtasks => 'Tutup subtasks';

  @override
  String get taskTileSubtasksTooltip => 'Subtasks';

  @override
  String get taskTileAddSubtaskHint => 'Tambah subtask...';

  @override
  String get taskTileAddSubtaskButton => 'Tambah subtask';

  @override
  String get dateToday => 'Hari Ini';

  @override
  String get dateTomorrow => 'Besok';

  @override
  String get authHeadline => 'Seluruh harimu,\ntenang & selaras.';

  @override
  String get authSubtitle => 'Satu ruang tenang untuk harimu.';

  @override
  String get authContinueWithGoogle => 'Lanjutkan dengan Google';

  @override
  String get authPrivacyNote =>
      'Ruang kerjamu tetap privat dan terenkripsi saat disinkronkan.';

  @override
  String get authTeaserTask1 => 'Kirim catatan roadmap Q4';

  @override
  String get authTeaserTask2 => 'Jadwalkan dokter gigi';

  @override
  String get authTeaserTask3 => 'Pesan filter pour-over';

  @override
  String get authTeaserDayThu => 'Kam';

  @override
  String get calendarEventDetailsTitle => 'Detail acara';

  @override
  String get calendarEventEditTitle => 'Edit acara';

  @override
  String get calendarEventNewTitle => 'Acara baru';

  @override
  String get calendarEventDeleteTooltip => 'Hapus acara';

  @override
  String get calendarEventTitleHint => 'Judul acara';

  @override
  String get calendarEventAllDay => 'Seharian';

  @override
  String get calendarEventStarts => 'Mulai';

  @override
  String get calendarEventEnds => 'Selesai';

  @override
  String get calendarEventCalendarSection => 'KALENDER';

  @override
  String get calendarEventCalendarLabel => 'Kalender';

  @override
  String get calendarEventLocationHint => 'Lokasi (opsional)';

  @override
  String get calendarEventNotesHint => 'Catatan (opsional)';

  @override
  String get calendarEventSaveChanges => 'Simpan perubahan';

  @override
  String get calendarEventCreate => 'Buat acara';

  @override
  String get taskEditorEditTitle => 'Edit tugas';

  @override
  String get taskEditorNewTitle => 'Tugas baru';

  @override
  String get taskEditorTitleHint => 'Apa yang perlu dikerjakan?';

  @override
  String get taskEditorNotesHint => 'Catatan (opsional)';

  @override
  String get taskEditorLinkAction => 'Tautkan Note / Task';

  @override
  String get taskEditorListSection => 'LIST';

  @override
  String get taskEditorListLabel => 'List';

  @override
  String get taskEditorPrioritySection => 'PRIORITAS';

  @override
  String get taskEditorDateTimeSection => 'TANGGAL & WAKTU';

  @override
  String get taskEditorNoDate => 'Tanpa tanggal';

  @override
  String get taskEditorTime => 'Waktu';

  @override
  String get taskEditorClearTimeTooltip => 'Hapus waktu';

  @override
  String get taskEditorClearDateTooltip => 'Hapus tanggal';

  @override
  String taskEditorReminderSet(String time) {
    return 'Pengingat diatur pukul $time';
  }

  @override
  String get taskEditorReminderDefault =>
      'Menggunakan waktu alarm default (Pengaturan)';

  @override
  String get taskEditorStarredTitle => 'Tugas berbintang';

  @override
  String get taskEditorStarredSubtitle =>
      'Sorot & tampilkan timer di Focus Pin';

  @override
  String get taskEditorCountdownLabel =>
      'Tampilkan hitung mundur sebelum tenggat';

  @override
  String get taskEditorWindowAlways => 'Selalu';

  @override
  String get taskEditorSaveChanges => 'Simpan perubahan';

  @override
  String get taskEditorAddTask => 'Tambah tugas';

  @override
  String get taskEditorRepeatSection => 'ULANGI';

  @override
  String get taskEditorRepeatDaily => 'Harian';

  @override
  String get taskEditorRepeatMonFri => 'Sen–Jum';

  @override
  String get taskEditorRepeatOff => 'Mati';

  @override
  String get taskEditorRepeatFreqDay => 'Hari';

  @override
  String get taskEditorRepeatFreqWeek => 'Minggu';

  @override
  String get taskEditorRepeatFreqMonth => 'Bulan';

  @override
  String get taskEditorRepeatFreqYear => 'Tahun';

  @override
  String get taskEditorRepeatEvery => 'Setiap';

  @override
  String get taskEditorRepeatOnDay => 'Pada tanggal';

  @override
  String get taskEditorRepeatOfMonth => 'setiap bulan';

  @override
  String get taskEditorRepeatStart => 'Mulai';

  @override
  String get taskEditorRepeatSetStart => 'Atur mulai';

  @override
  String get taskEditorRepeatEnds => 'Berakhir';

  @override
  String get taskEditorRepeatNever => 'Tidak pernah';

  @override
  String get taskEditorRepeatOnDate => 'Pada tanggal';

  @override
  String get taskEditorRepeatAfter => 'Setelah';

  @override
  String get taskEditorRepeatPickEndDate => 'Pilih tanggal akhir';

  @override
  String get taskEditorRepeatOccurrenceOne => 'kejadian';

  @override
  String get taskEditorRepeatOccurrenceMany => 'kejadian';

  @override
  String get taskViewEdit => 'Ubah';

  @override
  String get taskViewStatusCompleted => 'Selesai';

  @override
  String get taskViewStatusOverdue => 'Terlambat';

  @override
  String get taskViewStatusActive => 'Aktif';

  @override
  String get taskViewNotesLabel => 'Catatan';

  @override
  String get taskViewDueLabel => 'Tenggat';

  @override
  String get taskViewRepeatLabel => 'Ulangi';

  @override
  String get taskViewPriorityLabel => 'Prioritas';

  @override
  String get taskViewFocusPinLabel => 'Focus Pin';

  @override
  String get taskViewDeleteTitle => 'Hapus tugas?';

  @override
  String taskViewDeleteMessage(String title) {
    return '\"$title\" akan dihapus permanen.';
  }

  @override
  String get nicknamePromptTitle => 'Panggil kamu siapa nih?';

  @override
  String get nicknamePromptSubtitle =>
      'Nama panggilanmu akan dipakai untuk ucapan baru setiap hari saat membuka aplikasi.';

  @override
  String get nicknameEditTitle => 'Nama panggilan';

  @override
  String get nicknameEditSubtitle =>
      'Digunakan untuk ucapan harian di halaman Beranda.';

  @override
  String get nicknameInputHint => 'Masukkan nama panggilanmu';

  @override
  String get nicknameSkip => 'Lewati';

  @override
  String get nicknameNotSet => 'Belum diatur';

  @override
  String get nicknameSavedFeedback => 'Nama panggilan disimpan';

  @override
  String get nicknameClearedFeedback => 'Nama panggilan dihapus';

  @override
  String nicknameUseSuggestion(String name) {
    return 'Pakai \"$name\"';
  }

  @override
  String get alarmSettingsTitle => 'Alarm & pengingat';

  @override
  String get alarmTaskAlarms => 'Alarm tugas';

  @override
  String alarmUpcomingScheduled(int count) {
    return '$count terjadwal mendatang';
  }

  @override
  String get alarmPaused => 'Dijeda';

  @override
  String get alarmScheduleDefaultsSection => 'DEFAULT JADWAL';

  @override
  String get alarmNotifyBeforeDeadline => 'Ingatkan sebelum tenggat';

  @override
  String get alarmLeadAtTime => 'Tepat waktu';

  @override
  String get alarmAllDayTimeTitle => 'Jam alarm tugas seharian';

  @override
  String get alarmAllDayTimeSubtitle =>
      'Digunakan untuk tugas bertanggal tanpa jam';

  @override
  String get alarmOnlyTimedTitle => 'Hanya tugas berwaktu';

  @override
  String get alarmOnlyTimedSubtitle => 'Lewati tugas tanpa jam';

  @override
  String get alarmBehaviorSection => 'PERILAKU';

  @override
  String get alarmSnoozeDuration => 'Durasi tunda (snooze)';

  @override
  String get alarmExactModeTitle => 'Mode jam alarm tepat waktu';

  @override
  String get alarmExactModeSubtitle =>
      'Membangunkan perangkat dengan akurat saat Doze';

  @override
  String get alarmTestSent => 'Notifikasi uji alarm dikirim';

  @override
  String get alarmSendTest => 'Kirim alarm uji';

  @override
  String alarmUpcomingSection(int count) {
    return 'MENDATANG ($count)';
  }

  @override
  String get alarmNotifPermTitle => 'Izin notifikasi diperlukan';

  @override
  String get alarmExactPermTitle => 'Izin alarm tepat waktu diperlukan';

  @override
  String get alarmNotifPermSubtitle =>
      'Izinkan notifikasi agar pengingat tugas dapat berbunyi.';

  @override
  String get alarmExactPermSubtitle =>
      'Izinkan alarm tepat waktu agar pengingat berbunyi tepat waktu.';

  @override
  String get alarmAllowAction => 'Izinkan';

  @override
  String get alarmOpenSettingsAction => 'Buka pengaturan';

  @override
  String get appIconTitle => 'Icon Aplikasi';

  @override
  String get appIconIntro =>
      'Pilih icon aplikasi favoritmu. Perubahan akan diterapkan ke layar utama setelah launcher memperbarui icon.';

  @override
  String appIconChanged(String label) {
    return 'Icon aplikasi diganti ke \"$label\". Launcher mungkin butuh beberapa detik untuk memperbarui.';
  }

  @override
  String get appIconChangeFailed => 'Gagal mengganti icon aplikasi.';

  @override
  String get themeTitle => 'Tema';

  @override
  String get themePreviewSection => 'PRATINJAU';

  @override
  String get themeCustomizeColorsCustomized =>
      'Kustomisasi warna (Dikustomisasi)';

  @override
  String get themeCustomizeColors => 'Kustomisasi warna';

  @override
  String get themeAppearanceModeSection => 'MODE TAMPILAN';

  @override
  String get themeModeSystem => 'Sistem';

  @override
  String get themeModeLight => 'Terang';

  @override
  String get themeModeDark => 'Gelap';

  @override
  String themeShapesSection(int count) {
    return '$count BENTUK TEMA';
  }

  @override
  String get themeTapToPreview => 'Ketuk untuk pratinjau';

  @override
  String get themeMascotSection => 'MASKOT';

  @override
  String get themeDinoMascotTitle => 'Maskot Misa';

  @override
  String get themeDinoMascotSubtitle =>
      'Tampilkan karakter Misa di empty state, timer fokus, indikator dinamis & widget';

  @override
  String themeCustomizerTitle(String name) {
    return 'Kustomisasi $name';
  }

  @override
  String get themeCustomizerReset => 'Reset';

  @override
  String get themeCustomizerLivePreviewSection => 'PRATINJAU LANGSUNG';

  @override
  String get themeCustomizerAccentSection => 'WARNA AKSEN';

  @override
  String get themeCustomizerAccentLabel => 'Warna aksen';

  @override
  String get themeCustomizerCurrentAccent => 'Aksen saat ini';

  @override
  String get themeCustomizerSurfacesSection => 'PERMUKAAN & BORDER';

  @override
  String get themeCustomizerCanvasBg => 'Latar belakang kanvas';

  @override
  String get themeCustomizerCardSurface => 'Permukaan kartu';

  @override
  String get themeCustomizerBorderColor => 'Warna border';

  @override
  String get themeCustomizerThemeDefault => 'Default tema';

  @override
  String get themeCustomizerQuickCanvas => 'Nada kanvas cepat';

  @override
  String get themeCustomizerResetAll => 'Reset warna tema ke default';

  @override
  String get themeCustomizerDefault => 'Default';

  @override
  String get themeCustomizerResetTooltip => 'Reset ke default tema';

  @override
  String get themeCustomizerHexLabel => 'Warna hex';

  @override
  String get themeCustomizerApply => 'Terapkan';

  @override
  String get widgetGalleryTitle => 'Galeri Widget';

  @override
  String get widgetGallerySyncTooltip => 'Sinkronkan semua widget sekarang';

  @override
  String get widgetGallerySynced => 'Semua widget tersinkron';

  @override
  String get widgetGalleryIntro =>
      'Ketuk widget untuk mengatur latar belakang, opasitas, dan tampilan.';

  @override
  String get widgetCategoryAll => 'Semua';

  @override
  String get widgetCategoryProductivity => 'Produktivitas';

  @override
  String get widgetCategoryClockMusic => 'Jam & Musik';

  @override
  String get widgetCategorySummary => 'Ringkasan';

  @override
  String get widgetDefaultListTitle => 'Tugas Saya';

  @override
  String get widgetCustomSyncTooltip => 'Sinkronkan widget sekarang';

  @override
  String get widgetCustomSynced => 'Widget tersinkron';

  @override
  String widgetCustomPinPrompt(String title) {
    return 'Ikuti petunjuk untuk menyematkan $title.';
  }

  @override
  String widgetCustomPinFallback(String title) {
    return 'Tambahkan \"hihuu $title\" dari widget launcher Anda.';
  }

  @override
  String widgetCustomPinButton(String title) {
    return 'Sematkan $title ke layar utama';
  }

  @override
  String get widgetCustomBgSection => 'LATAR BELAKANG';

  @override
  String get widgetCustomBgColor => 'Warna latar belakang';

  @override
  String get widgetCustomBgAuto => 'OTOMATIS';

  @override
  String get widgetCustomHexTooltip => 'Warna hex kustom';

  @override
  String get widgetCustomOpacity => 'Opasitas';

  @override
  String get widgetCustomAppearanceSection => 'TAMPILAN';

  @override
  String get widgetCustomBaseTheme => 'Tema dasar';

  @override
  String get widgetCustomAutoContrast => 'Kontras otomatis aktif';

  @override
  String get widgetCustomAccentColor => 'Warna aksen';

  @override
  String get widgetCustomQuietFocusSection => 'QUIET FOCUS';

  @override
  String get widgetCustomCategory => 'Kategori';

  @override
  String get widgetCustomAllCategories => 'Semua Kategori';

  @override
  String get widgetCustomCountdownTrigger => 'Pemicu hitung mundur';

  @override
  String get widgetCustomCountdownFormat => 'Format hitung mundur';

  @override
  String get widgetCustomQuietDisplaySection => 'TAMPILAN QUIET';

  @override
  String get widgetCustomAlignment => 'Perataan';

  @override
  String get widgetCustomTypography => 'Tipografi';

  @override
  String get widgetCustomShowCategoryTitle => 'Tampilkan label kategori';

  @override
  String get widgetCustomShowCategorySubtitle =>
      'Tampilkan nama list di samping hitung mundur';

  @override
  String get widgetCustomFocusPinSection => 'FOCUS PIN (ANTREAN OTOMATIS)';

  @override
  String get widgetCustomListToMonitor => 'List yang dipantau';

  @override
  String get widgetCustomPinnedTaskLabel =>
      'Tugas disematkan (merah saat terlambat)';

  @override
  String get widgetCustomPinnedTaskSheet => 'Tugas disematkan';

  @override
  String get widgetCustomNoneSelected => 'Tidak ada';

  @override
  String get widgetCustomTypographySection => 'TIPOGRAFI';

  @override
  String get widgetCustomClockFont => 'Font jam';

  @override
  String get widgetCustomSourceListSection => 'LIST SUMBER';

  @override
  String get widgetCustomSourceListSheet => 'List sumber';

  @override
  String get widgetCustomFollowActiveList => 'Ikuti list aktif';

  @override
  String get widgetCustomDisplaySection => 'TAMPILAN';

  @override
  String get widgetCustomCompactTitle => 'Mode ringkas';

  @override
  String get widgetCustomCompactSubtitle =>
      'Tampilkan lebih banyak tugas di ruang lebih kecil';

  @override
  String get widgetCustomDueDates => 'Tanggal jatuh tempo';

  @override
  String get widgetCustomPriorityRings => 'Cincin prioritas';

  @override
  String get widgetCustomCompletedTasks => 'Tugas selesai';

  @override
  String get widgetCustomSyncIntervalSection => 'INTERVAL SINKRONISASI';

  @override
  String get widgetCustomBgTitle => 'Latar kustom';

  @override
  String get widgetCustomHexColorLabel => 'Warna hex';

  @override
  String get widgetCustomAutoFollowTheme => 'Otomatis (ikuti tema dasar)';

  @override
  String get widgetCustomUrgentBadge => 'MENDESAK';

  @override
  String get widgetCustomHoursBeforeDue => 'Jam sebelum tenggat';

  @override
  String get widgetCustomMinutesBeforeDue => 'Menit sebelum tenggat';

  @override
  String get widgetCustomUnitMin => 'mnt';

  @override
  String get widgetCustomUnitHr => 'jam';

  @override
  String get navHome => 'Beranda';

  @override
  String get navHabits => 'Habits';

  @override
  String get navbarSettingsTitle => 'Navigasi Bawah';

  @override
  String get navbarSettingsSubtitle => 'Urutkan tab dan atur Fokus opsional';

  @override
  String get navbarResetDefault => 'Reset';

  @override
  String get navbarPreviewSection => 'PRATINJAU';

  @override
  String get navbarShowFocusTitle => 'Tampilkan Fokus di navbar';

  @override
  String get navbarShowFocusSubtitle =>
      'Saat disembunyikan, Fokus tetap bisa dibuka dari Beranda';

  @override
  String get navbarShowLabelsTitle => 'Tampilkan label di navbar';

  @override
  String get navbarShowLabelsSubtitle =>
      'Tampilkan nama tab di bawah ikon pada navigasi bawah';

  @override
  String get navbarOrderSection => 'URUTAN TAB';

  @override
  String get navbarHomePinnedSubtitle => 'Selalu terkunci di paling kiri';

  @override
  String get navbarReorderHint =>
      'Seret ikon di kanan untuk mengubah urutan tab.';

  @override
  String get dashboardGreetingMorning => 'Selamat Pagi';

  @override
  String get dashboardGreetingAfternoon => 'Selamat Siang';

  @override
  String get dashboardGreetingEvening => 'Selamat Sore';

  @override
  String get dashboardGreetingNight => 'Selamat Malam';

  @override
  String get dashboardToday => 'Hari Ini';

  @override
  String get dashboardPreviousWeek => 'Minggu sebelumnya';

  @override
  String get dashboardNextWeek => 'Minggu berikutnya';

  @override
  String get dashboardFocusTitle => 'Fokus Mendalam';

  @override
  String dashboardFocusSubtitle(int minutes) {
    return 'Siap untuk sesi $minutes menit';
  }

  @override
  String get dashboardFocusRunning => 'Sesi sedang berjalan';

  @override
  String get dashboardFocusPaused => 'Sesi dijeda';

  @override
  String get dashboardFocusPause => 'Jeda';

  @override
  String get dashboardFocusResume => 'Lanjut';

  @override
  String get dashboardStartFocus => 'Mulai Fokus';

  @override
  String get dashboardSeeAll => 'Lihat semua';

  @override
  String get dashboardNoTodos => 'Tidak ada todo untuk hari ini';

  @override
  String dashboardMoreItems(int count) {
    return '+$count lainnya';
  }

  @override
  String get dashboardNoHabits => 'Belum ada habit terjadwal';

  @override
  String get dashboardAddHabit => 'Tambah habit';

  @override
  String get dashboardRecentNotes => 'Catatan Terbaru';

  @override
  String get dashboardNoNotes => 'Belum ada catatan';

  @override
  String get dashboardNotesLocked => 'Catatan terkunci. Ketuk untuk membuka.';

  @override
  String get dashboardUntitledNote => 'Catatan tanpa judul';

  @override
  String get dashboardNewTodoTooltip => 'Todo baru';

  @override
  String get habitsTitle => 'Habits';

  @override
  String get habitsTodayProgressTitle => 'Progres hari ini';

  @override
  String habitsProgressCount(int done, int total) {
    return '$done/$total selesai';
  }

  @override
  String get habitsShowActive => 'Tampilkan habit aktif';

  @override
  String get habitsShowArchived => 'Tampilkan arsip habit';

  @override
  String get habitsArchivedBanner => 'ARSIP HABIT';

  @override
  String get habitsEmptyTitle => 'Belum ada habit';

  @override
  String get habitsEmptySubtitle =>
      'Bangun rutinitas kecil harian dan pantau streak kamu.';

  @override
  String get habitsEmptyArchived => 'Tidak ada habit di arsip';

  @override
  String habitsStreakDays(int days) {
    return '${days}h';
  }

  @override
  String get habitNewTitle => 'Habit Baru';

  @override
  String get habitEditTitle => 'Edit Habit';

  @override
  String get habitTitleLabel => 'Nama habit';

  @override
  String get habitTitleHint => 'cth. Minum air, Baca 20 menit';

  @override
  String get habitDescriptionLabel => 'Deskripsi (opsional)';

  @override
  String get habitDescriptionHint => 'Pengingat atau motivasi singkat';

  @override
  String get habitIconLabel => 'IKON';

  @override
  String get habitColorLabel => 'WARNA';

  @override
  String get habitFrequencyLabel => 'FREKUENSI';

  @override
  String get habitFrequencyDaily => 'Setiap hari';

  @override
  String get habitFrequencySpecificDays => 'Hari tertentu';

  @override
  String get habitTargetCountLabel => 'Target harian';

  @override
  String get habitTargetCountHint => 'Jumlah check-in per hari';

  @override
  String get habitArchive => 'Arsipkan habit';

  @override
  String get habitUnarchive => 'Aktifkan kembali';

  @override
  String get habitDeleteConfirmTitle => 'Hapus habit?';

  @override
  String habitDeleteConfirmMessage(String title) {
    return 'Ini akan menghapus \"$title\" beserta riwayatnya.';
  }

  @override
  String get notesFilterLocked => 'Terkunci';

  @override
  String get notesLockNote => 'Kunci catatan';

  @override
  String get notesUnlockNote => 'Buka kunci catatan';

  @override
  String get noteEditorBodyHint => 'Tulis catatan...';

  @override
  String noteEditorChecklistHeader(int done, int total) {
    return 'CHECKLIST  $done/$total';
  }

  @override
  String get noteEditorExistingTags => 'YANG ADA';

  @override
  String get noteEditorTrashBanner =>
      'Catatan ini ada di Sampah. Pulihkan untuk mengedit.';

  @override
  String get backupRestoreTitle => 'Backup & Pulihkan';

  @override
  String get backupRestoreSubtitle => 'Backup cloud, export & import file JSON';

  @override
  String get backupSaveSuccess => 'File backup berhasil disimpan.';

  @override
  String backupSaveFailed(String error) {
    return 'Gagal menyimpan file backup: $error';
  }

  @override
  String backupReadFailed(String error) {
    return 'Gagal membaca file backup: $error';
  }

  @override
  String get backupSignInAgain => 'Login Ulang';

  @override
  String get backupExportSection => 'Export';

  @override
  String get backupExportFileTitle => 'Export ke File (.json)';

  @override
  String get backupExportFileSubtitle =>
      'Simpan salinan backup ke penyimpanan perangkat';

  @override
  String get backupImportSection => 'Import';

  @override
  String get backupImportFileTitle => 'Import dari File (.json)';

  @override
  String get backupImportFileSubtitle =>
      'Pilih file backup dari penyimpanan perangkat';

  @override
  String get authContinueLocal => 'Mulai tanpa akun';

  @override
  String get authContinueLocalBadge => 'Hanya lokal';

  @override
  String get settingsLocalModeBadge => 'Mode Lokal (Offline)';

  @override
  String get settingsConnectGoogle => 'Hubungkan Google';

  @override
  String get backupAutoDailyTitle => 'Auto-backup harian';

  @override
  String get backupAutoDailySubtitle =>
      'Unggah snapshot terenkripsi sekali sehari saat online';

  @override
  String get backupHistoryTitle => 'RIWAYAT SNAPSHOT';

  @override
  String backupHistoryItemMeta(int notes, int habits, String size) {
    return '$notes catatan · $habits habit · $size';
  }

  @override
  String get habitFrequencyWeeklyTarget => 'Target mingguan';

  @override
  String get habitWeeklyTargetLabel => 'Hari per minggu';

  @override
  String get habitReminderLabel => 'Pengingat';

  @override
  String get habitReminderNone => 'Tidak ada pengingat';

  @override
  String get habitReminderSet => 'Atur jam';

  @override
  String habitBestStreakLabel(int days) {
    return 'Terbaik: ${days}h';
  }

  @override
  String get habitSkipToday => 'Lewati / Freeze hari ini';

  @override
  String get habitUnskipToday => 'Batal lewati hari ini';

  @override
  String get habitSkippedBadge => 'Dilewati';

  @override
  String get focusAutoStartBreakTitle => 'Mulai istirahat otomatis';

  @override
  String get focusAutoStartBreakSubtitle =>
      'Otomatis mulai istirahat setelah sesi fokus selesai';

  @override
  String get focusCompleteLinkedTask => 'Selesaikan task tertaut';

  @override
  String get focusTaskCompletedToast => 'Task tertaut selesai!';

  @override
  String get dashboardNoEvents => 'Tidak ada jadwal di hari ini';

  @override
  String get dashboardConnectCalendar => 'Hubungkan Kalender';

  @override
  String get dashboardSpeedDialHabit => 'Habit baru';

  @override
  String get dashboardSpeedDialNote => 'Catatan baru';

  @override
  String get dashboardSpeedDialEvent => 'Acara baru';

  @override
  String get calendarViewMonth => 'Bulan';

  @override
  String get calendarViewWeek => 'Minggu';

  @override
  String get calendarAgendaList => 'Daftar agenda';

  @override
  String get calendarAgendaTimeline => 'Timeline per jam';

  @override
  String get calendarPermissionNeededForEvent =>
      'Berikan akses Kalender terlebih dahulu untuk membuat acara.';

  @override
  String habitsSelectedDayProgressTitle(String date) {
    return 'Progres $date';
  }

  @override
  String get habitsBackToToday => 'Hari ini';

  @override
  String get homeQuickChipToday => 'hari ini';

  @override
  String get homeQuickChipTomorrow => 'besok';

  @override
  String get homeQuickChipTag => '#kerja';

  @override
  String get onboardingSlide4Title => 'Fokus, Sinkron & Offline';

  @override
  String get onboardingSlide4Desc =>
      'Tetap fokus dengan Pomodoro & Focus Shield, pakai offline di Mode Lokal, dan sinkronkan datamu lintas perangkat.';

  @override
  String get onboardingSlide2NewTitle => 'Kebiasaan & Streak';

  @override
  String get onboardingSlide2NewDesc =>
      'Bangun rutinitas dengan target mingguan, pengingat lembut, dan streak freeze agar konsistensi tetap terjaga.';

  @override
  String get onboardingSlide3NewTitle => 'Catatan & Jurnal';

  @override
  String get onboardingSlide3NewDesc =>
      'Tulis catatan Markdown dengan [[wikilink]] dan kunci PIN, atau refleksi harian lewat template jurnal dan pelacak mood.';

  @override
  String get onboardingLanguageTitle => 'Pilih bahasamu';

  @override
  String get onboardingLanguageSubtitle =>
      'Biar obrolan kita makin nyaman sejak awal. Tenang saja, kamu selalu bisa menggantinya nanti di Pengaturan.';

  @override
  String get onboardingIntroTitle => 'Hai, aku Misa!';

  @override
  String get onboardingIntroDesc =>
      'Teman dinomu, lengkapnya Misaurus. Eh, apa itu di tanganmu? hihuu...';

  @override
  String get authDeckTodo => 'Todo';

  @override
  String get authDeckCalendar => 'Kalender';

  @override
  String get authDeckHabits => 'Kebiasaan';

  @override
  String get authDeckNotes => 'Catatan';

  @override
  String get authDeckJournal => 'Jurnal';

  @override
  String get authDeckEvent1 => 'Diskusi desain produk';

  @override
  String get authDeckEvent2 => 'Sesi fokus mendalam';

  @override
  String get authDeckEvent3 => 'Jalan sore';

  @override
  String get authDeckHabit1 => 'Baca 20 halaman';

  @override
  String get authDeckHabit2 => 'Peregangan pagi';

  @override
  String get authDeckNoteTitle => 'Rencana mingguan';

  @override
  String get authDeckNoteLine1 => 'Finalisasi daftar rilis';

  @override
  String get authDeckNoteTag => '[[Rilis]]';

  @override
  String get authDeckJournalTitle => 'Refleksi harian';

  @override
  String get authDeckJournalBody =>
      'Hari ini fokus terasa tenang. Kebiasaan kecil pelan-pelan terasa besar.';

  @override
  String get authDeckJournalMood => 'Tenang';

  @override
  String get settingsGeneralSection => 'UMUM & PENGINGAT';

  @override
  String get settingsSecuritySection => 'KEAMANAN & PRIVASI';

  @override
  String get settingsAboutSection => 'TENTANG & BANTUAN';

  @override
  String get settingsSyncOverviewSection => 'SINKRONISASI & LAYANAN';

  @override
  String get settingsAppVersionTitle => 'Versi';

  @override
  String get settingsSyncIntervalShort => 'Interval';

  @override
  String get settingsListsShort => 'Daftar';

  @override
  String get settingsCalendarsShort => 'Kalender';

  @override
  String settingsMinutesShort(int minutes) {
    return '$minutes mnt';
  }

  @override
  String get settingsFontTitle => 'Font';

  @override
  String get settingsFontPickerTitle => 'Pilih font';

  @override
  String get settingsFontPreviewLabel => 'PRATINJAU';

  @override
  String get settingsFontPreviewHeading => 'Atur harimu dengan tenang';

  @override
  String get settingsFontPreviewBody =>
      'Selesaikan tinjauan sprint, belanja kebutuhan, dan baca 20 halaman malam ini.';

  @override
  String get settingsFontApply => 'Terapkan font';

  @override
  String get settingsFontSystemName => 'Default Sistem';

  @override
  String get settingsFontCategorySystem => 'Sistem';

  @override
  String get settingsFontCategorySans => 'Sans Serif';

  @override
  String get settingsFontCategoryRounded => 'Bulat';

  @override
  String get settingsFontCategoryGeometric => 'Geometris';

  @override
  String get settingsFontCategorySerif => 'Serif';

  @override
  String get settingsFontCategoryMono => 'Monospace';

  @override
  String get habitTimeOfDayLabel => 'WAKTU PELAKSANAAN';

  @override
  String get habitTimeOfDayMorning => 'Pagi';

  @override
  String get habitTimeOfDayAfternoon => 'Siang';

  @override
  String get habitTimeOfDayEvening => 'Sore';

  @override
  String get habitTimeOfDayNight => 'Malam';

  @override
  String get habitTimeOfDayAnytime => 'Kapan saja';

  @override
  String habitsStreakWeeks(int weeks) {
    return '${weeks}m';
  }

  @override
  String habitBestStreakWeeksLabel(int weeks) {
    return 'Terbaik: ${weeks}m';
  }

  @override
  String habitsRestDaySectionTitle(int count) {
    return 'Hari istirahat ($count)';
  }

  @override
  String get habitsRestDayBadge => 'Hari istirahat';

  @override
  String get habitsReorderTooltip => 'Urutkan habit';

  @override
  String get habitsReorderDone => 'Selesai';

  @override
  String get habitsReorderBanner =>
      'Geser pegangan untuk mengubah urutan habit';

  @override
  String get habitsSwipeCompleteLabel => 'Selesai';

  @override
  String get habitsSwipeIncrementLabel => '+1';

  @override
  String get habitsSwipeSkipLabel => 'Lewati';

  @override
  String get habitsSwipeUnskipLabel => 'Batal lewati';

  @override
  String get habitsUndoAction => 'Urungkan';

  @override
  String habitsCompletedSnackbar(String title) {
    return '\"$title\" selesai';
  }

  @override
  String habitsIncrementedSnackbar(String title, int count, int target) {
    return '\"$title\" ($count/$target)';
  }

  @override
  String habitsSkippedSnackbar(String title) {
    return '\"$title\" dilewati';
  }

  @override
  String habitsUnskippedSnackbar(String title) {
    return 'Lewati untuk \"$title\" dibatalkan';
  }

  @override
  String get habitsDecrementTooltip => 'Kurangi hitungan';

  @override
  String habitsSummary7d(int percent) {
    return '7h: $percent%';
  }

  @override
  String habitsSummary30d(int percent) {
    return '30h: $percent%';
  }

  @override
  String get habitDetailCurrentStreak => 'Streak saat ini';

  @override
  String get habitDetailBestStreak => 'Streak terbaik';

  @override
  String get habitDetailRate30d => 'Konsistensi 30h';

  @override
  String get habitDetailTotalDone => 'Total selesai';

  @override
  String habitDetailTotalUnits(int units) {
    return '$units total';
  }

  @override
  String get habitDetailConsistencyTitle => 'Konsistensi';

  @override
  String get habitDetailRate7dLabel => '7 hari terakhir';

  @override
  String get habitDetailRate30dLabel => '30 hari terakhir';

  @override
  String get habitDetailRateAllLabel => 'Keseluruhan';

  @override
  String get habitDetailHeatmapTitle => 'Heatmap aktivitas';

  @override
  String get habitDetailHeatmapLegendLess => 'Kurang';

  @override
  String get habitDetailHeatmapLegendMore => 'Penuh';

  @override
  String get habitDetailMonthlyLogTitle => 'Log bulanan';

  @override
  String get habitDetailWeekdayPatternTitle => 'Pola hari';

  @override
  String get habitDetailWeekdayPatternHint =>
      'Tingkat selesai per hari (90 hari terakhir)';

  @override
  String get habitDetailNotesTitle => 'Catatan check-in';

  @override
  String get habitDetailNotesEmpty =>
      'Belum ada catatan. Ketuk tanggal di atas untuk menulis refleksi.';

  @override
  String get habitDetailDayStatusDone => 'Selesai';

  @override
  String habitDetailDayStatusPartial(int count, int target) {
    return 'Sebagian ($count/$target)';
  }

  @override
  String get habitDetailDayStatusSkipped => 'Dilewati';

  @override
  String get habitDetailDayStatusMissed => 'Belum selesai';

  @override
  String get habitDetailNoteLabel => 'Catatan refleksi';

  @override
  String get habitDetailNoteHint => 'Bagaimana progresmu hari ini?';

  @override
  String get habitDetailMarkDone => 'Tandai selesai';

  @override
  String get habitDetailMarkUndone => 'Reset';

  @override
  String get habitDetailSkipDay => 'Lewati / Freeze';

  @override
  String get habitDetailUnskipDay => 'Batal lewati';

  @override
  String get habitDetailFrequencyDailyShort => 'Harian';

  @override
  String habitDetailFrequencyWeeklyShort(int count) {
    return '${count}x / minggu';
  }

  @override
  String habitDetailFrequencySpecificShort(int count) {
    return '${count}h / minggu';
  }

  @override
  String get habitDetailFutureDayHint =>
      'Tanggal mendatang — bisa dicatat saat harinya tiba.';

  @override
  String get habitTemplatesLabel => 'Template cepat';

  @override
  String get habitTypeBuild => 'Bangun habit';

  @override
  String get habitTypeQuit => 'Hentikan habit buruk';

  @override
  String get habitQuitBadge => 'Berhenti';

  @override
  String get habitCategoryLabel => 'Kategori';

  @override
  String get habitCategoryCustomLabel => 'Kategori kustom (opsional)';

  @override
  String get habitCategoryHint => 'mis. Kesehatan, Belajar, Kerja';

  @override
  String get habitsCategoryAll => 'Semua';

  @override
  String get habitTargetFieldLabel => 'Target';

  @override
  String get habitUnitLabel => 'Satuan';

  @override
  String get habitUnitHint => 'ml, min, hal';

  @override
  String get habitStepLabel => 'Tambah (+)';

  @override
  String get habitFocusTimerLabel => 'Hubungkan Focus Timer';

  @override
  String get habitFocusTimerOff => 'Mati';

  @override
  String habitStartFocusTooltip(int minutes) {
    return 'Mulai sesi fokus ${minutes}m';
  }

  @override
  String get habitMilestoneTitle => 'Milestone tercapai!';

  @override
  String habitMilestoneBody(String title, String streak) {
    return 'Konsistensi luar biasa untuk \"$title\" — kamu mencapai $streak!';
  }

  @override
  String get habitMilestoneButton => 'Lanjutkan';

  @override
  String get calendarHabitsLayerTitle => 'HABITS';

  @override
  String get calendarHabitsShow => 'Tampilkan';

  @override
  String get calendarHabitsHide => 'Sembunyikan';

  @override
  String get searchFilterHabits => 'Habits';

  @override
  String get searchSectionHabits => 'Habits';

  @override
  String get soundSettingsTitle => 'Suara Notifikasi';

  @override
  String get soundSettingsSubtitle => 'Atur suara untuk Todo, Habit & Journal';

  @override
  String get soundCategorySection => 'SUARA DEFAULT PER KATEGORI';

  @override
  String get soundCategoryTodo => 'Todo';

  @override
  String get soundCategoryTodoSubtitle => 'Alarm & pengingat tugas';

  @override
  String get soundCategoryHabit => 'Habit';

  @override
  String get soundCategoryHabitSubtitle => 'Pengingat habit harian';

  @override
  String get soundCategoryJournal => 'Journal';

  @override
  String get soundCategoryJournalSubtitle => 'Pengingat refleksi harian';

  @override
  String soundPickerTitle(String category) {
    return 'Suara untuk $category';
  }

  @override
  String get soundTestTooltip => 'Kirim notifikasi tes';

  @override
  String soundTestSent(String category) {
    return 'Notifikasi tes dikirim untuk $category';
  }

  @override
  String get soundJournalReminderSection => 'PENGINGAT JOURNAL';

  @override
  String get soundJournalReminderTitle => 'Pengingat journal harian';

  @override
  String get soundJournalReminderSubtitle =>
      'Dapatkan pengingat lembut setiap hari untuk menulis refleksi';

  @override
  String get soundJournalReminderTime => 'Waktu pengingat';

  @override
  String soundImportedSection(int count) {
    return 'SUARA IMPOR ($count)';
  }

  @override
  String get soundImportAction => 'Impor';

  @override
  String get soundImportedEmpty =>
      'Belum ada suara kustom. Impor file MP3, WAV, OGG, M4A, AAC, atau FLAC (maks 10 MB).';

  @override
  String soundImportedFeedback(String name) {
    return '\"$name\" berhasil diimpor';
  }

  @override
  String get soundImportFailed =>
      'Gagal mengimpor file audio. Pastikan ukuran di bawah 10 MB.';

  @override
  String soundLibrarySection(int count) {
    return 'KOLEKSI DEFAULT ($count SUARA)';
  }

  @override
  String get soundCustomTag => 'Kustom';

  @override
  String get soundSystemTag => 'Sistem';

  @override
  String get soundAssignAction => 'Jadikan default';

  @override
  String get soundRenameAction => 'Ubah nama';

  @override
  String get soundRenameTitle => 'Ubah nama suara';

  @override
  String get soundRenameHint => 'Nama suara';

  @override
  String get soundDeleteTitle => 'Hapus suara kustom?';

  @override
  String soundDeleteMessage(String name) {
    return 'Hapus \"$name\"? Kategori yang memakainya akan kembali ke suara bawaan default.';
  }

  @override
  String get soundDeletedFeedback => 'Suara kustom dihapus';

  @override
  String get soundResetTitle => 'Reset suara notifikasi?';

  @override
  String get soundResetMessage =>
      'Kembalikan suara Todo, Habit, dan Journal ke suara bawaan default?';

  @override
  String get soundResetAction => 'Reset';

  @override
  String get soundResetFeedback => 'Suara notifikasi direset ke default';

  @override
  String get soundSetAsDefaultPrompt =>
      'Pilih kategori yang akan menggunakan suara ini sebagai default:';

  @override
  String get soundSetForAll => 'Terapkan ke semua kategori';

  @override
  String soundAssignedFeedback(String name, String category) {
    return '\"$name\" diatur sebagai default untuk $category';
  }

  @override
  String soundAssignedAllFeedback(String name) {
    return '\"$name\" diatur sebagai default untuk Todo, Habit & Journal';
  }

  @override
  String get wrappedTitle => 'Hihuu Wrapped';

  @override
  String get wrappedWeekly => 'Mingguan';

  @override
  String get wrappedMonthly => 'Bulanan';

  @override
  String get wrappedEntryTitle => 'Kilas Balik Hihuu';

  @override
  String get wrappedEntrySubtitle => 'Lihat ringkasan mingguan & bulananmu';

  @override
  String get wrappedWeeklyBannerTitle => 'Kilas Balik Minggumu Siap';

  @override
  String get wrappedWeeklyBannerSubtitle =>
      'Lihat progres, kebiasaan, dan momen fokus terbaikmu minggu ini.';

  @override
  String get wrappedMonthlyBannerTitle => 'Kilas Balik Bulanmu Siap';

  @override
  String get wrappedMonthlyBannerSubtitle =>
      'Rayakan konsistensi dan pencapaian terbesarmu sepanjang bulan ini.';

  @override
  String get wrappedBannerBadgeNew => 'BARU';

  @override
  String get wrappedBannerCta => 'Lihat';

  @override
  String get wrappedSettingsSubtitle =>
      'Ringkasan produktivitas mingguan dan bulanan';

  @override
  String get wrappedViewStory => 'Mode cerita';

  @override
  String get wrappedViewOverview => 'Ringkasan penuh';

  @override
  String get wrappedThisWeek => 'Minggu Ini';

  @override
  String get wrappedThisMonth => 'Bulan Ini';

  @override
  String get wrappedIntroHeadlineWeekly => 'Minggu yang penuh cerita!';

  @override
  String get wrappedIntroHeadlineMonthly => 'Sebulan yang luar biasa!';

  @override
  String wrappedActiveDays(int active, int total) {
    return '$active dari $total hari aktif';
  }

  @override
  String get wrappedTasksAndFocusTitle => 'Tugas & Fokus';

  @override
  String get wrappedTasksCompleted => 'Tugas selesai';

  @override
  String get wrappedFocusTime => 'Waktu fokus';

  @override
  String wrappedFocusSessions(int count) {
    return '$count sesi fokus';
  }

  @override
  String wrappedLongestSession(int minutes) {
    return 'Sesi terpanjang: ${minutes}m';
  }

  @override
  String wrappedVsPrevious(String delta) {
    return '$delta dibanding periode lalu';
  }

  @override
  String get wrappedSameAsPrevious => 'Sama seperti periode lalu';

  @override
  String get wrappedHabitsTitle => 'Perjalanan Habit';

  @override
  String wrappedHabitsCompleted(int done, int total) {
    return '$done dari $total jadwal terpenuhi';
  }

  @override
  String get wrappedTopHabit => 'Habit terbaik';

  @override
  String wrappedBestStreak(int days) {
    return 'Streak terbaik: $days hari';
  }

  @override
  String get wrappedNoHabits => 'Belum ada habit aktif pada periode ini.';

  @override
  String get wrappedRhythmTitle => 'Ritme Aktivitas';

  @override
  String get wrappedMostProductiveDay => 'Hari paling produktif';

  @override
  String get wrappedConsistency => 'Konsistensi';

  @override
  String get wrappedNoActivityYet => 'Belum ada aktivitas tercatat';

  @override
  String get wrappedJournalTitle => 'Journal & Mood';

  @override
  String get wrappedJournalEntries => 'Entri journal';

  @override
  String get wrappedDominantMood => 'Mood dominan';

  @override
  String get wrappedNotesTouched => 'Catatan diperbarui';

  @override
  String get wrappedCalendarEvents => 'Agenda kalender';

  @override
  String get wrappedTopTags => 'Tag teratas';

  @override
  String get wrappedNoJournalMood => 'Belum ada mood tercatat';

  @override
  String get wrappedSummaryTitle => 'Ringkasan Wrapped';

  @override
  String get wrappedCopySummary => 'Salin ringkasan';

  @override
  String get wrappedCopied => 'Ringkasan Hihuu Wrapped disalin';

  @override
  String get wrappedEmptyTitle => 'Belum ada data di periode ini';

  @override
  String get wrappedEmptySubtitle =>
      'Selesaikan tugas, habit, sesi fokus, atau tulis journal untuk membuka kilas balikmu.';

  @override
  String get wrappedArchetypeFocusMaster => 'Master Fokus';

  @override
  String get wrappedArchetypeFocusMasterDesc =>
      'Kamu jago menyelam dalam sesi fokus tanpa gangguan.';

  @override
  String get wrappedArchetypeHabitBuilder => 'Pembangun Habit';

  @override
  String get wrappedArchetypeHabitBuilderDesc =>
      'Konsistensimu menjaga ritme kecil jadi kebiasaan hebat.';

  @override
  String get wrappedArchetypeTaskCrusher => 'Penakluk Tugas';

  @override
  String get wrappedArchetypeTaskCrusherDesc =>
      'Daftar todo-mu terpangkas rapi satu per satu.';

  @override
  String get wrappedArchetypeReflectiveSoul => 'Jiwa Reflektif';

  @override
  String get wrappedArchetypeReflectiveSoulDesc =>
      'Kamu rajin merawat pikiran lewat tulisan journal.';

  @override
  String get wrappedArchetypeAllRounder => 'Si Serba Bisa';

  @override
  String get wrappedArchetypeAllRounderDesc =>
      'Tugas, fokus, habit, dan refleksi jalan seimbang!';

  @override
  String get wrappedArchetypeStarter => 'Langkah Awal';

  @override
  String get wrappedArchetypeStarterDesc =>
      'Setiap perjalanan besar selalu dimulai dari satu langkah kecil.';

  @override
  String get taskStatusTodo => 'To Do';

  @override
  String get taskStatusInProgress => 'Dikerjakan';

  @override
  String get taskStatusBlocked => 'Tertahan';

  @override
  String get taskStatusDone => 'Selesai';

  @override
  String get taskStatusPickerTitle => 'Ubah progres';

  @override
  String get taskStatusChangeTooltip => 'Ubah progres';

  @override
  String get taskEditorStatusSection => 'PROGRES';

  @override
  String get homeFilterAll => 'Semua';

  @override
  String get homeViewListTooltip => 'Tampilan daftar';

  @override
  String get homeViewBoardTooltip => 'Tampilan papan';

  @override
  String get homeBoardDragHint => 'Tahan & geser kartu untuk pindah';

  @override
  String get homeBoardEmptyColumn => 'Belum ada tugas';

  @override
  String get homeBoardDropHere => 'Lepas untuk pindah ke sini';

  @override
  String homeBoardAddInColumn(String status) {
    return 'Tambah tugas di $status';
  }

  @override
  String homeEmptyStatusFilter(String status) {
    return 'Tidak ada tugas di $status';
  }

  @override
  String get trashTitle => 'Tong Sampah';

  @override
  String get trashSettingsSubtitle =>
      'Item terhapus disimpan 30 hari sebelum dihapus permanen';

  @override
  String trashSettingsCount(int count) {
    return '$count item';
  }

  @override
  String get trashSettingsEmpty => 'Kosong';

  @override
  String get trashRetentionBanner =>
      'Item di Tong Sampah otomatis dihapus permanen setelah 30 hari.';

  @override
  String get trashChipAll => 'Semua';

  @override
  String get trashChipNotes => 'Catatan';

  @override
  String get trashChipTodos => 'Todo';

  @override
  String get trashChipHabits => 'Habit';

  @override
  String get trashChipJournals => 'Journal';

  @override
  String trashDaysLeft(int days) {
    return '$days hari lagi';
  }

  @override
  String get trashRestore => 'Pulihkan';

  @override
  String get trashDeleteForever => 'Hapus permanen';

  @override
  String get trashEmptyAction => 'Kosongkan';

  @override
  String get trashEmptyAllTitle => 'Kosongkan Tong Sampah?';

  @override
  String trashEmptyCategoryTitle(String category) {
    return 'Kosongkan $category?';
  }

  @override
  String trashEmptyConfirmMessage(int count) {
    return 'Hapus permanen $count item? Tindakan ini tidak dapat dibatalkan.';
  }

  @override
  String get trashDeleteOneTitle => 'Hapus permanen?';

  @override
  String trashDeleteOneMessage(String title) {
    return 'Hapus permanen \"$title\"? Tindakan ini tidak dapat dibatalkan.';
  }

  @override
  String trashRestoredFeedback(String title) {
    return '\"$title\" dipulihkan';
  }

  @override
  String trashMovedToTrashFeedback(String title) {
    return '\"$title\" dipindahkan ke Tong Sampah (30 hari)';
  }

  @override
  String get trashDeletedForeverFeedback => 'Dihapus permanen';

  @override
  String get trashEmptiedFeedback => 'Tong Sampah dikosongkan';

  @override
  String get trashEmptyStateTitle => 'Tong sampah kosong';

  @override
  String trashEmptyStateCategoryTitle(String category) {
    return 'Tidak ada $category di tong sampah';
  }

  @override
  String get trashEmptyStateSubtitle =>
      'Catatan, todo, habit, dan journal yang dihapus akan disimpan di sini selama 30 hari sebelum dihapus permanen.';

  @override
  String get trashOpenFullTrash => 'Buka Tong Sampah';

  @override
  String get habitMoveToTrashConfirmTitle => 'Pindahkan habit ke Tong Sampah?';

  @override
  String habitMoveToTrashConfirmMessage(String title) {
    return '\"$title\" akan dipindahkan ke Tong Sampah selama 30 hari. Riwayat streak tetap aman jika dipulihkan.';
  }

  @override
  String get breakGamesSectionTitle => 'Mini-Game Istirahat';

  @override
  String get breakGamesSectionSubtitle =>
      'Permainan ringan untuk menyegarkan pikiran saat istirahat';

  @override
  String get breakGameDinoJumpTitle => 'Dino Jump';

  @override
  String get breakGameDinoJumpSubtitle => 'Tap untuk lompat kaktus & batu';

  @override
  String get breakGameDinoJumpHint => 'Tap di mana saja untuk melompat';

  @override
  String get breakGameWhackMeteorTitle => 'Whack-a-Meteor';

  @override
  String get breakGameWhackMeteorSubtitle =>
      'Tap meteor & bintang emas selama 45 detik';

  @override
  String get breakGameWhackMeteorHint =>
      'Tap meteor sebelum menyentuh Dino. Bintang emas bernilai +3!';

  @override
  String get breakGameScore => 'Skor';

  @override
  String get breakGameBest => 'Terbaik';

  @override
  String get breakGameTapToJump => 'Tap untuk mulai';

  @override
  String get breakGameStart => 'Mulai';

  @override
  String get breakGamePlayAgain => 'Main lagi';

  @override
  String get breakGameGameOver => 'Game Over';

  @override
  String get breakGameRoundDone => 'Waktu Habis!';

  @override
  String get breakGameNewBest => 'Rekor Baru!';

  @override
  String breakGameScoreSummary(int score, int best) {
    return 'Skor $score  •  Terbaik $best';
  }

  @override
  String breakGameBestBadge(int best) {
    return 'Terbaik $best';
  }

  @override
  String get breakGameBreakOverTitle => 'Waktu istirahat selesai!';

  @override
  String get breakGameBreakOverSubtitle =>
      'Pikiran sudah segar. Siap kembali ke sesi fokus?';

  @override
  String get breakGameBackToFocus => 'Kembali Fokus';

  @override
  String get breakGameKeepPlaying => 'Tetap di sini';

  @override
  String get breakGame2048Title => '2048';

  @override
  String get breakGame2048Subtitle =>
      'Puzzle santai • progres tersimpan otomatis';

  @override
  String get breakGame2048Hint =>
      'Geser ke segala arah untuk menggabungkan angka yang sama';

  @override
  String get breakGame2048WonTitle => 'Kamu mencapai 2048!';

  @override
  String get breakGameUndo => 'Urungkan';

  @override
  String get breakGameNewGame => 'Game Baru';

  @override
  String get coachFocusTitle => 'Focus Coach';

  @override
  String get coachHabitsTitle => 'Habit Coach';

  @override
  String get coachOfflineBadge => 'Lokal';

  @override
  String get coachSlotMorning => 'Pagi (05–11)';

  @override
  String get coachSlotAfternoon => 'Siang (12–16)';

  @override
  String get coachSlotEvening => 'Sore (17–20)';

  @override
  String get coachSlotNight => 'Malam (21–04)';

  @override
  String get coachSlotShortMorning => 'Pagi';

  @override
  String get coachSlotShortAfternoon => 'Siang';

  @override
  String get coachSlotShortEvening => 'Sore';

  @override
  String get coachSlotShortNight => 'Malam';

  @override
  String coachFocusEmptyHint(int count) {
    return 'Selesaikan minimal $count sesi fokus untuk melihat jam terbaik dan saran durasi adaptif.';
  }

  @override
  String coachFocusPeakLabel(String slot) {
    return 'Jam terbaik: $slot';
  }

  @override
  String coachFocusPeakSummary(int minutes, int sessions) {
    return '$minutes mnt dari $sessions sesi';
  }

  @override
  String coachFocusTrendUp(int percent) {
    return 'Naik $percent% dibanding minggu lalu';
  }

  @override
  String coachFocusTrendDown(int percent) {
    return 'Turun $percent% dibanding minggu lalu';
  }

  @override
  String get coachFocusTrendSteady => 'Stabil dibanding minggu lalu';

  @override
  String coachFocusTrendFirstWeek(int minutes) {
    return '$minutes mnt dalam 7 hari terakhir';
  }

  @override
  String coachFocusAdviceShorter(int minutes) {
    return 'Ritme fokus sempat turun. Coba blok lebih ringan $minutes menit untuk membangun ulang alur.';
  }

  @override
  String coachFocusAdviceLonger(int minutes) {
    return 'Konsistensimu kuat! Coba tingkatkan ke blok fokus $minutes menit.';
  }

  @override
  String coachFocusAdviceKeep(int minutes) {
    return 'Ritme fokus $minutes menitmu sudah seimbang. Pertahankan!';
  }

  @override
  String coachFocusApplyMinutes(int minutes) {
    return 'Pakai ${minutes}m';
  }

  @override
  String coachFocusAppliedSnackbar(int minutes) {
    return 'Durasi fokus diubah ke $minutes menit.';
  }

  @override
  String coachHabitStreakAtRiskTitle(int streak) {
    return 'Jaga streak $streak harimu';
  }

  @override
  String coachHabitStreakAtRiskBody(String title) {
    return '\"$title\" belum dicentang hari ini.';
  }

  @override
  String get coachHabitWeeklyRiskTitle => 'Target mingguan rawan terlewat';

  @override
  String coachHabitWeeklyRiskBody(
      String title, int completed, int target, int days) {
    return '\"$title\" baru $completed/$target minggu ini, tersisa $days hari.';
  }

  @override
  String get coachHabitDropTitle => 'Konsistensi menurun';

  @override
  String coachHabitDropBody(String title, int prev, int recent) {
    return '\"$title\" turun dari $prev% ke $recent% dalam 14 hari terakhir.';
  }

  @override
  String get coachHabitSlotShiftTitle => 'Waktu yang lebih cocok ditemukan';

  @override
  String coachHabitSlotShiftBody(String title, String slot, int count) {
    return 'Kamu paling sering menyelesaikan \"$title\" di waktu $slot ($count check-in).';
  }

  @override
  String get coachHabitActionCheckIn => 'Check-in';

  @override
  String get coachHabitActionStartFocus => 'Fokus';

  @override
  String coachHabitActionMoveSlot(String slot) {
    return 'Pindah ke $slot';
  }

  @override
  String coachHabitSlotMovedSnackbar(String title, String slot) {
    return '\"$title\" dipindah ke waktu $slot.';
  }

  @override
  String get dashboardActivitiesTitle => 'Kegiatan';

  @override
  String get dashboardWritingsTitle => 'Tulisan';

  @override
  String get dashboardFilterAll => 'Semua';

  @override
  String get dashboardFilterEvents => 'Acara';

  @override
  String get dashboardFilterJournal => 'Journal';

  @override
  String get dashboardNoActivities => 'Tidak ada kegiatan untuk hari ini';

  @override
  String get dashboardNoActivitiesHint =>
      'Ketuk tombol + di bawah untuk menambah acara, todo, atau habit.';

  @override
  String get dashboardNoWritings => 'Belum ada catatan atau journal';

  @override
  String get dashboardNoWritingsHint =>
      'Ketuk tombol + di bawah untuk mulai menulis.';

  @override
  String get dashboardJournalLocked => 'Journal terkunci';

  @override
  String get dashboardNoJournalForDate => 'Belum ada journal tanggal ini';

  @override
  String get dashboardWriteJournal => 'Tulis';

  @override
  String get hapticSettingsTitle => 'Umpan Balik Haptik';

  @override
  String get hapticSettingsSubtitle => 'Getaran sentuhan dan pola taktil';

  @override
  String get hapticStatusOff => 'Mati';

  @override
  String hapticStatusOn(String intensity) {
    return 'Aktif · $intensity';
  }

  @override
  String get hapticMasterToggleTitle => 'Aktifkan Umpan Balik Haptik';

  @override
  String get hapticMasterToggleSubtitle =>
      'Berikan getaran halus saat mengetuk, menyelesaikan tugas, dan peringatan';

  @override
  String get hapticIntensitySection => 'Kekuatan Getaran';

  @override
  String get hapticIntensityLight => 'Ringan';

  @override
  String get hapticIntensityMedium => 'Sedang';

  @override
  String get hapticIntensityHeavy => 'Kuat';

  @override
  String get hapticIntensityHint =>
      'Menyesuaikan kekuatan getaran di semua kategori. Ketuk untuk mencoba.';

  @override
  String get hapticCategoriesSection => 'Getaran per Interaksi';

  @override
  String get hapticCategoriesHint =>
      'Pilih pola getaran yang berbeda untuk setiap jenis aksi.';

  @override
  String get hapticCategoryNavigation => 'Navigasi';

  @override
  String get hapticCategoryNavigationDesc =>
      'Berpindah tab, tanggal, dan panel';

  @override
  String get hapticCategorySelection => 'Pilihan & Toggle';

  @override
  String get hapticCategorySelectionDesc =>
      'Chip, pemilih, kunci, dan opsi editor';

  @override
  String get hapticCategoryCompletion => 'Penyelesaian';

  @override
  String get hapticCategoryCompletionDesc =>
      'Menyelesaikan todo, habit, dan sesi fokus';

  @override
  String get hapticCategoryAction => 'Aksi & Geser';

  @override
  String get hapticCategoryActionDesc =>
      'Membuat item, mengurutkan ulang, dan aksi cepat';

  @override
  String get hapticCategoryWarning => 'Peringatan & Error';

  @override
  String get hapticCategoryWarningDesc =>
      'PIN salah, aksi gagal, dan peringatan penting';

  @override
  String get hapticCategoryGame => 'Mini-Game';

  @override
  String get hapticCategoryGameDesc =>
      'Umpan balik Dino Jump, 2048, dan Whack Meteor';

  @override
  String hapticPatternPickerTitle(String category) {
    return 'Pilih pola untuk $category';
  }

  @override
  String get hapticPatternNone => 'Tanpa Getar';

  @override
  String get hapticPatternNoneDesc => 'Tidak ada getaran untuk interaksi ini';

  @override
  String get hapticPatternSwipe => 'Swipe Halus';

  @override
  String get hapticPatternSwipeDesc =>
      'Suara whoosh halus dengan sapuan getar ringan';

  @override
  String get hapticPatternSelectionClick => 'Klik Seleksi';

  @override
  String get hapticPatternSelectionClickDesc =>
      'Ketukan super ringan dan tajam';

  @override
  String get hapticPatternLightImpact => 'Ketukan Ringan';

  @override
  String get hapticPatternLightImpactDesc => 'Getaran lembut dan halus';

  @override
  String get hapticPatternMediumImpact => 'Denyut Sedang';

  @override
  String get hapticPatternMediumImpactDesc => 'Ketukan taktil yang seimbang';

  @override
  String get hapticPatternHeavyImpact => 'Hentakan Kuat';

  @override
  String get hapticPatternHeavyImpactDesc => 'Getaran tegas dan solid';

  @override
  String get hapticPatternVibrate => 'Getar Klasik';

  @override
  String get hapticPatternVibrateDesc => 'Getaran standar singkat';

  @override
  String get hapticPatternDoubleTap => 'Ketuk Ganda';

  @override
  String get hapticPatternDoubleTapDesc => 'Dua ketukan lembut berurutan';

  @override
  String get hapticPatternSuccess => 'Denyut Sukses';

  @override
  String get hapticPatternSuccessDesc =>
      'Ketukan ringan lalu sedang yang memuaskan';

  @override
  String get hapticPatternWarning => 'Peringatan Ganda';

  @override
  String get hapticPatternWarningDesc => 'Dua ketukan tegas penanda perhatian';

  @override
  String get hapticPatternError => 'Getar Error';

  @override
  String get hapticPatternErrorDesc =>
      'Tiga denyut menurun sebagai tanda error';

  @override
  String get hapticResetDefaults => 'Kembalikan Default';

  @override
  String get hapticResetFeedback => 'Pengaturan haptik dikembalikan ke default';

  @override
  String get hapticPreviewTooltip => 'Uji pola';

  @override
  String get hapticVibrationToggleTitle => 'Getaran';

  @override
  String get hapticVibrationToggleSubtitle =>
      'Umpan balik getar native di setiap interaksi';

  @override
  String get hapticSoundToggleTitle => 'Efek Suara';

  @override
  String get hapticSoundToggleSubtitle =>
      'Suara klik, pop, dan chime halus sebagai umpan balik';

  @override
  String get dateYesterday => 'Kemarin';

  @override
  String taskTileCompletedOn(String when) {
    return 'Selesai $when';
  }

  @override
  String get todoFilterTooltip => 'Filter & urutkan';

  @override
  String get todoFilterTitle => 'Filter Tugas';

  @override
  String get todoFilterReset => 'Reset';

  @override
  String get todoFilterApply => 'Terapkan';

  @override
  String get todoFilterShowDatesTitle => 'Tampilkan tanggal di tugas';

  @override
  String get todoFilterShowDatesSubtitle =>
      'Munculkan tanggal tenggat dan tanggal selesai';

  @override
  String get todoFilterDateBasisSection => 'Berdasarkan tanggal';

  @override
  String get todoFilterDateBasisAny => 'Otomatis';

  @override
  String get todoFilterDateBasisDue => 'Tenggat';

  @override
  String get todoFilterDateBasisCompleted => 'Tanggal selesai';

  @override
  String get todoFilterDateSection => 'Tanggal';

  @override
  String get todoFilterDateAll => 'Semua tanggal';

  @override
  String get todoFilterDateLast7Days => '7 hari terakhir';

  @override
  String get todoFilterDateThisMonth => 'Bulan ini';

  @override
  String get todoFilterDateOverdue => 'Terlambat';

  @override
  String get todoFilterDateNoDate => 'Tanpa tanggal';

  @override
  String get todoFilterDatePick => 'Pilih tanggal';

  @override
  String get todoFilterDateRange => 'Rentang tanggal';

  @override
  String get todoFilterStatusSection => 'Status';

  @override
  String get todoFilterPrioritySection => 'Prioritas';

  @override
  String get todoFilterAttributesSection => 'Lainnya';

  @override
  String get todoFilterRecurring => 'Berulang';

  @override
  String get todoFilterHasSubtasks => 'Punya subtask';

  @override
  String get todoFilterSortSection => 'Urutkan';

  @override
  String get todoFilterSortDefault => 'Default';

  @override
  String get todoFilterSortDueSoonest => 'Tenggat terdekat';

  @override
  String get todoFilterSortPriority => 'Prioritas tertinggi';

  @override
  String get todoFilterSortCompletedNewest => 'Selesai terbaru';

  @override
  String get todoFilterSortCompletedOldest => 'Selesai terlama';

  @override
  String get todoFilterSortTitleAZ => 'Judul A–Z';

  @override
  String get todoFilterEmptyTitle => 'Tidak ada tugas yang cocok';

  @override
  String get todoFilterEmptySubtitle =>
      'Coba ubah atau reset filter yang aktif.';
}
