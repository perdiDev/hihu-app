# GTask Widget (Flutter + Android Home Screen Widget)

Aplikasi Todo & **Custom Android Home Screen Widget** berbasis **Flutter** dengan integrasi penuh **Google Tasks API v1 (OAuth2)**.

## Fitur Utama

- **Integrasi Penuh Google Tasks API (OAuth2)**:
  - Login dengan akun Google (`https://www.googleapis.com/auth/tasks`).
  - Sinkronisasi dua arah untuk Task Lists, Tasks, dan Subtasks.
  - Background sync otomatis menggunakan `workmanager` (15 / 30 / 60 menit) dan tombol refresh langsung di widget.
- **Manajemen Todo Lengkap**:
  - Checklist task, tambah cepat (quick add), edit detail, hapus (swipe-to-delete + Undo).
  - Multiple task lists / tab kategori (buat, ubah nama, dan hapus list).
  - Due date (menandai *Today*, *Tomorrow*, dan *Overdue*).
  - Subtasks (memanfaatkan field `parent` bawaan Google Tasks).
  - Prioritas (`High`, `Medium`, `Low`) yang disimpan sebagai tag `[P1]` / `[P2]` / `[P3]` di field `notes` Google Tasks sehingga ikut tersinkronisasi lintas perangkat.
  - Pencarian task & bagian *Completed* yang bisa dilipat.
- **Custom Android Home Screen Widget**:
  - Native `AppWidgetProvider` + `RemoteViewsService` (scrollable list).
  - Checklist interaktif langsung dari home screen tanpa membuka aplikasi.
  - Tombol **Quick Add (+)**, **Refresh**, dan **Customize Widget** langsung di header widget.
  - **Live Preview** di dalam aplikasi saat mengatur:
    - Tema (`Dark`, `Light`, `System`)
    - Transparansi background (25% – 100%)
    - Warna aksen (7 preset)
    - Compact mode
    - Tampilkan/sembunyikan due date, prioritas, dan completed tasks
    - Pilihan Task List spesifik untuk widget
  - Tombol **Pin to Home Screen** langsung dari layar kustomisasi.

## Struktur Proyek

```text
lib/
├── main.dart                          # Bootstrap, WorkManager, deep-link widget
├── models/
│   ├── task_priority.dart             # Parser/composer tag prioritas [P1..P3]
│   ├── task_list_model.dart
│   ├── task_item_model.dart
│   └── widget_config.dart             # Konfigurasi tema, opacity, aksen, compact mode
├── providers/
│   └── tasks_controller.dart          # State management & optimistic UI updates
├── services/
│   ├── google_auth_service.dart       # OAuth2 Google Sign-In & authenticated client
│   ├── google_tasks_service.dart      # CRUD Google Tasks API v1 + hierarchy builder
│   ├── widget_bridge_service.dart     # Bridge data ke native SharedPreferences
│   └── background_sync.dart           # Callback home_widget & WorkManager
├── screens/
│   ├── auth_screen.dart
│   ├── home_screen.dart
│   └── widget_settings_screen.dart
└── widgets/
    ├── task_tile.dart
    ├── task_editor_sheet.dart
    └── widget_preview_card.dart

android/app/src/main/
├── AndroidManifest.xml
├── kotlin/com/perdidev/gtaskwidget/
│   ├── MainActivity.kt
│   ├── WidgetDataModels.kt
│   ├── GTaskWidgetProvider.kt         # HomeWidgetProvider & PendingIntents
│   └── GTaskWidgetService.kt          # RemoteViewsService (ListView interaktif)
└── res/
    ├── layout/
    │   ├── gtask_widget.xml
    │   ├── gtask_widget_item.xml
    │   └── gtask_widget_item_compact.xml
    ├── drawable/                      # Background rounded & vector icons
    ├── values/
    └── xml/gtask_widget_info.xml
```

## Setup Google Cloud OAuth2 (Wajib)

Karena aplikasi ini langsung menggunakan **Google Tasks API (OAuth2)**:

1. Buka [Google Cloud Console](https://console.cloud.google.com/) dan buat project baru.
2. Aktifkan **Google Tasks API** di menu *APIs & Services → Library*.
3. Konfigurasi **OAuth consent screen** (External / Testing) dan tambahkan:
   - Scope: `https://www.googleapis.com/auth/tasks`
   - Email akun Google Anda di *Test users*.
4. Dapatkan **SHA-1** fingerprint debug keystore Anda:
   ```bash
   keytool -list -v -keystore ~/.android/debug.keystore -alias androiddebugkey -storepass android -keypass android
   ```
5. Buat **OAuth client ID** bertipe **Android** di *APIs & Services → Credentials*:
   - **Package name**: `com.perdidev.gtaskwidget`
   - **SHA-1 certificate fingerprint**: hasil dari langkah 4.
6. Buat **OAuth client ID** bertipe **Web application** (wajib untuk `google_sign_in` v7+ di Android):
   - Di halaman *Credentials* yang sama, klik **Create Credentials → OAuth client ID → Web application**.
   - Biarkan *Authorized JavaScript origins* dan *redirect URIs* kosong, lalu klik **Create**.
   - Salin **Client ID** yang dihasilkan (`xxxx.apps.googleusercontent.com`) sebagai `GOOGLE_SERVER_CLIENT_ID`.

> Untuk rilis produksi, buat release keystore sendiri dan daftarkan SHA-1 release di Google Cloud Console.

## Cara Menjalankan

Pastikan **Flutter SDK (>= 3.4)** sudah terpasang dan ada di `PATH`:

```bash
flutter pub get
flutter test
flutter run --dart-define=GOOGLE_SERVER_CLIENT_ID=YOUR_WEB_CLIENT_ID.apps.googleusercontent.com
```

Agar tidak perlu mengetik Client ID berulang kali, buat file `dart_defines.json` di root project (sudah di-ignore di `.gitignore`):

```json
{
  "GOOGLE_SERVER_CLIENT_ID": "YOUR_WEB_CLIENT_ID.apps.googleusercontent.com"
}
```

Lalu jalankan dengan:

```bash
flutter run --dart-define-from-file=dart_defines.json
```

Untuk memasang ikon launcher default apabila belum dibuat:
```bash
flutter create --platforms=android --org com.perdidev .
```
(Jangan menimpa `AndroidManifest.xml`, `kotlin/`, dan `res/layout/` widget yang sudah dibuat.)

## Menambahkan Widget ke Home Screen

1. Login dengan akun Google di aplikasi.
2. Buka ikon **Widget** di AppBar untuk mengatur tema, transparansi, warna aksen, dan compact mode.
3. Tekan **Pin to Home Screen**, atau tekan lama layar utama Android → **Widgets** → pilih **GTask Todo Widget**.
