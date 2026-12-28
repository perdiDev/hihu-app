# hihuu-app (Flutter + Custom Android Home Screen Widgets)

Aplikasi produktivitas **all-in-one** berbasis **Flutter** dengan integrasi **Google Tasks API v1**, **Google Calendar API**, **Notes**, **Pomodoro Focus Timer**, **Alarm**, dan **Custom Android Home Screen Widgets**.

## Fitur Utama

- **Integrasi Google Tasks & Calendar (OAuth2 + Token Broker)**:
  - Login dengan akun Google & sinkronisasi dua arah untuk Task Lists, Tasks, Subtasks, dan Calendar Events.
  - Terintegrasi dengan `hihuu-backend` (Cloudflare Workers + D1) menggunakan `flutter_secure_storage` untuk sesi persisten tanpa popup login ulang saat cold-start.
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
├── services/                          # Google Auth/Tasks/Calendar/Docs, BackendAuthClient,
│                                      # SecureTokenStore, AppDatabase (SQLite), BackupService,
│                                      # NoteLockService, TaskAlarmService, WidgetBridge
├── utils/                             # LinkAndTagUtils (cross-list #tags & bidirectional links)
├── screens/                           # Auth, Onboarding, MainShell, Home, Calendar, Widget,
│                                      # Notes, Focus & Statistik, Settings, Theme, AppIcon, Alarm
└── widgets/                           # TaskTile, SyncStatusBadge, NoteLockDialog, Theme/Widget previews
```

## Prasyarat

- **Flutter SDK** (stable terbaru) & Android SDK.
- Perangkat Android fisik atau Android Emulator.
- *(Direkomendasikan)* Instance `hihuu-backend` yang sudah berjalan (lokal atau ter-deploy di Cloudflare Workers).

## Setup Google Cloud OAuth2

1. Buka [Google Cloud Console](https://console.cloud.google.com/) dan buat/pilih project.
2. Aktifkan **Google Tasks API** dan **Google Calendar API** (dan opsional **Google Drive API** untuk export Docs) di *APIs & Services → Library*.
3. Konfigurasi **OAuth consent screen** (External / Testing) dan tambahkan akun Google Anda di *Test users*.
4. Dapatkan SHA-1 debug keystore:
   ```bash
   keytool -list -v -keystore ~/.android/debug.keystore -alias androiddebugkey -storepass android -keypass android
   ```
5. Buat **OAuth client ID**:
   - **Android**: package name `com.perdidev.hihuu` + SHA-1 di atas.
   - **Web application**: digunakan sebagai `GOOGLE_SERVER_CLIENT_ID` (dan di `hihuu-backend` sebagai `GOOGLE_CLIENT_ID`).

> Untuk build **release**, daftarkan juga SHA-1 keystore release Anda di Google Cloud Console agar login Google tidak gagal di APK/AAB release.

---

## Konfigurasi (`dart_defines.json`)

Agar tidak perlu mengetik flag `--dart-define` panjang setiap kali `flutter run`, buat file `dart_defines.json` di root `hihuu-app/` (**sudah masuk `.gitignore`**):

```json
{
  "GOOGLE_SERVER_CLIENT_ID": "YOUR_WEB_CLIENT_ID.apps.googleusercontent.com",
  "API_BASE_URL": "https://hihuu-backend.<subdomain>.workers.dev"
}
```

| Key | Wajib | Keterangan |
|---|---|---|
| `GOOGLE_SERVER_CLIENT_ID` | Disarankan | Web Application OAuth Client ID (saat ini memiliki fallback default di `google_auth_service.dart`) |
| `API_BASE_URL` | Tidak | URL `hihuu-backend`. Jika kosong, aplikasi otomatis memakai **mode client-only silent lookup** |

---

## Cara Menjalankan

### 1. Dengan Backend Produksi (Cloudflare Workers)

```bash
flutter pub get
flutter run --dart-define-from-file=dart_defines.json
```

### 2. Dengan Backend Lokal (`npm run dev` di `hihuu-backend`)

Pastikan `hihuu-backend` sudah berjalan di port `8787`, lalu pilih sesuai device Anda:

- **Android Emulator**: isi `API_BASE_URL` di `dart_defines.json` dengan:
  ```json
  "API_BASE_URL": "http://10.0.2.2:8787"
  ```
- **HP Fisik via USB**: forward port terlebih dahulu, lalu gunakan `http://127.0.0.1:8787`:
  ```bash
  adb reverse tcp:8787 tcp:8787
  flutter run --dart-define-from-file=dart_defines.json
  ```

### 3. Tanpa Backend (Mode Fallback Client-Only)

Cukup jalankan tanpa `API_BASE_URL`:

```bash
flutter run
```

### 4. Alternatif Tanpa `dart_defines.json`

```bash
flutter run \
  --dart-define=GOOGLE_SERVER_CLIENT_ID=YOUR_WEB_CLIENT_ID.apps.googleusercontent.com \
  --dart-define=API_BASE_URL=https://hihuu-backend.<subdomain>.workers.dev
```

---

## Testing & Quality Checks

```bash
flutter analyze
flutter test
```

---

## Build Release

### APK Release

```bash
flutter build apk --release --dart-define-from-file=dart_defines.json
```

Hasil build: `build/app/outputs/flutter-apk/app-release.apk`.

### App Bundle (Play Store)

```bash
flutter build appbundle --release --dart-define-from-file=dart_defines.json
```

Hasil build: `build/app/outputs/bundle/release/app-release.aab`.

> Pastikan file signing `android/key.properties` dan keystore release Anda sudah terkonfigurasi serta SHA-1 release sudah terdaftar di Google Cloud Console.

---

## Troubleshooting

| Masalah | Penyebab & Solusi |
|---|---|
| `NETWORK_ERROR` saat login | Pastikan `API_BASE_URL` benar, tidak ada typo `https://`, dan untuk backend lokal gunakan `10.0.2.2:8787` (emulator) atau `adb reverse tcp:8787 tcp:8787` (HP fisik). |
| Banner **Reconnect** muncul di Settings | Sesi Google di backend meminta otorisasi ulang (`GOOGLE_REAUTH_REQUIRED`). Tekan **Reconnect** di halaman Settings. |
| Login Google gagal (`DEVELOPER_ERROR` / kode `10`) | SHA-1 debug/release keystore atau package name (`com.perdidev.hihuu`) belum cocok dengan OAuth Android Client ID di Google Cloud Console. |
| `GOOGLE_SERVER_CLIENT_ID` tidak cocok dengan backend | Pastikan nilainya sama persis dengan `GOOGLE_CLIENT_ID` di `hihuu-backend`. |
| Perubahan `dart_defines.json` tidak terbaca | Hentikan app sepenuhnya lalu jalankan ulang `flutter run --dart-define-from-file=dart_defines.json` (hot reload tidak memperbarui `--dart-define`). |
