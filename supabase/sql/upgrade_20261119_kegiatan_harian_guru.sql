-- ============================================================
-- UPGRADE: KEGIATAN HARIAN GURU (JURNAL GURU) — 2026-11-19
-- Jalankan file ini di Supabase Dashboard → SQL Editor → Run
--
-- Ringkasan:
--   1. Memastikan tabel `jurnal_guru` dan constraint uniknya sudah ada.
--   2. Menambahkan kolom pendukung Kegiatan Harian:
--      - hari              : Nama hari (Senin, Selasa, dst.)
--      - jam_ke            : Jam pelajaran (mis. 1-2 atau 3)
--      - pencapaian        : Keterangan pencapaian/hasil pembelajaran
--      - status_verifikasi : Status pemeriksaan (Draft / Selesai / Terverifikasi)
--      - lampiran_url      : Tautan dokumen pendukung / bukti kegiatan (Google Drive / Foto)
--   3. Menyiapkan indeks performa untuk filter tanggal, tahun, kelas, dan status verifikasi.
--   4. Memastikan RLS dan hak akses untuk pengguna terautentikasi (guru & admin).
--
-- Idempotent — aman dijalankan berulang kali tanpa merusak data yang sudah ada.
-- ============================================================

-- 1) Buat tabel dasar jika belum ada
create table if not exists jurnal_guru (
  id uuid primary key default gen_random_uuid(),
  nis_guru text not null,
  tanggal date not null,
  kelas text not null,
  mapel text not null,
  pertemuan int not null default 1,
  tahun text,
  semester text,
  bulan text,
  kompetensi_dasar text default '',
  materi text default '',
  kegiatan_kbm text default '',
  permasalahan text default '',
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (nis_guru, kelas, mapel, tahun, pertemuan)
);

-- 2) Tambah kolom pelengkap kegiatan harian (aman jika sudah ada)
alter table jurnal_guru add column if not exists hari text default '';
alter table jurnal_guru add column if not exists jam_ke text default '';
alter table jurnal_guru add column if not exists pencapaian text default '';
alter table jurnal_guru add column if not exists status_verifikasi text default 'Draft';
alter table jurnal_guru add column if not exists lampiran_url text default '';

-- 3) Indeks pencarian & pengurutan cepat
create index if not exists idx_jurnal_guru_pertemuan
  on jurnal_guru (nis_guru, kelas, mapel, tahun);

create index if not exists idx_jurnal_guru_tanggal
  on jurnal_guru (tanggal desc);

create index if not exists idx_jurnal_guru_filter
  on jurnal_guru (tahun, semester, kelas);

create index if not exists idx_jurnal_guru_status
  on jurnal_guru (status_verifikasi);

-- 4) Kebijakan RLS (Row Level Security)
alter table jurnal_guru enable row level security;

drop policy if exists "jurnal_baca_auth" on jurnal_guru;
create policy "jurnal_baca_auth" on jurnal_guru
  for select to authenticated using (true);

drop policy if exists "jurnal_tulis_auth" on jurnal_guru;
create policy "jurnal_tulis_auth" on jurnal_guru
  for insert to authenticated with check (true);

drop policy if exists "jurnal_ubah_auth" on jurnal_guru;
create policy "jurnal_ubah_auth" on jurnal_guru
  for update to authenticated using (true) with check (true);

drop policy if exists "jurnal_hapus_auth" on jurnal_guru;
create policy "jurnal_hapus_auth" on jurnal_guru
  for delete to authenticated using (true);

-- 5) Hak akses
revoke all on table jurnal_guru from anon;
grant select, insert, update, delete on jurnal_guru to authenticated;

-- 6) Segarkan cache skema API PostgREST
notify pgrst, 'reload schema';
