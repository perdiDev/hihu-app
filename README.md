# hihuu (Flutter + Custom Android Home Screen Widgets)

Aplikasi produktivitas **all-in-one** berbasis **Flutter** dengan integrasi **Google Tasks API v1**, **Google Calendar API**, **Notes**, **Pomodoro Focus Timer**, **Alarm**, dan **Custom Android Home Screen Widgets**.

## Fitur Utama

- **Integrasi Google Tasks & Calendar (OAuth2)**:
  - Login dengan akun Google & sinkronisasi dua arah untuk Task Lists, Tasks, Subtasks, dan Calendar Events.
  - Background sync otomatis menggunakan `workmanager` (15 / 30 / 60 menit) dan tombol refresh langsung di widget.
  - **Sync Status Indicator** live (`Syncing...`, `Offline`, `Synced HH:mm`, `Local`).
- **Manajemen Todo Lengkap**:
  - Checklist task, quick add, edit detail, swipe-to-delete + Undo, reorder drag & drop.
  - Multiple task lists, due date (*Today*, *Tomorrow*, *Overdue*), subtasks, prioritas `[P1..P3]`, recurring tasks, dan alarm pengingat.
  - Cross-list `#tags` dan **bidirectional links** (`[[task:id|title]]` / `[[note:id|title]]`) melalui `LinkAndTagUtils`.
- **Pomodoro Focus Timer & Statistik Streak**:
  - Timer *Focus*, *Short Break*, dan *Long Break* dengan tautan langsung ke task aktif.
  - Siklus 4 pomodoro, durasi yang dapat diatur, dan penyimpanan riwayat di SQLite (`focus_sessions`).
  - Statistik **Streak Saat Ini**, **Streak Terbaik**, **Fokus Hari Ini**, **Selesai Hari Ini**, serta grafik batang 7 hari terakhir.
- **Notes & Keamanan**:
  - Catatan lokal-first (SQLite) dengan **checklist**, **tags**, warna kartu, pin, archive, trash, dan export ke Google Docs.
  - **PIN Lock** untuk melindungi Notes pribadi (`NoteLockService` & `NoteLockDialog`).
- **Custom Android Home Screen Widgets**:
  - Native `AppWidgetProvider` + `RemoteViewsService` (scrollable list).
  - Checklist interaktif langsung dari home screen tanpa membuka aplikasi.
  - Tombol **Quick Add (+)**, **Refresh**, dan **Customize Widget** langsung di header widget.
  - Live Preview tema, transparansi, warna aksen, compact mode, filter list, dan maskot (*Neko / Bloom*).
  - Mendukung deep-link untuk **Tasks**, **Calendar Agenda**, **Notes**, dan **Quick Capture**.
- **Kustomisasi & Utilitas**:
  - **Theme Customizer** (preset tema, mode terang/gelap/sistem, warna kustom).
  - **App Icon Customizer** (9 variasi ikon dino).
  - **Onboarding** 3 slide panduan fitur.
  - **Local JSON Backup & Restore** di menu Setting (*Export / Import*).

## Struktur Proyek (Ringkas)

```text
lib/
├── main.dart                          # Bootstrap, WorkManager, deep-link widget, MultiProvider
├── models/                            # Task, List, Calendar, Note, FocusSession, Theme, WidgetConfig
├── providers/                         # Tasks, Calendar, Notes, Focus, Theme controllers
├── services/                          # Google Auth/Tasks/Calendar/Docs, AppDatabase (SQLite v4),
│                                      # BackupService, NoteLockService, TaskAlarmService, WidgetBridge
├── utils/                             # LinkAndTagUtils (cross-list #tags & bidirectional links)
├── screens/                           # Auth, Onboarding, MainShell, Home, Calendar, Widget,
│                                      # Notes, Focus & Statistik, Settings, Theme, AppIcon, Alarm
└── widgets/                           # TaskTile, SyncStatusBadge, NoteLockDialog, Theme/Widget previews
```

## Setup Google Cloud OAuth2

1. Buka [Google Cloud Console](https://console.cloud.google.com/) dan buat project baru.
2. Aktifkan **Google Tasks API** dan **Google Calendar API** di *APIs & Services → Library*.
3. Konfigurasi **OAuth consent screen** (External / Testing) dan tambahkan akun Google Anda di *Test users*.
4. Dapatkan SHA-1 debug keystore:
   ```bash
   keytool -list -v -keystore ~/.android/debug.keystore -alias androiddebugkey -storepass android -keypass android
   ```
5. Buat **OAuth client ID** bertipe **Android** (`com.perdidev.hihuu` + SHA-1) dan bertipe **Web application** (`GOOGLE_SERVER_CLIENT_ID`).

## Cara Menjalankan

```bash
flutter pub get
flutter test
flutter run --dart-define=GOOGLE_SERVER_CLIENT_ID=YOUR_WEB_CLIENT_ID.apps.googleusercontent.com
```

Atau menggunakan file `dart_defines.json`:
```bash
flutter run --dart-define-from-file=dart_defines.json
```
