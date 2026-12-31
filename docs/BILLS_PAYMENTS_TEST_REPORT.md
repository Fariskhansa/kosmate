# Laporan Pengujian Bills & Payments

**Tanggal:** 2026-12-31  
**Cakupan:** Backend Dart Shelf Bills & Payments (integrasi terhadap database MySQL lokal `kosmate_db`) dan frontend Flutter.  
**Lingkungan:** Analisis statis, unit/widget test Flutter, dan integration test backend nyata terhadap MySQL lokal `kosmate_db` melalui `server/test/bills_payments_test.dart` menggunakan data uji terisolasi (`bp_test_<timestamp>`) yang dibersihkan otomatis di `tearDownAll`.

## Keamanan dan kesiapan lingkungan

- `server/lib/config/database_config.dart` memuat nilai dari environment/`.env` saat `DatabaseConfig.load()` dipanggil. Host default adalah `localhost`, database default `kosmate_db`.
- Pengujian integrasi tidak menyentuh atau menghapus data pengguna yang sudah ada di `kosmate_db`: 2 pemilik uji, 2 penghuni uji, 2 properti, 2 kamar, dan 2 relasi tenant dibuat di `setUpAll`, lalu seluruh data uji (`payments`, `bills`, `tenants`, `rooms`, `properties`, `users`) dihapus di `tearDownAll`.
- Verifikasi pasca-uji memastikan tidak ada sisa data uji (`SELECT COUNT(*) FROM users WHERE email LIKE '%bp_test_%'` menghasilkan `0`).
- Jangan jalankan contoh mutasi manual di bawah terhadap produksi; gunakan database lokal/terisolasi.

## Hasil perintah lokal

| Perintah | Hasil aktual | Status |
|---|---|---|
| `dart analyze` dari `server/` | `No issues found!` | PASS |
| `dart test` dari `server/` | `All tests passed!` — 45 test (termasuk 30 test integrasi di `server/test/bills_payments_test.dart` yang mencakup seluruh 33 skenario `BP-OWN-01` s.d. `BP-ACL-08`, 14 test `complaint_test.dart`, dan 1 smoke-test `server_test.dart`) | PASS |
| `flutter analyze` dari `mobile/` | `No issues found!` | PASS |
| `flutter test` dari `mobile/` | `All tests passed!` — 21 test (termasuk `bills_payments_test.dart`, `tenant_bills_page_test.dart`, `api_config_test.dart`, `complaints_test.dart`, `session_test.dart`, dan `widget_test.dart`) | PASS |

## Matriks skenario

Seluruh skenario backend/database (`BP-OWN-01` s.d. `BP-ACL-08`) diuji otomatis melalui `server/test/bills_payments_test.dart` terhadap router nyata (`BillRoute` & `PaymentRoute`) dan database MySQL lokal `kosmate_db`.

| ID | Skenario | Role | Langkah | Input | Hasil Diharapkan | Hasil Aktual | Status |
|---|---|---|---|---|---|---|---|
| BP-OWN-01 | Membuat tagihan valid | Pemilik A | POST `/bills/` | `property_id`, `room_id`, `tenant_id` milik A; `title`, `billing_period` valid, `amount` positif, `due_date` ISO | `201`; tagihan baru berstatus `unpaid` dan tersimpan dengan relasi yang cocok | `201`; detail `GET /bills/{id}` mengembalikan `owner_id`, `property_id`, `room_id`, `tenant_id` cocok, `amount` `750000`, status `unpaid` | PASS |
| BP-OWN-02 | Membuat tagihan dengan field wajib/format tidak valid | Pemilik A | POST `/bills/` | Hilangkan `title` atau kirim periode bukan `YYYY-MM` / tanggal bukan tanggal valid | `400`; tidak membuat tagihan | `400` untuk `title` kosong, periode `2026-13`, dan tanggal `2026-02-30` | PASS |
| BP-OWN-03 | Nominal tagihan nol atau negatif | Pemilik A | POST `/bills/` | Ulangi dengan `amount: 0` dan `amount: -1` | `400`; tidak membuat tagihan | `400` untuk `amount: 0` dan `amount: -1` | PASS |
| BP-OWN-04 | Periode tagihan duplikat | Pemilik A | POST dua tagihan untuk penghuni dan periode sama | Body valid dengan `billing_period` sama (`2026-03`) | Skema saat ini tidak mendefinisikan unique constraint untuk periode/tagihan; perilaku runtime harus sesuai aturan skema | Kedua `POST` mengembalikan `201`; `GET /bills/?billing_period=2026-03` memuat kedua tagihan | PASS |
| BP-OWN-05 | Daftar tagihan milik pemilik | Pemilik A | GET `/bills/` | Token Pemilik A | `200`; data hanya tagihan yang `owner_id`-nya A | `200`; tagihan Pemilik A ada, tagihan Pemilik B tidak muncul, semua `owner_id == ownerAId` | PASS |
| BP-OWN-06 | Detail tagihan milik pemilik | Pemilik A | GET `/bills/{billId}` | ID tagihan milik A | `200`; detail memuat `last_payment` atau `null` | `200`; `last_payment` bernilai `null` sebelum bayar dan memuat objek pembayaran terbaru setelah konfirmasi | PASS |
| BP-OWN-07 | Filter daftar/riwayat tagihan berdasarkan periode | Pemilik A | GET `/bills/?billing_period=2026-04` | Periode valid `YYYY-MM` dan invalid (`2026-99`) | `200`; semua hasil cocok dengan `billing_period`; periode invalid menghasilkan `400` | `200` untuk `2026-04` dengan seluruh hasil cocok; `400` untuk `2026-99` | PASS |
| BP-OWN-08 | Mengubah tagihan belum dibayar | Pemilik A | PUT `/bills/{billId}` | Body lengkap seperti create, relasi tetap milik A dan penghuni aktif | `200`; perubahan tersimpan | `200`; judul, `billing_period` (`2026-05`), `amount` (`800000`), dan `notes` terperbarui | PASS |
| BP-OWN-09 | Mengubah tagihan yang sudah diproses | Pemilik A | PUT tagihan berstatus selain `unpaid` | Body valid pada tagihan `pending_verification` | `409`; status bukan `unpaid` tidak dapat diubah | `409`; tagihan tidak berubah | PASS |
| BP-OWN-10 | Menghapus tagihan belum dibayar | Pemilik A | DELETE `/bills/{billId}` | ID tagihan `unpaid` milik A | `200`; tagihan terhapus | `200`; `GET /bills/{billId}` sesudahnya mengembalikan `404` | PASS |
| BP-OWN-11 | Menghapus tagihan yang sudah diproses | Pemilik A | DELETE `/bills/{billId}` | ID tagihan `pending_verification` milik A | `409`; tagihan tidak terhapus | `409`; `GET /bills/{billId}` sesudahnya tetap `200` | PASS |
| BP-TEN-01 | Penghuni melihat daftar tagihan sendiri | Penghuni A | GET `/bills/` | Token Penghuni A | `200`; hanya tagihan milik Penghuni A | `200`; memuat tagihan Penghuni A, tidak memuat tagihan Penghuni B | PASS |
| BP-TEN-02 | Penghuni melihat detail tagihan sendiri | Penghuni A | GET `/bills/{billId}` | ID tagihan milik A | `200`; detail dan pembayaran terakhir tampil bila tersedia | `200`; ID tagihan dan `last_payment.id` sesuai | PASS |
| BP-TEN-03 | Mengirim pembayaran dengan bukti | Penghuni A | POST `/payments/confirm` | `bill_id`, nominal sama dengan tagihan, `payment_method` valid, `payment_date` valid, `proof_image` URL | `201`; pembayaran tercatat dan status tagihan menjadi `pending_verification` | `201`; status tagihan `pending_verification`, `proof_url` tersimpan, `verification_status` `pending` | PASS |
| BP-TEN-04 | Mengirim pembayaran tanpa bukti | Penghuni A | POST `/payments/confirm` | Body valid tanpa `proof_image` dan tanpa `proof_url` | `201`; bukti bersifat opsional, pembayaran menunggu verifikasi | `201`; status tagihan `pending_verification` dan `proof_url` bernilai `null` | PASS |
| BP-TEN-05 | Nominal pembayaran berbeda dari tagihan | Penghuni A | POST `/payments/confirm` | `amount_paid` `700000` untuk tagihan `750000` | `400`; transaksi dibatalkan, status tagihan tidak berubah | `400`; status tetap `unpaid` dan `last_payment` tetap `null` | PASS |
| BP-TEN-06 | Tanggal atau metode pembayaran tidak valid | Penghuni A | POST `/payments/confirm` | Tanggal `2026-02-31` dan metode `crypto` | `400`; pembayaran tidak tercatat | `400` untuk tanggal invalid maupun metode invalid | PASS |
| BP-FLOW-01 | Transisi Belum Dibayar ke Menunggu Konfirmasi | Penghuni A | Ambil status awal; POST pembayaran valid | Tagihan awal `unpaid` | Tagihan menjadi `pending_verification`, pembayaran `pending` | Status berubah dari `unpaid` menjadi `pending_verification`; `last_payment.verification_status` `pending` | PASS |
| BP-FLOW-02 | Pemilik menyetujui pembayaran | Pemilik A | GET riwayat `verification_status=pending`, lalu PATCH `/payments/{id}/verify` | `{"action":"approve"}` | Pembayaran menjadi `approved`; tagihan menjadi `paid` | `200`; pembayaran muncul di filter `pending`, setelah approve menjadi `approved` dan tagihan `paid` | PASS |
| BP-FLOW-03 | Pemilik menolak pembayaran | Pemilik A | PATCH `/payments/{id}/verify` | `{"action":"reject","rejection_reason":"Bukti tidak terbaca"}` | Pembayaran dan tagihan menjadi `rejected`; alasan tersimpan | `200`; status tagihan dan pembayaran `rejected`, `rejection_reason` `"Bukti tidak terbaca"` | PASS |
| BP-FLOW-04 | Penghuni mengirim ulang setelah ditolak | Penghuni A | Setelah BP-FLOW-03, POST pembayaran valid lagi | Tagihan `rejected`, nominal penuh, metode valid | `201`; tagihan kembali `pending_verification` dan pembayaran baru `pending` | `201`; menghasilkan `payment_id` baru, tagihan `pending_verification`, `last_payment` `pending` | PASS |
| BP-FLOW-05 | Menolak tanpa alasan | Pemilik A | PATCH `/payments/{id}/verify` | `{"action":"reject"}` tanpa `rejection_reason` | `400`; pembayaran tetap menunggu verifikasi | `400`; status tagihan tetap `pending_verification` dan pembayaran tetap `pending` | PASS |
| BP-HIST-01 | Filter riwayat tagihan menurut periode | Pemilik/Penghuni | GET `/bills/?billing_period=2026-06` | Periode yang memiliki data | Daftar tagihan hanya berisi periode terpilih | `200`; tagihan uji ditemukan dan seluruh hasil memiliki `billing_period == '2026-06'` | PASS |
| BP-HIST-02 | Filter riwayat pembayaran menurut periode | Pemilik/Penghuni | GET `/payments/history?billing_period=2026-06` | Periode yang memiliki pembayaran | `200`; riwayat pembayaran hanya dari periode terpilih | `200` untuk pemilik maupun penghuni; seluruh hasil memiliki `billing_period == '2026-06'` | PASS |
| BP-HIST-03 | Daftar pembayaran yang menunggu verifikasi | Pemilik A | GET `/payments/history?verification_status=pending` | Token Pemilik A | `200`; hanya pembayaran pending pada tagihan milik A | `200`; seluruh hasil `verification_status == 'pending'` dan `owner_id == ownerAId` | PASS |
| BP-ACL-01 | Penghuni mencoba membuat tagihan | Penghuni A | POST `/bills/` | Body create valid | `403`; role penghuni tidak boleh membuat tagihan | `403` | PASS |
| BP-ACL-02 | Penghuni mencoba menyetujui/menolak pembayaran | Penghuni A | PATCH `/payments/{id}/verify` | `action` approve | `403`; hanya pemilik yang dapat memverifikasi | `403` | PASS |
| BP-ACL-03 | Pemilik mencoba mengajukan pembayaran untuk tagihan B | Pemilik A | POST `/payments/confirm` | Body menunjuk tagihan milik Pemilik B | `403`; endpoint pengajuan hanya untuk penghuni | `403` | PASS |
| BP-ACL-04 | Pemilik A melihat tagihan Pemilik B | Pemilik A | GET `/bills/` dan GET `/bills/{billIdB}` | ID tagihan milik B | Daftar tidak memuat data B; detail B mengembalikan `404` | List `200` tanpa ID B; detail `404` | PASS |
| BP-ACL-05 | Pemilik A mengubah/menghapus tagihan Pemilik B | Pemilik A | PUT dan DELETE `/bills/{billIdB}` | Body update valid; ID milik B | Keduanya tidak mengubah data B dan mengembalikan `404` | PUT `404`; DELETE `404` | PASS |
| BP-ACL-06 | Pemilik A memverifikasi pembayaran Pemilik B | Pemilik A | PATCH `/payments/{paymentIdB}/verify` | `action` approve | `404`; pembayaran B tidak ditemukan dalam cakupan pemilik A | `404` | PASS |
| BP-ACL-07 | Penghuni A melihat/membayar tagihan Penghuni B | Penghuni A | GET `/bills/{billIdB}`, lalu POST `/payments/confirm` dengan `bill_idB` | ID tagihan milik B | Detail dan pengajuan pembayaran ditolak (`404`); data B tidak bocor/berubah | GET `404`; POST `404` | PASS |
| BP-ACL-08 | Request tanpa token | Tanpa autentikasi | GET `/bills/` atau `/payments/history` | Header Authorization tidak ada | `401`; data tidak dikembalikan | `401` pada kedua endpoint | PASS |
| MOB-UT-01 | Format Rupiah, tanggal, label status; parsing model tagihan/pembayaran | Lokal, tanpa login | `flutter test test/bills_payments_test.dart` | Fixture JSON lokal di test | Format dan mapping sesuai ekspektasi | Semua test unit terkait lulus dalam `flutter test` | PASS |
| MOB-WT-01 | Kartu Tagihan penghuni membuka halaman modul | Lokal, HTTP mock | `flutter test test/widget_test.dart` | API `/tenants/me`, `/bills/`, dan `/payments/history` dimock | Dashboard membuka `TenantBillsPage`, bukan placeholder lama | Widget test lulus (serta `tenant_bills_page_test.dart` untuk tagihan `unpaid`) | PASS |
| LOCAL-AN-01 | Analisis statis backend dan Flutter | Lokal | `dart analyze` (`server/`) dan `flutter analyze` (`mobile/`) | Tidak memakai database | Tidak ada diagnostic | Kedua analyzer melaporkan `No issues found!` | PASS |

## Menjalankan ulang pengujian otomatis

### Backend (dengan MySQL lokal aktif)

```powershell
cd server
dart test test/bills_payments_test.dart
```

### Prosedur manual opsional (PowerShell)

Contoh berikut memakai PowerShell. Ganti token dan ID dengan data khusus pada **server/database lokal**. Pastikan Pemilik A, Pemilik B, Penghuni A, Penghuni B, properti, kamar, dan tagihan uji sudah disiapkan.

### Setup variabel dan buat tagihan

```powershell
$Base = 'http://localhost:8080/api'
$OwnerTokenA = '<TOKEN_PEMILIK_A>'
$TenantTokenA = '<TOKEN_PENGHUNI_A>'
$OwnerA = @{
  Authorization = "Bearer $OwnerTokenA"
  Accept = 'application/json'
  'Content-Type' = 'application/json'
}
$TenantA = @{
  Authorization = "Bearer $TenantTokenA"
  Accept = 'application/json'
  'Content-Type' = 'application/json'
}
$PropertyId = 101 # Ganti dengan ID properti uji milik Pemilik A
$RoomId = 202     # Ganti dengan ID kamar uji
$TenantId = 303   # Ganti dengan ID tenant uji
$BillId = 404     # Isi dengan ID hasil POST/list tagihan
$BillIdWithoutProof = 405 # Tagihan unpaid terpisah untuk varian tanpa bukti
$UnpaidBillForDelete = 406 # Tagihan unpaid terpisah untuk pengujian DELETE
$PaymentId = 505  # Isi dengan ID hasil GET riwayat pembayaran pending

$BillBody = @{
  property_id = $PropertyId
  room_id = $RoomId
  tenant_id = $TenantId
  title = 'Sewa uji Desember'
  billing_period = '2026-12'
  amount = 750000
  due_date = '2026-12-31'
  notes = 'Data uji lokal'
} | ConvertTo-Json

Invoke-RestMethod -Method Post -Uri "$Base/bills/" -Headers $OwnerA -Body $BillBody
Invoke-RestMethod -Method Get -Uri "$Base/bills/?billing_period=2026-12" -Headers $OwnerA
Invoke-RestMethod -Method Get -Uri "$Base/bills/$BillId" -Headers $OwnerA
```

### Edit, hapus, pembayaran, dan verifikasi

```powershell
# PUT memakai body lengkap seperti create; gunakan hanya pada tagihan unpaid milik sendiri.
Invoke-RestMethod -Method Put -Uri "$Base/bills/$BillId" -Headers $OwnerA -Body $BillBody

# Uji pembayaran dengan bukti teks/URL opsional.
$PaymentBody = @{
  bill_id = $BillId
  amount_paid = 750000
  payment_method = 'transfer_bank' # transfer_bank, ewallet, atau cash
  payment_date = '2026-12-30'
  proof_image = 'https://example.test/bukti-uji'
} | ConvertTo-Json
Invoke-RestMethod -Method Post -Uri "$Base/payments/confirm" -Headers $TenantA -Body $PaymentBody

# Uji varian tanpa bukti memakai tagihan unpaid terpisah (atau reset data lokal):
$PaymentWithoutProof = @{
  bill_id = $BillIdWithoutProof
  amount_paid = 750000
  payment_method = 'cash'
  payment_date = '2026-12-30'
} | ConvertTo-Json
Invoke-RestMethod -Method Post -Uri "$Base/payments/confirm" -Headers $TenantA -Body $PaymentWithoutProof

$Pending = Invoke-RestMethod -Method Get -Uri "$Base/payments/history?verification_status=pending" -Headers $OwnerA
$ApproveJson = '{"action":"approve"}'
curl.exe -X PATCH "$Base/payments/$PaymentId/verify" -H "Authorization: Bearer $OwnerTokenA" -H 'Content-Type: application/json' --data $ApproveJson
# Untuk penolakan, gunakan PATCH yang sama dengan:
# curl.exe -X PATCH "$Base/payments/<PAYMENT_PENDING_LAIN>/verify" -H "Authorization: Bearer $OwnerTokenA" -H 'Content-Type: application/json' --data '{"action":"reject","rejection_reason":"Alasan uji"}'

Invoke-RestMethod -Method Get -Uri "$Base/payments/history?billing_period=2026-12" -Headers $OwnerA
# DELETE hanya untuk tagihan unpaid milik sendiri:
Invoke-RestMethod -Method Delete -Uri "$Base/bills/$UnpaidBillForDelete" -Headers $OwnerA
```
