# Panduan Handover, Daftar Error & TODO Tim — Mobile Flutter (`sojuFe`)

Dokumen ini merangkum status terbaru branch `main` (hasil stabilisasi **SOJU FnB v3.1**) serta daftar **error/bug nyata yang masih perlu diperbaiki** dan **gap fitur dibanding Web** khusus untuk repositori **Mobile Flutter (`sojuFe`)**.

---

## Status Terakhir (SOJU FnB v3.2 — Production Ready Android & iOS)
- `flutter analyze`: **0 isu (`No issues found!`)**
- `flutter test`: **418/418 PASS**
- `plutil -lint` (`Info.plist`, `PrivacyInfo.xcprivacy`, `project.pbxproj`): **OK**
- Ikon aplikasi SOJU kustom: **15/15 iOS pure RGB (tanpa alpha)** & **5/5 Android mipmap**
- CI/CD Dual Platform: `.github/workflows/flutter-ci.yml` (`analyze-and-test`, `build-android-release` APK+AAB, `build-ios-release` macOS Xcode + CocoaPods)
- Sudah tersedia:
  - Penghapusan dead code Google Sign-In (`google_sign_in`), komponen error kustom (`FieldErrorCard`, `FormErrorCard`, `PageErrorCard`), `PasswordStrengthChecklist`, `RupiahInputFormatter` batas `999.999.999`.
  - Redesign Customer 3-Tab (`Menu`, `Pesanan`, `Profil`) dengan `CupertinoIcons`, Hero Promo live countdown, keranjang melayang, checkout Antar vs Ambil di Toko, 4-step stepper pesanan, dan tombol `Pesan Lagi`.
  - Watcher notifikasi global 6 detik terisolasi peran, banner melayang interaktif + tombol 1-klik **Proses Pesanan** & **Buka**, tap notifikasi OS langsung navigasi ke rute terkait, izin notifikasi OS (Android/iOS/macOS), tombol **Tes Push**, serta **Pusat Promo Admin** & **Kelola Pengetahuan/Persona AI**.

---

## 1. Status Perbaikan Bug Prioritas Tinggi

### `[BUG-MOB-1]` ✅ SELESAI — Isolasi Peran Notifikasi (`Token customer tidak dapat digunakan untuk admin`)
- `_AdminShell` memakai `enabled: authUser != null && !authUser.role.isCustomer`.
- `GoRoute(path: AppRoutes.notifications)` memakai `ValueKey('notif_${user?.role.name}_${user?.id}')`, guard `canUseLiveApi = DataProviders.hasApiClient && user != null`, dan `NotificationsScreen.didUpdateWidget` mereset controller saat peran berubah.

### `[BUG-MOB-2]` ✅ SELESAI — Hapus Tab Komplain Mati (`404`) & Tambah Broadcast WA 1-Klik
- Seluruh tab/model/endpoint `/api/v1/complaints` telah dihapus; `AdminCrmScreen` kini 2 tab sejajar Web (**Pelanggan** & **Kampanye**), segmen v3.1 (`SEMUA_BERIZIN`, `PELANGGAN_AKTIF`, `PERLU_FOLLOW_UP`), kanal `whatsapp`, dan bottom sheet **Antrean Broadcast WA 1-Klik**.

### `[BUG-MOB-3]` ✅ SELESAI — Notifikasi Interaktif & Konfirmasi Pesanan 1-Klik
- `AppInboxNotification` mem-parsing `meta.pesananId` & `meta.kode`, meneruskan JSON payload ke `NotificationService.instance.showNotification(...)`, serta membuka stream `onNotificationTap` agar tap notifikasi OS / banner langsung navigasi via `GoRouter`.
- Banner `GlobalNotificationWatcher` dan kartu `NotificationsScreen` menyediakan tombol 1-klik **"Proses Pesanan"** (`PATCH /api/v1/customer-orders/:id/status` → `DIPROSES`).

### `[BUG-MOB-4]` ✅ SELESAI — Pesanan Masuk Admin `?sync=1`, Pull-to-Refresh & `CupertinoIcons`
- Seluruh stack `AdminOrder` mendukung parameter `bool sync = false` (`?sync=1`), `AdminOrdersScreen` memiliki `RefreshIndicator` + tombol sinkronisasi pembayaran di top bar, dan ikon telah diseragamkan ke `CupertinoIcons`.

### `[BUG-MOB-5]` ✅ SELESAI — Unified Forgot Password & Pembersihan Branding Lama
- `auth_remote_datasource.dart` menggunakan `/api/v1/auth/unified-forgot-password` dengan 1 form terpadu; fallback `'Buku Dapur'` → `'SOJU FnB'` dan `'Tanya BukuKita AI'` → `'Tanya Asisten AI SOJU'`.

---

## 2. Status Paritas Fitur Web & Kesiapan Release Android/iOS

1. **`[TODO-MOB-1]` (Wave 5 — Opsional/Tertunda):** Push background saat aplikasi ditutup total via Firebase FCM + APNs (menunggu file kredensial Firebase `google-services.json`, `GoogleService-Info.plist` & Apple Developer APNs key).
2. **`[TODO-MOB-2]` ✅ SELESAI:** Layar **Pusat Promo Admin** (`/admin/promos`: Diskon, Flash Sale, Voucher — CRUD penuh).
3. **`[TODO-MOB-3]` ✅ SELESAI:** Modal **Kelola Basis Pengetahuan & Persona AI** (`SUPER_ADMIN`) di layar Chatbot.
4. **`[TODO-MOB-4]` ✅ SELESAI:** `NotificationPreferencesController` terhubung langsung ke `NotificationService.instance.setAlertsEnabled(...)` sehingga toggle preferensi langsung mengontrol notifikasi aktif.
5. **`[TODO-MOB-5]` ✅ SELESAI:** Handler deep link `/payment-finish` & `/email-verified` terdaftar di `GoRouter`, ikon top bar Admin diseragamkan ke `CupertinoIcons`, serta konfigurasi produksi Android (ProGuard/R8, `key.properties` release signing) & iOS (`Podfile` iOS 13+, `PrivacyInfo.xcprivacy`, `UNUserNotificationCenter` delegate, `ITSAppUsesNonExemptEncryption=false`) telah aktif.
