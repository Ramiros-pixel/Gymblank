# GymSlot Flutter

## Penyimpanan

Tanpa konfigurasi server, aplikasi tetap berjalan lokal dan menyimpan data di
SQLite perangkat. Untuk sinkronisasi antar-HP dan spreadsheet, build aplikasi
dengan URL Google Apps Script GymSlot dan OAuth Web Client ID:

```powershell
flutter pub get
flutter build apk --release `
  --dart-define=GYMSLOT_API_URL="https://script.google.com/macros/s/DEPLOYMENT_ID/exec" `
  --dart-define=GYMSLOT_GOOGLE_CLIENT_ID="WEB_CLIENT_ID.apps.googleusercontent.com"
```

APK ada di `build/app/outputs/flutter-apk/app-release.apk`. Tanpa dua nilai
tersebut, tombol masuk tetap memakai mode lokal dan tidak menyinkronkan data.

## Google Drive dan akses member

Owner menghubungkan akun Drive lalu membuat spreadsheet GymBooking. Backend
menyimpan tab jadwal, anggota, booking, dan kehadiran di spreadsheet milik
owner. Backend Apps Script mendapat akses editor ke file tersebut agar bisa
membaca dan menulis data; file tidak perlu dibagikan publik. OAuth token Drive
disimpan terpisah per user di Script Properties. Member login dengan Google,
membaca jadwal melalui backend, dan bisa melihat riwayat check-in miliknya di
layar **Booking Saya**.

Siapkan project Apps Script sesuai `../gym-slot-backend/README.md`, deploy Web
App yang dapat diakses aplikasi, isi Script Properties `GOOGLE_CLIENT_ID`,
`GOOGLE_CLIENT_SECRET`, `CONTROL_SPREADSHEET_ID`, dan `WEB_APP_URL`. Aktifkan
Drive API dan Sheets API pada project Google Cloud, daftarkan URL Web App
sebagai OAuth redirect URI, serta daftarkan SHA-1 Android untuk application ID
`com.example.gymslot`. Client ID Web yang sama dipakai pada Script Properties
dan saat build.

Pemakaian Google Drive/Sheets mengikuti kuota gratis Google yang berlaku dan
memerlukan internet. APK release saat ini ditandatangani debug key; untuk
publikasi atau penggunaan update jangka panjang, gunakan signing key sendiri.
