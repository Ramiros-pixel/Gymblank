# Panduan Build APK GymSlot

Gunakan dokumen ini untuk melakukan build APK rilis yang terintegrasi dengan backend Go (`ramirosservers.tail2d4b04.ts.net`).

## Prasyarat
1. Pastikan Flutter SDK sudah terpasang dan `flutter doctor` menunjukkan status OK untuk Android.
2. Pastikan Android SDK sudah terpasang.
3. Pastikan Anda berada di direktori root proyek: `/C:/Users/Asus/Kampus/Project kecil kecilan/Gymblank/gym_slot`.

## Perintah Build
Jalankan perintah berikut di terminal (PowerShell atau CMD):

```powershell
flutter build apk --release `
  --dart-define=GYMSLOT_API_URL="https://ramirosservers.tail2d4b04.ts.net/gymslot" `
  --dart-define=GYMSLOT_GOOGLE_CLIENT_ID="639855963221-5drifel0v6bdieuvek4il8qevio7qu75.apps.googleusercontent.com"
```

> [!IMPORTANT]
> Jika menggunakan PowerShell, tanda backtick (`) di akhir baris digunakan untuk *line continuation*. Jika menggunakan CMD, gunakan tanda caret (^).

## Lokasi Output
Setelah proses selesai, file APK akan tersedia di:
`build/app/outputs/flutter-apk/app-release.apk`

## Tips untuk Laptop dengan Spesifikasi Terbatas
- Tutup aplikasi berat lainnya (Chrome/Browser, aplikasi desain, dll.) sebelum menjalankan perintah build.
- Jika proses build *hang* atau lambat, pastikan ruang kosong di disk (Drive C:) minimal 5-10GB.
- Jangan menjalankan perintah build lebih dari satu kali secara bersamaan.
