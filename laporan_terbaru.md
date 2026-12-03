# Laporan Status Proyek GymSlot (Per 3 Des 2026)

## Ringkasan Eksekutif
Proyek GymSlot saat ini sedang dalam **Fase 8 (Hardening & Backend Go Migration)**. Fokus utama adalah memindahkan *backend* dari Google Apps Script ke Go + MySQL untuk performa dan skalabilitas, guna persiapan rilis di Play Store.

## Status Komponen
- **Frontend (Flutter):** 
  - Status: **Stabil** (berdasarkan `flutter analyze` yang tidak menunjukkan masalah).
  - Integrasi: Menggunakan `google_sign_in` untuk autentikasi. Koneksi API diarahkan via `GYMSLOT_API_URL` yang bersifat dinamis.
- **Backend (Go + MySQL):**
  - Status: **🚧 Dalam Pengembangan (P-8)**.
  - Infrastruktur: Berjalan sebagai *service* (`gymslot-prod.service`) di host lokal, menggunakan MySQL untuk data operasional.
  - Catatan: Backend saat ini sudah terkonfigurasi untuk *binding* loopback (port 8091) dan diakses via Tailscale funnel, namun konfigurasi `GYMSLOT_GOOGLE_CLIENT_ID` di production perlu dipastikan kembali sebelum rilis publik.

## Temuan & Observasi
1. **Frontend:** Sudah melewati analisis statis dengan `flutter analyze`. Integrasi dengan `google_sign_in` siap digunakan, namun perlu dipastikan *Client ID* pada konsol Google Cloud sesuai dengan *bundle ID* Android.
2. **Backend (Go):** 
   - *Unit test* belum memadai (hanya ada struktur file tanpa *test file* yang aktif).
   - *Database* sudah berjalan dengan MySQL (terpisah antara kontrol dan gym).
   - Keamanan: Menggunakan `auth_socket` (koneksi lokal root) untuk akses MySQL; *hardened* dengan `PrivateTmp` dan `NoNewPrivileges`.
3. **Persiapan Play Store (Blocking Items):**
   - **Persistence:** Backend sudah memiliki sistem *service* `systemd`, namun perlu verifikasi apakah sudah *survive* pasca *reboot* sistem secara konsisten.
   - **Android Configuration:** File `AndroidManifest.xml` perlu disesuaikan dengan *icon* resmi dan *metadata* aplikasi sebelum *build* rilis.
   - **Documentation:** Dokumentasi rilis (Privacy Policy, ToS) belum ada di dalam *repository*.

## Rencana Tindakan Lanjut
1. **Testing:** Menjalankan *Integration Test* pada *backend* Go secara menyeluruh setelah *mocking* database yang lebih aman.
2. **Hardening Rilis:** Menyusun *release build* Android dan melakukan verifikasi konfigurasi *signing*.
3. **Dokumentasi:** Menyiapkan draft *Privacy Policy* dan *Terms of Service* untuk keperluan Play Store.
4. **Maintenance:** Memastikan *service* `gymslot-prod.service` berjalan otomatis dan memiliki mekanisme *fail-safe* yang jelas.

---
*Laporan ini dibuat berdasarkan pemeriksaan sistem dan kode pada tanggal 03 Desember 2026.*
