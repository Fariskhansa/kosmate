# KosMate Mobile

Aplikasi Flutter KosMate untuk pemilik kos dan penghuni.

## Menjalankan aplikasi

1. Jalankan backend dari folder `server`:

   ```powershell
   dart run bin/server.dart
   ```

2. Dari folder `mobile`, jalankan aplikasi:

   ```powershell
   flutter run
   ```

Alamat API untuk Android Emulator diatur ke `http://10.0.2.2:8080/api` pada
`lib/utils/api_config.dart`. Sesuaikan alamat tersebut untuk perangkat atau
platform lain.

## Cakupan UI

- Login dan registrasi untuk role pemilik maupun penghuni.
- Dashboard pemilik dengan ringkasan properti dan kamar dari API.
- Daftar properti, pemilihan properti aktif, dan pembuatan properti.
- Dashboard penghuni, navigasi role-aware, profil, dan keluar akun.
- Tagihan, undangan penghuni, dan keluhan ditampilkan sebagai status informatif
  karena endpoint backend untuk fitur-fitur tersebut belum tersedia.

## Pemeriksaan

```powershell
flutter test
dart analyze lib test
```
