# KosMate 🏠

**KosMate** adalah aplikasi pengelolaan kos berbasis **Flutter** dan **Dart Shelf API** yang membantu **pemilik kos** dan **penghuni** mengelola properti, kamar, penghuni, tagihan, pembayaran, serta pengaduan dalam satu tempat secara terstruktur.

Pengelolaan kos secara manual lewat chat dan catatan terpisah sering membuat status kamar, daftar penghuni, jatuh tempo tagihan, bukti pembayaran, dan laporan kerusakan sulit dilacak. KosMate menyatukan seluruh alur tersebut dengan pemisahan peran **Pemilik** dan **Penghuni**, sehingga pemilik mudah memantau operasional kos dan penghuni mudah mengakses informasi tempat tinggal serta status pembayarannya.

**Bagaimana aplikasi bekerja**

1. Pengguna mendaftar dan masuk sebagai **Pemilik** (`pemilik`) atau **Penghuni** (`penghuni`) dengan autentikasi **bcrypt + JWT** (token berlaku 24 jam).
2. **Pemilik** menambahkan **properti** dan **kamar**, lalu membuat **kode undangan** acak (berlaku 24 jam, sekali pakai) agar **penghuni** dapat terhubung langsung ke kamarnya.
3. **Pemilik** membuat dan mengelola **tagihan** bulanan. **Penghuni** mengajukan konfirmasi pembayaran (nominal penuh, metode transfer bank / e-wallet / tunai, tanggal, dan bukti teks/URL opsional), lalu **pemilik** menyetujui atau menolak pembayaran disertai alasan.
4. **Penghuni** dapat mengirim **keluhan/pengaduan** terkait kamar, lalu **pemilik** memproses, menyelesaikan, atau menolak keluhan beserta tanggapan.

**Batasan:** target utama **Android** (emulator maupun HP fisik) dan **Flutter Web** (Chrome), antarmuka berbahasa Indonesia, backend **Dart Shelf** dengan database **MySQL/MariaDB** lokal/LAN. Bukti pembayaran saat ini dicatat sebagai teks/URL (unggah file belum didukung).

Tugas Besar **Pengembangan Aplikasi Bergerak** — Kelompok 4, S1 Sistem Informasi, Fakultas Rekayasa Industri, Universitas Telkom.

---

## 1. Struktur proyek

Keterangan: A1–A5 = Anggota 1–5 pemilik berkas/folder.

```text
kosmate/
├── mobile/
│   ├── android/app/src/main/
│   │   └── AndroidManifest.xml          # izin INTERNET & usesCleartextTraffic      (A1)
│   ├── lib/
│   │   ├── main.dart                    # entry point Flutter                       (A2)
│   │   ├── models/
│   │   │   └── bill.dart                # model tagihan & pembayaran                (A4)
│   │   ├── pages/
│   │   │   ├── splash_page.dart         # pemulihan sesi login                      (A1, A2)
│   │   │   ├── login_page.dart          # halaman login                             (A1, A2)
│   │   │   ├── register_page.dart       # halaman registrasi & pilih role           (A1, A2)
│   │   │   ├── home_page.dart           # dashboard & navigasi berbasis role        (A2)
│   │   │   ├── property_detail_page.dart, edit_property_dialog.dart                 (A3)
│   │   │   ├── room_detail_page.dart, room_form_dialog.dart, room_tenants_page.dart (A3)
│   │   │   ├── owner_bills_page.dart, tenant_bills_page.dart                        (A4)
│   │   │   ├── bill_form_dialog.dart, payment_form_dialog.dart                      (A4)
│   │   │   └── complaints_page.dart, complaint_detail_page.dart, complaint_form_dialog.dart (A5)
│   │   ├── services/
│   │   │   ├── api_service.dart         # HTTP client (GET/POST/PUT/PATCH/DELETE)   (A1)
│   │   │   ├── auth_service.dart        # register, login, sesi SharedPreferences   (A1)
│   │   │   ├── bill_payment_service.dart # integrasi API tagihan & pembayaran       (A4)
│   │   │   └── complaint_service.dart   # integrasi API pengaduan                   (A5)
│   │   ├── theme/
│   │   │   └── app_theme.dart           # tema Material 3                           (A2)
│   │   ├── utils/
│   │   │   ├── api_config.dart          # baseUrl (--dart-define=API_BASE_URL)      (A1)
│   │   │   └── bill_payment_formatters.dart # formatter Rupiah, tanggal, status     (A4)
│   │   └── widgets/
│   │       ├── app_components.dart      # komponen UI reusable                      (A2)
│   │       ├── tenant_residence_card.dart # kartu tempat tinggal & kode undangan    (A3)
│   │       └── complaint_status.dart    # badge & label status pengaduan            (A5)
│   ├── test/                            # unit test & widget test Flutter           (semua)
│   └── pubspec.yaml
├── server/
│   ├── bin/
│   │   ├── server.dart                  # entry point API Shelf, CORS, port 8080    (A1)
│   │   └── test_database.dart           # cek koneksi MySQL kosmate_db              (A1)
│   ├── lib/
│   │   ├── config/database_config.dart  # pembacaan .env (DB & JWT_SECRET)          (A1)
│   │   ├── controllers/                 # auth, property, room, tenant, bill, payment, complaint (semua)
│   │   ├── database/                    # koneksi MySQL & repository per modul      (semua)
│   │   ├── middleware/                  # auth_middleware (JWT) & role_middleware   (A1)
│   │   ├── models/user.dart             # model user                                (A1)
│   │   ├── routes/                      # definisi route API per modul              (semua)
│   │   └── services/                    # auth_service, jwt_service, password_service (A1)
│   ├── sql/
│   │   ├── 001_tenant_invitations.sql   # migrasi tabel tenant_invitations          (A3)
│   │   ├── 002_bills_and_payments.sql   # migrasi tabel bills & payments            (A4)
│   │   └── 003_complaints.sql           # migrasi tabel complaints                  (A5)
│   ├── test/                            # test backend & integrasi database         (semua)
│   ├── .env                             # konfigurasi lokal (jangan di-commit)
│   └── pubspec.yaml
├── docs/
│   ├── API_DOCUMENTATION.md             # dokumentasi lengkap endpoint API
│   ├── BILLS_PAYMENTS_TEST_REPORT.md    # laporan hasil uji integrasi DB Bills & Payments
│   ├── FIREBASE_PERFORMANCE_TEST_REPORT.md # laporan uji performa Firebase Test Lab
│   ├── PROPERTY_ROOM_TENANT_TEST_REPORT.md # laporan uji Property, Room & Tenant
│   └── screenshots/                     # bukti screenshot hasil output
└── README.md
```

---

## 2. Pembagian modul

Setiap anggota bertanggung jawab atas modulnya dari sisi backend sampai antarmuka Flutter.

| Peran     | Modul                    | Tanggung jawab utama                                                                                                                                              | Folder/berkas utama                                                                                                                                                                    |
| --------- | ------------------------ | ----------------------------------------------------------------------------------------------------------------------------------------------------------------- | -------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| Anggota 1 | Backend & Authentication | API backend Shelf, konfigurasi database `.env`, register, login, bcrypt, JWT, middleware, CORS, `ApiService`, `ApiConfig` (`--dart-define`)                       | `server/bin/`, `server/lib/{config,middleware,services}/`, `auth_*`, `mobile/lib/services/{api,auth}_service.dart`, `mobile/lib/utils/api_config.dart`, `AndroidManifest.xml`          |
| Anggota 2 | UI/UX & Dashboard        | Perancangan UI/UX, tema Material 3, splash, login/register UI, dashboard pemilik & penghuni, navigasi berbasis role, komponen antarmuka reusable                  | `mobile/lib/main.dart`, `mobile/lib/theme/`, `mobile/lib/widgets/app_components.dart`, `mobile/lib/pages/{splash,login,register,home}_page.dart`                                       |
| Anggota 3 | Property, Room & Tenant  | CRUD properti kos, CRUD kamar, kode undangan penghuni 24 jam, join kamar, info tempat tinggal penghuni, checkout penghuni                                         | `property_*`, `room_*`, `tenant_*`, `server/sql/001_tenant_invitations.sql`, `tenant_residence_card.dart`                                                                              |
| Anggota 4 | Bills & Payments         | Pembuatan/ubah/hapus tagihan, filter periode, konfirmasi pembayaran penghuni, verifikasi (approve/reject + alasan) pemilik, riwayat pembayaran & uji integrasi DB | `bill_*`, `payment_*`, `server/sql/002_bills_and_payments.sql`, `mobile/lib/models/bill.dart`, `owner_bills_page.dart`, `tenant_bills_page.dart`, `docs/BILLS_PAYMENTS_TEST_REPORT.md` |
| Anggota 5 | Complaint Management     | Pengiriman pengaduan penghuni, riwayat & detail pengaduan, filter status, pembaruan status (diproses/selesai/ditolak + tanggapan) oleh pemilik                    | `complaint_*`, `server/sql/003_complaints.sql`, `complaint_status.dart`, `complaints_page.dart`, `complaint_detail_page.dart`, `complaint_form_dialog.dart`                            |

### Data anggota

| No  | Nama                     | NIM          | Peran                                |
| --- | ------------------------ | ------------ | ------------------------------------ |
| 1   | Faris Khansa Fayzi       | 102022300415 | Anggota 1 — Backend & Authentication |
| 2   | Noviardha Fitri Yuldhari | 102022300274 | Anggota 2 — UI/UX & Dashboard        |
| 3   | M. Alvi Choirudin        | 102022300326 | Anggota 3 — Property, Room & Tenant  |
| 4   | Avanindra Wira Wicaksana | 102022300348 | Anggota 4 — Bills & Payments         |
| 5   | Rohelio Marusi Saputra   | 102022340241 | Anggota 5 — Complaint Management     |

Dokumentasi endpoint lengkap ada di [`docs/API_DOCUMENTATION.md`](docs/API_DOCUMENTATION.md). Laporan pengujian integrasi database tagihan & pembayaran ada di [`docs/BILLS_PAYMENTS_TEST_REPORT.md`](docs/BILLS_PAYMENTS_TEST_REPORT.md), laporan pengujian Property, Room & Tenant ada di [`docs/PROPERTY_ROOM_TENANT_TEST_REPORT.md`](docs/PROPERTY_ROOM_TENANT_TEST_REPORT.md), dan laporan uji performa Firebase Test Lab ada di [`docs/FIREBASE_PERFORMANCE_TEST_REPORT.md`](docs/FIREBASE_PERFORMANCE_TEST_REPORT.md).

---

## 3. Fitur

| Fitur                                                                                                                   | Role     | Modul         |
| ----------------------------------------------------------------------------------------------------------------------- | -------- | ------------- |
| Registrasi akun (pilih role pemilik/penghuni) & login dengan bcrypt + JWT                                               | Semua    | Anggota 1 & 2 |
| Pemulihan sesi otomatis, penyimpanan token aman (`flutter_secure_storage`), & auto-logout saat `401` / sesi kedaluwarsa | Semua    | Anggota 1 & 2 |
| Dashboard ringkasan kamar & navigasi berbasis role                                                                      | Semua    | Anggota 2     |
| Profil pengguna, notifikasi pengingat uji, & keluar dari akun                                                           | Semua    | Anggota 2     |
| CRUD properti kos (daftar, detail, tambah, ubah, hapus)                                                                 | Pemilik  | Anggota 3     |
| CRUD kamar kos (daftar per properti, detail, tambah, ubah, hapus, status)                                               | Pemilik  | Anggota 3     |
| Buat kode undangan kamar (berlaku 24 jam, sekali pakai) & checkout penghuni                                             | Pemilik  | Anggota 3     |
| Gabung kamar kos via kode undangan & lihat informasi tempat tinggal                                                     | Penghuni | Anggota 3     |
| Buat, ubah (`unpaid`), hapus (`unpaid`), & lihat detail tagihan + filter periode                                        | Pemilik  | Anggota 4     |
| Lihat daftar & detail tagihan sendiri, notifikasi pengingat jatuh tempo, & ajukan konfirmasi pembayaran                 | Penghuni | Anggota 4     |
| Verifikasi pembayaran (`approve` / `reject` dengan alasan wajib)                                                        | Pemilik  | Anggota 4     |
| Riwayat pembayaran & filter periode / status menunggu verifikasi                                                        | Semua    | Anggota 4     |
| Kirim keluhan fasilitas kamar + filter status & detail tanggapan                                                        | Penghuni | Anggota 5     |
| Kelola keluhan penghuni (diproses, selesai, ditolak + tanggapan)                                                        | Pemilik  | Anggota 5     |

### Ringkasan endpoint API

Base URL lokal: `http://localhost:8080/api` (detail request/response ada di [`docs/API_DOCUMENTATION.md`](docs/API_DOCUMENTATION.md)).

| Modul                | Prefix Endpoint                         | Autentikasi                  |
| -------------------- | --------------------------------------- | ---------------------------- |
| Health               | `/api/health`                           | Tidak                        |
| Auth                 | `/api/auth/register`, `/api/auth/login` | Tidak                        |
| Protected (uji role) | `/api/protected/pemilik`                | JWT (`pemilik`)              |
| Property             | `/api/properties/`                      | JWT (`pemilik`)              |
| Room                 | `/api/rooms/`                           | JWT (`pemilik`)              |
| Tenant               | `/api/tenants/`                         | JWT (`pemilik` / `penghuni`) |
| Bills                | `/api/bills/`                           | JWT (`pemilik` / `penghuni`) |
| Payments             | `/api/payments/`                        | JWT (`pemilik` / `penghuni`) |
| Complaints           | `/api/complaints/`                      | JWT (`pemilik` / `penghuni`) |

---

## 4. Teknologi & prasyarat

**Teknologi:**

- **Mobile:** Flutter (Dart) · Material 3 · `http` · `flutter_secure_storage` · `shared_preferences` · `flutter_local_notifications`
- **Backend:** Dart · `shelf` · `shelf_router` · `dart_jsonwebtoken` (JWT) · `bcrypt` · `dotenv` · `crypto`
- **Database:** MySQL / MariaDB (`mysql_dart`) · XAMPP

**Prasyarat di laptop:**

| Kebutuhan               | Cek / keterangan                                                                   |
| ----------------------- | ---------------------------------------------------------------------------------- |
| Flutter SDK             | `flutter --version`, periksa kesiapan dengan `flutter doctor`                      |
| Dart SDK **3.13.4+**    | `dart --version` (untuk backend `server/`)                                         |
| Android Studio          | Android SDK, emulator, Gradle. Jalankan `flutter doctor --android-licenses` sekali |
| XAMPP (MySQL / MariaDB) | Jalankan service MySQL di port `3306`                                              |
| Git                     | `git --version`                                                                    |
| Perangkat uji           | Google Chrome, Android Emulator, atau HP Android                                   |

---

## 5. Cara menjalankan

### 5.1 Siapkan database MySQL

1. Jalankan **MySQL** melalui **XAMPP Control Panel**.
2. Buat database bernama `kosmate_db` (lewat phpMyAdmin atau CLI MySQL).
3. Pastikan tabel dasar (`users`, `properties`, `rooms`, `tenants`) sudah tersedia di `kosmate_db`, lalu jalankan file migrasi SQL di folder `server/sql/`:
   - `server/sql/001_tenant_invitations.sql`
   - `server/sql/002_bills_and_payments.sql`
   - `server/sql/003_complaints.sql`

Contoh melalui PowerShell (XAMPP di `C:\xampp\mysql\bin\mysql.exe`):

```powershell
Get-Content -Raw "server\sql\001_tenant_invitations.sql" | & "C:\xampp\mysql\bin\mysql.exe" -u root
Get-Content -Raw "server\sql\002_bills_and_payments.sql" | & "C:\xampp\mysql\bin\mysql.exe" -u root
Get-Content -Raw "server\sql\003_complaints.sql" | & "C:\xampp\mysql\bin\mysql.exe" -u root
```

### 5.2 Konfigurasi environment backend

Buat file `server/.env` dengan isi berikut (sesuaikan dengan MySQL lokal masing-masing):

```env
DB_HOST=localhost
DB_PORT=3306
DB_NAME=kosmate_db
DB_USER=root
DB_PASSWORD=

JWT_SECRET=GANTI_DENGAN_SECRET_RANDOM_MINIMAL_32_KARAKTER
```

**Catatan:** `JWT_SECRET` wajib minimal **32 karakter**. Jangan mengunggah file `.env` ke GitHub.

Uji koneksi database:

```bash
cd server
dart pub get
dart run bin/test_database.dart
```

Output yang diharapkan:

```text
Koneksi database berhasil!
Database aktif: kosmate_db
```

### 5.3 Jalankan backend API

Buka terminal pertama di folder `server/`:

```bash
cd server
dart run bin/server.dart
```

Jika berhasil, akan tampil:

```text
KosMate API running at http://localhost:8080
```

Cek di browser: `http://localhost:8080/api/health` → mengembalikan `{"status":"success","message":"KosMate API is running"}`. Biarkan terminal backend tetap berjalan selama aplikasi digunakan.

### 5.4 Jalankan aplikasi Flutter

Buka terminal kedua di folder `mobile/`:

```bash
cd mobile
flutter pub get
flutter devices
```

Pilih salah satu target berikut:

**a. Google Chrome (Flutter Web)** — otomatis memakai `http://localhost:8080/api`:

```bash
flutter run -d chrome
```

**b. Android Emulator** — otomatis memakai `http://10.0.2.2:8080/api`:

```bash
flutter run
```

**c. HP Fisik (Android)** — gunakan `--dart-define=API_BASE_URL` dengan IP LAN komputer yang menjalankan backend:

```bash
# Cek IP LAN laptop di Windows: ipconfig (lihat IPv4 Address pada Wi-Fi)
flutter run --dart-define=API_BASE_URL=http://<IP_LAN_KOMPUTER>:8080/api
```

Contoh:

```bash
flutter run --dart-define=API_BASE_URL=http://192.168.1.25:8080/api
```

- **Lewat kabel USB:** aktifkan **Opsi pengembang → USB debugging** (di Xiaomi aktifkan juga _Instal melalui USB_), colok kabel, ketuk **Izinkan** di HP, lalu jalankan perintah di atas.
- **Lewat Wi-Fi (Android 11+, satu jaringan):** `adb pair <IP>:<port-pairing>` → `adb connect <IP>:<port-utama>` → jalankan perintah di atas.
- Pastikan HP dan komputer backend berada di jaringan Wi-Fi yang sama dan port `8080` diizinkan firewall Windows.

**d. Build APK Rilis** (untuk demo atau dibagikan):

```bash
flutter build apk --release --dart-define=API_BASE_URL=http://<IP_LAN_KOMPUTER>:8080/api
# hasil: mobile/build/app/outputs/flutter-apk/app-release.apk → salin ke HP → instal
```

`mobile/android/app/src/main/AndroidManifest.xml` sudah menyertakan izin `INTERNET`, `usesCleartextTraffic="true"` untuk HTTP lokal/LAN saat demo, dan nama aplikasi **KosMate**.

**Perintah selama `flutter run` berjalan:** `r` untuk hot reload, `R` untuk hot restart, `q` untuk berhenti.

---

## 6. Pengujian (testing)

### 6.1 Unit test & widget test Flutter (otomatis)

Berjalan lokal dengan HTTP mock dan tanpa perlu koneksi server/database:

```bash
cd mobile
flutter analyze
flutter test
```

| File                                         | Pemilik       | Yang diuji                                                                                                                                                           |
| -------------------------------------------- | ------------- | -------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `mobile/test/api_config_test.dart`           | Anggota 1     | Override `API_BASE_URL`, normalisasi spasi/trailing slash, fallback web & Android (3 test)                                                                           |
| `mobile/test/bills_payments_test.dart`       | Anggota 4     | Formatter Rupiah, tanggal, label status, parsing model tagihan & pembayaran (5 test)                                                                                 |
| `mobile/test/complaints_test.dart`           | Anggota 5     | Validasi kirim keluhan, filter status, batasan role, alasan penolakan, retry error server (5 test)                                                                   |
| `mobile/test/session_test.dart`              | Anggota 1 & 2 | Sesi kedaluwarsa kembali ke login, sesi valid ke dashboard, logout saat gagal memuat data, simpan token di secure storage, auto-clear & callback saat `401` (5 test) |
| `mobile/test/notification_service_test.dart` | Anggota 1 & 4 | Tombol pengingat tagihan mengirim notifikasi lokal & menampilkan fallback saat izin ditolak (2 test)                                                                 |
| `mobile/test/tenant_bills_page_test.dart`    | Anggota 4     | Render tagihan `unpaid` beserta tombol **Bayar** tanpa error layout (1 test)                                                                                         |
| `mobile/test/widget_test.dart`               | Anggota 2 & 4 | Validasi form login, navigasi register & pilih role, dashboard pemilik & penghuni (4 test)                                                                           |
| `mobile/test/property_room_tenant_test.dart` | Anggota 3     | Validasi form properti, validasi form kamar, dan informasi tempat tinggal penghuni (3 test)                                                                          |

**Output yang diharapkan:**

```text
No issues found!
00:13 +25: All tests passed!
```

### 6.2 Test backend & integrasi database (otomatis)

Pastikan MySQL lokal (`kosmate_db`) aktif dan `server/.env` sudah dikonfigurasi sebelum menjalankan `server/test/bills_payments_test.dart`:

```bash
cd server
dart analyze
dart test
```

| File                                   | Pemilik   | Yang diuji                                                                                                                                                                                         |
| -------------------------------------- | --------- | -------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `server/test/server_test.dart`         | Anggota 1 | Smoke test dasar backend (1 test)                                                                                                                                                                  |
| `server/test/complaint_test.dart`      | Anggota 5 | Hak akses, kirim keluhan, filter status, pembaruan status, alasan penolakan, konflik status (14 test)                                                                                              |
| `server/test/bills_payments_test.dart` | Anggota 4 | Uji integrasi nyata terhadap `BillRoute`, `PaymentRoute`, dan MySQL `kosmate_db` mencakup seluruh 33 skenario `BP-OWN-01` s.d. `BP-ACL-08` dengan data uji terisolasi & cleanup otomatis (30 test) |
| `server/test/property_room_test.dart`  | Anggota 3 | CRUD properti dan kamar, validasi data, serta hak akses (12 test)                                                                                                                                  |
| `server/test/tenant_test.dart`         | Anggota 3 | Undangan, join kamar, kapasitas, validasi kode, dan checkout (8 test)                                                                                                                              |

**Output yang diharapkan:**

```text
No issues found!
00:00 +45: All tests passed!
```

Rincian lengkap 33 skenario dan hasil aktual pengujian tagihan & pembayaran tersedia di [`docs/BILLS_PAYMENTS_TEST_REPORT.md`](docs/BILLS_PAYMENTS_TEST_REPORT.md).

### 6.3 Black box testing (manual)

Jalankan berurutan menggunakan dua akun uji (Pemilik dan Penghuni):

| ID    | Langkah singkat                                                         | Hasil yang diharapkan                                                                     |
| ----- | ----------------------------------------------------------------------- | ----------------------------------------------------------------------------------------- |
| TC-01 | Daftar akun baru sebagai Pemilik                                        | Akun tersimpan, diarahkan ke halaman login                                                |
| TC-02 | Login dengan sandi salah                                                | Muncul pesan error kredensial tidak valid                                                 |
| TC-03 | Login sebagai Pemilik                                                   | Masuk ke dashboard pemilik ("Halo, \<nama\>")                                             |
| TC-04 | Tab Properti → Tambah properti baru                                     | Properti tampil di daftar dan dropdown aktif                                              |
| TC-05 | Tab Kamar → Tambah kamar baru                                           | Kamar tampil di daftar dengan status **Tersedia**                                         |
| TC-06 | Detail Kamar → Kelola Penghuni → Buat Kode Undangan                     | Muncul kode acak 22 karakter (berlaku 24 jam)                                             |
| TC-07 | Daftar & login sebagai Penghuni → Masukkan Kode Undangan                | Info kos, kamar, harga, dan pemilik tampil di Beranda                                     |
| TC-08 | Pemilik → Tagihan → Buat tagihan untuk penghuni aktif                   | Tagihan tersimpan berstatus **Belum Dibayar**                                             |
| TC-09 | Penghuni → Tagihan → Bayar (nominal penuh, metode, bukti opsional)      | Status berubah menjadi **Menunggu Konfirmasi**                                            |
| TC-10 | Pemilik → Tagihan → tab Menunggu → Tolak (tanpa alasan / dengan alasan) | Tanpa alasan ditolak; dengan alasan status jadi **Ditolak** dan alasan tampil di penghuni |
| TC-11 | Penghuni kirim ulang pembayaran → Pemilik Setujui                       | Status pembayaran **Lunas**, tagihan tampil di tab **Riwayat**                            |
| TC-12 | Penghuni → Keluhan → Buat keluhan baru                                  | Keluhan tampil dengan status **Menunggu**                                                 |
| TC-13 | Pemilik → Keluhan → Ubah status ke Diproses / Selesai                   | Status dan tanggapan terperbarui di sisi penghuni                                         |
| TC-14 | Instal APK rilis di HP fisik dengan `API_BASE_URL` IP LAN               | Aplikasi terhubung ke backend tanpa error koneksi                                         |

### 6.4 Kriteria lulus

- [x] `dart analyze` & `dart test` (`server/`) → `No issues found!` & `45/45 All tests passed!`
- [x] `flutter analyze` & `flutter test` (`mobile/`) → `No issues found!` & `25/25 All tests passed!`
- [x] Seluruh 33 skenario integrasi DB Bills & Payments (`BP-OWN-01` s.d. `BP-ACL-08`) berstatus **PASS**
- [x] Build APK rilis dengan izin `INTERNET` & `--dart-define=API_BASE_URL` berhasil (`app-release.apk`)
- [x] Uji performa Firebase Test Lab (Robo Test, Pixel 5 / Android 11) **Passed** — startup `1s 119ms`, 116 aksi, 0 crash ([laporan](docs/FIREBASE_PERFORMANCE_TEST_REPORT.md))
- [ ] Uji manual menyeluruh di HP fisik & kelengkapan screenshot di `docs/screenshots/`

---

## 7. Hasil output

Simpan screenshot hasil uji di folder `docs/screenshots/` dengan nama berkas sesuai kolom kedua. Gambar akan tampil otomatis di tabel ini setelah berkasnya di-push.

| Nama fitur             | Bukti screenshot                                                                             | Penjelasan layar yang tampil                                                                                                   |
| ---------------------- | -------------------------------------------------------------------------------------------- | ------------------------------------------------------------------------------------------------------------------------------ |
| Splash                 | <img src="docs/screenshots/01_splash.png" width="180" alt="Splash">                          | Latar bersih dengan logo KosMate saat aplikasi memeriksa dan memulihkan sesi login.                                            |
| Login                  | <img src="docs/screenshots/02_login.png" width="180" alt="Login">                            | Form email & kata sandi dengan tombol Masuk dan tautan ke halaman registrasi.                                                  |
| Registrasi             | <img src="docs/screenshots/03_register.png" width="180" alt="Registrasi">                    | Pilihan role **Pemilik** / **Penghuni**, form nama, email, telepon opsional, dan kata sandi (TC-01).                           |
| Dashboard Pemilik      | <img src="docs/screenshots/04_owner_dashboard.png" width="180" alt="Dashboard Pemilik">      | Dropdown properti aktif, ringkasan jumlah kamar (total, tersedia, terisi, perbaikan), dan daftar kamar terbaru (TC-03).        |
| Properti & Kamar       | <img src="docs/screenshots/05_properties_rooms.png" width="180" alt="Properti dan Kamar">    | Daftar properti serta daftar/detail kamar lengkap dengan aksi tambah, ubah, dan hapus (TC-04, TC-05).                          |
| Kode Undangan          | <img src="docs/screenshots/06_invitation_code.png" width="180" alt="Kode Undangan">          | Dialog kode undangan 22 karakter di halaman Kelola Penghuni dengan tombol Salin Kode (TC-06).                                  |
| Dashboard Penghuni     | <img src="docs/screenshots/07_tenant_dashboard.png" width="180" alt="Dashboard Penghuni">    | Kartu tempat tinggal berisi nama kos, kamar, harga, kontak pemilik, serta akses cepat Tagihan & Keluhan (TC-07).               |
| Buat Tagihan (Pemilik) | <img src="docs/screenshots/08_create_bill.png" width="180" alt="Buat Tagihan">               | Form pemilihan properti, kamar, penghuni aktif, judul, periode `YYYY-MM`, nominal, dan jatuh tempo (TC-08).                    |
| Tagihan Penghuni       | <img src="docs/screenshots/09_tenant_bills.png" width="180" alt="Tagihan Penghuni">          | Daftar tagihan penghuni dengan filter periode, nominal, status, tombol Detail, dan tombol **Bayar** (TC-09).                   |
| Konfirmasi Pembayaran  | <img src="docs/screenshots/10_payment_confirm.png" width="180" alt="Konfirmasi Pembayaran">  | Dialog pengajuan pembayaran dengan metode (transfer bank / e-wallet / tunai), tanggal, URL/catatan bukti, dan catatan (TC-09). |
| Verifikasi Pembayaran  | <img src="docs/screenshots/11_verify_payment.png" width="180" alt="Verifikasi Pembayaran">   | Tab **Menunggu** di halaman pemilik dengan tombol **Tolak** (wajib alasan) dan **Setujui** (TC-10, TC-11).                     |
| Keluhan (Penghuni)     | <img src="docs/screenshots/12_tenant_complaints.png" width="180" alt="Keluhan Penghuni">     | Daftar keluhan dengan filter status dan dialog pembuatan keluhan baru (TC-12).                                                 |
| Tindak Lanjut Keluhan  | <img src="docs/screenshots/13_owner_complaints.png" width="180" alt="Tindak Lanjut Keluhan"> | Detail keluhan di akun pemilik dengan aksi ubah status (Diproses/Selesai/Ditolak) dan tanggapan (TC-13).                       |
| Profil & Logout        | <img src="docs/screenshots/14_profile.png" width="180" alt="Profil">                         | Informasi nama, email, jenis akun, dan tombol Keluar dari akun.                                                                |
| Pengujian Otomatis     | <img src="docs/screenshots/15_automated_test.png" width="180" alt="Pengujian Otomatis">      | Output terminal `dart test` (`45/45`) dan `flutter test` (`25/25`) diakhiri `All tests passed!`.                               |

---

## 8. Alur kerja Git

| Cabang                         | Fungsi                               |
| ------------------------------ | ------------------------------------ |
| `main`                         | Branch utama / integrasi stabil      |
| `feature/auth-backend`         | Anggota 1 — Backend & Authentication |
| `feature/ui-dashboard`         | Anggota 2 — UI/UX & Dashboard        |
| `feature/property-room-tenant` | Anggota 3 — Property, Room & Tenant  |
| `feat/tagihan-pembayaran`      | Anggota 4 — Bills & Payments         |
| `feature/complaints`           | Anggota 5 — Complaint Management     |

```bash
git switch main && git pull origin main
git switch -c feature/nama-fitur
# ubah kode → jalankan analyzer & test
git status
git add . && git commit -m "feat: deskripsi fitur"
git push -u origin feature/nama-fitur
# buka Pull Request ke main di GitHub → review → merge
```

**Jangan di-commit:** `server/.env`, `build/`, `.dart_tool/` (sudah diatur di `.gitignore`).

---

## 9. Masalah yang sering muncul

| Gejala                                                                             | Penyebab & solusi                                                                                                                                                                               |
| ---------------------------------------------------------------------------------- | ----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `JWT_SECRET belum dikonfigurasi` / `minimal 32 karakter`                           | Periksa isi `server/.env` dan pastikan `JWT_SECRET` minimal 32 karakter (5.2)                                                                                                                   |
| Koneksi database gagal                                                             | Pastikan MySQL XAMPP aktif di port `3306`, database `kosmate_db` ada, serta `DB_USER`/`DB_PASSWORD` di `server/.env` sesuai                                                                     |
| `Terjadi kesalahan pada server` (HTTP 500) pada fitur undangan / tagihan / keluhan | Tabel migrasi belum dibuat. Jalankan ketiga file SQL di `server/sql/` ke `kosmate_db` (5.1)                                                                                                     |
| `ClientFailed to fetch` / CORS policy error di Chrome                              | Pastikan backend berjalan di port `8080`, gunakan `http://localhost:8080/api`, lalu cek middleware CORS di `server/bin/server.dart`                                                             |
| HP fisik tidak bisa konek ke API                                                   | Jangan pakai `localhost` atau `10.0.2.2`. Gunakan `--dart-define=API_BASE_URL=http://<IP_LAN_KOMPUTER>:8080/api` (5.4c), pastikan satu Wi-Fi, dan izinkan port `8080` di firewall Windows       |
| APK rilis gagal akses jaringan HTTP                                                | Pastikan `<uses-permission android:name="android.permission.INTERNET"/>` dan `android:usesCleartextTraffic="true"` ada di `mobile/android/app/src/main/AndroidManifest.xml` (sudah ditambahkan) |
| Port `8080` sudah digunakan                                                        | Hentikan proses lain yang memakai port `8080` sebelum menjalankan `dart run bin/server.dart`                                                                                                    |
| `INSTALL_FAILED_USER_RESTRICTED` (Xiaomi)                                          | Aktifkan **Instal melalui USB** di Opsi pengembang, lalu ketuk **Instal** di pop-up HP                                                                                                          |
| `adb: command not found` / `adb connect` gagal                                     | Tambahkan folder `platform-tools` Android SDK ke `PATH`; pastikan memakai port halaman utama _Debugging nirkabel_ (bukan port pairing)                                                          |
| Error dependency Flutter / Dart                                                    | Jalankan `flutter pub get` di `mobile/` atau `dart pub get` di `server/`                                                                                                                        |
