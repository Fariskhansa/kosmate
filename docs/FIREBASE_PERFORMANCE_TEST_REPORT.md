# Laporan Pengujian Performa Firebase Test Lab — KosMate

**Tanggal:** 2026-12-31  
**Project Firebase:** `kosmate-testing` (Spark plan)  
**Matrix ID:** `matrix-23rrbzq5s79pe`  
**Metode:** Firebase Test Lab — Robo Test  
**Artefak Uji:** `mobile/build/app/outputs/flutter-apk/app-release.apk` (52.0 MB, commit `f03c7ef`)  
**Perangkat Uji:** Google Pixel 5 (`redfin`), Android 11 (API Level 30), Build `RQ3A.211001.001`, Portrait, `en_US`

> **Catatan:** Banner peringatan deprecation pada konsol Firebase Test Lab (berlaku September 2027) tidak memengaruhi eksekusi atau hasil pengujian ini.

---

## Anggota Kelompok 4

| No | Nama | NIM | Peran |
|---|---|---|---|
| 1 | Faris Khansa Fayzi | 102022300415 | Anggota 1 — Backend & Authentication |
| 2 | Noviardha Fitri Yuldhari | 102022300274 | Anggota 2 — UI/UX & Dashboard |
| 3 | M. Alvi Choirudin | 102022300326 | Anggota 3 — Property, Room & Tenant |
| 4 | Avanindra Wira Wicaksana | 102022300348 | Anggota 4 — Bills & Payments |
| 5 | Rohelio Marusi Saputra | 102022340241 | Anggota 5 — Complaint Management |

---

## 1. Ringkasan Hasil & Metrik Performa

| Parameter / Metrik | Hasil Aktual | Keterangan |
|---|---|---|
| **Status Pengujian** | **Passed** | `0` failed, `0` crash selama seluruh durasi pengujian |
| **Total Durasi Tes** | **5m 12s** | Waktu eksekusi mulai pukul `12:08 PM` (12/31/26) |
| **Durasi Crawl Robo** | **4m 59s** | Berhenti otomatis karena mencapai batas waktu (*Timed out* normal pada Robo crawl) |
| **Cakupan Crawl** | **116 actions · 3 activities · 24 screens** | Eksplorasi otomatis interaksi tombol, input teks, navigasi, dan scroll |
| **Time to initial display** | **1s 119ms** | Waktu dari peluncuran aplikasi hingga frame pertama ditampilkan |
| **Time to full display** | **1s 119ms** | Waktu hingga layar awal selesai dirender sepenuhnya |
| **CPU Total (Percent)** | Puncak ~12–13% saat cold start, lalu stabil **~1%–6%** | Sesekali menyentuh ~9–10% saat input/transisi layar; tidak ada lonjakan CPU berkelanjutan |
| **Memory (RAM Total)** | Stabil **~100.000–145.000 KiB** (~100–145 MB) | Turun ke ~45–55 MB saat siklus pembersihan/reset aktivitas; tidak ada gejala *memory leak* |
| **Network (Bytes/sec)** | Datar **~0 B/s** | Backend lokal LAN (`192.168.1.10:8080`) tidak dapat dijangkau dari perangkat cloud Test Lab (tanpa tunnel publik) |

---

## 2. Bukti & Penjelasan Tiap Screenshot

### 2.1 Inisialisasi Test Matrix di Firebase Test Lab

![Inisialisasi Test Matrix Firebase Test Lab](screenshots/firebase_test_lab/01_test_matrix_init.jpg)

Tangkapan layar saat pengujian Robo Test (`matrix-23rrbzq5s79pe`) pertama kali dijalankan pada project Firebase `kosmate-testing` (Spark plan). Terlihat 1 perangkat target (**Pixel 5, API Level 30**, orientasi Portrait, locale English US) dalam status **Pending** sesaat setelah file `app-release.apk` berhasil diunggah pukul `12:08 PM`.

---

### 2.2 Ringkasan Hasil Robo Test & Crawl Graph

![Ringkasan Robo Test dan Crawl Graph](screenshots/firebase_test_lab/02_robo_summary_graph.jpg)

Halaman hasil utama pada tab **Robo** setelah pengujian selesai dengan status **Passed** (durasi total `5m 12s`). Selama `4m 59s` waktu crawl, bot Robo melakukan **116 aksi**, melintasi **3 activity**, dan mengunjungi **24 layar** tanpa mengalami *force close* maupun error fatal. Diagram **Crawl graph** memperlihatkan alur transisi dari `START_SCREEN` menuju halaman Splash, Login, serta percabangan layar dan validasi form yang berhasil dijelajahi.

---

### 2.3 Waktu Startup Aplikasi (App Startup Time) & Detail Perangkat

![App Startup Time dan Detail Perangkat](screenshots/firebase_test_lab/03_performance_startup.jpg)

Tab **Performance** bagian atas menampilkan metrik waktu peluncuran aplikasi pada perangkat **Google Pixel 5 (`redfin`, Android 11 / SDK 30, Build `RQ3A.211001.001`)**:
- **Time to initial display:** `1s 119ms`
- **Time to full display:** `1s 119ms`

Kedua metrik bernilai sama (`1,119` detik), menunjukkan layar awal aplikasi tampil utuh segera setelah frame pertama dirender tanpa jeda tambahan yang signifikan. Di sisi kanan terlihat linimasa aksi Robo sejak `0:08` (*Launch main activity*) beserta interaksi ketuk dan input teks.

---

### 2.4 Grafik Performa CPU, Memory (RAM), dan Network Over Time

![Grafik CPU Memory dan Network](screenshots/firebase_test_lab/04_performance_metrics.jpg)

Tab **Performance** bagian bawah menampilkan tiga grafik sumber daya selama 5 menit lebih pengujian:
- **CPU (Percent):** Terdapat puncak singkat sekitar **12–13%** tepat saat startup awal (`~0:08–0:10`). Setelah itu penggunaan CPU tetap sangat rendah di kisaran **1%–6%** dengan beberapa lonjakan singkat (~9–10%) saat pengguna/bot berinteraksi dengan input form atau berpindah layar.
- **Memory (RAM Total):** Penggunaan memori stabil di kisaran **100.000–145.000 KiB (~100–145 MB)** ketika aplikasi aktif, dan turun bersih kembali ke **~45–55 MB** pada setiap siklus reset/pembersihan aktivitas (sekitar `01:35`, `02:30`, `03:50`). Tidak terlihat tren kenaikan tanpa henti (*memory leak*).
- **Network (Bytes/sec):** Tercatat datar di sekitar **0 B/s** karena pengujian dilakukan terhadap APK yang mengarah ke alamat backend lokal LAN (`http://192.168.1.10:8080/api`) tanpa eksposur internet/tunnel publik, sehingga perangkat cloud Google tidak menghubungi server lokal.

---

### 2.5 Log Sistem & Verifikasi Status Passed

![Log Sistem Firebase Test Lab](screenshots/firebase_test_lab/05_logs_passed.jpg)

Tab **Logs** pada hasil uji **Robo test, Pixel 5, API Level 30** mengonfirmasi pengujian berakhir dengan status **Passed** (`5m 12s`). Log sistem Android (`beginning of main` dan `beginning of system`) merekam proses normal seperti *autofill registration*, *orientation check*, dan *package integrity check passed* tanpa catatan crash/fatal exception pada aplikasi KosMate.

---

### 2.6 Hasil Crawl — Halaman Login & Validasi Form

![Validasi Form Login](screenshots/firebase_test_lab/06_crawl_login_validation.jpg)

Tangkapan layar otomatis dari tab **Screenshots** saat bot Robo menekan tombol **Masuk** tanpa mengisi field. Tampilan logo KosMate, input **Email**, input **Kata sandi**, tombol **Masuk**, serta tautan **Daftar** terender rapi dan proporsional. Pesan validasi ***"Email wajib diisi"*** dan ***"Kata sandi wajib diisi"*** tampil jelas di bawah masing-masing kolom.

---

### 2.7 Hasil Crawl — Halaman Registrasi (Pemilik) & Validasi Form

![Validasi Form Registrasi Pemilik](screenshots/firebase_test_lab/07_crawl_register_validation.jpg)

Tangkapan layar halaman **Buat akun KosMate** dengan pilihan peran **Pemilik** aktif. Saat bot Robo mengirim form kosong, validasi sisi klien langsung bekerja dan menampilkan pesan merah yang jelas: ***"Nama wajib diisi"***, ***"Email wajib diisi"***, dan ***"Kata sandi minimal 8 karakter"***. Layout kartu pilihan role, ikon, dan input tetap rapi tanpa *overflow*.

---

### 2.8 Hasil Crawl — Halaman Registrasi (Pilihan Peran Penghuni)

![Pilihan Peran Penghuni di Registrasi](screenshots/firebase_test_lab/08_crawl_register_tenant.jpg)

Tangkapan layar saat bot Robo berpindah memilih kartu peran **Penghuni** pada halaman registrasi. Indikator kartu aktif (border & latar hijau lembut) berpindah dengan benar dari **Pemilik** ke **Penghuni**, seluruh field (*Nama lengkap*, *Email*, *Nomor telepon (opsional)*, *Kata sandi*, *Konfirmasi kata sandi*), tombol toggle visibilitas sandi, dan tombol **Buat akun** tampil bersih serta responsif.

---

## 3. Analisis Performa & Kesimpulan

1. **Stabilitas tinggi:** APK rilis KosMate lulus **Firebase Test Lab (Robo Test)** pada **Google Pixel 5 (Android 11 / API 30)** dengan status **Passed** tanpa crash selama **116 aksi otomatis** di **24 layar** (`5m 12s`).
2. **Startup cepat:** Waktu *initial display* dan *full display* keduanya berada di **1s 119ms** (< 1,2 detik), memberikan pengalaman peluncuran yang responsif.
3. **Efisiensi CPU & Memori baik:** CPU rata-rata rendah (~1%–6% setelah startup awal ~12–13%), dan RAM stabil di ~100–145 MB tanpa indikasi *memory leak*.
4. **UI & validasi terverifikasi di perangkat cloud:** Form Login dan Register, perpindahan role Pemilik/Penghuni, serta pesan validasi input seluruhnya tampil presisi tanpa *layout overflow*.
5. **Batasan pengujian & tindak lanjut:** Karena APK memakai alamat backend LAN lokal (`192.168.1.10:8080`), grafik **Network** datar dan crawl berhenti pada alur autentikasi. Untuk menguji metrik jaringan dan menjelajahi layar internal (Dashboard, Properti, Kamar, Tagihan, Keluhan) di Test Lab, backend dapat di-expose sementara melalui HTTPS tunnel (mis. `cloudflared` atau `ngrok`) lalu APK dibangun ulang dengan `--dart-define=API_BASE_URL=https://<url-tunnel>/api` serta diisi *Test account credentials* pada konfigurasi Robo Test.
