# KampusEvent (EventSpace)

Aplikasi Mobile Informasi dan Pendaftaran Acara Kampus berbasis **Flutter** dan **Firebase** sesuai dokumen proposal Tugas Besar Pemrograman Mobile (Program Studi Sistem Informasi, Fakultas Sains dan Informatika, Universitas Jenderal Achmad Yani).

## Fitur Utama & Peran
1. **Tamu (tanpa login)**: Splash/Onboarding, Beranda acara mendatang, Riwayat acara selesai, pencarian & filter (Gratis/Berbayar, kategori, tanggal), Detail acara.
2. **Pengguna (login)**: Semua fitur Tamu + Checkout acara gratis (total Rp0, tiket otomatis) & berbayar (simulasi QRIS + batas waktu 15 menit + tiket QR otomatis), Acara Saya (`Tiket Aktif`, `Menunggu Bayar`, `Selesai`), Profil & Ganti Password.
3. **Organizer**: Aktivasi satu kali (nama organisasi, kontak, deskripsi), Buat/Edit/Hapus acara (status `Menunggu persetujuan`), Acara Kelolaan, Daftar Peserta & Total Pemasukan.
4. **Admin**: Dashboard statistik, Verifikasi Acara (`Setujui`/`Tolak`), Hapus acara bermasalah, Kelola Pengguna (`Aktif`/`Nonaktif`).

## Menjalankan Langsung (Mode Demo Lokal)
Aplikasi dilengkapi `LocalBackendService` dengan persistensi `SharedPreferences` dan data awal sesuai mockup proposal sehingga dapat langsung dijalankan tanpa konfigurasi Firebase terlebih dahulu:

```bash
flutter pub get
flutter run
```

### Akun Demo Bawaan
| Peran | Email | Password |
| :--- | :--- | :--- |
| Pengguna | `budi@gmail.com` | `123456` |
| Organizer (HMIF Kampus) | `hmif@unjani.ac.id` | `123456` |
| Admin | `admin@kampusevent.id` | `admin123` |
| Pengguna Nonaktif | `rafi@gmail.com` | `123456` |

## Menghubungkan ke Firebase (Produksi)
1. Buat project di [Firebase Console](https://console.firebase.google.com/), aktifkan **Authentication (Email/Password)**, **Cloud Firestore**, dan **Firebase Storage**.
2. Deploy `firestore.rules` dan `storage.rules` dari root proyek ini.
3. Konfigurasi FlutterFire:
   ```bash
   dart pub global activate flutterfire_cli
   flutterfire configure
   ```
4. Jalankan aplikasi dengan flag Firebase aktif:
   ```bash
   flutter run --dart-define=USE_FIREBASE=true
   ```

## Pengujian
Jalankan seluruh unit & widget test (termasuk 10 skenario uji dari Lampiran 3 proposal):
```bash
flutter analyze
flutter test
```
