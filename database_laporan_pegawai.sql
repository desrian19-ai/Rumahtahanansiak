-- ==============================================================================
-- DATABASE PENGUMPULAN DATA DUKUNG BUKTI PENGISIAN LAPORAN & SURVEI PEGAWAI
-- RUMAH TAHANAN NEGARA KELAS IIB SIAK SRI INDRAPURA
-- KEMENTERIAN IMIGRASI DAN PEMASYARAKATAN REPUBLIK INDONESIA
-- ==============================================================================
-- TARGET PLATFORM: SUPABASE (PostgreSQL 15+)
-- CARA PENGGUNAAN:
-- Salin seluruh isi skrip ini lalu jalankan (Run) di Supabase SQL Editor
-- pada project https://ihwprrrdiifwqvxnwiee.supabase.co
-- ==============================================================================

CREATE TABLE IF NOT EXISTS public.bukti_laporan_pegawai (
    id BIGSERIAL PRIMARY KEY,
    kode_laporan VARCHAR(40) NOT NULL UNIQUE,
    nama_pegawai VARCHAR(150) NOT NULL,
    nip VARCHAR(30) NOT NULL,
    jabatan_bagian VARCHAR(120) NOT NULL,
    no_whatsapp VARCHAR(25) DEFAULT NULL,
    jenis_laporan VARCHAR(150) NOT NULL,
    sumber_portal VARCHAR(150) DEFAULT 'star-sdm.kemenimipas.go.id',
    tgl_pengisian DATE NOT NULL,
    waktu_pengisian VARCHAR(20) DEFAULT NULL,
    status_partisipasi VARCHAR(50) NOT NULL DEFAULT 'Sudah Selesai',
    status_verifikasi VARCHAR(40) NOT NULL DEFAULT 'Menunggu Verifikasi'
        CHECK (status_verifikasi IN ('Menunggu Verifikasi', 'Terverifikasi', 'Perlu Perbaikan', 'Data Percontohan')),
    is_contoh BOOLEAN NOT NULL DEFAULT false,
    bukti_url TEXT DEFAULT NULL,
    bukti_nama_file VARCHAR(255) DEFAULT NULL,
    catatan TEXT DEFAULT NULL,
    catatan_verifikator TEXT DEFAULT NULL,
    diverifikasi_oleh VARCHAR(100) DEFAULT NULL,
    waktu_verifikasi TIMESTAMPTZ DEFAULT NULL,
    created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- Index untuk pencarian cepat berdasarkan NIP, Nama, dan Jenis Laporan
CREATE INDEX IF NOT EXISTS idx_bukti_laporan_nip ON public.bukti_laporan_pegawai (nip);
CREATE INDEX IF NOT EXISTS idx_bukti_laporan_jenis ON public.bukti_laporan_pegawai (jenis_laporan);
CREATE INDEX IF NOT EXISTS idx_bukti_laporan_status ON public.bukti_laporan_pegawai (status_verifikasi);
CREATE INDEX IF NOT EXISTS idx_bukti_laporan_created ON public.bukti_laporan_pegawai (created_at DESC);

-- Hak akses eksplisit untuk API anon & authenticated Supabase
GRANT USAGE ON SCHEMA public TO anon, authenticated;
GRANT ALL ON TABLE public.bukti_laporan_pegawai TO anon, authenticated;
GRANT USAGE, SELECT ON SEQUENCE public.bukti_laporan_pegawai_id_seq TO anon, authenticated;

-- Aktifkan Row Level Security (RLS) dengan kebijakan akses portal
ALTER TABLE public.bukti_laporan_pegawai ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "Publik dapat melihat rekap bukti laporan" ON public.bukti_laporan_pegawai;
CREATE POLICY "Publik dapat melihat rekap bukti laporan"
    ON public.bukti_laporan_pegawai FOR SELECT
    TO anon, authenticated
    USING (true);

DROP POLICY IF EXISTS "Pegawai dapat mengirim bukti laporan" ON public.bukti_laporan_pegawai;
CREATE POLICY "Pegawai dapat mengirim bukti laporan"
    ON public.bukti_laporan_pegawai FOR INSERT
    TO anon, authenticated
    WITH CHECK (true);

DROP POLICY IF EXISTS "Petugas dapat memperbarui verifikasi bukti laporan" ON public.bukti_laporan_pegawai;
CREATE POLICY "Petugas dapat memperbarui verifikasi bukti laporan"
    ON public.bukti_laporan_pegawai FOR UPDATE
    TO anon, authenticated
    USING (true)
    WITH CHECK (true);

DROP POLICY IF EXISTS "Petugas dapat menghapus bukti laporan" ON public.bukti_laporan_pegawai;
CREATE POLICY "Petugas dapat menghapus bukti laporan"
    ON public.bukti_laporan_pegawai FOR DELETE
    TO anon, authenticated
    USING (true);

-- Bucket Storage Publik (aman dari rollback jika hak akses storage.objects dibatasi)
DO $$
BEGIN
    INSERT INTO storage.buckets (id, name, public)
    VALUES ('bukti-laporan-pegawai', 'bukti-laporan-pegawai', true)
    ON CONFLICT (id) DO UPDATE SET public = true;

    DROP POLICY IF EXISTS "Publik dapat membaca file bukti pegawai" ON storage.objects;
    CREATE POLICY "Publik dapat membaca file bukti pegawai"
        ON storage.objects FOR SELECT
        TO anon, authenticated
        USING (bucket_id = 'bukti-laporan-pegawai');

    DROP POLICY IF EXISTS "Pegawai dapat mengunggah file bukti pegawai" ON storage.objects;
    CREATE POLICY "Pegawai dapat mengunggah file bukti pegawai"
        ON storage.objects FOR INSERT
        TO anon, authenticated
        WITH CHECK (bucket_id = 'bukti-laporan-pegawai');
EXCEPTION
    WHEN insufficient_privilege THEN NULL;
    WHEN OTHERS THEN NULL;
END $$;

-- Aktifkan Realtime untuk tabel bukti_laporan_pegawai
DO $$
BEGIN
    ALTER PUBLICATION supabase_realtime ADD TABLE public.bukti_laporan_pegawai;
EXCEPTION
    WHEN duplicate_object THEN NULL;
    WHEN undefined_object THEN NULL;
    WHEN insufficient_privilege THEN NULL;
    WHEN OTHERS THEN NULL;
END $$;

-- Seed Data Percontohan (Berdasarkan contoh pengisian Survei Kepemimpinan Integritas 2026)
INSERT INTO public.bukti_laporan_pegawai (
    kode_laporan, nama_pegawai, nip, jabatan_bagian, no_whatsapp,
    jenis_laporan, sumber_portal, tgl_pengisian, waktu_pengisian,
    status_partisipasi, status_verifikasi, is_contoh,
    bukti_url, bukti_nama_file, catatan, diverifikasi_oleh
) VALUES (
    'CONTOH-SKI-2026-001',
    'FAJAR GUSTIAWAN DIRGANTARA',
    '199509252017121003',
    'Pegawai Rutan Kelas IIB Siak Sri Indrapura',
    '-',
    'Survei Kepemimpinan Integritas Tahun 2026',
    'star-sdm.kemenimipas.go.id',
    '2026-12-12',
    '14:33 WIB',
    'Sudah Selesai',
    'Data Percontohan',
    true,
    'assets/contoh-bukti-survei.jpg',
    'contoh-bukti-survei.jpg',
    'Data percontohan resmi bukti tangkapan layar status SUDAH SELESAI dari portal star-sdm.kemenimipas.go.id (Nama Responden & NIP terlihat jelas).',
    'Sistem (Data Percontohan)'
)
ON CONFLICT (kode_laporan) DO UPDATE SET
    nama_pegawai = EXCLUDED.nama_pegawai,
    nip = EXCLUDED.nip,
    jenis_laporan = EXCLUDED.jenis_laporan,
    bukti_url = EXCLUDED.bukti_url;

-- Segarkan cache skema PostgREST agar tabel langsung terbaca tanpa jeda
NOTIFY pgrst, 'reload schema';
