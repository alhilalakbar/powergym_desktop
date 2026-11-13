# Power Gym Desktop

Panduan ini menjelaskan cara memasang alat yang diperlukan, menjalankan, dan membuat aplikasi **Power Gym Desktop** dari source code. Dibuat selangkah demi selangkah untuk orang yang baru pertama kali memakai Flutter.

Power Gym Desktop adalah aplikasi komputer berbasis Flutter. Aplikasi ini berbicara dengan **Power Gym API**, yaitu backend yang berada di repository terpisah. Supaya aplikasi bisa dipakai, backend harus berjalan lebih dahulu.

> Anggap saja Desktop sebagai layar kasir, API sebagai petugas yang mengerjakan permintaan, dan MariaDB sebagai lemari penyimpanan data. Ketiganya harus menyala agar aplikasi dapat bekerja.

## Mulai dari Sini: API Dulu, Baru Desktop

Ada dua project yang perlu diunduh. **API harus siap dan hidup terlebih dahulu** sebelum aplikasi Desktop dibuka.

1. Buka repository backend: [Power Gym API](https://github.com/alhilalakbar/powergym-api).
2. Selesaikan instalasi awal API, PHP, Composer, dan MariaDB dengan mengikuti README pada repository API. Langkah awal itu dilakukan sekali saja pada komputer.
3. Setelah setup awal selesai, hidupkan MariaDB. Buka terminal pertama di folder `powergym-api` dan jalankan:

```bash
php artisan serve
```

Biarkan terminal ini tetap terbuka. API sekarang berjalan di `http://127.0.0.1:8000`. Jika ingin memastikan, buka `http://127.0.0.1:8000/api/v1/health` di browser; API akan mengirim jawaban status dalam format JSON.

4. Buka repository aplikasi: [Power Gym Desktop](https://github.com/alhilalakbar/powergym_desktop).
5. Pasang Flutter dan alat pembangun untuk sistem operasi Anda. Ikuti [Bagian 2](#bagian-2-pasang-flutter) dan [Bagian 3](#bagian-3-siapkan-komputer) di bawah.
6. Buka terminal kedua, unduh aplikasi, masuk ke foldernya, dan ambil paket Flutter:

```bash
git clone https://github.com/alhilalakbar/powergym_desktop.git
cd powergym_desktop
flutter pub get
```

7. Di terminal kedua itu, jalankan aplikasi sesuai komputer Anda:

**Windows:**

```powershell
flutter run -d windows --dart-define=API_BASE_URL=http://127.0.0.1:8000/api/v1
```

**Linux:**

```bash
flutter run -d linux --dart-define=API_BASE_URL=http://127.0.0.1:8000/api/v1
```

Jika berhasil, jendela Power Gym Desktop akan terbuka. Ringkasnya: terminal pertama menjalankan API; terminal kedua menjalankan Desktop. Keduanya harus tetap berjalan saat aplikasi digunakan. Untuk penggunaan pertama, minta akun development kepada pemilik project/pengajar; repository ini tidak menetapkan akun login universal.

## Isi Panduan

- [Sebelum mulai](#sebelum-mulai)
- [Bagian 1: pasang Git](#bagian-1-pasang-git)
- [Bagian 2: pasang Flutter](#bagian-2-pasang-flutter)
- [Bagian 3: siapkan komputer](#bagian-3-siapkan-komputer)
- [Bagian 4: ambil source aplikasi](#bagian-4-ambil-source-aplikasi)
- [Bagian 5: hidupkan API](#bagian-5-hidupkan-api)
- [Bagian 6: jalankan aplikasi](#bagian-6-jalankan-aplikasi)
- [Membuat aplikasi siap pakai](#membuat-aplikasi-siap-pakai)
- [Jika API ada di komputer lain](#jika-api-ada-di-komputer-lain)
- [Masalah yang sering terjadi](#masalah-yang-sering-terjadi)
- [Catatan keamanan](#catatan-keamanan)

## Sebelum Mulai

Project ini sudah memiliki target **Windows** dan **Linux**. MacOS belum dikonfigurasi atau diverifikasi dalam repository ini.

Siapkan:

1. Komputer Windows 10/11 atau Linux desktop.
2. Koneksi internet untuk mengunduh alat dan paket pertama kali.
3. Power Gym API dan MariaDB yang sudah dipasang. Ikuti petunjuk di README repository API.
4. Akun uji yang diberikan oleh pengajar/pemilik project. README ini sengaja tidak menebak username atau password.

Aplikasi ini membutuhkan Dart SDK `3.13.7` atau yang lebih baru dalam rentang yang diminta `pubspec.yaml`. Flutter versi stabil biasanya sudah membawa Dart; nanti kita periksa dengan `flutter --version`.

## Bagian 1: Pasang Git

Git membantu mengunduh source code project. Jika project sudah diberikan sebagai folder ZIP, Anda bisa melewati langkah clone dan membuka folder hasil ekstrak.

### Windows

1. Buka [git-scm.com/download/win](https://git-scm.com/download/win).
2. Unduh Git for Windows dan jalankan installer.
3. Jika tidak tahu pilihan mana, biarkan pilihan bawaan installer, lalu tekan **Next** sampai **Install**.
4. Setelah selesai, buka PowerShell baru dan ketik:

```powershell
git --version
```

Jika muncul nomor versi, Git sudah siap.

### Ubuntu, Debian, atau Linux Mint

Buka aplikasi Terminal, lalu jalankan:

```bash
sudo apt update
sudo apt install -y git
```

Ketik `git --version` untuk memastikan Git terpasang.

### Fedora

```bash
sudo dnf install -y git
```

## Bagian 2: Pasang Flutter

Flutter adalah alat yang dipakai untuk mengambil paket, menjalankan, dan membuat aplikasi Desktop.

1. Buka panduan resmi [Install Flutter](https://docs.flutter.dev/install).
2. Unduh Flutter SDK versi **stable** untuk sistem operasi Anda.
3. Ekstrak SDK ke folder yang lokasinya mudah diingat dan tidak memerlukan izin administrator setiap kali dibangun.
   - Contoh Windows: `C:\src\flutter`
   - Contoh Linux: `~/development/flutter`
4. Tambahkan folder `bin` milik Flutter ke `PATH`.
   - Windows: tambahkan `C:\src\flutter\bin` ke Environment Variables > `Path`.
   - Linux: tambahkan `export PATH="$HOME/development/flutter/bin:$PATH"` ke file shell Anda (misalnya `~/.bashrc`), lalu tutup dan buka Terminal kembali.
5. Buka terminal baru dan jalankan:

```text
flutter --version
```

Pastikan informasi Dart menunjukkan versi `3.13.7` atau lebih baru. Jika muncul pesan `flutter: command not found` atau `flutter is not recognized`, periksa kembali `PATH`, kemudian buka terminal baru.

Panduan Flutter resmi untuk [Windows](https://docs.flutter.dev/install/manual), [Linux](https://docs.flutter.dev/install/manual), dan [menambahkan Flutter ke PATH](https://docs.flutter.dev/install/add-to-path).

## Bagian 3: Siapkan Komputer

Aplikasi harus dikompilasi untuk sistem operasi yang sedang dipakai. Anda tidak perlu memasang Android Studio untuk project Desktop ini.

### Siapkan Windows 10/11

1. Unduh dan pasang [Visual Studio Community](https://visualstudio.microsoft.com/vs/community/). Ini berbeda dari Visual Studio Code.
2. Di installer Visual Studio, centang workload **Desktop development with C++**.
3. Biarkan komponen C++ dan Windows SDK yang direkomendasikan ikut terpasang.
4. Selesaikan instalasi. Jika diminta, restart komputer.
5. Buka PowerShell baru dan jalankan:

```powershell
flutter doctor -v
```

Flutter akan memeriksa alat. Bagian Windows/Visual Studio seharusnya tidak memiliki error untuk membangun aplikasi Windows. Peringatan Android atau iOS boleh diabaikan karena bukan target project ini.

### Siapkan Ubuntu/Debian/Linux Mint

Buka Terminal dan pasang alat pembangun Linux serta layanan keyring yang dipakai untuk menyimpan token login dengan aman:

```bash
sudo apt update
sudo apt install -y clang cmake ninja-build pkg-config libgtk-3-dev \
  libstdc++-12-dev libsecret-1-dev libsecret-1-0
```

Komputer Linux perlu sesi desktop dengan layanan keyring/Secret Service yang berjalan dan terbuka, misalnya GNOME Keyring atau KDE Wallet. Banyak desktop Linux sudah menyediakannya. Ini dipakai untuk menyimpan token login dengan aman.

Lalu periksa:

```bash
flutter doctor -v
flutter devices
```

Pastikan Flutter menampilkan perangkat `linux` dan tidak ada error Linux toolchain. Peringatan untuk Android/iOS boleh diabaikan.

### Siapkan Fedora

```bash
sudo dnf install -y clang cmake ninja-build pkgconf-pkg-config gtk3-devel \
  libstdc++-devel libsecret libsecret-devel
flutter doctor -v
flutter devices
```

Pastikan perangkat Linux terlihat dan bagian Linux toolchain tidak memiliki error. Nama paket dapat berubah mengikuti versi Fedora.

## Bagian 4: Ambil Source Aplikasi

Pilih salah satu cara.

### Cara A: Unduh dengan Git

**PowerShell Windows:**

```powershell
git clone https://github.com/alhilalakbar/powergym_desktop.git
Set-Location powergym_desktop
```

**Linux Terminal:**

```bash
git clone https://github.com/alhilalakbar/powergym_desktop.git
cd powergym_desktop
```

### Cara B: Buka folder ZIP

1. Ekstrak ZIP project.
2. Buka PowerShell/Terminal di folder hasil ekstrak.
3. Pastikan di folder itu terlihat file `pubspec.yaml`.

Sekarang ambil paket-paket Flutter yang dibutuhkan project:

```text
flutter pub get
```

Tunggu sampai selesai. Perintah ini biasanya hanya perlu dijalankan lagi ketika paket project berubah.

## Bagian 5: Hidupkan API

Aplikasi Desktop bukan server API. Jalankan backend Power Gym API di terminal terpisah dan pastikan MariaDB juga berjalan.

Untuk cara menyiapkan database, `.env`, migration, dan seeder, ikuti [README Power Gym API](https://github.com/alhilalakbar/powergym-api). Jangan menebak akun login: minta akun development yang benar kepada pemilik project atau pengajar.

Jika API berjalan di komputer yang sama, alamat default aplikasi adalah:

```text
http://localhost:8000/api/v1
```

Biarkan terminal backend tetap terbuka selama memakai aplikasi.

## Bagian 6: Jalankan Aplikasi

Buka terminal di folder Desktop, yaitu folder yang berisi `pubspec.yaml`.

### Jalankan di Windows

```powershell
flutter run -d windows --dart-define=API_BASE_URL=http://localhost:8000/api/v1
```

### Jalankan di Linux

```bash
flutter run -d linux --dart-define=API_BASE_URL=http://localhost:8000/api/v1
```

Tunggu beberapa saat. Pada pemakaian pertama Flutter mungkin perlu mengunduh file dan membangun aplikasi. Jendela Power Gym akan terbuka ketika selesai.

Aplikasi dapat dijalankan tanpa `--dart-define`, karena alamat default di kode adalah `http://localhost:8000/api/v1`. Contoh di atas menuliskan alamat dengan jelas agar mudah diubah nanti.

## Membuat Aplikasi Siap Pakai

Perintah `flutter run` cocok untuk belajar dan mencoba. Untuk membuat berkas aplikasi yang lebih siap dibagikan, gunakan build release. Pastikan API sudah tersedia di alamat tujuan sebelum membangun.

### Build untuk Windows

```powershell
flutter build windows --release --dart-define=API_BASE_URL=http://localhost:8000/api/v1
```

Hasil build berada di folder:

```text
build\windows\x64\runner\Release\
```

Untuk mencoba di komputer yang sama, buka folder itu dan jalankan `powergym_desktop.exe`. **Jangan kirim file `.exe` itu sendirian**: folder release dapat berisi file pendamping yang dibutuhkan. Bagikan seluruh isi folder release atau buat installer lengkap sebelum diberikan kepada pengguna lain.

### Build untuk Linux

```bash
flutter build linux --release --dart-define=API_BASE_URL=http://localhost:8000/api/v1
```

Hasil aplikasi berada di:

```text
build/linux/x64/release/bundle/
```

Jalankan `powergym_desktop` dari folder bundle. Bundle ini bukan paket `.deb` atau `.rpm`; untuk membagikan aplikasi ke banyak komputer, buat paket distribusi Linux dan pastikan dependensi runtime tersedia.

Alamat API ditanam saat `flutter run` atau `flutter build`. Jika alamat server berubah, jalankan ulang atau bangun aplikasi dengan alamat `API_BASE_URL` yang baru.

## Jika API Ada di Komputer Lain

Misalnya aplikasi Desktop dipakai di laptop, sedangkan API berjalan di komputer server dengan IP lokal `192.168.1.20`.

1. Di komputer API, jalankan backend agar menerima koneksi jaringan:

```bash
php artisan serve --host=0.0.0.0 --port=8000
```

2. Pastikan firewall komputer API mengizinkan port `8000` dari jaringan lokal tepercaya saja.
3. Di komputer Desktop, jalankan aplikasi dengan alamat IP komputer API:

**Windows:**

```powershell
flutter run -d windows --dart-define=API_BASE_URL=http://192.168.1.20:8000/api/v1
```

**Linux:**

```bash
flutter run -d linux --dart-define=API_BASE_URL=http://192.168.1.20:8000/api/v1
```

Ganti `192.168.1.20` dengan IP komputer API Anda. `localhost` selalu berarti komputer yang sedang dipakai sendiri, jadi jangan gunakan `localhost` jika API berada di komputer lain. Jangan membuka server development ini ke internet. Untuk penggunaan production, siapkan domain dan HTTPS.

## Masalah yang Sering Terjadi

| Yang terlihat | Coba langkah ini |
|---|---|
| `flutter` tidak ditemukan | Periksa lokasi Flutter SDK dan tambahkan folder `bin` ke `PATH`. Buka terminal baru. |
| `flutter doctor` menyebut Visual Studio tidak ada | Pasang Visual Studio (bukan hanya VS Code) dan workload **Desktop development with C++**. Jalankan `flutter doctor -v` lagi. |
| Linux gagal menemukan GTK atau `pkg-config` | Pasang paket Linux pada Bagian 3, lalu ulangi `flutter doctor -v`. |
| Linux gagal membuat penyimpanan aman/token | Pasang `libsecret-1-dev` dan `libsecret-1-0`, masuk ke sesi desktop yang memiliki keyring aktif, lalu jalankan ulang aplikasi. |
| `No devices found` | Jalankan `flutter devices`. Periksa toolchain untuk OS Anda dan gunakan `-d windows` atau `-d linux`. |
| `flutter pub get` gagal | Periksa koneksi internet, versi `flutter --version`, dan jalankan kembali `flutter pub get` dari folder berisi `pubspec.yaml`. |
| Muncul `Connection refused` atau API tidak merespons | Pastikan MariaDB dan backend API hidup. Periksa URL, port `8000`, serta `API_BASE_URL`. |
| Aplikasi mencari API di komputer yang salah | `localhost` menunjuk komputer Desktop. Ganti `API_BASE_URL` ke IP komputer yang menjalankan API. |
| Server menjawab `404` | Pastikan alamat berakhir dengan `/api/v1`, misalnya `http://localhost:8000/api/v1`. |
| Login ditolak | Pastikan API tersedia dan minta akun development yang benar dari pengajar/pemilik project. README ini tidak menetapkan kredensial login. |
| Perubahan alamat API tidak berpengaruh | `API_BASE_URL` ditentukan ketika aplikasi dimulai/dibangun. Hentikan aplikasi lalu jalankan ulang dengan `--dart-define` yang benar. |

## Catatan Keamanan

- Jangan menulis token login, password, atau rahasia ke source code, chat publik, atau file konfigurasi yang dibagikan.
- Aplikasi menggunakan penyimpanan aman sistem operasi untuk token, bukan file teks biasa.
- Jangan memakai alamat `http://` untuk penggunaan production. Gunakan HTTPS.
- Jangan membuka API development server langsung ke internet.
- Instruksi ini untuk menjalankan/build dari source. Installer Windows (`.msi`/`.exe` setup) dan paket Linux (`.deb`/`.rpm`) belum disertakan oleh repository ini.

## Dokumentasi Resmi

- [Install Flutter](https://docs.flutter.dev/install)
- [Flutter untuk Windows Desktop](https://docs.flutter.dev/platform-integration/windows/setup)
- [Flutter untuk Linux Desktop](https://docs.flutter.dev/platform-integration/linux/setup)
- [Menjalankan dan membangun aplikasi Desktop](https://docs.flutter.dev/platform-integration/desktop)
- [Power Gym API](https://github.com/alhilalakbar/powergym-api)
- [Power Gym Desktop](https://github.com/alhilalakbar/powergym_desktop)
