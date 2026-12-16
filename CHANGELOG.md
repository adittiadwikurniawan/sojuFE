# Changelog

Semua perubahan penting pada proyek **SOJU FnB Mobile App (Flutter)** didokumentasikan di file ini.
Format mengacu pada [Keep a Changelog](https://keepachangelog.com/id-ID/1.0.0/) dan [Semantic Versioning](https://semver.org/).

## [3.5.0+5] - 2026-12-17

### Added
- **Midtrans `Idempotency-Key` & Fallback:** Header `Idempotency-Key` saat checkout customer serta opsi pelunasan manual untuk Super Admin jika callback tertunda.
- **Badge Promo Grosir di Katalog & Detail:** Menampilkan `promo.badgeLabel` dan `grosirHint` untuk promo grosir serta memasukkannya ke tab **Sedang Promo**.
- **Logo Resmi SOJU & Clean Auth Header:** Pemasangan aset logo resmi SOJU pada layar auth dan header Chatbot AI serta pembersihan gradasi biru pada header autentikasi.

### Changed
- **Registrasi Customer Langsung Masuk Home:** Pendaftaran akun baru langsung mengarahkan customer ke beranda.
- **Feed Aktivitas Terpadu (CRUD Audit & Stok):** Halaman Aktivitas hanya menampilkan log CRUD Audit & Stok beserta detail aktor; tombol ekspor Excel dihapus dari mobile.
- **Profil Pengelola Mobile:** Menghapus input nomor telepon dan opsi unggah foto profil pada halaman akun Admin/Super Admin mobile.
- **Notifikasi Lebih Bersih:** Menghapus tombol *Tes Push*, menghapus garis indikator atas pada bottom navbar, dan menghapus tombol refresh di header Notifikasi (cukup *pull-to-refresh*).
- **Standarisasi Rilis:** Pembersihan file DevOps nyasar, pembaruan `README.md`, `CHANGELOG.md`, `RELEASE_NOTES.md`, `LICENSE`, dan sinkronisasi versi `3.5.0+5`.

### Fixed
- **Persistensi Read-All Notifikasi:** Menekan *Tandai Semua Dibaca* kini mengirim body JSON kosong yang valid pada `PATCH` dan tidak tertimpa ulang oleh polling.
- **Android `SafeArea` & Layout:** Memperbaiki top bar Analytics, Chatbot AI, Beranda, Audit, dan Pesanan agar tidak tertutup status bar atau menabrak logo pada layar sempit.

---

## [3.4.0] - 2026-12-12

### Fixed
- Paginasi 100+ menu katalog, penyesuaian target promo & waktu WIB pada audit, sinkronisasi status baca notifikasi, live Pendataan/Home history, serta perbaikan CRM & pengaturan.

---

## [3.3.0] - 2026-12-08

### Added
- Konfigurasi build APK & iOS release mengarah langsung ke backend produksi Render (`https://1backend-kakdea-fnb.onrender.com/api/v1`).

---

## [3.2.0] - 2026-12-05

### Added
- Hero Banner Mobile diubah menjadi `PageView` carousel slider berbasis CMS + Flash Sale.

---

## [3.0.0] - 2026-11-28

### Added
- Rilis awal SOJU FnB Mobile dengan arsitektur Clean 5-Layer: Auth JWT Secure Storage, Customer Storefront, Checkout Midtrans, Admin Dashboard, Audit & Stok, CRM 360°, serta Asisten AI SOJU.
