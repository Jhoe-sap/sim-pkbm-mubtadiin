-- LEGACY: hanya untuk database baru/kosong. Jangan jalankan pada database V3.
BEGIN;
DO $$ BEGIN
  IF to_regclass('public.profiles') IS NOT NULL THEN
    RAISE EXCEPTION 'Schema V2 diblokir: database sudah memiliki profiles. Gunakan migration_v3.sql.';
  END IF;
END $$;
-- ============================================================================
-- SIM PKBM MUBTADIIN — SKEMA DATABASE & KEAMANAN (ROW LEVEL SECURITY)
-- Jalankan seluruh isi file ini di Supabase -> SQL Editor -> New Query -> Run
-- ============================================================================

-- 1. TABEL DATA GURU / TUTOR
CREATE TABLE IF NOT EXISTS public.guru (
  id TEXT PRIMARY KEY,
  nip TEXT NOT NULL DEFAULT '',
  nama TEXT NOT NULL,
  mapel TEXT NOT NULL DEFAULT '',
  program TEXT NOT NULL DEFAULT 'Paket C',
  telepon TEXT NOT NULL DEFAULT '',
  email TEXT NOT NULL DEFAULT '',
  status TEXT NOT NULL DEFAULT 'Aktif' CHECK (status IN ('Aktif', 'Nonaktif')),
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- 2. TABEL DATA KELAS
CREATE TABLE IF NOT EXISTS public.kelas (
  id TEXT PRIMARY KEY,
  nama_kelas TEXT NOT NULL,
  paket TEXT NOT NULL CHECK (paket IN ('Paket A', 'Paket B', 'Paket C')),
  tingkat TEXT NOT NULL,
  tahun_ajaran TEXT NOT NULL DEFAULT '2026/2027',
  wali_kelas TEXT NOT NULL DEFAULT '',
  kapasitas INTEGER NOT NULL DEFAULT 30,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- 3. TABEL DATA WARGA BELAJAR (PAKET A, B, C)
CREATE TABLE IF NOT EXISTS public.warga_belajar (
  id TEXT PRIMARY KEY,
  nis TEXT NOT NULL,
  nama TEXT NOT NULL,
  paket TEXT NOT NULL CHECK (paket IN ('Paket A', 'Paket B', 'Paket C')),
  kelas_id TEXT REFERENCES public.kelas(id) ON DELETE SET NULL,
  kelas_nama TEXT NOT NULL DEFAULT '',
  jenis_kelamin TEXT NOT NULL DEFAULT 'L' CHECK (jenis_kelamin IN ('L', 'P')),
  tanggal_lahir TEXT NOT NULL DEFAULT '',
  telepon TEXT NOT NULL DEFAULT '',
  alamat TEXT NOT NULL DEFAULT '',
  status TEXT NOT NULL DEFAULT 'Aktif' CHECK (status IN ('Aktif', 'Lulus', 'Nonaktif')),
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- 4. TABEL ABSENSI WARGA BELAJAR
CREATE TABLE IF NOT EXISTS public.absensi (
  id TEXT PRIMARY KEY,
  tanggal TEXT NOT NULL,
  warga_id TEXT NOT NULL REFERENCES public.warga_belajar(id) ON DELETE CASCADE,
  warga_nama TEXT NOT NULL DEFAULT '',
  paket TEXT NOT NULL DEFAULT '',
  kelas_nama TEXT NOT NULL DEFAULT '',
  status TEXT NOT NULL CHECK (status IN ('Hadir', 'Izin', 'Sakit', 'Alpha')),
  catatan TEXT NOT NULL DEFAULT '',
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- 5. TABEL PEMBAYARAN PENDIDIKAN
CREATE TABLE IF NOT EXISTS public.pembayaran (
  id TEXT PRIMARY KEY,
  no_kwitansi TEXT NOT NULL,
  tanggal TEXT NOT NULL,
  warga_id TEXT NOT NULL REFERENCES public.warga_belajar(id) ON DELETE CASCADE,
  warga_nama TEXT NOT NULL DEFAULT '',
  paket TEXT NOT NULL DEFAULT '',
  jenis TEXT NOT NULL DEFAULT 'SPP Bulanan',
  bulan TEXT NOT NULL DEFAULT '',
  nominal INTEGER NOT NULL DEFAULT 0,
  dibayar INTEGER NOT NULL DEFAULT 0,
  status TEXT NOT NULL CHECK (status IN ('Lunas', 'Sebagian', 'Belum Lunas')),
  metode TEXT NOT NULL DEFAULT 'Tunai',
  keterangan TEXT NOT NULL DEFAULT '',
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- ============================================================================
-- INDEKS PENCARIAN AGAR APLIKASI CEPAT
-- ============================================================================
CREATE INDEX IF NOT EXISTS idx_warga_paket ON public.warga_belajar(paket);
CREATE INDEX IF NOT EXISTS idx_warga_status ON public.warga_belajar(status);
CREATE INDEX IF NOT EXISTS idx_absensi_tanggal ON public.absensi(tanggal);
CREATE INDEX IF NOT EXISTS idx_pembayaran_tanggal ON public.pembayaran(tanggal);

-- ============================================================================
-- KEAMANAN DATABASE: ROW LEVEL SECURITY (RLS)
-- Hanya Administrator yang sudah login (authenticated) yang bisa akses data!
-- Pengunjung anonim (belum login) TIDAK BISA melihat, mengubah, atau menghapus data.
-- ============================================================================
ALTER TABLE public.guru ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.kelas ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.warga_belajar ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.absensi ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.pembayaran ENABLE ROW LEVEL SECURITY;

-- Hapus policy lama jika dijalankan ulang agar tidak duplikat
DROP POLICY IF EXISTS "Admin penuh akses guru" ON public.guru;
DROP POLICY IF EXISTS "Admin penuh akses kelas" ON public.kelas;
DROP POLICY IF EXISTS "Admin penuh akses warga_belajar" ON public.warga_belajar;
DROP POLICY IF EXISTS "Admin penuh akses absensi" ON public.absensi;
DROP POLICY IF EXISTS "Admin penuh akses pembayaran" ON public.pembayaran;

-- Buat policy ketat: hanya user terautentikasi (Supabase Auth)
CREATE POLICY "Admin penuh akses guru"
  ON public.guru FOR ALL TO authenticated
  USING (true) WITH CHECK (true);

CREATE POLICY "Admin penuh akses kelas"
  ON public.kelas FOR ALL TO authenticated
  USING (true) WITH CHECK (true);

CREATE POLICY "Admin penuh akses warga_belajar"
  ON public.warga_belajar FOR ALL TO authenticated
  USING (true) WITH CHECK (true);

CREATE POLICY "Admin penuh akses absensi"
  ON public.absensi FOR ALL TO authenticated
  USING (true) WITH CHECK (true);

CREATE POLICY "Admin penuh akses pembayaran"
  ON public.pembayaran FOR ALL TO authenticated
  USING (true) WITH CHECK (true);

-- ============================================================================
-- SELESAI! Database SIM PKBM MUBTADIIN siap digunakan.
-- ============================================================================

COMMIT;
