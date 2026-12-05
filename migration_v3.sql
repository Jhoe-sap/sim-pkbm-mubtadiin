-- SIM PKBM MUBTADIIN V3 — jalankan pada database uji terlebih dahulu.
-- WAJIB ganti email admin di bawah ini dengan email akun admin yang SUDAH ada.
-- Jangan menjalankan schema.sql lama lagi setelah migration ini.
begin;
create table if not exists public.profiles (
  user_id uuid primary key references auth.users(id) on delete cascade,
  nama text not null, role text not null check (role in ('admin','guru')),
  aktif boolean not null default true,
  guru_id text references public.guru(id) on delete set null
);
create table if not exists public.guru_kelas (
  user_id uuid not null references public.profiles(user_id) on delete cascade,
  kelas_id text not null references public.kelas(id) on delete cascade,
  primary key(user_id, kelas_id)
);
do $$
declare admin_email text := 'GANTI_EMAIL_ADMIN_ANDA'; admin_id uuid;
begin
  select id into admin_id from auth.users where lower(email)=lower(admin_email);
  if admin_id is null then raise exception 'Ganti GANTI_EMAIL_ADMIN_ANDA dengan email admin yang sudah terdaftar di Authentication > Users'; end if;
  insert into public.profiles(user_id,nama,role,aktif) values(admin_id,'Administrator','admin',true)
    on conflict(user_id) do update set role='admin',aktif=true;
  if exists(select 1 from public.absensi group by warga_id,tanggal having count(*)>1) then
    raise exception 'Ada absensi ganda. Tinjau dan selesaikan duplikat secara manual sebelum migrasi; tidak ada data yang dihapus.';
  end if;
end $$;
alter table public.guru add column if not exists kelas_ampu text not null default '';
alter table public.kelas add column if not exists semester text not null default 'Ganjil';
alter table public.pembayaran add column if not exists kelas_nama text not null default '';
create table if not exists public.agenda_akademik (
  id text primary key, judul text not null, kategori text not null default '', tanggal text not null,
  waktu text not null default '', paket text not null default 'Semua', keterangan text not null default ''
);
create table if not exists public.aktivitas_log (
  id text primary key, jenis text not null, deskripsi text not null, waktu timestamptz not null default now()
);
alter table public.absensi add column if not exists updated_by uuid references auth.users(id) on delete set null;
alter table public.absensi alter column id set default gen_random_uuid()::text;
create unique index if not exists pkbm_absensi_harian_unique on public.absensi(warga_id,tanggal);
create table if not exists public.absensi_audit (
  id bigint generated always as identity primary key, absensi_id text not null,
  actor uuid, waktu timestamptz not null default now(), aksi text not null,
  sebelum jsonb, sesudah jsonb
);
create or replace function public.pkbm_is_admin() returns boolean
language sql stable security definer set search_path = '' as $$
  select exists(select 1 from public.profiles where user_id=auth.uid() and role='admin' and aktif)
$$;
create or replace function public.pkbm_guru_has_class(p_kelas text) returns boolean
language sql stable security definer set search_path = '' as $$
  select exists(select 1 from public.profiles p join public.guru_kelas g using(user_id)
    join public.guru t on t.id=p.guru_id
    where p.user_id=auth.uid() and p.aktif and p.role='guru' and t.status='Aktif' and g.kelas_id=p_kelas)
$$;
-- Hapus SELURUH policy lama pada tabel aplikasi yang dikelola migrasi (termasuk policy permisif lama).
do $$
declare r record; t text;
begin
  foreach t in array array['guru','kelas','warga_belajar','absensi','pembayaran','agenda_akademik','aktivitas_log','profiles','guru_kelas','absensi_audit'] loop
    execute format('alter table public.%I enable row level security',t);
    for r in select policyname from pg_policies where schemaname='public' and tablename=t loop
      execute format('drop policy %I on public.%I',r.policyname,t);
    end loop;
    execute format('revoke all on public.%I from anon',t);
    execute format('grant select,insert,update,delete on public.%I to authenticated',t);
    if t='absensi_audit' then
      execute format('create policy pkbm_admin_read on public.%I for select to authenticated using (public.pkbm_is_admin())',t);
    else
      execute format('create policy pkbm_admin_all on public.%I for all to authenticated using (public.pkbm_is_admin()) with check (public.pkbm_is_admin())',t);
    end if;
  end loop;
end $$;
create policy pkbm_own_profile on public.profiles for select to authenticated using(user_id=auth.uid());
-- Guru tidak mendapat akses langsung ke tabel warga_belajar (alamat/telepon dll), pembayaran, atau absensi.
-- RPC berikut hanya mengembalikan kolom minimal yang diperlukan.
create or replace function public.pkbm_teacher_classes() returns table(id text,nama_kelas text,paket text,tahun_ajaran text)
language sql stable security definer set search_path='' as $$
  select k.id,k.nama_kelas,k.paket,k.tahun_ajaran from public.kelas k
  where public.pkbm_guru_has_class(k.id) order by k.paket,k.tingkat,k.nama_kelas
$$;
create or replace function public.pkbm_teacher_roster(p_kelas text,p_tanggal text)
returns table(id text,nama text,nis text,status text,catatan text)
language plpgsql stable security definer set search_path='' as $$
begin
  if not public.pkbm_guru_has_class(p_kelas) then raise exception 'Kelas tidak diizinkan'; end if;
  if p_tanggal is null or p_tanggal !~ '^\d{4}-\d{2}-\d{2}$' then raise exception 'Tanggal tidak valid'; end if;
  perform p_tanggal::date;
  return query select w.id,w.nama,w.nis,a.status,coalesce(a.catatan,'')
    from public.warga_belajar w left join public.absensi a on a.warga_id=w.id and a.tanggal=p_tanggal
    where w.kelas_id=p_kelas and w.status='Aktif' order by w.nama;
end $$;
create or replace function public.pkbm_stamp_absensi() returns trigger
language plpgsql security definer set search_path='' as $$
begin
  if tg_op='UPDATE' then new.id=old.id; end if;
  new.updated_by=auth.uid(); new.updated_at=now(); return new;
end $$;
drop trigger if exists pkbm_stamp_absensi on public.absensi;
create trigger pkbm_stamp_absensi before insert or update on public.absensi for each row execute function public.pkbm_stamp_absensi();
create or replace function public.pkbm_audit_absensi() returns trigger
language plpgsql security definer set search_path='' as $$
begin
  if tg_op='DELETE' then
    insert into public.absensi_audit(absensi_id,actor,aksi,sebelum) values(old.id,auth.uid(),tg_op,to_jsonb(old)); return old;
  elsif tg_op='UPDATE' then
    insert into public.absensi_audit(absensi_id,actor,aksi,sebelum,sesudah) values(new.id,auth.uid(),tg_op,to_jsonb(old),to_jsonb(new)); return new;
  else
    insert into public.absensi_audit(absensi_id,actor,aksi,sesudah) values(new.id,auth.uid(),tg_op,to_jsonb(new)); return new;
  end if;
end $$;
drop trigger if exists pkbm_audit_absensi on public.absensi;
create trigger pkbm_audit_absensi after insert or update or delete on public.absensi for each row execute function public.pkbm_audit_absensi();
create or replace function public.pkbm_teacher_save(p_kelas text,p_tanggal text,p_rows jsonb) returns integer
language plpgsql security definer set search_path='' as $$
declare n integer; actual integer; d date;
begin
  if not public.pkbm_guru_has_class(p_kelas) then raise exception 'Kelas tidak diizinkan'; end if;
  if p_tanggal is null or p_tanggal !~ '^\d{4}-\d{2}-\d{2}$' then raise exception 'Tanggal tidak valid'; end if;
  d:=p_tanggal::date;
  if d>(now() at time zone 'Asia/Jakarta')::date or d<(now() at time zone 'Asia/Jakarta')::date-7 then raise exception 'Guru hanya boleh mencatat absensi hari ini hingga 7 hari sebelumnya'; end if;
  if p_rows is null or jsonb_typeof(p_rows)<>'array' then raise exception 'Data absensi tidak valid'; end if;
  n:=jsonb_array_length(p_rows);
  if n<1 or n>1000 then raise exception 'Jumlah absensi tidak valid'; end if;
  if exists(select 1 from jsonb_to_recordset(p_rows) as r(warga_id text,status text,catatan text)
    left join public.warga_belajar w on w.id=r.warga_id and w.kelas_id=p_kelas and w.status='Aktif'
    where w.id is null or r.status is null or r.status not in ('Hadir','Izin','Sakit','Alpha') or length(coalesce(r.catatan,''))>500) then raise exception 'Data siswa atau status tidak diizinkan'; end if;
  if (select count(distinct r.warga_id) from jsonb_to_recordset(p_rows) as r(warga_id text))<>n then raise exception 'Data siswa ganda'; end if;
  insert into public.absensi(tanggal,warga_id,warga_nama,paket,kelas_nama,status,catatan)
    select p_tanggal,w.id,w.nama,w.paket,w.kelas_nama,r.status,coalesce(r.catatan,'')
    from jsonb_to_recordset(p_rows) as r(warga_id text,status text,catatan text) join public.warga_belajar w on w.id=r.warga_id and w.kelas_id=p_kelas and w.status='Aktif'
    on conflict(warga_id,tanggal) do update set warga_nama=excluded.warga_nama,paket=excluded.paket,kelas_nama=excluded.kelas_nama,status=excluded.status,catatan=excluded.catatan;
  get diagnostics actual = row_count;
  if actual<>n then raise exception 'Daftar siswa berubah; muat ulang kelas dan coba lagi'; end if;
  return n;
end $$;
revoke all on function public.pkbm_is_admin(),public.pkbm_guru_has_class(text),public.pkbm_teacher_classes(),public.pkbm_teacher_roster(text,text),public.pkbm_teacher_save(text,text,jsonb),public.pkbm_stamp_absensi(),public.pkbm_audit_absensi() from public,anon,authenticated;
grant execute on function public.pkbm_is_admin(),public.pkbm_teacher_classes(),public.pkbm_teacher_roster(text,text),public.pkbm_teacher_save(text,text,jsonb) to authenticated;
commit;
