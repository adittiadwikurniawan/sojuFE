# Panduan Handover, Daftar Error & TODO Tim — Mobile Flutter (`sojuFe`)

Dokumen ini merangkum status terbaru branch `main` (hasil stabilisasi **SOJU FnB v3.1**) serta daftar **error/bug nyata yang masih perlu diperbaiki** dan **gap fitur dibanding Web** khusus untuk repositori **Mobile Flutter (`sojuFe`)**.

---

## Status Terakhir Sebelum Handover
- `flutter analyze`: **0 isu (`No issues found!`)**
- `flutter test`: **416/416 PASS** (+37/37 suite stabilisasi & notifikasi)
- Sudah tersedia:
  - Penghapusan dead code Google Sign-In (`google_sign_in`), komponen error kustom (`FieldErrorCard`, `FormErrorCard`, `PageErrorCard`), `PasswordStrengthChecklist`, `RupiahInputFormatter` batas `999.999.999`.
  - Redesign Customer 3-Tab (`Menu`, `Pesanan`, `Profil`) dengan `CupertinoIcons`, Hero Promo live countdown, keranjang melayang, checkout Antar vs Ambil di Toko, 4-step stepper pesanan, dan tombol `Pesan Lagi`.
  - Watcher notifikasi global 6 detik, banner melayang in-app, izin notifikasi OS (Android/iOS/macOS), serta tombol **Tes Push** di layar Notifikasi.

---

## 1. Error / Bug Nyata yang Perlu Diperbaiki (Prioritas Tinggi)

### `[BUG-MOB-1]` Error `"Token customer tidak dapat digunakan untuk admin"` di Layar Notifikasi
- **Lokasi:**
  - `lib/app/routes/app_routes.dart` (baris 710–750 pada `GoRoute(path: AppRoutes.notifications)` dan baris 1405–1410 pada `_AdminShell`)
  - `lib/presentation/screens/notifications/notifications_screen.dart` (baris 76–86 `initState`)
  - `lib/data/datasources/remote/notification_remote_datasource.dart` (baris 15–16)
- **Gejala (Terbukti di Screenshot Flutter Web `localhost:53433/#/dashboard` → Notifikasi):**
  - Layar **Notifikasi** menampilkan pesan error merah: **`Token customer tidak dapat digunakan untuk admin`** dengan tombol `Coba Lagi`.
- **Penyebab:**
  1. Di `app_routes.dart` baris 716: `final bool isCustomer = user?.role.isCustomer ?? false;` default-nya adalah **`false` (Admin → `/api/v1/notifications`)** saat `user` masih `null` atau belum sinkron.
  2. `NotificationsScreen` hanya menginisialisasi `_internalController` sekali di `initState()` dan **tidak memiliki `ValueKey(isCustomer)` maupun `didUpdateWidget`**. Jadi begitu controller terbuat sebagai Admin, ia tetap memanggil `/api/v1/notifications` meskipun token yang tersimpan di `TokenStorage` adalah token **Customer** → ditolak Backend dengan `401`.
  3. Di `_AdminShell` (`app_routes.dart` baris 1408–1410), `GlobalNotificationWatcher(isCustomer: false, enabled: authUser != null)` tidak mengecek `!authUser.role.isCustomer`, sehingga jika akun Customer sempat menyentuh rute `/dashboard`, watcher Admin langsung menembak `/api/v1/notifications` memakai token Customer.
- **Langkah Perbaikan:**
  1. Di `_AdminShell` (`app_routes.dart` baris 1410), ubah menjadi:
     `enabled: authUser != null && !authUser.role.isCustomer`
  2. Di `GoRoute(path: AppRoutes.notifications)`, jangan buat controller bila `user == null` dan tambahkan `key: ValueKey('notif_${user.role.name}_${user.id}')` pada `NotificationsScreen` (plus tangani pergantian `controllerFactory` di `didUpdateWidget`).
  3. Periksa `_authRedirect` di `app_routes.dart` agar akun Customer yang membuka URL `/dashboard` atau `/admin/*` (termasuk di Flutter Web) selalu langsung diarahkan ke `/customer`, dan pastikan `TokenStorage` dibersihkan dulu saat berpindah login antar peran.

### `[BUG-MOB-2]` Tab "Komplain" di CRM Mobile Masih Memanggil Endpoint Mati (`404`) & Belum Ada Broadcast WA Queue
- **Lokasi:**
  - `lib/presentation/screens/admin_crm/admin_crm_screen.dart` (baris 38–100, 497–761, 1294, 1396, 1500, 1809–1844)
  - `lib/presentation/providers/admin_crm/admin_crm_controller.dart` (baris 12: `enum AdminCrmTab { customers, complaints, campaigns }`)
  - `lib/data/data_providers.dart` (baris 971–1080: `fetchAdminComplaints`, `createAdminComplaint`, `updateAdminComplaint`)
  - `lib/domain/entities/admin_crm_entity.dart` (baris 240: `CrmComplaintItem`)
- **Penyebab:**
  - Endpoint `/api/v1/complaints` dan tabel komplain **sudah dihapus dari Backend** di v3.1, namun Mobile masih memanggilnya setiap kali layar CRM dibuka.
  - CRM Mobile juga masih memakai istilah lama (`levelMember`, `poinEstimasi`, segmen lama `Pelanggan Setia`/`Langganan Rutin`) dan belum memiliki fitur **Antrean Broadcast WhatsApp 1-Klik** (`/api/v1/customer-campaigns/:id/whatsapp-queue`) seperti di Web.
- **Langkah Perbaikan:**
  1. Hapus tab `complaints`, seluruh bottom sheet komplain, model `CrmComplaintItem`, serta 3 method `/api/v1/complaints` di `data_providers.dart`.
  2. Rapikan `AdminCrmScreen` menjadi 2 tab sejajar dengan Web (**Pelanggan** & **Kampanye Broadcast**), sesuaikan filter status ke `AKTIF` / `PERLU_FOLLOW_UP`, dan tambahkan fitur **Antrean Kirim WA 1-Klik** yang memanggil `GET /api/v1/customer-campaigns/:id/whatsapp-queue`.

### `[BUG-MOB-3]` Notifikasi Mobile Belum Interaktif (Tap Tidak Navigasi & Belum Ada Konfirmasi Pesanan Langsung)
- **Lokasi:**
  - `lib/presentation/widgets/global_notification_watcher.dart` (baris 158: `onTap` hanya menutup banner)
  - `lib/core/services/notification_service.dart` (baris 68–74: `onDidReceiveNotificationResponse` hanya `debugPrint`)
  - `lib/presentation/providers/notifications/notifications_controller.dart` (baris 14–82 & 152–156: belum parsing `meta.pesananId` dan belum meneruskan `payload: notif.actionUrl`)
- **Gejala:**
  - Saat notifikasi pesanan baru masuk, tap banner melayang cuma menutup banner; tap notifikasi OS tidak membuka halaman Pesanan Masuk; Admin belum bisa langsung klik **"Proses Pesanan"** dari notifikasi.
- **Langkah Perbaikan:**
  1. Parse `meta` (`pesananId`, `kode`) di `AppInboxNotification.tryFromJson`, lalu kirim `payload` ke `NotificationService.instance.showNotification(...)`.
  2. Tambahkan tombol **"Proses Pesanan"** (memanggil `PATCH /api/v1/customer-orders/:id/status` → `DIPROSES`) & **"Buka"** pada banner `GlobalNotificationWatcher` dan kartu item di `NotificationsScreen`.
  3. Sambungkan callback `onDidReceiveNotificationResponse` (dan tambahkan `AndroidNotificationAction` / iOS category) agar tap notifikasi OS langsung membawa user ke `/admin/orders` atau `/customer/orders`.

### `[BUG-MOB-4]` Pesanan Masuk Admin Mobile Belum Sinkronisasi Midtrans (`?sync=1`) & Belum Ada Pull-to-Refresh
- **Lokasi:**
  - `lib/data/datasources/remote/admin_order_remote_datasource.dart` (baris 18–24)
  - `lib/presentation/screens/admin_orders/admin_orders_screen.dart`
- **Penyebab:**
  - `fetchOrdersRaw` belum mengirim query `?sync=1` ke Backend, dan `AdminOrdersScreen` belum memiliki `RefreshIndicator` atau tombol **"Cek Pembayaran"** seperti di Web (`Muat Ulang & Cek Pembayaran`).
- **Langkah Perbaikan:**
  - Tambahkan parameter `bool sync = false` pada `fetchOrdersRaw` (`queryParameters['sync'] = '1'`), tambahkan `RefreshIndicator` pada daftar pesanan, dan tombol refresh/cek pembayaran di top bar `AdminOrdersScreen`.

### `[BUG-MOB-5]` Sisa Fallback String Branding Lama
- **Lokasi:**
  - `lib/domain/entities/transaction_entity.dart` (baris 43: `party: businessUnit ?? 'Buku Dapur'`)
- **Langkah Perbaikan:**
  - Ubah fallback `'Buku Dapur'` menjadi `'SOJU FnB'`.

---

## 2. Fitur yang Ada di Web tapi Belum Ada di Mobile (Backlog)

1. **`[TODO-MOB-1]` Push Background Saat Aplikasi Ditutup (FCM / APNs):**
   - `pubspec.yaml` saat ini hanya memakai `flutter_local_notifications: ^17.2.4` + polling 6 detik saat app foreground (`GlobalNotificationWatcher` mem-pause timer saat `AppLifecycleState.paused`).
   - Untuk menerima push saat app ditutup total di Android/iOS, tambahkan `firebase_core` + `firebase_messaging` + `google-services.json` (Android) / konfigurasi APNs (iOS) dan kirim device token ke Backend.
2. **`[TODO-MOB-2]` Layar Pusat Promo Admin (`/dashboard/promo`):**
   - Mobile belum memiliki layar kelola Promo (Diskon Produk, Flash Sale, Voucher) untuk Admin. Backend sudah menyediakan seluruh endpoint `/api/v1/promos`.
3. **`[TODO-MOB-3]` Kelola Basis Pengetahuan & Persona AI (`SUPER_ADMIN`):**
   - `lib/presentation/screens/chatbot/chatbot_screen.dart` baru mendukung chat, draf transaksi, dan tombol Reindex — belum memiliki modal CRUD Basis Pengetahuan & Persona AI seperti di Web.
4. **`[TODO-MOB-4]` Preferensi Notifikasi Masih Mock Lokal:**
   - `lib/presentation/screens/profile/notification_preferences_screen.dart` masih menyimpan toggle ke `ProfileMockDataSource` dan belum terhubung ke `GlobalNotificationWatcher` maupun server.
5. **`[TODO-MOB-5]` Handler Deep Link GoRouter & Konsistensi Ikon Admin:**
   - Deep link `soju://payment-finish` dan `soju://email-verified` sudah didaftarkan di `android/app/src/main/AndroidManifest.xml` & `ios/Runner/Info.plist`, namun belum ada route handler eksplisit di `lib/app/routes/app_routes.dart`.
   - Beberapa layar Admin (`admin_orders_screen.dart`, `admin_cms_screen.dart`, `chatbot_screen.dart`) masih mencampur Material `Icons.*` dengan `CupertinoIcons`.
