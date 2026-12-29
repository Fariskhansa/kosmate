# KOSMATE API DOCUMENTATION

**Base URL:** `http://localhost:8080/api`

## 1. Authentication

Authentication digunakan untuk proses registrasi dan login pengguna KosMate. Sistem menggunakan JWT (JSON Web Token) untuk autentikasi endpoint yang membutuhkan akses pengguna.

### 1.1 Register

- **Method:** `POST`
- **Endpoint:** `/auth/register`
- **Authentication:** Tidak diperlukan.

**Request Body:**

```json
{
  "name": "Nama Pengguna",
  "email": "user@gmail.com",
  "phone": "081234567890",
  "password": "password123",
  "role": "pemilik"
}
```

Role yang tersedia:
- `pemilik`
- `penghuni`

### 1.2 Login

- **Method:** `POST`
- **Endpoint:** `/auth/login`
- **Authentication:** Tidak diperlukan.

**Request Body:**

```json
{
  "email": "user@gmail.com",
  "password": "password123"
}
```

**Response:**

```json
{
  "message": "Login berhasil",
  "token": "<JWT_TOKEN>",
  "user": {
    "id": 1,
    "name": "Nama Pengguna",
    "email": "user@gmail.com",
    "phone": "081234567890",
    "role": "pemilik"
  }
}
```

### 1.3 Authentication Header

Untuk mengakses endpoint yang dilindungi, sertakan JWT pada HTTP Header:

```http
Authorization: Bearer <JWT_TOKEN>
```

Token berlaku selama 24 jam. Jika token tidak disertakan atau tidak valid, server akan menolak permintaan.


## 2. Property API

Property API digunakan untuk mengelola data properti milik pengguna dengan role `pemilik`.

Semua endpoint Property membutuhkan JWT Authentication.

### 2.1 Get All Properties

Mengambil seluruh properti milik pemilik yang sedang login.

- **Method:** `GET`
- **Endpoint:** `/properties/`
- **Authentication:** Required

**Response:**

```json
{
  "message": "Data properti berhasil diambil",
  "data": [
    {
      "id": 1,
      "owner_id": 1,
      "name": "Kos Melati",
      "address": "Bandung",
      "description": "Kos nyaman dekat kampus"
    }
  ]
}
```

### 2.2 Get Property Detail

Mengambil detail properti berdasarkan ID.

- **Method:** `GET`
- **Endpoint:** `/properties/{id}`
- **Authentication:** Required

**Example:** `/properties/1`

**Response:**

```json
{
  "message": "Detail properti berhasil diambil",
  "data": {
    "id": 1,
    "owner_id": 1,
    "name": "Kos Melati",
    "address": "Bandung",
    "description": "Kos nyaman dekat kampus"
  }
}
```

### 2.3 Create Property

Menambahkan properti baru.

- **Method:** `POST`
- **Endpoint:** `/properties/`
- **Authentication:** Required

**Request Body:**

```json
{
  "name": "Kos Melati",
  "address": "Bandung",
  "description": "Kos nyaman dekat kampus"
}
```

**Ketentuan:**
- `name`: wajib diisi.
- `address`: wajib diisi.
- `description`: opsional.

**Response:**

```json
{
  "message": "Properti berhasil ditambahkan"
}
```

HTTP Status: `201 Created`

### 2.4 Update Property

Memperbarui data properti berdasarkan ID.

- **Method:** `PUT`
- **Endpoint:** `/properties/{id}`
- **Authentication:** Required

**Request Body:**

```json
{
  "name": "Kos Melati Updated",
  "address": "Jl. Telekomunikasi, Bandung",
  "description": "Kos dekat Telkom University"
}
```

**Ketentuan:**
- `name`: wajib diisi.
- `address`: wajib diisi.
- `description`: opsional.

**Response:**

```json
{
  "message": "Properti berhasil diperbarui"
}
```

### 2.5 Delete Property

Menghapus properti berdasarkan ID.

- **Method:** `DELETE`
- **Endpoint:** `/properties/{id}`
- **Authentication:** Required

**Response:**

```json
{
  "message": "Properti berhasil dihapus"
}
```

### 2.6 Property Access Rules

- Pengguna hanya dapat melihat dan mengelola properti miliknya sendiri.
- `owner_id` diperoleh dari JWT, bukan dari request body.
- Pemilik lain tidak dapat mengakses, mengubah, atau menghapus properti pengguna lain.
- Jika properti tidak ditemukan atau bukan milik pengguna yang login, server mengembalikan `404 Not Found`.

## 3. Room API

Room API digunakan untuk mengelola data kamar yang berada di dalam properti milik pengguna dengan role `pemilik`.

Semua endpoint Room membutuhkan JWT Authentication.

### 3.1 Get Rooms by Property

Mengambil seluruh kamar berdasarkan ID properti.

- **Method:** `GET`
- **Endpoint:** `/rooms/property/{propertyId}`
- **Authentication:** Required

**Example:** `/rooms/property/1`

**Response:**

```json
{
  "message": "Data kamar berhasil diambil",
  "data": [
    {
      "id": 1,
      "property_id": 1,
      "room_name": "Kamar A1",
      "room_type": "Standard",
      "price": 750000,
      "capacity": 1,
      "status": "tersedia",
      "description": "Kamar dengan fasilitas dasar"
    }
  ]
}
```

### 3.2 Get Room Detail

Mengambil detail kamar berdasarkan ID kamar.

- **Method:** `GET`
- **Endpoint:** `/rooms/{id}`
- **Authentication:** Required

**Example:** `/rooms/1`

**Response:**

```json
{
  "message": "Detail kamar berhasil diambil",
  "data": {
    "id": 1,
    "property_id": 1,
    "room_name": "Kamar A1",
    "room_type": "Standard",
    "price": 750000,
    "capacity": 1,
    "status": "tersedia",
    "description": "Kamar dengan fasilitas dasar"
  }
}
```

### 3.3 Create Room

Menambahkan kamar baru ke dalam properti.

- **Method:** `POST`
- **Endpoint:** `/rooms/property/{propertyId}`
- **Authentication:** Required

**Request Body:**

```json
{
  "room_name": "Kamar A2",
  "room_type": "Standard",
  "price": 750000,
  "capacity": 1,
  "status": "tersedia",
  "description": "Kamar nyaman dengan fasilitas dasar"
}
```

**Ketentuan Field:**

| Field | Ketentuan |
|---|---|
| `room_name` | Wajib diisi |
| `room_type` | Opsional |
| `price` | Wajib, angka minimal 0 |
| `capacity` | Minimal 1, default 1 |
| `status` | `tersedia`, `terisi`, atau `perbaikan`; default `tersedia` |
| `description` | Opsional |

**Response:**

```json
{
  "message": "Kamar berhasil ditambahkan"
}
```

HTTP Status: `201 Created`

### 3.4 Update Room

Memperbarui informasi kamar berdasarkan ID.

- **Method:** `PUT`
- **Endpoint:** `/rooms/{id}`
- **Authentication:** Required

**Request Body:**

```json
{
  "room_name": "Kamar A2 Updated",
  "room_type": "Deluxe",
  "price": 1000000,
  "capacity": 2,
  "status": "tersedia",
  "description": "Kamar deluxe dengan kapasitas dua orang"
}
```

**Ketentuan:**
- `room_name` wajib diisi.
- `price` wajib berupa angka dan minimal 0.
- `capacity` wajib berupa angka dan minimal 1.
- `status` wajib menggunakan salah satu nilai yang diizinkan.
- `room_type` dan `description` opsional.

**Response:**

```json
{
  "message": "Kamar berhasil diperbarui"
}
```

### 3.5 Delete Room

Menghapus kamar berdasarkan ID.

- **Method:** `DELETE`
- **Endpoint:** `/rooms/{id}`
- **Authentication:** Required

**Response:**

```json
{
  "message": "Kamar berhasil dihapus"
}
```

### 3.6 Room Access Rules

- Pemilik hanya dapat mengelola kamar pada properti miliknya.
- `owner_id` diperoleh dari JWT.
- Pengguna tidak dapat mengakses kamar milik pemilik lain.
- Jika kamar tidak ditemukan atau bukan milik pengguna yang login, server mengembalikan `404 Not Found`.
- Endpoint Room hanya dapat diakses oleh pengguna dengan role `pemilik`.

## 4. Complaint API

Complaint API digunakan penghuni untuk mengirim pengaduan dan pemilik untuk menindaklanjutinya. Semua endpoint membutuhkan JWT Authentication.

Sebelum digunakan, jalankan `server/sql/002_complaints.sql` pada database `kosmate_db`.

| Method | Endpoint | Role | Fungsi |
|---|---|---|---|
| `POST` | `/complaints/` | `penghuni` | Mengirim pengaduan |
| `GET` | `/complaints/` | `pemilik`, `penghuni` | Melihat riwayat pengaduan |
| `GET` | `/complaints/{id}` | `pemilik`, `penghuni` | Melihat detail pengaduan |
| `PUT` | `/complaints/{id}/status` | `pemilik` | Memperbarui status dan tanggapan |

### 4.1 Create Complaint

**Request Body:**

```json
{
  "title": "AC rusak",
  "description": "AC tidak dingin sejak kemarin"
}
```

**Ketentuan:**
- `title`: wajib diisi, maksimal 150 karakter.
- `description`: wajib diisi, maksimal 2000 karakter.
- Kamar diambil dari data penghuni aktif, bukan dari request body.

**Response:** HTTP Status `201 Created`

```json
{
  "message": "Pengaduan berhasil dikirim",
  "data": { "id": 1, "status": "menunggu" }
}
```

### 4.2 Get Complaints

Gunakan query opsional `status` untuk memfilter, contoh: `/complaints/?status=menunggu`.

**Response:**

```json
{
  "message": "Data pengaduan berhasil diambil",
  "data": [
    {
      "id": "1",
      "user_id": "2",
      "room_id": "1",
      "title": "AC rusak",
      "description": "AC tidak dingin sejak kemarin",
      "status": "menunggu",
      "response": null,
      "created_at": "2026-12-30 09:05:00",
      "updated_at": "2026-12-30 09:05:00",
      "tenant_name": "Rani",
      "tenant_phone": "081234567890",
      "room_name": "Kamar A1",
      "property_id": "1",
      "property_name": "Kos Melati"
    }
  ]
}
```

Endpoint detail mengembalikan satu objek dengan field yang sama.

### 4.3 Update Complaint Status

**Request Body:**

```json
{
  "status": "diproses",
  "response": "Teknisi datang besok pagi"
}
```

`response` opsional, tetapi wajib diisi jika status `ditolak`. Jika kosong, tanggapan sebelumnya dipertahankan.

| Status saat ini | Dapat diubah menjadi |
|---|---|
| `menunggu` | `diproses`, `selesai`, `ditolak` |
| `diproses` | `selesai`, `ditolak` |
| `selesai`, `ditolak` | Tidak dapat diubah |

Perubahan status yang tidak diperbolehkan menghasilkan `409 Conflict`.

### 4.4 Complaint Access Rules

- Penghuni hanya dapat melihat pengaduannya sendiri.
- Pemilik hanya dapat melihat dan mengubah pengaduan dari properti miliknya.
- Pengaduan yang tidak ditemukan atau bukan haknya menghasilkan `404 Not Found`.

## Server Configuration

- **Application:** KosMate API
- **Framework:** Dart Shelf
- **Port:** `8080`
- **Protocol:** HTTP
- **Local Base URL:** `http://localhost:8080/api`

### Available Route Groups

| Module | Route Prefix |
|---|---|
| Health | `/api/` |
| Authentication | `/api/auth/` |
| Protected | `/api/protected/` |
| Property | `/api/properties/` |
| Room | `/api/rooms/` |
| Complaint | `/api/complaints/` |

### Running the Backend

Jalankan backend melalui terminal:

```powershell
cd server
dart run bin/server.dart
```

Jika berhasil, terminal menampilkan:

```text
KosMate API running at http://localhost:8080
```

