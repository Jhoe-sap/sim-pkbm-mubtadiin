# SIM PKBM MUBTADIIN V3.0 — kandidat uji

Baca **[PANDUAN-V3.md](PANDUAN-V3.md)** sebelum deployment. Migration V3 wajib, akun admin harus ditetapkan, dan uji Supabase terpisah diperlukan. Jangan langsung deploy ke produksi.

# SIM PKBM MUBTADIIN — Aplikasi Manajemen Pendidikan Kesetaraan (PWA)

Aplikasi web modern berbasis **Progressive Web App (PWA)** untuk mengelola data Warga Belajar (Paket A, B, C), Kelas & Kenaikan Kelas, Absensi, Pembayaran Pendidikan, Data Guru/Tutor, Ekspor Excel & PDF, serta Backup & Restore Database dengan dukungan **Supabase** (database online) dan **Vercel** (hosting gratis).

## Struktur File
- `index.html` — Aplikasi utama (UI modern biru navy & putih, lengkap seluruh fitur).
- `config.js` — Tempat menempelkan URL & Anon Key Supabase Anda.
- `manifest.json` — Konfigurasi PWA agar dapat diinstal di Android, iPhone, dan Laptop.
- `sw.js` — Service Worker untuk performa cepat & dukungan instalasi PWA.
- `icons/` — Ikon aplikasi profesional ukuran 180px, 192px, dan 512px.
- `supabase/schema.sql` — Script SQL untuk membuat seluruh tabel dan keamanan Row Level Security (RLS).
- `vercel.json` — Konfigurasi deployment untuk Vercel.

## Ringkasan Instalasi Cepat
1. Buat akun & proyek baru di [Supabase](https://supabase.com).
2. Buka menu **SQL Editor** -> **New Query**, tempel isi file `supabase/schema.sql`, lalu klik **Run**.
3. Buat akun Administrator di menu **Authentication** -> **Users** -> **Add user**.
4. Salin **Project URL** dan **anon public key** dari **Project Settings** -> **API**, lalu tempel ke `config.js` (atau masukkan langsung melalui halaman Login aplikasi).
5. Unggah folder ini ke GitHub dan publikasikan melalui [Vercel](https://vercel.com) (atau drag-and-drop via Vercel CLI).
6. Buka alamat website di HP/Laptop dan pilih **Install App / Tambahkan ke Layar Utama**.
