# SIM PKBM MUBTADIIN V3.0 — kandidat uji

**Jangan langsung mengganti versi produksi.** Paket ini mempertahankan HTML, Supabase, PWA, serta konfigurasi publik dari proyek asal. Tidak ada perubahan pada akun, repository, Vercel atau database asli oleh ChatGPT.

## Sebelum memasang
1. Unduh backup JSON dari aplikasi V2 dan cadangkan database Supabase secara terpisah (termasuk data auth/konfigurasi yang relevan). Periksa jika ada data lokal lama yang belum tersinkron; ekspor dari V2 sebelum memperbarui. Jangan bagikan backup warga belajar kepada siapa pun. Bersihkan cache/storage aplikasi lama pada perangkat bersama setelah data yang dibutuhkan diamankan.
2. Buat branch GitHub misalnya `uji-v3`, gunakan Vercel Preview dan **proyek Supabase uji terpisah**. Ganti URL dan anon/publishable key di `config.js` pada branch uji. Jangan gunakan service_role/secret key di browser.
3. Untuk database uji kosong, jalankan `supabase/schema.sql` sekali. Untuk database yang sudah berisi tabel lama, **jangan jalankan schema.sql**. File lama sengaja diberi guard agar tidak menimpa keamanan V3.
4. Supabase → Authentication → Users: pastikan akun admin uji sudah dibuat, email terkonfirmasi, kata sandi kuat. Nonaktifkan pendaftaran umum (Allow new users to sign up) dan login anonim pada konfigurasi Auth; admin tetap dapat membuat akun melalui dashboard Supabase.
5. Buka `supabase/migration_v3.sql`. Ganti hanya `GANTI_EMAIL_ADMIN_ANDA` dengan email admin yang benar-benar terdaftar. Tempel seluruh SQL ke SQL Editor dan jalankan. Jika gagal, transaksi dibatalkan. Duplikat absensi harus ditinjau manual; migration tidak otomatis menghapus duplikat. Cek semua custom RLS/policy sebelum migrasi: policy pada 10 tabel aplikasi dikelola ulang, sehingga kebijakan khusus lama perlu direkonsiliasi. Tabel lain di luar daftar tidak diaudit.
6. Upload file hasil ekstraksi ke branch uji, pertahankan struktur root (`index.html`, `config.js`, `icons`, `supabase`, `sw.js`, `manifest.json`, `vercel.json`). Buka preview; pastikan service worker baru termuat. Jika masih menampilkan versi lama, refresh/hapus cache setelah backup. Login admin harus berhasil hanya setelah migration dipasang.

## Membuat akun guru
1. Admin: masuk ke aplikasi → Data Guru → tambah data guru dengan status Aktif.
2. Kelas & Kenaikan → simpan/inisialisasi kelas yang dibutuhkan. Pastikan warga belajar terkait kelas melalui `kelas_id` (bukan nama kelas saja).
3. Supabase Authentication → Users → Add user → Create user. Contoh username `guru01`: buat akun dengan email login `guru01@akun.pkbmmubtadiin.sch.id` dan password sementara acak/kuat. Gunakan opsi konfirmasi email admin jika tersedia. Alamat contoh tersebut hanya identitas login, bukan kotak surat yang dipastikan ada. Jika ingin pemulihan melalui email sungguhan, gunakan email guru yang sebenarnya untuk login. Jangan memasang password contoh `admin123` pada akun online.
4. Salin User UID (UUID) akun guru. Pada aplikasi admin → Manajemen Akun → pilih data guru → tempel UID → Tautkan akun guru. Centang kelas yang boleh diakses. Guru dapat ditonaktifkan tanpa menghapus data.
5. Guru login pada URL yang sama dengan username `guru01` atau email yang sesuai dan password. Guru dapat mengubah password dalam portal. **Pembuatan akun Auth dan reset password masih dilakukan via Supabase Dashboard; tidak ada reset email untuk alias yang tidak memiliki kotak surat.** Sampaikan password melalui kanal pribadi dan minta guru segera menggantinya. Perubahan password saat pertama login belum dipaksakan oleh kode.
6. Guru memilih kelas, tanggal, status Hadir/Sakit/Izin/Alfa dan menyimpan. Absensi belum dipilih otomatis; tombol Hadir semua tersedia. Riwayat per tanggal dapat dimuat ulang lewat pemilih tanggal. Guru dapat mengisi/mengoreksi hari ini hingga tujuh hari ke belakang (WIB). Admin masih mengelola absensi harian seluruh kelas.

## Checklist wajib sebelum dipakai sungguhan
- [ ] Admin login dan seluruh modul (CRUD warga, guru, kelas, absensi, pembayaran, laporan, agenda) bekerja; uji menggunakan data fiktif.
- [ ] Guru A hanya mendapat kelas ampuan; guru B tidak dapat melihatnya. Guru tanpa kelas mendapat pesan yang tepat.
- [ ] Uji langsung dengan token guru: `select` terhadap pembayaran dan warga_belajar tidak memberikan data; percobaan tulis langsung ditolak RLS. RPC roster/save dengan kelas lain harus ditolak. Uji akses akun nonaktif serta akun tanpa profil. Uji juga akses anonim.
- [ ] Absensi hari yang sama disimpan ulang tanpa duplikat; `updated_by` dan `absensi_audit` mencatat akun/timestamp. Pastikan hasil muncul setelah admin Sinkronkan.
- [ ] Putuskan internet saat menyimpan: tidak boleh ada pesan sukses atau dianggap sebagai transaksi offline. Coba lagi saat terhubung.
- [ ] Dropdown Paket A 1–6, B 7–9, C 10–12; data kelas nyata diprioritaskan pada tahun yang sama. Uji tap dropdown di Android dan iPhone.
- [ ] Uji backup/restore dan PWA, filter/tahun ajaran, laporan, scrolling sidebar desktop dan mobile.
- [ ] Periksa jumlah data sebelum/sesudah. Supabase API dapat membatasi jumlah baris per request; data besar dan pagination belum diubah dalam V3 ini. Jangan mengandalkan ekspor klien sebagai backup lengkap bila jumlah data melampaui batas API.

## Catatan batasan dan rollback
- V3 menerapkan absensi **harian**, belum per mata pelajaran/sesi. Peran yang diimplementasikan adalah admin dan guru; belum ada kepala PKBM read-only terpisah. Guru dapat mengubah absensi kelas ampuannya pada rentang tujuh hari (keputusan default untuk tahap uji). Admin melihat data terbaru dengan tombol Sinkronkan, belum realtime push.
- RLS, trigger audit dan RPC dirancang dalam migration tetapi belum dieksekusi/diperiksa pada PostgreSQL/Supabase asli. Pengujian keamanan antar akun wajib. SQL migration mensyaratkan skema dasar V2.
- Restore JSON online adalah merge per tabel, tidak atomik lintas tabel. Backup lengkap database dan audit harus dilakukan melalui Supabase. Data lama lokal tidak otomatis diimpor ke V3.
- Jika perlu rollback, jangan sekadar menjalankan schema.sql lama atau membuka RLS. Kembalikan aplikasi dan database dari backup yang sesuai setelah guru dinonaktifkan; konsultasikan perubahan policy terlebih dahulu. V2 tidak aman untuk banyak akun.
- Tes lokal: `node tests/helpers.test.cjs` dari root proyek; syntax JavaScript diperiksa dengan Node. Browser Chromium pada lingkungan pengembangan tidak mengizinkan navigasi uji (ERR_BLOCKED_BY_ADMINISTRATOR), sehingga klik visual, login end-to-end, PWA dan live Supabase belum diverifikasi.
