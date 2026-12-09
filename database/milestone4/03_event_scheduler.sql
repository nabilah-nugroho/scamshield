-- SCAMSHIELD · Milestone 4 · MariaDB
-- Prasyarat: impor scamshield_master.sql dan pasang 01_sp_verifikasi_atomik.sql.
-- Jalankan sebagai akun DB yang punya EVENT dan akses ke tabel/fungsi terkait.
-- Di server lokal, jika scheduler OFF, jalankan sebagai admin:
-- SET GLOBAL event_scheduler = ON;
-- Perintah global itu sengaja tidak dijalankan otomatis oleh skrip ini.

USE scamshield;

-- Jadwal menggunakan WIB. Kembalikan zona waktu sesi setelah pemasangan.
SET @scamshield_zona_lama = @@session.time_zone;
SET SESSION time_zone = '+07:00';

CREATE TABLE IF NOT EXISTS rekap_harian_scamshield (
    tanggal_rekap DATE NOT NULL PRIMARY KEY,
    jumlah_laporan BIGINT UNSIGNED NOT NULL,
    total_nominal_dilaporkan DECIMAL(24, 2) NOT NULL,
    diperbarui_pada DATETIME NOT NULL
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS arsip_laporan_lama (
    id_laporan INT NOT NULL PRIMARY KEY,
    id_status_akhir INT NOT NULL,
    selesai_pada DATETIME NOT NULL,
    diarsipkan_pada DATETIME NOT NULL
) ENGINE=InnoDB;

-- Rekap satu hari yang sudah lengkap: kemarin pukul 00:00–23:59 WIB.
-- PRIMARY KEY dan upsert mencegah duplikasi saat rekap diulang.
CREATE OR REPLACE EVENT evt_rekap_harian_scamshield
    ON SCHEDULE EVERY 1 DAY
    STARTS TIMESTAMP(CURRENT_DATE + INTERVAL 1 DAY, '23:59:00')
    ENABLE
DO
    INSERT INTO rekap_harian_scamshield
        (tanggal_rekap, jumlah_laporan, total_nominal_dilaporkan, diperbarui_pada)
    SELECT CURRENT_DATE - INTERVAL 1 DAY,
           COUNT(*),
           COALESCE(SUM(nominal_kerugian), 0),
           NOW()
    FROM laporan
    WHERE tanggal_laporan >= CURRENT_DATE - INTERVAL 1 DAY
      AND tanggal_laporan < CURRENT_DATE
    ON DUPLICATE KEY UPDATE
        jumlah_laporan = VALUES(jumlah_laporan),
        total_nominal_dilaporkan = VALUES(total_nominal_dilaporkan),
        diperbarui_pada = VALUES(diperbarui_pada);

-- Arsip logis: catat laporan terminal yang sudah lebih dari 30 hari.
-- Pakai waktu penyelesaian dari riwayat atau log verifikasi, bukan umur laporan.
-- Jika waktu penyelesaian tidak tercatat, jangan arsipkan.
-- Data asli, bukti, dan riwayat tidak dipindah/dihapus. Tidak mengubah tampilan web.
CREATE OR REPLACE EVENT evt_arsip_laporan_lama
    ON SCHEDULE EVERY 1 DAY
    STARTS TIMESTAMP(CURRENT_DATE + INTERVAL 1 DAY, '00:10:00')
    ENABLE
DO
    INSERT INTO arsip_laporan_lama
        (id_laporan, id_status_akhir, selesai_pada, diarsipkan_pada)
    SELECT l.id_laporan, l.id_status, MAX(h.waktu_selesai), NOW()
    FROM laporan AS l
    JOIN status_laporan AS s ON s.id_status = l.id_status
    JOIN (
        SELECT id_laporan, id_status, waktu_perubahan AS waktu_selesai
        FROM riwayat_status
        UNION ALL
        SELECT id_laporan, status_baru, waktu
        FROM log_verifikasi
    ) AS h ON h.id_laporan = l.id_laporan AND h.id_status = l.id_status
    LEFT JOIN arsip_laporan_lama AS a ON a.id_laporan = l.id_laporan
    WHERE s.nama_status IN ('Terverifikasi', 'Ditolak')
      AND a.id_laporan IS NULL
    GROUP BY l.id_laporan, l.id_status
    HAVING MAX(h.waktu_selesai) < NOW() - INTERVAL 30 DAY;

-- Rekonsiliasi harian sebagai cadangan trigger, dengan aturan risiko yang sama.
CREATE OR REPLACE EVENT ev_update_tingkat_risiko
    ON SCHEDULE EVERY 1 DAY
    STARTS TIMESTAMP(CURRENT_DATE + INTERVAL 1 DAY, '01:00:00')
    ENABLE
DO
    UPDATE terlapor
    SET tingkat_risiko = fn_hitung_tingkat_risiko(id_terlapor)
    WHERE NOT (tingkat_risiko <=> fn_hitung_tingkat_risiko(id_terlapor));

SET SESSION time_zone = @scamshield_zona_lama;

-- Cek instalasi: LAST_EXECUTED baru terisi setelah masing-masing event jalan.
SHOW VARIABLES LIKE 'event_scheduler';
SELECT EVENT_NAME, STATUS, TIME_ZONE, STARTS, LAST_EXECUTED
FROM information_schema.EVENTS
WHERE EVENT_SCHEMA = 'scamshield'
  AND EVENT_NAME IN ('evt_rekap_harian_scamshield', 'evt_arsip_laporan_lama',
                     'ev_update_tingkat_risiko')
ORDER BY EVENT_NAME;

-- Demo cepat HANYA pada database lokal/uji:
-- SET GLOBAL event_scheduler = ON;  -- admin, jika masih OFF
-- ALTER EVENT ev_update_tingkat_risiko
--     ON SCHEDULE AT CURRENT_TIMESTAMP + INTERVAL 10 SECOND
--     ON COMPLETION PRESERVE ENABLE;
-- Tunggu 10 detik. Jalankan SELECT metadata di atas lagi, dan cek hasilnya:
-- SELECT id_terlapor, tingkat_risiko,
--        fn_hitung_tingkat_risiko(id_terlapor) AS risiko_hitung
-- FROM terlapor ORDER BY id_terlapor;
-- Impor kembali skrip ini untuk memulihkan jadwal harian setelah demo.
