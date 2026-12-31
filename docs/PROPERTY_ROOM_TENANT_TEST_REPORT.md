# Property, Room & Tenant Test Report

## Tujuan Pengujian

Memastikan fitur manajemen properti, kamar, dan penghuni
berjalan sesuai kebutuhan fungsional, validasi data,
serta pembatasan hak akses pengguna.

## Metode Pengujian

- Backend Integration Testing menggunakan Dart Test,
  Shelf Router, JWT, dan MySQL.
- Frontend Widget Testing menggunakan Flutter Test
  dan HTTP Mock.
- Data pengujian dibuat secara terisolasi dan dirancang
  untuk dibersihkan otomatis setelah pengujian.

## Hasil Backend Testing

| ID     | Skenario                                 | Hasil |
| ------ | ---------------------------------------- | ----- |
| PR-01  | Membuat dan mengambil detail properti    | PASS  |
| PR-02  | Mengedit properti                        | PASS  |
| PR-03  | Menghapus properti                       | PASS  |
| PR-04  | Menolak nama properti kosong             | PASS  |
| PR-05  | Menolak akses properti pemilik lain      | PASS  |
| RM-01  | Membuat dan mengambil detail kamar       | PASS  |
| RM-02  | Mengedit kamar                           | PASS  |
| RM-03  | Menghapus kamar                          | PASS  |
| RM-04  | Menolak harga kamar negatif              | PASS  |
| RM-05  | Menolak akses kamar pemilik lain         | PASS  |
| ACL-01 | Menolak akses tanpa token                | PASS  |
| ACL-02 | Menolak akses properti oleh penghuni     | PASS  |
| TN-01  | Membuat kode undangan valid              | PASS  |
| TN-02  | Bergabung dan melihat informasi kos      | PASS  |
| TN-03  | Daftar penghuni dan validasi kepemilikan | PASS  |
| TN-04  | Menolak format kode undangan salah       | PASS  |
| TN-05  | Menolak penggunaan ulang kode undangan   | PASS  |
| TN-06  | Menolak kode undangan kedaluwarsa        | PASS  |
| TN-07  | Menolak penghuni ketika kamar penuh      | PASS  |
| TN-08  | Checkout dan perubahan status kamar      | PASS  |

## Hasil Frontend Testing

| ID    | Skenario                             | Hasil |
| ----- | ------------------------------------ | ----- |
| UI-01 | Validasi form properti kosong        | PASS  |
| UI-02 | Validasi harga dan kapasitas kamar   | PASS  |
| UI-03 | Menampilkan informasi tempat tinggal | PASS  |

## Perbaikan Bug

Pada pengujian awal Tenant API ditemukan empat
pengujian gagal karena backend mengembalikan HTTP 500
untuk kesalahan validasi bisnis.

Perbaikan dilakukan pada tenant_repository.dart dengan
mengganti Exception menjadi TenantException sehingga
kesalahan validasi bisnis ditangani sebagai HTTP 400.

Setelah perbaikan, seluruh pengujian Tenant API berhasil.

## Rekapitulasi

| Pengujian           | Total | Berhasil | Gagal |
| ------------------- | ----: | -------: | ----: |
| Property & Room API |    12 |       12 |     0 |
| Tenant API          |     8 |        8 |     0 |
| Flutter Widget      |     3 |        3 |     0 |
| Total               |    23 |       23 |     0 |

Tingkat keberhasilan: 100%.

## Hasil Pengujian Seluruh Aplikasi

- Backend: 65 tests passed.
- Frontend: 28 tests passed.
- Total: 93 tests passed.

## Kesimpulan

Seluruh 23 skenario pengujian modul Property, Room &
Tenant berhasil. Pengujian regresi seluruh aplikasi
juga menunjukkan 93 automated test berhasil tanpa
kegagalan pada eksekusi akhir.
