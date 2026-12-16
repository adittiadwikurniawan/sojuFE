# Release Notes — SOJU FnB Mobile `v3.5.0` (`3.5.0+5`)

**Tanggal Rilis:** 17 Desember 2026  
**Backend Produksi:** `https://1backend-kakdea-fnb.onrender.com/api/v1`

---

## Ringkasan Rilis

Rilis `v3.5.0` menghadirkan **APK Release produksi terbaru** dengan perbaikan menyeluruh pada tampilan Android (`SafeArea` & logo resmi SOJU), tag promo grosir di katalog customer, checkout `Idempotency-Key`, persistensi notifikasi terbaca, serta penyederhanaan halaman profil & aktivitas pengelola.

---

## Fitur & Peningkatan Utama

1. **Tampilan & Branding Mobile Lebih Rapi:**
   - Logo resmi SOJU tampil di layar autentikasi dan header Asisten AI.
   - Perbaikan `SafeArea` Android agar ikon top bar tidak tertutup status bar atau notch.
   - Bottom navbar lebih bersih tanpa garis indikator di atas ikon.
2. **Katalog Customer & Pembayaran:**
   - Tag promo **Grosir** (`badgeLabel` & `grosirHint`) kini tampil di kartu katalog dan detail produk.
   - Checkout dilengkapi `Idempotency-Key` dan pelunasan manual fallback oleh Super Admin.
   - Customer baru langsung masuk ke beranda setelah mendaftar.
3. **Operasional Admin & Notifikasi:**
   - Halaman Aktivitas fokus menampilkan log CRUD Audit & Stok.
   - Menghapus tombol *Tes Push*, ekspor Excel mobile, dan field nomor telepon/upload foto admin yang tidak diperlukan.

---

## Perbaikan Bug Kritis

- **Badge Belum Dibaca Tidak Stuck:** *Tandai Semua Dibaca* kini tersinkronisasi persisten dan tidak kembali muncul saat polling berjalan.

---

## Instalasi APK Android

1. Unduh file `app-release.apk` dari halaman **GitHub Releases** `v3.5.0`.
2. Izinkan instalasi dari sumber tidak dikenal (*Install unknown apps*) di perangkat Android.
3. Buka aplikasi — secara otomatis terhubung ke Backend API produksi Render (`https://1backend-kakdea-fnb.onrender.com/api/v1`).

---

## Verifikasi Kualitas

- `flutter analyze`: **0 issues**
- `flutter test`: **427/427 test lulus**
