# SOJU FnB — Mobile App (`v3.5.0`)

Aplikasi mobile **Flutter (Android & iOS)** untuk ekosistem **SOJU FnB**, melayani peran **Customer**, **Admin**, dan **Super Admin** dengan arsitektur Clean 5-Layer (`presentation → domain ← data`) dan terhubung langsung ke Backend API produksi (`https://1backend-kakdea-fnb.onrender.com/api/v1`).

---

## Fitur Utama

- **Customer Storefront:** Katalog menu aktif dengan paginasi rapi, Hero Carousel CMS & Flash Sale, badge promo dan grosir (`promo.badgeLabel` & `grosirHint`), keranjang belanja, kode voucher, checkout Midtrans Snap (`Idempotency-Key`), serta struk pesanan real-time.
- **Autentikasi Lancar:** Registrasi customer langsung masuk ke halaman utama tanpa tertahan verifikasi email, login JWT yang disimpan aman di `flutter_secure_storage` (Keychain/Keystore), serta lupa kata sandi.
- **Dashboard Admin & Super Admin:** Ringkasan arus kas, analitik pemasukan/pengeluaran, proses pesanan + pelunasan manual fallback (Super Admin), manajemen promo/voucher, CRM 360° & broadcast WA/Email, serta Asisten AI SOJU (Hybrid RAG + konfirmasi manual draf kas).
- **Aktivitas & Audit Stok Terpadu:** Feed aktivitas CRUD Audit & Stok yang ringkas, lengkap dengan detail aktor dan waktu WIB.
- **Notifikasi Real-time:** Sinkronisasi badge belum dibaca yang konsisten saat polling dan pull-to-refresh.

---

## Prasyarat & Menjalankan Lokal

- Flutter **3.24.5+ stable** (Dart **3.5.4+**)
- Android Studio + Android SDK / Xcode (untuk iOS)

```bash
flutter pub get

# Jalankan langsung ke backend produksi Render (default)
flutter run

# Jalankan di Chrome (disarankan port 3000 agar cocok dengan CORS backend lokal)
flutter run -d chrome --web-port=3000

# Opsional: arahkan ke backend lokal (emulator Android: 10.0.2.2:4000, HP fisik: IP LAN)
flutter run -d <device-id> --dart-define=API_BASE_URL=http://192.168.1.10:4000/api/v1
```

---

## Build Release APK (Produksi)

```bash
flutter build apk --release --dart-define=API_BASE_URL=https://1backend-kakdea-fnb.onrender.com/api/v1
```

Hasil build berada di `build/app/outputs/flutter-apk/app-release.apk`.

---

## Pemeriksaan Kualitas

```bash
flutter analyze
flutter test
```

---

## Arsitektur & Struktur Singkat

```text
lib/
├── app/            # Konfigurasi API, DI, & routing
├── core/           # Error handling, services, tema, & utilitas WIB
├── data/           # Datasources (remote/mock), models, & repositories
├── domain/         # Entities, failures, repository interfaces, & usecases
├── presentation/   # Providers/controllers, screens, & reusable widgets
└── main.dart
test/               # Unit & widget tests (427 test)
```

---

## Dokumentasi Rilis & Lisensi

- [ARCHITECTURE.md](./ARCHITECTURE.md) — Penjelasan arsitektur 5-layer & konvensi kode
- [CHANGELOG.md](./CHANGELOG.md) — Riwayat perubahan versi
- [RELEASE_NOTES.md](./RELEASE_NOTES.md) — Catatan rilis `v3.5.0`
- [LICENSE](./LICENSE) — Lisensi MIT
