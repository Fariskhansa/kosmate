# KosMate

**KosMate** adalah aplikasi pengelolaan kos yang membantu pemilik kos dan penghuni dalam mengelola informasi serta aktivitas tempat tinggal secara lebih terstruktur.

## 1. Teknologi yang Digunakan

### Mobile Application
- Flutter
- Dart
- HTTP
- Shared Preferences

### Backend
- Dart
- Shelf
- Shelf Router
- JWT Authentication
- bcrypt

### Database
- MySQL / MariaDB
- XAMPP

## 2. Struktur Folder

```text
kosmate/
├── docs/
│   └── API_DOCUMENTATION.md
├── mobile/
│   └── lib/
│       ├── models/
│       ├── pages/
│       ├── services/
│       ├── theme/
│       ├── utils/
│       ├── widgets/
│       └── main.dart
├── server/
│   ├── bin/
│   │   └── server.dart
│   ├── lib/
│   │   ├── config/
│   │   ├── controllers/
│   │   ├── database/
│   │   ├── middleware/
│   │   ├── models/
│   │   ├── routes/
│   │   └── services/
│   ├── test/
│   ├── .env
│   └── pubspec.yaml
└── README.md
```

## 3. Persiapan Environment

Pastikan setiap anggota kelompok sudah menginstal:

- Flutter SDK
- Dart SDK
- Git
- XAMPP
- Visual Studio Code
- Google Chrome atau Android Emulator

Periksa instalasi Flutter:

```bash
flutter doctor
```

Periksa Git:

```bash
git --version
```

## 4. Clone Repository

Clone repository:

```bash
git clone https://github.com/Fariskhansa/kosmate.git
```

Masuk ke folder project:

```bash
cd kosmate
```

## 5. Konfigurasi Database

1. Jalankan Apache (jika diperlukan) dan MySQL melalui XAMPP.
2. Buat database dengan nama:

```text
kosmate_db
```

3. Pastikan konfigurasi database sesuai dengan environment lokal masing-masing.

## 6. Konfigurasi Environment Backend

Buat file `.env` di dalam folder `server/`.

Lokasi:

```text
server/.env
```

Isi dengan konfigurasi berikut:

```env
DB_HOST=localhost
DB_PORT=3306
DB_NAME=kosmate_db
DB_USER=root
DB_PASSWORD=

JWT_SECRET=GANTI_DENGAN_SECRET_RANDOM_MILIK_SENDIRI
```

**Catatan:**
- Sesuaikan `DB_USER` dan `DB_PASSWORD` dengan konfigurasi MySQL lokal.
- `JWT_SECRET` wajib diisi dengan secret acak minimal 32 karakter.
- Setiap anggota kelompok harus menggunakan `.env` milik sendiri.
- Jangan mengunggah `.env` ke GitHub.
- Jangan membagikan JWT secret atau password database.

## 7. Menjalankan Backend

Buka terminal pertama:

```bash
cd server
```

Install dependencies:

```bash
dart pub get
```

Jalankan backend:

```bash
dart run bin/server.dart
```

Jika berhasil, akan muncul:

```text
KosMate API running at http://localhost:8080
```

Tes API melalui browser:

```text
http://localhost:8080/api/health
```

Response yang diharapkan:

```json
{
  "status": "success",
  "message": "KosMate API is running"
}
```

Biarkan terminal backend tetap berjalan selama aplikasi digunakan.

## 8. Menjalankan Flutter

Buka terminal kedua:

```bash
cd mobile
```

Install dependencies:

```bash
flutter pub get
```

### Menjalankan di Google Chrome

```bash
flutter run -d chrome
```

Untuk Flutter Web, gunakan alamat backend:

```text
http://localhost:8080/api
```

### Menjalankan di Android Emulator

```bash
flutter run
```

Untuk Android Emulator, gunakan alamat backend:

```text
http://10.0.2.2:8080/api
```

**Penting:** `localhost` digunakan untuk Chrome, sedangkan `10.0.2.2` digunakan untuk Android Emulator ketika backend berjalan di komputer yang sama.

### Menjalankan di HP Fisik (Android)

Gunakan `--dart-define=API_BASE_URL` dengan IP LAN komputer yang menjalankan backend:

```bash
flutter run --dart-define=API_BASE_URL=http://<IP_LAN_KOMPUTER>:8080/api
```

Contoh:

```bash
flutter run --dart-define=API_BASE_URL=http://192.168.1.25:8080/api
```

### Build APK Rilis

```bash
flutter build apk --release --dart-define=API_BASE_URL=http://<IP_LAN_KOMPUTER>:8080/api
```

**Catatan untuk HP fisik:**
- Pastikan HP dan komputer backend berada di jaringan Wi-Fi yang sama (atau gunakan URL publik/tunnel).
- Pastikan port `8080` diizinkan pada firewall Windows.
- `AndroidManifest.xml` sudah menyertakan izin `INTERNET` dan `usesCleartextTraffic="true"` untuk koneksi HTTP lokal saat presentasi/demo.

## 9. Authentication

Backend menyediakan fitur autentikasi dengan:

- Register akun.
- Login akun.
- Password hashing menggunakan bcrypt.
- JWT sebagai token autentikasi.
- Middleware untuk memvalidasi token.
- Role-based access control.

Role yang tersedia:

| Role | Keterangan |
|---|---|
| pemilik | Pengelola properti kos |
| penghuni | Penghuni kos |

Token JWT digunakan untuk mengakses endpoint yang membutuhkan autentikasi.

## 10. API yang Sudah Tersedia

| Modul | Method | Endpoint |
|---|---|---|
| Health | GET | `/api/health` |
| Register | POST | `/api/auth/register` |
| Login | POST | `/api/auth/login` |
| Protected | GET | `/api/protected/` |
| Property | GET | `/api/properties/` |
| Property | GET | `/api/properties/:id` |
| Property | POST | `/api/properties/` |
| Property | PUT | `/api/properties/:id` |
| Property | DELETE | `/api/properties/:id` |
| Room | GET | `/api/rooms/property/:propertyId` |
| Room | POST | `/api/rooms/property/:propertyId` |
| Room | GET | `/api/rooms/:id` |
| Room | PUT | `/api/rooms/:id` |
| Room | DELETE | `/api/rooms/:id` |
| Complaint | POST | `/api/complaints/` |
| Complaint | GET | `/api/complaints/` |
| Complaint | GET | `/api/complaints/:id` |
| Complaint | PUT | `/api/complaints/:id/status` |

Untuk detail request, response, dan contoh penggunaan API, lihat:

`docs/API_DOCUMENTATION.md`

## 11. CORS untuk Flutter Web

Backend sudah menggunakan CORS middleware agar Flutter Web dapat berkomunikasi dengan API.

Pada konfigurasi development saat ini, origin localhost dan 127.0.0.1 diperbolehkan.

Jika muncul error CORS:

1. Pastikan backend berjalan.
2. Periksa konfigurasi CORS di `server/bin/server.dart`.
3. Pastikan URL API sesuai dengan perangkat yang digunakan.
4. Restart backend setelah mengubah konfigurasi.

## 12. Git Workflow

Sebelum mulai mengerjakan fitur, ambil perubahan terbaru dari GitHub:

```bash
git switch main
git pull origin main
```

Buat branch baru untuk pekerjaan masing-masing:

```bash
git switch -c feature/nama-fitur
```

Setelah selesai mengerjakan fitur:

```bash
git status
git add .
git commit -m "feat: deskripsi fitur"
git push -u origin feature/nama-fitur
```

Selanjutnya buat Pull Request ke branch `main` melalui GitHub.

### Aturan Kerja Tim

- Jangan mengerjakan fitur langsung di branch `main`.
- Ambil perubahan terbaru sebelum mulai bekerja.
- Gunakan branch terpisah untuk setiap fitur.
- Jangan melakukan commit file `.env`.
- Jangan mengubah file milik anggota lain tanpa koordinasi.
- Lakukan testing sebelum membuat Pull Request.
- Koordinasikan perubahan API antara tim backend dan mobile.

## 13. Troubleshooting

| Masalah | Solusi |
|---|---|
| `JWT_SECRET belum dikonfigurasi` | Periksa file `server/.env` |
| Database connection failed | Periksa MySQL, nama database, username, dan password |
| `ClientFailed to fetch` | Periksa backend, URL API, dan CORS |
| CORS policy error | Periksa middleware CORS di backend |
| Android tidak bisa mengakses API | Gunakan `10.0.2.2`, bukan `localhost` |
| Flutter package error | Jalankan `flutter pub get` |
| Dart package error | Jalankan `dart pub get` |
| Port 8080 sudah digunakan | Periksa proses lain yang menggunakan port tersebut |

## 14. Dokumentasi

Dokumentasi API:

```text
docs/API_DOCUMENTATION.md
```

Untuk perubahan fitur, struktur database, dan konfigurasi tambahan, koordinasikan dengan anggota tim sebelum melakukan perubahan.

---

**KosMate Development Team**