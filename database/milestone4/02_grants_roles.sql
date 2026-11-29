-- =========================================================================
-- FILE: 02_grants_roles.sql
-- PROJECT: SCAMSHIELD - Sistem Pelaporan dan Verifikasi Penipuan Digital
-- DESKRIPSI: Pengaturan Hak Akses (GRANT & REVOKE) Berbasis Peran
-- =========================================================================

USE scamshield;

-- 1. MEMBUAT AKUN USER DATABASE
-- Disesuaikan dengan aktor sistem SCAMSHIELD pada data sampel laporan:
-- Eko Saputra (Admin), Dina Maharani (Verifier), dan Pengguna Publik (Viewer)
CREATE USER IF NOT EXISTS 'admin_eko'@'localhost' IDENTIFIED BY 'AdminScam123!';
CREATE USER IF NOT EXISTS 'verifier_dina'@'localhost' IDENTIFIED BY 'VerifierScam123!';
CREATE USER IF NOT EXISTS 'viewer_publik'@'localhost' IDENTIFIED BY 'ViewerScam123!';

-- 2. PEMBERIAN HAK AKSES (GRANT) SESUAI KEBUTUHAN (LEAST PRIVILEGE)

-- A. Admin: Diberi semua hak akses (ALL PRIVILEGES) ke seluruh tabel di database scamshield
GRANT ALL PRIVILEGES ON scamshield.* TO 'admin_eko'@'localhost';

-- B. Verifier (Pengganti Kasir): Diberi hak SELECT, INSERT, dan UPDATE
-- Sesuai tugasnya memeriksa laporan, mencatat riwayat verifikasi, dan memperbarui risiko terlapor
GRANT SELECT, INSERT, UPDATE ON scamshield.laporan TO 'verifier_dina'@'localhost';
GRANT SELECT, INSERT, UPDATE ON scamshield.riwayat_status TO 'verifier_dina'@'localhost';
GRANT SELECT, INSERT, UPDATE ON scamshield.terlapor TO 'verifier_dina'@'localhost';
GRANT SELECT ON scamshield.status_laporan TO 'verifier_dina'@'localhost';
GRANT SELECT ON scamshield.kategori_penipuan TO 'verifier_dina'@'localhost';
GRANT SELECT ON scamshield.bukti_laporan TO 'verifier_dina'@'localhost';

-- C. Viewer (Pengguna Umum / Pencari Data): Hanya diberi hak SELECT untuk membaca/mencari data
GRANT SELECT ON scamshield.laporan TO 'viewer_publik'@'localhost';
GRANT SELECT ON scamshield.terlapor TO 'viewer_publik'@'localhost';
GRANT SELECT ON scamshield.kategori_penipuan TO 'viewer_publik'@'localhost';
GRANT SELECT ON scamshield.status_laporan TO 'viewer_publik'@'localhost';

-- Terapkan perubahan hak akses
FLUSH PRIVILEGES;

-- Cek hak akses awal Verifier sebelum pencabutan
SHOW GRANTS FOR 'verifier_dina'@'localhost';

-- =========================================================================
-- 3. PENCABUTAN HAK AKSES (REVOKE) UNTUK PEMBUKTIAN
-- =========================================================================
-- Skenario: Mencabut izin UPDATE pada tabel 'laporan' dari user Verifier ('verifier_dina')
REVOKE UPDATE ON scamshield.laporan FROM 'verifier_dina'@'localhost';

-- Terapkan kembali perubahan
FLUSH PRIVILEGES;

-- Cek kembali daftar hak akses Verifier setelah di-REVOKE
SHOW GRANTS FOR 'verifier_dina'@'localhost';

-- =========================================================================
-- 4. QUERY UJI COBA PEMBUKTIAN (JALANKAN SETELAH LOGIN SEBAGAI verifier_dina)
-- =========================================================================
/*
-- Login di terminal VS Code: mysql -u verifier_dina -p (Password: VerifierScam123!)
USE scamshield;

-- Percobaan 1: SELECT (BERHASIL)
SELECT id_laporan, judul_laporan, id_status FROM laporan WHERE id_laporan = 2;

-- Percobaan 2: UPDATE (AKAN DITOLAK - ERROR 1142)
UPDATE laporan SET id_status = 3 WHERE id_laporan = 2;
*/