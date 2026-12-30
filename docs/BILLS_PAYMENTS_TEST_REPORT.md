# Laporan Pengujian Bills & Payments

**Tanggal:** 2026-12-30  
**Cakupan:** Backend Dart Shelf Bills & Payments dan frontend Flutter.  
**Lingkungan:** Analisis statis dan unit/widget test dijalankan lokal. Tidak ada server API atau database yang dijalankan/dihubungi untuk pengujian integrasi.

## Keamanan dan kesiapan lingkungan

- `server/lib/config/database_config.dart` memuat nilai dari environment/`.env` saat `DatabaseConfig.load()` dipanggil. Host default adalah `localhost`, database default `kosmate_db`; konfigurasi analyzer/test biasa tidak memerlukan koneksi database.
- File `.env`, kredensial, dan database tidak dibaca, ditulis, dimigrasikan, atau dihapus. `server/bin/server.dart` tidak dijalankan.
- Jangan jalankan contoh mutasi di bawah terhadap produksi. Siapkan server dan database lokal/terisolasi, data uji khusus, serta token uji dari dua pemilik dan dua penghuni.
- SQL `server/sql/002_bills_and_payments.sql` berisi `USE kosmate_db`; tinjau konfigurasi target secara terpisah sebelum menerapkan skema pada database lokal.
- `server/test/server_test.dart` hanya memeriksa string smoke-test dan tidak menguji route/database Bills & Payments. Pengujian backend end-to-end di tabel karena itu tetap `BELUM DIUJI`.

## Hasil perintah lokal

| Perintah | Hasil aktual | Status |
|---|---|---|
| `dart analyze` dari `server/` | `No issues found!` | PASS |
| `dart test` dari `server/` | `All tests passed!` — 1 smoke-test sederhana | PASS |
| `flutter analyze` dari `mobile/` | `No issues found!` | PASS |
| `flutter test` dari `mobile/` | `All tests passed!` — 9 test, termasuk 5 test formatter/model dan widget navigasi penghuni | PASS |

Unit test baru berada di `mobile/test/bills_payments_test.dart`. Test widget penghuni di `mobile/test/widget_test.dart` diperbarui agar memeriksa halaman tagihan yang sekarang terhubung, menggunakan HTTP mock.

## Matriks skenario

Untuk semua skenario runtime yang ditandai `BELUM DIUJI`, hasil aktual berarti request terhadap backend/database **belum dijalankan**; status tersebut bukan klaim berhasil. Gunakan prosedur lokal pada bagian berikut, lalu isi hasil aktual setelah menjalankan skenario.

| ID | Skenario | Role | Langkah | Input | Hasil Diharapkan | Hasil Aktual | Status |
|---|---|---|---|---|---|---|---|
| BP-OWN-01 | Membuat tagihan valid | Pemilik A | POST `/bills/` | `property_id`, `room_id`, `tenant_id` milik A; `title`, `billing_period` valid, `amount` positif, `due_date` ISO | `201`; tagihan baru berstatus `unpaid` dan tersimpan dengan relasi yang cocok | Belum diuji terhadap server/database | BELUM DIUJI |
| BP-OWN-02 | Membuat tagihan dengan field wajib/format tidak valid | Pemilik A | POST `/bills/` | Hilangkan `title` atau kirim periode bukan `YYYY-MM` / tanggal bukan tanggal valid | `400`; tidak membuat tagihan | Belum diuji terhadap server/database | BELUM DIUJI |
| BP-OWN-03 | Nominal tagihan nol atau negatif | Pemilik A | POST `/bills/` | Ulangi dengan `amount: 0` dan `amount: -1` | `400`; tidak membuat tagihan | Belum diuji terhadap server/database | BELUM DIUJI |
| BP-OWN-04 | Periode tagihan duplikat | Pemilik A | POST dua tagihan untuk penghuni dan periode sama | Body valid dengan `billing_period` sama | Skema saat ini tidak mendefinisikan unique constraint untuk periode/tagihan; duplikat tidak dinyatakan terlarang oleh backend. Pastikan perilaku runtime sesuai aturan produk yang dipilih | Belum diuji runtime; inspeksi skema menemukan index periode biasa, bukan unique | BELUM DIUJI |
| BP-OWN-05 | Daftar tagihan milik pemilik | Pemilik A | GET `/bills/` | Token Pemilik A | `200`; data hanya tagihan yang `owner_id`-nya A | Belum diuji terhadap server/database | BELUM DIUJI |
| BP-OWN-06 | Detail tagihan milik pemilik | Pemilik A | GET `/bills/{billId}` | ID tagihan milik A | `200`; detail memuat `last_payment` atau `null` | Belum diuji terhadap server/database | BELUM DIUJI |
| BP-OWN-07 | Filter daftar/riwayat tagihan berdasarkan periode | Pemilik A | GET `/bills/?billing_period=2026-01` | Periode valid `YYYY-MM` | `200`; semua hasil cocok dengan `billing_period`; periode invalid menghasilkan `400` | Belum diuji terhadap server/database | BELUM DIUJI |
| BP-OWN-08 | Mengubah tagihan belum dibayar | Pemilik A | PUT `/bills/{billId}` | Body lengkap seperti create, relasi tetap milik A dan penghuni aktif | `200`; perubahan tersimpan | Belum diuji terhadap server/database | BELUM DIUJI |
| BP-OWN-09 | Mengubah tagihan yang sudah diproses | Pemilik A | PUT tagihan berstatus selain `unpaid` | Body valid | `409`; status bukan `unpaid` tidak dapat diubah | Belum diuji terhadap server/database | BELUM DIUJI |
| BP-OWN-10 | Menghapus tagihan belum dibayar | Pemilik A | DELETE `/bills/{billId}` | ID tagihan `unpaid` milik A | `200`; tagihan terhapus | Belum diuji terhadap server/database | BELUM DIUJI |
| BP-OWN-11 | Menghapus tagihan yang sudah diproses | Pemilik A | DELETE `/bills/{billId}` | ID tagihan bukan `unpaid` milik A | `409`; tagihan tidak terhapus | Belum diuji terhadap server/database | BELUM DIUJI |
| BP-TEN-01 | Penghuni melihat daftar tagihan sendiri | Penghuni A | GET `/bills/` | Token Penghuni A | `200`; hanya tagihan milik Penghuni A | Belum diuji terhadap server/database | BELUM DIUJI |
| BP-TEN-02 | Penghuni melihat detail tagihan sendiri | Penghuni A | GET `/bills/{billId}` | ID tagihan milik A | `200`; detail dan pembayaran terakhir tampil bila tersedia | Belum diuji terhadap server/database | BELUM DIUJI |
| BP-TEN-03 | Mengirim pembayaran dengan bukti | Penghuni A | POST `/payments/confirm` | `bill_id`, nominal sama dengan tagihan, `payment_method` yang diizinkan, `payment_date` valid, `proof_image` berupa teks/URL | `201`; pembayaran tercatat dan status tagihan menjadi `pending_verification` | Belum diuji terhadap server/database | BELUM DIUJI |
| BP-TEN-04 | Mengirim pembayaran tanpa bukti | Penghuni A | POST `/payments/confirm` | Body valid tanpa `proof_image` dan tanpa `proof_url` | `201`; bukti bersifat opsional, pembayaran menunggu verifikasi | Belum diuji terhadap server/database | BELUM DIUJI |
| BP-TEN-05 | Nominal pembayaran berbeda dari tagihan | Penghuni A | POST `/payments/confirm` | `amount_paid` berbeda dari `bills.amount` | `400`; transaksi dibatalkan, status tagihan tidak berubah | Belum diuji terhadap server/database | BELUM DIUJI |
| BP-TEN-06 | Tanggal atau metode pembayaran tidak valid | Penghuni A | POST `/payments/confirm` | Tanggal invalid atau metode di luar `transfer_bank`, `ewallet`, `cash` | `400`; pembayaran tidak tercatat | Belum diuji terhadap server/database | BELUM DIUJI |
| BP-FLOW-01 | Transisi Belum Dibayar ke Menunggu Konfirmasi | Penghuni A | Ambil status awal; POST pembayaran valid | Tagihan awal `unpaid` | Tagihan menjadi `pending_verification`, pembayaran `pending` | Belum diuji terhadap server/database | BELUM DIUJI |
| BP-FLOW-02 | Pemilik menyetujui pembayaran | Pemilik A | GET riwayat `verification_status=pending`, lalu PATCH `/payments/{id}/verify` | `{"action":"approve"}` | Pembayaran menjadi `approved`; tagihan menjadi `paid` | Belum diuji terhadap server/database | BELUM DIUJI |
| BP-FLOW-03 | Pemilik menolak pembayaran | Pemilik A | PATCH `/payments/{id}/verify` | `{"action":"reject","rejection_reason":"Bukti tidak terbaca"}` | Pembayaran dan tagihan menjadi `rejected`; alasan tersimpan | Belum diuji terhadap server/database | BELUM DIUJI |
| BP-FLOW-04 | Penghuni mengirim ulang setelah ditolak | Penghuni A | Setelah BP-FLOW-03, POST pembayaran valid lagi | Tagihan `rejected`, nominal penuh, metode valid | `201`; tagihan kembali `pending_verification` dan pembayaran baru `pending` | Belum diuji terhadap server/database | BELUM DIUJI |
| BP-FLOW-05 | Menolak tanpa alasan | Pemilik A | PATCH `/payments/{id}/verify` | `{"action":"reject"}` tanpa `rejection_reason` | `400`; pembayaran tetap menunggu verifikasi | Belum diuji terhadap server | BELUM DIUJI |
| BP-HIST-01 | Filter riwayat tagihan menurut periode | Pemilik/Penghuni | GET `/bills/?billing_period=YYYY-MM` | Periode yang memiliki data | Daftar tagihan (termasuk yang sudah diproses) hanya berisi periode terpilih | Belum diuji terhadap server/database | BELUM DIUJI |
| BP-HIST-02 | Filter riwayat pembayaran menurut periode | Pemilik/Penghuni | GET `/payments/history?billing_period=YYYY-MM` | Periode yang memiliki pembayaran | `200`; riwayat pembayaran hanya dari periode terpilih | Belum diuji terhadap server/database | BELUM DIUJI |
| BP-HIST-03 | Daftar pembayaran yang menunggu verifikasi | Pemilik A | GET `/payments/history?verification_status=pending` | Token Pemilik A | `200`; hanya pembayaran pending pada tagihan milik A | Belum diuji terhadap server/database | BELUM DIUJI |
| BP-ACL-01 | Penghuni mencoba membuat tagihan | Penghuni A | POST `/bills/` | Body create valid | `403`; role penghuni tidak boleh membuat tagihan | Belum diuji terhadap server | BELUM DIUJI |
| BP-ACL-02 | Penghuni mencoba menyetujui/menolak pembayaran | Penghuni A | PATCH `/payments/{id}/verify` | `action` approve atau reject | `403`; hanya pemilik yang dapat memverifikasi | Belum diuji terhadap server | BELUM DIUJI |
| BP-ACL-03 | Pemilik mencoba mengajukan pembayaran untuk tagihan B | Pemilik A | POST `/payments/confirm` | Body menunjuk tagihan milik Pemilik B | `403`; endpoint pengajuan hanya untuk penghuni | Belum diuji terhadap server | BELUM DIUJI |
| BP-ACL-04 | Pemilik A melihat tagihan Pemilik B | Pemilik A | GET `/bills/` dan GET `/bills/{billIdB}` | ID tagihan milik B | Daftar tidak memuat data B; detail B mengembalikan `404` | Belum diuji terhadap server/database | BELUM DIUJI |
| BP-ACL-05 | Pemilik A mengubah/menghapus tagihan Pemilik B | Pemilik A | PUT dan DELETE `/bills/{billIdB}` | Body update valid; ID milik B | Keduanya tidak mengubah data B dan mengembalikan `404` | Belum diuji terhadap server/database | BELUM DIUJI |
| BP-ACL-06 | Pemilik A memverifikasi pembayaran Pemilik B | Pemilik A | PATCH `/payments/{paymentIdB}/verify` | `action` approve/reject | `404`; pembayaran B tidak ditemukan dalam cakupan pemilik A | Belum diuji terhadap server/database | BELUM DIUJI |
| BP-ACL-07 | Penghuni A melihat/membayar tagihan Penghuni B | Penghuni A | GET `/bills/{billIdB}`, lalu POST `/payments/confirm` dengan `bill_idB` | ID tagihan milik B | Detail dan pengajuan pembayaran ditolak (`404`); data B tidak bocor/berubah | Belum diuji terhadap server/database | BELUM DIUJI |
| BP-ACL-08 | Request tanpa token | Tanpa autentikasi | GET `/bills/` atau `/payments/history` | Header Authorization tidak ada | `401`; data tidak dikembalikan | Belum diuji terhadap server | BELUM DIUJI |
| MOB-UT-01 | Format Rupiah, tanggal, label status; parsing model tagihan/pembayaran | Lokal, tanpa login | `flutter test test/bills_payments_test.dart` | Fixture JSON lokal di test | Format dan mapping sesuai ekspektasi | Semua test unit terkait lulus dalam `flutter test` (5 test baru) | PASS |
| MOB-WT-01 | Kartu Tagihan penghuni membuka halaman modul | Lokal, HTTP mock | `flutter test test/widget_test.dart` | API `/tenants/me`, `/bills/`, dan `/payments/history` dimock | Dashboard membuka `TenantBillsPage`, bukan placeholder lama | Widget test lulus | PASS |
| LOCAL-AN-01 | Analisis statis backend dan Flutter | Lokal | Jalankan perintah analisis pada bagian hasil lokal | Tidak memakai database | Tidak ada diagnostic | Kedua analyzer melaporkan `No issues found!` | PASS |

## Prosedur manual untuk skenario server/database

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

### Uji otorisasi

Ulangi GET/PUT/DELETE tagihan dan PATCH verifikasi dengan token Pemilik A tetapi ID milik Pemilik B; data B tidak boleh terlihat atau berubah. Ulangi GET detail dan POST pembayaran dengan token Penghuni A tetapi ID tagihan milik Penghuni B. Untuk pemeriksaan role, coba POST `/bills/` dan PATCH `/payments/{id}/verify` dengan token penghuni, serta POST `/payments/confirm` dengan token pemilik. Catat HTTP status/body aktual pada kolom hasil aktual matriks.
