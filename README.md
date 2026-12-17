<div align="center">

# ♻️ bener.in Mobile
<img width="1920" height="1080" alt="Benerin-Slide-Penutup" src="https://github.com/user-attachments/assets/61cabddd-91d6-4c61-9f20-6a75dc843e9f" />

### Repair Before Replace.

Aplikasi mobile untuk menemukan layanan reparasi, mengelola permintaan
perbaikan, dan membangun kebiasaan konsumsi yang lebih berkelanjutan.

![Flutter](https://img.shields.io/badge/Flutter-3.47.9-02569B?style=flat-square&logo=flutter)
![Dart](https://img.shields.io/badge/Dart-3.13.7-0175C2?style=flat-square&logo=dart)
![Django](https://img.shields.io/badge/Django-REST_API-092E20?style=flat-square&logo=django)
![Android](https://img.shields.io/badge/Platform-Android-3DDC84?style=flat-square&logo=android)
![Release](https://img.shields.io/badge/Release-v1.0.0-5D765D?style=flat-square)

**[Download APK](https://github.com/PBP-D-Kelompok-11/bener-in-mobile/releases/tag/v1.0.0)** ·
**[Live Website](https://hisyam-prasetyo-benerin.pws.cs.ui.ac.id/)** ·
**[Backend Repository](https://github.com/PBP-D-Kelompok-11/bener-in)** ·
**[Figma Design](https://www.figma.com/design/4P7jbg519odA22GUBpIscp/bener.in-mobile?node-id=7-2&t=xzTbXTIaE42j7Nyt-1)**

Developed by **Kelompok 11 — PBP D**  
Fakultas Ilmu Komputer, Universitas Indonesia

</div>

---

## Table of Contents

- [Application Overview](#application-overview)
- [Key Features](#key-features)
- [Modules and Responsibilities](#modules-and-responsibilities)
- [User Roles](#user-roles)
- [Technology Stack](#technology-stack)
- [System Architecture](#system-architecture)
- [API Reference](#api-reference)
- [Installation and Setup](#installation-and-setup)
- [Testing and Quality Assurance](#testing-and-quality-assurance)
- [Design and Deliverables](#design-and-deliverables)
- [Development Milestone](#development-milestone)
- [Team Members](#team-members)

---

## Application Overview

**bener.in Mobile** merupakan aplikasi Android berbasis Flutter yang
dikembangkan sebagai kelanjutan dari proyek web PTS bener.in pada mata
kuliah Pemrograman Berbasis Platform.

Aplikasi ini menghubungkan Customer dengan Mitra Reparasi melalui
platform yang terintegrasi, mulai dari pencarian tempat reparasi,
pengajuan permintaan, pemantauan status perbaikan, hingga pemberian
ulasan setelah reparasi selesai.

Dengan mengusung prinsip **repair before replace**, bener.in
mendorong pengguna untuk memperpanjang masa pakai barang melalui
reparasi sebagai alternatif sebelum melakukan penggantian.

## Key Features

| Feature | Description |
| :--- | :--- |
| Authentication & Registration | Registrasi dan autentikasi berdasarkan peran Customer dan Mitra Reparasi. |
| Profile Management | Pengelolaan informasi pribadi, foto profil, dan informasi usaha Mitra. |
| Repair Request | Pengajuan, perubahan, dan pembatalan permintaan reparasi sesuai status. |
| Repair Tracking | Pemantauan status dan riwayat reparasi oleh Customer dan Mitra. |
| Partner Discovery | Pencarian Mitra Reparasi berdasarkan lokasi dan kategori layanan. |
| Interactive Map | Visualisasi lokasi tempat reparasi menggunakan OpenStreetMap. |
| Saved Places | Penyimpanan tempat reparasi pilihan beserta catatan pengguna. |
| Review & Rating | Pembuatan, pengubahan, dan penghapusan ulasan setelah reparasi selesai. |
| Incoming Reviews | Akses bagi Mitra untuk melihat ulasan yang diterima dari Customer. |
| Impact Tracker | Pemantauan jumlah reparasi berhasil dan progres pencapaian badge. |

## Modules and Responsibilities

Pengembangan aplikasi dibagi menjadi lima modul yang saling
terintegrasi.

| Module | Name | Responsibilities | Developer |
| :---: | :--- | :--- | :--- |
| A | Authentication & User Profile | Registrasi, login, logout, dan pengelolaan profil pengguna. | Hisyam |
| B | Repair Request & Tracking | Pengajuan reparasi, pengelolaan permintaan, transisi status, dan riwayat reparasi. | Akmal |
| C | Repair Partner Profile | Pengelolaan profil usaha, kategori layanan, alamat, dan kontak Mitra. | Hafizh |
| D | Repair Location & Discovery | Pencarian Mitra, integrasi peta, dan pengelolaan saved places. | Dave |
| E | Review & Impact Tracker | CRUD ulasan, rating Mitra, statistik reparasi, dan progres badge. | Aufa |

## User Roles

Aplikasi menyediakan tiga tingkat akses sesuai status autentikasi
dan peran pengguna.

| Capability | Guest | Customer | Mitra Reparasi |
| :--- | :---: | :---: | :---: |
| Menjelajahi tempat reparasi | ✓ | ✓ | ✓ |
| Melihat profil publik Mitra | ✓ | ✓ | ✓ |
| Mengelola profil pribadi | — | ✓ | ✓ |
| Mengajukan permintaan reparasi | — | ✓ | — |
| Memantau permintaan reparasi | — | ✓ | ✓ |
| Mengelola status reparasi masuk | — | — | ✓ |
| Mengelola profil usaha | — | — | ✓ |
| Menyimpan tempat reparasi | — | ✓ | — |
| Memberikan ulasan | — | ✓ | — |
| Melihat ulasan masuk | — | — | ✓ |
| Mengakses Impact Tracker | — | ✓ | — |

## Technology Stack

| Category | Technology |
| :--- | :--- |
| Mobile Framework | Flutter |
| Programming Language | Dart |
| Backend Framework | Django |
| API Framework | Django REST Framework |
| Local Database | SQLite |
| Data Exchange | REST API & JSON |
| Authentication | Django Session Authentication |
| Request Security | CSRF Protection |
| Mapping | OpenStreetMap |
| UI/UX Design | Figma |
| Version Control | Git & GitHub |
| Continuous Integration | GitHub Actions |
| Backend Deployment | PWS Fasilkom UI |
| Distribution | GitHub Releases |

## System Architecture

bener.in Mobile menggunakan arsitektur client-server dengan Flutter
sebagai frontend dan Django REST Framework sebagai backend.

```mermaid
flowchart TD
    A[Flutter Mobile Application]
    B[Django REST API]
    C[Authentication & Session]
    D[Application Modules]
    E[(Django Database)]
    F[Django Web Application]
    G[OpenStreetMap Services]

    A <-->|HTTP / JSON| B
    B --> C
    B --> D
    C --> E
    D <--> E
    F <--> E
    D <--> G
```

### Integration with the PTS Web Application

Aplikasi Flutter terintegrasi dengan backend Django yang digunakan
oleh website bener.in.

- Flutter berkomunikasi dengan Django melalui REST API dan JSON.
- Data akun, Mitra, permintaan reparasi, dan ulasan disimpan pada
  database Django.
- Autentikasi menggunakan sesi Django dan perlindungan CSRF.
- Hak akses ditentukan berdasarkan identitas dan peran pengguna.
- Profil Mitra, hasil pencarian, dan permintaan reparasi menggunakan
  identitas `MitraReparasi` yang konsisten.

### Repository and Deployment

| Resource | Link |
| :--- | :--- |
| Flutter Repository | [bener-in-mobile](https://github.com/PBP-D-Kelompok-11/bener-in-mobile) |
| Django Repository | [bener-in](https://github.com/PBP-D-Kelompok-11/bener-in) |
| Live Web Application | [bener.in on PWS](https://hisyam-prasetyo-benerin.pws.cs.ui.ac.id/) |

## API Reference

Seluruh endpoint mobile menggunakan prefix berikut:

```text
/api/v1/
```

### Module A — Authentication & User Profile

| Method | Endpoint | Description |
| :--- | :--- | :--- |
| GET | `/auth/csrf/` | Mengambil token CSRF. |
| POST | `/auth/login/` | Memulai sesi pengguna. |
| POST | `/auth/logout/` | Mengakhiri sesi pengguna. |
| GET | `/auth/me/` | Mengambil identitas akun aktif. |
| POST | `/auth/register/validate/` | Memvalidasi formulir registrasi. |
| POST | `/auth/register/` | Mendaftarkan akun baru. |
| GET | `/auth/terms/` | Mengambil syarat penggunaan dan versinya. |
| GET | `/auth/me/profile/` | Mengambil profil pengguna. |
| PATCH | `/auth/me/profile/` | Memperbarui profil pengguna. |

### Module B — Repair Request & Tracking

| Method | Endpoint | Description |
| :--- | :--- | :--- |
| GET | `/repairs/` | Mengambil daftar permintaan reparasi. |
| POST | `/repairs/` | Membuat permintaan reparasi. |
| GET | `/repairs/{id}/` | Mengambil detail reparasi. |
| PATCH | `/repairs/{id}/` | Memperbarui permintaan reparasi. |
| POST | `/repairs/{id}/cancel/` | Membatalkan permintaan reparasi. |
| POST | `/repairs/{id}/transition/` | Memperbarui status reparasi. |

### Module C — Repair Partner Profile

| Method | Endpoint | Description |
| :--- | :--- | :--- |
| GET | `/mitra/{id}/` | Mengambil detail Mitra aktif. |
| GET | `/mitra/me/` | Mengambil profil usaha sendiri. |
| PATCH | `/mitra/me/` | Memperbarui profil usaha sendiri. |

### Module D — Repair Location & Discovery

| Method | Endpoint | Description |
| :--- | :--- | :--- |
| GET | `/locations/mitra/` | Mencari Mitra berdasarkan lokasi dan kategori. |
| GET | `/saved-places/` | Mengambil daftar tempat tersimpan. |
| POST | `/saved-places/` | Menyimpan tempat reparasi. |
| PATCH | `/saved-places/{id}/` | Memperbarui tempat tersimpan. |
| DELETE | `/saved-places/{id}/` | Menghapus tempat tersimpan. |

Endpoint pencarian mendukung parameter `lat`, `lng`, `radius_km`,
dan `category`.

### Module E — Review & Impact Tracker

| Method | Endpoint | Description |
| :--- | :--- | :--- |
| GET | `/reviews/` | Mengambil daftar ulasan Customer. |
| POST | `/reviews/` | Membuat ulasan reparasi. |
| GET | `/reviews/{id}/` | Mengambil detail ulasan. |
| PATCH | `/reviews/{id}/` | Memperbarui ulasan. |
| DELETE | `/reviews/{id}/` | Menghapus ulasan. |
| GET | `/reviews/pending/` | Mengambil reparasi selesai yang belum diulas. |
| GET | `/mitra/{id}/reviews/` | Mengambil ulasan dan statistik rating Mitra. |
| GET | `/impact/` | Mengambil statistik Impact dan progres badge. |

> Ketersediaan endpoint pada PWS mengikuti versi backend yang
> telah dideploy. Referensi di atas mencakup endpoint utama
> aplikasi, bukan seluruh endpoint Django.

## Installation and Setup

### Prerequisites

Pastikan perangkat pengembangan telah memiliki:

- Git
- Python
- Flutter stable 3.47.9
- Dart 3.13.7
- Android Studio dan Android SDK
- Android SDK Platform 36
- Android NDK 28.2.13676358
- Android Emulator atau perangkat Android

Verifikasi konfigurasi Flutter:

```powershell
flutter doctor -v
flutter devices
```

### 1. Clone Repositories

```powershell
git clone https://github.com/PBP-D-Kelompok-11/bener-in.git

git clone https://github.com/PBP-D-Kelompok-11/bener-in-mobile.git
```

### 2. Configure the Django Backend

Buka terminal PowerShell pada repository backend:

```powershell
cd bener-in

python -m venv env

.\env\Scripts\python.exe -m pip install -r requirements.txt

$env:PRODUCTION = 'False'

.\env\Scripts\python.exe manage.py migrate
```

Jalankan pengujian backend:

```powershell
.\env\Scripts\python.exe manage.py test mobile_api
```

Jalankan development server:

```powershell
.\env\Scripts\python.exe manage.py runserver 127.0.0.1:8000
```

Backend lokal dapat diakses melalui:

```text
http://127.0.0.1:8000
```

### 3. Configure the Flutter Application

Buka terminal kedua pada repository Flutter:

```powershell
cd bener-in-mobile

flutter pub get
```

Pastikan satu emulator atau perangkat Android telah aktif.

Teruskan port backend lokal menggunakan ADB:

```powershell
& "$env:ANDROID_HOME\platform-tools\adb.exe" reverse tcp:8000 tcp:8000
```

Pastikan environment variable `ANDROID_HOME` telah mengarah
ke direktori Android SDK.

Jalankan aplikasi:

```powershell
flutter run --dart-define=API_BASE_URL=http://127.0.0.1:8000
```

### 4. Run with the Deployed Backend

Untuk menggunakan backend PWS, jalankan:

```powershell
flutter run
```

Aplikasi akan menggunakan alamat deployment PWS bawaan.

Untuk memeriksa ketersediaan API deployment:

```powershell
$pws = 'https://hisyam-prasetyo-benerin.pws.cs.ui.ac.id'

Invoke-RestMethod "$pws/api/v1/auth/csrf/"

Invoke-RestMethod "$pws/api/v1/locations/mitra/?lat=-6.36&lng=106.83"
```

### 5. Build the Android Application

Build APK debug:

```powershell
flutter build apk --debug
```

Build APK release menggunakan backend PWS bawaan:

```powershell
flutter build apk --release
```

File hasil build tersedia pada:

```text
build/app/outputs/flutter-apk/
```

APK yang telah dipublikasikan dapat diunduh melalui
[GitHub Release v1.0.0](https://github.com/PBP-D-Kelompok-11/bener-in-mobile/releases/tag/v1.0.0).

## Registration and Account Management

### Account Registration

Pengguna dapat melakukan registrasi melalui tab **Akun → Daftar**
dengan memilih peran Customer atau Mitra Reparasi.

Alur registrasi mencakup:

1. Pengisian informasi akun.
2. Validasi data oleh backend Django.
3. Peninjauan syarat penggunaan.
4. Persetujuan terhadap versi syarat penggunaan yang aktif.
5. Pembuatan akun dan inisialisasi sesi autentikasi.

Untuk Mitra Reparasi, registrasi juga mencakup penentuan lokasi
usaha melalui peta OpenStreetMap dan konfirmasi alamat.

### Profile Management

Pengguna yang telah masuk dapat membuka **Akun → Edit Profil**
untuk memperbarui:

- Nama lengkap.
- Email.
- Nomor telepon.
- Alamat.
- Foto profil dengan ukuran maksimal 1 MB.

Mitra juga dapat mengelola informasi usaha, kategori layanan,
alamat, dan kontak melalui halaman pengelolaan profil usaha.

Perubahan alamat usaha memerlukan konfirmasi titik pada peta
atau hasil pencarian alamat agar koordinat tetap sesuai.

### Development Notes

Pastikan migrasi berikut telah diterapkan:

- `authentication/0002_registration_terms`
- `authentication/0003_profile_photo`

Seluruh migrasi dapat diterapkan melalui:

```powershell
python manage.py migrate
```

Naskah syarat penggunaan tersedia pada `mobile_api/registration.py`
di repository backend.

Kontak dukungan dan periode penyimpanan data perlu dikonfirmasi
sebelum registrasi dibuka untuk penggunaan umum. Versi syarat
penggunaan harus diperbarui apabila terdapat perubahan isi.

Untuk pengujian lokal, gunakan akun Customer dan Mitra dengan
data dummy. Mitra di sekitar Depok akan muncul pada pencarian awal.

## Testing and Quality Assurance

Pengujian dilakukan pada sisi backend, frontend, dan integrasi
antar modul untuk menjaga konsistensi fungsional aplikasi.

### Backend Testing

```powershell
python manage.py test mobile_api --noinput
```

Untuk menjalankan seluruh suite Django:

```powershell
python manage.py test --noinput
```

Pengujian menggunakan database sementara yang terpisah dari
database aplikasi.

### Flutter Testing

```powershell
flutter analyze

flutter test

flutter build apk --debug
```

### Testing Coverage

Pengujian mencakup:

- Authentication and authorization.
- Input and form validation.
- CRUD operations.
- Repair status transitions and tracking.
- API response and JSON serialization.
- Review ownership and rating validation.
- Impact calculation and badge progression.
- Data synchronization between web and mobile.
- Integration between application modules.

### Continuous Integration

Repository menggunakan GitHub Actions untuk menjalankan
pemeriksaan Flutter pada pull request dan branch `main`.

Riwayat pemeriksaan dapat diakses melalui
[GitHub Actions](https://github.com/PBP-D-Kelompok-11/bener-in-mobile/actions).

## Design and Deliverables

| Deliverable | Description | Link |
| :--- | :--- | :--- |
| UI/UX Design | Desain antarmuka dan visual aplikasi. | [View Figma Design](https://www.figma.com/design/4P7jbg519odA22GUBpIscp/bener.in-mobile?node-id=7-2&t=xzTbXTIaE42j7Nyt-1) |
| Interactive Prototype | Prototype interaktif aplikasi mobile. | [View Prototype](https://www.figma.com/proto/4P7jbg519odA22GUBpIscp/bener.in-mobile?node-id=126-396&p=f&t=lEsQcEv6vsJhDBAg-1&scaling=min-zoom&content-scaling=fixed&page-id=123%3A3502&starting-point-node-id=126%3A396&show-proto-sidebar=1) |
| Promotional Video | Video pengenalan aplikasi bener.in. | [Watch Video](https://drive.google.com/file/d/1zKXzVxo38MoPn2iowLLwpUHmB6l73qLr/view?usp=sharing) |
| Android Application | Distribusi APK aplikasi. | [Download APK](https://github.com/PBP-D-Kelompok-11/bener-in-mobile/releases/tag/v1.0.0) |
| Backend Application | Website dan layanan API Django. | [Visit Website](https://hisyam-prasetyo-benerin.pws.cs.ui.ac.id/) |

## Development Milestone

### Checkpoint 1

Checkpoint 1 berfokus pada implementasi awal setiap modul,
navigasi dasar Flutter, dan integrasi endpoint Django REST Framework.

Setiap modul ditargetkan memiliki minimal satu halaman yang dapat
diakses melalui navigasi aplikasi serta endpoint backend yang
menggunakan data Django.

Endpoint awal meliputi:

| Module | Initial Endpoint |
| :---: | :--- |
| A | `/api/v1/auth/csrf/`, `/auth/login/`, `/auth/me/`, `/auth/logout/` |
| B | `/api/v1/repairs/` |
| C | `/api/v1/mitra/{id}/` |
| D | `/api/v1/locations/mitra/` |
| E | `/api/v1/impact/` |

Implementasi awal backend dapat ditinjau pada
[Checkpoint 1 Commit](https://github.com/PBP-D-Kelompok-11/bener-in/commit/dd2294c842d1286d0bc3194171e1fe014e0b0ddc).

### Final Release — v1.0.0

Rilis final mencakup pengembangan fitur pada kelima modul,
integrasi antarmodul, penyempurnaan antarmuka, validasi data,
serta distribusi aplikasi Android.

Lihat [Release v1.0.0](https://github.com/PBP-D-Kelompok-11/bener-in-mobile/releases/tag/v1.0.0)
untuk mengakses artefak aplikasi.

## Team Members

**Kelompok 11 — PBP D**

Fakultas Ilmu Komputer, Universitas Indonesia.

| NPM | Name | Responsibility |
| :--- | :--- | :--- |
| 2506614763 | Hisyam Prasetyo | Authentication & User Profile |
| 2506548295 | Muhammad Akmal Haqqani | Repair Request & Tracking |
| 2506656785 | Hafizh Zuhdi Hartanto | Repair Partner Profile |
| 2506656601 | Dave Wesley Tjoeng | Repair Location & Discovery |
| 2506656500 | Aufa Nurcahyo | Review & Impact Tracker |

---

<div align="center">

**♻️ bener.in — Repair Before Replace.**

Developed as part of the Platform-Based Programming course.  
Faculty of Computer Science, Universitas Indonesia.

**Kelompok 11 · PBP D · 2026**

</div>
