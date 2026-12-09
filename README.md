# TechExplorer

TechExplorer adalah kamus digital pembelajaran dasar komputer untuk siswa kelas
X SMK jurusan TKJ/TJKT. Siswa dapat menjelajahi materi berdasarkan kategori,
mencari istilah, menyimpan bookmark, membaca materi lengkap, dan membuka
riwayat bacaan.

## Kategori pembelajaran

- Pengenalan Komputer
- Hardware (Perangkat Keras)
- Software (Perangkat Lunak)
- Sistem Operasi
- Perangkat Input dan Output
- Dasar Jaringan Komputer
- Perangkat Jaringan
- Istilah-Istilah Komputer

## Setup Supabase langkah demi langkah

Aplikasi memakai Supabase Auth untuk akun dan database Supabase untuk profil,
materi, kategori, bookmark, serta riwayat belajar. Preferensi tema tetap lokal.

### 1. Pasang schema database

1. Masuk ke Supabase Dashboard dan pilih project yang dipakai aplikasi.
2. Buka **SQL Editor**, pilih **New query**.
3. Buka file `supabase/schema.sql` di project ini, salin seluruh isinya, lalu
   tempel ke SQL Editor.
4. Klik **Run**. Pastikan query selesai tanpa error. Script ini sekaligus
   memasukkan 8 kategori dan 20 materi bawaan yang sebelumnya sudah ada di
   aplikasi—tidak perlu mengetik ulang materi satu per satu.
5. Di **Table Editor**, pastikan tabel `profiles`, `categories`, `materials`,
   `bookmarks`, dan `material_history` sudah ada, serta tabel kategori dan
   materi berisi data.

Schema aman dijalankan ulang: data bawaan yang sudah ada tidak ditimpa.

Schema membuat profil otomatis saat akun Auth didaftarkan dan mengaktifkan RLS
agar siswa hanya bisa mengakses bookmark serta riwayat miliknya sendiri.
Untuk project yang sudah memakai schema ini, salin dan jalankan
`supabase/admin_delete_user.sql` melalui **Supabase Dashboard → SQL Editor**.
Project baru mendapat fungsi tersebut dari `supabase/schema.sql`.

Pendaftaran email saat ini memerlukan konfirmasi email. Setelah mendaftar,
buka tautan konfirmasi yang dikirim ke email sebelum login. Untuk pengujian
tanpa email konfirmasi, buka **Authentication → Providers → Email** di
Supabase Dashboard lalu nonaktifkan **Confirm email**. Untuk penggunaan nyata,
biarkan konfirmasi aktif dan atur SMTP sendiri melalui pengaturan SMTP Supabase;
pengiriman email bawaan Supabase dapat memiliki batas pengiriman.

### 2. Cek konfigurasi aplikasi

File `supabase.json` di root project sudah disiapkan untuk project ini. Jika
perlu mengisinya ulang, gunakan **Project URL** dan **publishable key** dari
Supabase:

```json
{
  "SUPABASE_URL": "https://your-project.supabase.co",
  "SUPABASE_PUBLISHABLE_KEY": "sb_publishable_..."
}
```

`supabase.json` diabaikan Git agar konfigurasi lokal tidak ikut tersimpan di
repo. Gunakan hanya publishable key di aplikasi client—jangan pernah gunakan
`service_role` atau secret key.

### 3. Jalankan aplikasi

- **VS Code:** pilih konfigurasi **TechExplorer**, lalu tekan **F5** atau
  **Run**.
- **Terminal** di root project:

  ```sh
  flutter pub get
  flutter run -d chrome --dart-define-from-file=supabase.json
  ```

Jangan jalankan aplikasi tanpa `--dart-define-from-file=supabase.json` dari
terminal; aplikasi memerlukan konfigurasi Supabase saat mulai.

### 4. Buat akun admin pertama

1. Di aplikasi, buka **Registrasi** dan buat akun. Kolom kelas opsional; gunakan
   email yang bisa kamu akses.
2. Buka tautan konfirmasi yang dikirim ke email sebelum mencoba login. Periksa
   folder Spam jika email tidak terlihat.
3. Kembali ke Supabase Dashboard → **SQL Editor** → **New query**. Ganti alamat
   email di query ini dengan email akun yang baru dibuat, lalu klik **Run**:

   ```sql
   update public.profiles
   set role = 'admin'
   where lower(email) = lower('email-admin@example.com');
   ```

4. Opsional, pastikan rolenya berubah:

   ```sql
   select email, role
   from public.profiles
   where lower(email) = lower('email-admin@example.com');
   ```

5. Login di aplikasi menggunakan akun admin tadi. Admin bisa mengelola materi
   dan kategori dari dashboard.

Jalankan langkah promosi role sebelum login sebagai admin. Akun yang baru
registrasi otomatis mendapat role `student`; role admin tidak dipilih dari form
registrasi.

### 5. Coba akun siswa

Daftarkan akun lain lewat aplikasi dengan kelas X TKJ/TJKT, lalu login. Bookmark
dan riwayat siswa tersebut tersimpan terpisah dari akun lain. Admin dapat
mengelola materi dan kategori dari dashboard.

### Jika materi atau kategori masih kosong

1. Pastikan akun yang pertama kali login sebagai admin memang sudah ber-role
   `admin`:

   ```sql
   select email, role
   from public.profiles
   where lower(email) = lower('email-admin@example.com');
   ```

2. Jika rolenya masih `student`, jalankan query promosi role pada langkah 4.
3. Jika tabel `categories` atau `materials` kosong, jalankan ulang seluruh
   `supabase/schema.sql` di SQL Editor untuk memasukkan data bawaan yang belum
   ada.
4. Logout dari aplikasi, lalu login kembali agar materi dimuat ulang. Di
   **Table Editor**, pastikan tabel `categories` dan `materials` memiliki baris
   data.

### Menjalankan test

```sh
flutter test
```

## Menjalankan aplikasi

```sh
flutter pub get
flutter run -d chrome --dart-define-from-file=supabase.json
flutter test
```
