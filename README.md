# PowerGym Desktop

PowerGym Desktop adalah aplikasi desktop berbasis Flutter untuk mendukung operasional internal pusat kebugaran. Aplikasi ini berkomunikasi dengan **PowerGym Laravel REST API** untuk mengakses data, menjalankan proses bisnis, dan mengelola aktivitas operasional gym.

Aplikasi ini ditujukan bagi pengguna internal dengan peran **Owner, Admin, dan Kasir**. PowerGym Desktop tidak mengakses database secara langsung. Seluruh komunikasi data dan penerapan aturan bisnis dilakukan melalui backend PowerGym API.

- **PowerGym API:** https://github.com/alhilalakbar/powergym-api
- **PowerGym Desktop:** https://github.com/alhilalakbar/powergym_desktop

## Daftar Isi

- [Fitur](#fitur)
- [Teknologi yang Digunakan](#teknologi-yang-digunakan)
- [Arsitektur](#arsitektur)
- [Struktur Proyek](#struktur-proyek)
- [Penyiapan Repositori](#penyiapan-repositori)
- [Lingkungan Pengembangan](#lingkungan-pengembangan)
- [Penyiapan Backend](#penyiapan-backend)
- [Penyiapan Aplikasi Desktop](#penyiapan-aplikasi-desktop)
- [Konfigurasi API](#konfigurasi-api)
- [Penyimpanan Autentikasi](#penyimpanan-autentikasi)
- [Persyaratan Perangkat Keras](#persyaratan-perangkat-keras)
- [Menjalankan Aplikasi](#menjalankan-aplikasi)
- [Hasil Build](#hasil-build)
- [Pengujian dan Kualitas Kode](#pengujian-dan-kualitas-kode)
- [Dukungan Platform](#dukungan-platform)
- [Pemecahan Masalah](#pemecahan-masalah)
- [Keterbatasan yang Diketahui](#keterbatasan-yang-diketahui)
- [Dokumentasi Resmi](#dokumentasi-resmi)
- [Kebijakan Proyek](#kebijakan-proyek)

## Fitur

Modul-modul berikut tersedia dalam kode sumber Desktop. Keberadaan modul tidak otomatis berarti seluruh alur kerja telah diuji pada setiap lingkungan backend dan perangkat.

- **Autentikasi dan pengguna:** login, pengelolaan sesi, logout, pengelolaan pengguna, dan perubahan kata sandi.
- **Dashboard:** ringkasan informasi operasional dan aktivitas gym.
- **Member dan membership:** pengelolaan anggota, paket membership, transaksi pembayaran, dan status membership.
- **Check-in dan kunjungan:** pencatatan check-in anggota, riwayat kunjungan, serta pengelolaan kartu RFID.
- **Master data:** pengelolaan kategori, produk, pemasok, paket membership, dan data pendukung lainnya.
- **Penjualan:** pencatatan transaksi penjualan dan pengelolaan data transaksi.
- **Pembelian dan persediaan:** permintaan pembelian, persetujuan pembelian, pembelian stok, penerimaan barang, dan stok awal.
- **Laporan:** laporan operasional, penjualan, kunjungan, membership, dan pembelian.
- **Recycle Bin:** pengelolaan data yang dinonaktifkan atau dihapus melalui mekanisme yang tersedia di aplikasi.
- **Notifikasi:** pengelolaan dan penyajian notifikasi operasional.
- **Pencetakan:** layanan pencetakan struk dan dokumen transaksi melalui fasilitas pencetakan sistem operasi.

## Teknologi yang Digunakan

| Komponen | Penggunaan |
| --- | --- |
| Flutter | Kerangka kerja aplikasi desktop |
| Dart | Bahasa pemrograman |
| Riverpod | Manajemen state dan pengelolaan dependensi |
| GoRouter | Navigasi dan pengelolaan rute |
| Dio | Komunikasi HTTP dengan backend |
| Flutter Secure Storage | Penyimpanan token autentikasi |
| Laravel | Backend REST API dan logika bisnis |
| Laravel Sanctum | Autentikasi API |
| MariaDB / MySQL | Database backend |

`pubspec.yaml` mendeklarasikan dependency aplikasi, sedangkan `pubspec.lock` mencatat versi dependency hasil resolusi. Pertahankan lockfile tersebut agar lingkungan pengembangan antaranggota kelompok tetap konsisten.

## Arsitektur

PowerGym Desktop menggunakan pendekatan **Feature-First Architecture** untuk mengelompokkan kode berdasarkan modul atau kemampuan bisnis aplikasi.

Alur komunikasi aplikasi secara umum:

```text
Presentation Layer
       |
       v
Riverpod Providers
       |
       v
Repository Layer
       |
       v
ApiClient
       |
       v
Dio HTTP Client
       |
       v
PowerGym Laravel REST API
       |
       v
MariaDB / MySQL
```

### Pembagian direktori

- `core/` berisi infrastruktur lintas fitur, seperti autentikasi, networking, routing, tema, konfigurasi aplikasi, dan layanan umum.
- `features/` berisi modul bisnis aplikasi. Setiap fitur dapat memiliki model, repository, provider, halaman, dialog, dan komponen UI sesuai kebutuhan.
- `shared/` berisi komponen, utilitas, dan layanan yang digunakan bersama oleh beberapa fitur.
- `assets/` berisi aset visual aplikasi, termasuk logo dan gambar pendukung.
- `test/` berisi automated test untuk memverifikasi perilaku aplikasi.

Tidak semua feature wajib memiliki seluruh lapisan. Struktur internal mengikuti kebutuhan masing-masing modul.

### Manajemen state dan komunikasi API

Riverpod digunakan untuk mengelola state, dependensi, serta komunikasi antara presentation layer dan repository.

Repository bertanggung jawab mengelola operasi data dan berkomunikasi dengan `ApiClient`. Dio digunakan sebagai HTTP client untuk mengirim request ke backend.

`API_BASE_URL` dibaca melalui Dart define ketika aplikasi dijalankan atau dibangun. Token autentikasi disimpan melalui integrasi secure storage sistem operasi.

Pembatasan rute dan penyembunyian menu hanya merupakan lapisan pengalaman pengguna. Backend tetap menjadi batas keamanan utama dan harus menegakkan otorisasi Owner, Admin, dan Kasir.

## Struktur Proyek

Gambaran umum struktur direktori:

```text
powergym_desktop/
├── assets/
│   └── images/
├── lib/
│   ├── core/
│   │   ├── auth/
│   │   ├── navigation/
│   │   ├── network/
│   │   ├── router/
│   │   └── theme/
│   ├── features/
│   │   ├── authentication/
│   │   ├── dashboard/
│   │   ├── master_data/
│   │   ├── members/
│   │   ├── membership_transactions/
│   │   ├── purchasing/
│   │   ├── reports/
│   │   ├── sales/
│   │   └── ...
│   ├── shared/
│   └── main.dart
├── linux/
│   ├── flutter/
│   ├── packaging/
│   └── runner/
├── windows/
│   └── runner/
├── test/
├── analysis_options.yaml
├── pubspec.lock
├── pubspec.yaml
└── README.md
```

Struktur di atas merupakan gambaran tingkat atas, bukan daftar seluruh file dan subdirektori.

Entry point aplikasi berada di `lib/main.dart`.

## Penyiapan Repositori

PowerGym Desktop dan PowerGym API merupakan dua komponen terpisah. Keduanya dapat disimpan di direktori yang berbeda.

### Mendapatkan kode sumber PowerGym Desktop

**Linux:**

```bash
mkdir -p ~/projects
cd ~/projects
git clone https://github.com/alhilalakbar/powergym_desktop.git
cd powergym_desktop
```

**Windows PowerShell:**

```powershell
New-Item -ItemType Directory -Force "$HOME\projects" | Out-Null
Set-Location "$HOME\projects"
git clone https://github.com/alhilalakbar/powergym_desktop.git
Set-Location .\powergym_desktop
```

Pastikan terminal berada di direktori yang memiliki `pubspec.yaml`.

```bash
pwd
ls
```

### Mendapatkan PowerGym API

Clone backend secara terpisah:

```bash
mkdir -p ~/projects
cd ~/projects
git clone https://github.com/alhilalakbar/powergym-api.git
cd powergym-api
```

Untuk penyiapan PHP, Composer, database, migration, dan seeder, ikuti dokumentasi pada repository PowerGym API.

## Lingkungan Pengembangan

### Perangkat yang Diperlukan

- Git.
- Flutter SDK versi stable yang kompatibel dengan `pubspec.yaml`.
- Dart SDK yang disertakan bersama Flutter.
- Toolchain native sesuai sistem operasi target.
- PHP, Composer, dan MariaDB/MySQL untuk menjalankan backend.

### Referensi Pemeriksaan Flutter

Jalankan:

```bash
git --version
flutter --version
dart --version
flutter doctor -v
flutter devices
```

Pastikan Flutter mengenali target desktop yang akan digunakan.

### Menyiapkan Windows

Untuk membangun aplikasi Windows, instal:

1. Visual Studio Community.
2. Workload **Desktop development with C++**.
3. Windows SDK dan komponen C++ yang direkomendasikan.

Visual Studio berbeda dari Visual Studio Code. VS Code dapat digunakan sebagai editor, tetapi toolchain native Windows tetap diperlukan.

Periksa kesiapan lingkungan:

```powershell
flutter doctor -v
flutter devices
```

### Menyiapkan Linux

Untuk Ubuntu, Debian, dan Linux Mint, instal dependensi build berikut:

```bash
sudo apt update

sudo apt install -y \
  clang \
  cmake \
  ninja-build \
  pkg-config \
  libgtk-3-dev \
  libstdc++-12-dev \
  libsecret-1-dev \
  libsecret-1-0
```

Flutter Linux membutuhkan toolchain native dan GTK. Integrasi secure storage juga memerlukan layanan Secret Service/keyring pada sesi desktop.

Periksa kesiapan lingkungan:

```bash
flutter doctor -v
flutter devices
```

Nama paket dapat berbeda tergantung distribusi dan versi Linux yang digunakan.

## Penyiapan Backend

PowerGym Desktop merupakan aplikasi client. Backend harus aktif agar fitur autentikasi, pengelolaan data, transaksi, dan laporan dapat digunakan.

Ikuti README PowerGym API untuk menyiapkan:

- PHP dan Composer.
- MariaDB atau MySQL.
- File konfigurasi `.env`.
- Database pengembangan.
- Migration dan seeder.
- Akun pengembangan.

Setelah backend siap, jalankan dari direktori API:

```bash
php artisan serve
```

Secara default, server Laravel tersedia pada:

```text
http://127.0.0.1:8000
```

Endpoint health dapat digunakan untuk memeriksa konektivitas API:

```text
http://127.0.0.1:8000/api/v1/health
```

Biarkan terminal backend tetap berjalan selama aplikasi Desktop digunakan.

## Penyiapan Aplikasi Desktop

Setelah mendapatkan source code, jalankan:

```bash
flutter pub get
```

Perintah tersebut mengambil dependency yang sudah dideklarasikan dalam `pubspec.yaml`.

Untuk memeriksa dependency yang tersedia:

```bash
flutter pub outdated
```

Jangan menggunakan `flutter pub upgrade` atau `flutter pub add` secara sembarangan. Perubahan dependency sebaiknya dilakukan berdasarkan kebutuhan dan keputusan pengembangan proyek.

## Konfigurasi API

Aplikasi membaca konfigurasi API melalui Dart define:

```text
API_BASE_URL
```

Alamat bawaan yang digunakan untuk development lokal:

```text
http://localhost:8000/api/v1
```

Pastikan URL menyertakan `/api/v1`.

### API pada komputer yang sama

Jika backend berjalan pada komputer yang sama dengan aplikasi Desktop, gunakan:

```text
http://localhost:8000/api/v1
```

### API pada komputer lain

Jika backend berjalan pada komputer server dengan IP lokal `192.168.1.20`, gunakan:

```text
http://192.168.1.20:8000/api/v1
```

Backend harus menerima koneksi dari jaringan lokal dan firewall harus mengizinkan akses ke port yang digunakan.

Untuk penggunaan produksi, gunakan domain dan HTTPS. Jangan membuka development server Laravel langsung ke internet.

### Menjalankan dengan konfigurasi API khusus

Konfigurasi API dapat diberikan saat menjalankan atau membangun aplikasi:

```bash
--dart-define=API_BASE_URL=http://localhost:8000/api/v1
```

Nilai tersebut ditentukan ketika aplikasi dijalankan atau dibangun. Jika alamat backend berubah, jalankan ulang atau build ulang aplikasi dengan nilai yang sesuai.

## Penyimpanan Autentikasi

PowerGym Desktop menggunakan integrasi secure storage sistem operasi untuk menyimpan token autentikasi.

Token tidak boleh disimpan di source code, log, atau file konfigurasi plaintext.

Pada Linux, secure storage memerlukan layanan Secret Service/keyring yang aktif dan dapat diakses oleh sesi desktop pengguna.

Pada Windows, integrasi secure storage menggunakan mekanisme penyimpanan aman yang disediakan platform.

Jika layanan penyimpanan aman tidak tersedia, alur autentikasi dapat mengalami kegagalan.

## Persyaratan Perangkat Keras

Selain komputer yang menjalankan aplikasi, beberapa fitur operasional dapat membutuhkan perangkat tambahan.

### RFID Card Reader

Fitur pemindaian kartu RFID pada PowerGym Desktop menggunakan mekanisme **USB HID Keyboard Emulation**.

Dengan mekanisme ini, RFID Card Reader dikenali oleh sistem operasi sebagai perangkat input keyboard. Ketika kartu ditempelkan pada reader, UID kartu dikirimkan sebagai input teks ke kolom pemindaian pada aplikasi.

Persyaratan reader:

- Menggunakan koneksi USB.
- Mendukung mode **USB HID Keyboard Emulation**.
- Mengirimkan UID kartu sebagai input teks.
- Menghasilkan format UID yang sesuai dengan data kartu yang terdaftar pada sistem.

### Frekuensi RFID yang Didukung

Secara umum, reader USB HID dapat menggunakan kartu dengan frekuensi yang berbeda, selama reader dan kartu saling kompatibel.

| Frekuensi | Keterangan |
| --- | --- |
| 125 kHz | Dapat digunakan dengan reader USB HID yang kompatibel |
| 13.56 MHz | Dapat digunakan dengan reader USB HID yang kompatibel dan menjadi pilihan yang direkomendasikan |

**Rekomendasi: RFID 13.56 MHz**

Penggunaan kartu 13.56 MHz lebih direkomendasikan karena membuka kemungkinan pemanfaatan kartu yang sama pada perangkat Desktop dan perangkat Android yang memiliki NFC.

Namun, kemampuan membaca kartu melalui NFC Android bergantung pada teknologi kartu, protokol yang digunakan, dan dukungan perangkat Android. Tidak semua kartu 13.56 MHz otomatis kompatibel dengan NFC Android.

Kartu 125 kHz tidak dapat dibaca menggunakan NFC bawaan Android karena NFC Android bekerja pada frekuensi 13.56 MHz.

### Catatan Kompatibilitas

- Reader dan kartu harus menggunakan teknologi serta frekuensi yang saling kompatibel.
- Reader harus benar-benar mendukung USB HID Keyboard Emulation, bukan hanya menyediakan koneksi USB.
- Format UID yang dikirimkan reader harus konsisten dengan format UID yang digunakan oleh aplikasi dan backend.
- Perbedaan urutan byte, representasi hexadecimal, atau format keluaran UID dapat menyebabkan kartu tidak dikenali.
- Dukungan pembacaan NFC pada Android merupakan kemampuan perangkat Mobile dan bukan bagian dari mekanisme USB HID Desktop.

### Printer

Printer thermal dapat digunakan untuk kebutuhan pencetakan struk apabila perangkat dan driver telah dikenali oleh sistem operasi.

| Perangkat | Keterangan |
| --- | --- |
| RFID Card Reader USB HID | Dibutuhkan untuk pemindaian kartu RFID |
| Printer thermal | Opsional, untuk pencetakan struk |
| Keyboard dan mouse | Perangkat input standar |

Kompatibilitas dan hasil pencetakan perlu diuji menggunakan perangkat yang akan digunakan.

## Menjalankan Aplikasi

Pastikan backend berjalan terlebih dahulu.

### Linux

```bash
flutter run -d linux \
  --dart-define=API_BASE_URL=http://localhost:8000/api/v1
```

### Windows

```powershell
flutter run -d windows `
  --dart-define=API_BASE_URL=http://localhost:8000/api/v1
```

Jika terdapat lebih dari satu perangkat atau target, gunakan `flutter devices` untuk memeriksa target yang tersedia.

Ketika `flutter run` berjalan, tekan `r` untuk hot reload atau `q` untuk menghentikan sesi Flutter.

## Hasil Build

`flutter run` digunakan untuk pengembangan. Untuk menghasilkan aplikasi release, gunakan perintah build berikut.

### Build Linux

```bash
flutter build linux --release \
  --dart-define=API_BASE_URL=https://your-api-domain/api/v1
```

Hasil build tersedia di:

```text
build/linux/x64/release/bundle/
```

Jalankan executable `powergym_desktop` dari direktori bundle.

Bundle Linux berisi executable dan dependensi aplikasi yang diperlukan. Bundle tersebut bukan otomatis paket instalasi `.deb` atau `.rpm`.

### Build Windows

```powershell
flutter build windows --release `
  --dart-define=API_BASE_URL=https://your-api-domain/api/v1
```

Hasil build tersedia di:

```text
build\windows\x64\runner\Release\
```

Jangan mendistribusikan executable `.exe` sendirian. Bagikan seluruh direktori Release atau siapkan installer yang menyertakan file pendamping yang diperlukan.

### Konfigurasi API untuk Release

Ganti `your-api-domain` dengan domain backend yang benar-benar digunakan.

Jangan menggunakan `localhost` pada aplikasi yang didistribusikan ke komputer lain, kecuali backend memang berjalan pada komputer tersebut.

## Pengujian dan Kualitas Kode

Jalankan dari direktori aplikasi Desktop:

```bash
flutter pub get
flutter analyze
flutter test
```

Keterangan:

- `flutter pub get` mengambil dependency proyek.
- `flutter analyze` memeriksa masalah statis pada kode Dart.
- `flutter test` menjalankan automated test yang tersedia.

Untuk memverifikasi hasil build Linux:

```bash
flutter build linux --release \
  --dart-define=API_BASE_URL=http://localhost:8000/api/v1
```

Untuk Windows:

```powershell
flutter build windows --release `
  --dart-define=API_BASE_URL=http://localhost:8000/api/v1
```

Keberhasilan analyzer, test, dan build tidak otomatis membuktikan seluruh fitur berhasil berkomunikasi dengan backend aktif. Pengujian integrasi dan perangkat keras harus dilakukan secara terpisah.

## Dukungan Platform

| Platform | Status |
| --- | --- |
| Linux | Target build tersedia |
| Windows | Target build tersedia |
| macOS | Belum disiapkan atau diverifikasi |

Dukungan platform Flutter SDK tidak otomatis berarti seluruh runner dan integrasi platform telah tersedia pada repository ini.

## Pemecahan Masalah

### `flutter` tidak ditemukan

Periksa lokasi Flutter SDK dan pastikan direktori `bin` telah ditambahkan ke `PATH`. Buka terminal baru setelah memperbarui konfigurasi.

### Flutter tidak mengenali target Linux

Pastikan dependensi Linux sudah terpasang, kemudian jalankan:

```bash
flutter doctor -v
flutter devices
```

### Windows gagal melakukan build

Pastikan Visual Studio dan workload **Desktop development with C++** telah terpasang. Jalankan `flutter doctor -v` untuk memeriksa toolchain.

### `flutter pub get` gagal

Periksa koneksi internet, versi Flutter, serta keberadaan `pubspec.yaml` dan `pubspec.lock`.

### API tidak dapat diakses

Pastikan:

- MariaDB/MySQL berjalan.
- Backend Laravel berjalan.
- Port API benar.
- URL `API_BASE_URL` sesuai dengan alamat server.
- Firewall tidak memblokir koneksi.

### API mengembalikan 404

Pastikan URL API menggunakan prefix:

```text
/api/v1
```

### Aplikasi tidak dapat login

Periksa konektivitas API, akun pengembangan, dan respons backend. Jangan mengasumsikan adanya kredensial login universal.

### Secure storage gagal pada Linux

Pastikan paket `libsecret` terpasang dan layanan Secret Service/keyring aktif pada sesi desktop.

### RFID Card Reader tidak mengirimkan UID

Pastikan:

- Reader terhubung dan dikenali oleh sistem operasi.
- Reader menggunakan mode USB HID Keyboard Emulation.
- Reader dan kartu menggunakan frekuensi serta teknologi yang kompatibel.
- Kolom pemindaian pada aplikasi sedang menerima input.
- Format UID yang dikirimkan reader sesuai dengan format UID yang digunakan sistem.

Jika reader berfungsi sebagai perangkat keyboard, coba uji pemindaian pada aplikasi teks sederhana untuk memastikan reader mengirimkan karakter UID.

### Kartu RFID tidak dikenali aplikasi

Periksa kesesuaian UID yang dikirimkan reader dengan UID kartu yang tersimpan pada sistem. Perhatikan kemungkinan perbedaan format hexadecimal, panjang UID, dan urutan byte.

### Aplikasi tidak dapat mencetak

Pastikan printer telah terpasang dan dikenali sistem operasi. Pada Linux, periksa konfigurasi printer melalui layanan pencetakan sistem seperti CUPS. Pada Windows, pastikan driver printer tersedia.

Kompatibilitas printer dan hasil cetak harus diuji dengan perangkat yang digunakan.

## Keterbatasan yang Diketahui

- Konektivitas API bergantung pada backend PowerGym API yang aktif.
- Alamat API ditentukan melalui Dart define saat aplikasi dijalankan atau dibangun.
- Secure storage membutuhkan integrasi penyimpanan aman yang sesuai dengan platform.
- Kompatibilitas printer bergantung pada sistem operasi, driver, dan perangkat printer.
- Penggunaan RFID Desktop membutuhkan reader yang mendukung USB HID Keyboard Emulation.
- Kompatibilitas kartu RFID bergantung pada teknologi kartu dan reader yang digunakan.
- Dukungan NFC Android tidak otomatis tersedia untuk semua kartu 13.56 MHz.
- Bundle Linux belum otomatis menjadi paket `.deb` atau `.rpm`.
- Installer Windows belum dinyatakan tersedia hanya berdasarkan hasil build Flutter.
- macOS belum ditetapkan sebagai target distribusi.

## Dokumentasi Resmi

- Flutter: https://docs.flutter.dev/
- Flutter Desktop: https://docs.flutter.dev/platform-integration/desktop
- Flutter Linux: https://docs.flutter.dev/platform-integration/linux/setup
- Flutter Windows: https://docs.flutter.dev/platform-integration/windows/setup
- Flutter Testing: https://docs.flutter.dev/testing
- Dart: https://dart.dev/
- Riverpod: https://riverpod.dev/
- Dio: https://pub.dev/packages/dio
- GoRouter: https://pub.dev/packages/go_router
- Laravel: https://laravel.com/docs
- PowerGym API: https://github.com/alhilalakbar/powergym-api

## Kebijakan Proyek

PowerGym Desktop merupakan aplikasi internal untuk mendukung operasional Power Gym Calisthenic.

- Jangan melakukan akses database secara langsung dari aplikasi Flutter.
- Seluruh operasi data harus melalui PowerGym REST API.
- Jangan menanamkan password, token, API key, atau informasi rahasia ke source code.
- Pertahankan `pubspec.lock` agar dependency antaranggota kelompok konsisten.
- Perubahan aturan bisnis harus mengikuti implementasi dan kontrak backend.
- Pengujian harus dilakukan sebelum perubahan dianggap selesai.
- Jangan mengklaim fitur atau platform telah didukung apabila implementasinya belum tersedia atau belum diverifikasi.