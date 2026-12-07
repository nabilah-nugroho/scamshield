USE scamshield;

CREATE TABLE IF NOT EXISTS log_verifikasi (
    id_log      INT AUTO_INCREMENT PRIMARY KEY,
    id_laporan  INT NOT NULL,
    status_lama INT,
    status_baru INT,
    waktu       DATETIME DEFAULT CURRENT_TIMESTAMP
) ENGINE=InnoDB;

DROP PROCEDURE IF EXISTS sp_verifikasi_atomik;
DELIMITER //
CREATE PROCEDURE sp_verifikasi_atomik(
    IN p_id_laporan     INT,
    IN p_id_status_baru INT
)
BEGIN
    DECLARE v_status_lama INT DEFAULT NULL;
    DECLARE v_id_terlapor INT DEFAULT NULL;

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        SELECT 'GAGAL - transaksi di-ROLLBACK, data tidak berubah' AS hasil;
    END;

    START TRANSACTION;

    SELECT id_status, id_terlapor
      INTO v_status_lama, v_id_terlapor
      FROM laporan
     WHERE id_laporan = p_id_laporan
       FOR UPDATE;

    IF v_status_lama IS NULL THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Laporan tidak ditemukan';
    END IF;

    IF v_status_lama IN (3, 4) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Laporan sudah selesai diproses';
    END IF;

    UPDATE laporan SET id_status = p_id_status_baru
     WHERE id_laporan = p_id_laporan;

    UPDATE terlapor SET tingkat_risiko = fn_hitung_tingkat_risiko(v_id_terlapor)
     WHERE id_terlapor = v_id_terlapor;

    INSERT INTO log_verifikasi (id_laporan, status_lama, status_baru)
    VALUES (p_id_laporan, v_status_lama, p_id_status_baru);

    COMMIT;
    SELECT 'BERHASIL - transaksi di-COMMIT' AS hasil;
END //
DELIMITER ;

CALL sp_verifikasi_atomik(6, 2);
SELECT id_laporan, id_status FROM laporan WHERE id_laporan = 6;
SELECT * FROM log_verifikasi;

CALL sp_verifikasi_atomik(999, 3);

CALL sp_verifikasi_atomik(3, 4);
SELECT id_laporan, id_status FROM laporan WHERE id_laporan = 3;

START TRANSACTION;
UPDATE laporan SET id_status = 4 WHERE id_laporan = 5;
SELECT id_laporan, id_status FROM laporan WHERE id_laporan = 5;
ROLLBACK;
SELECT id_laporan, id_status FROM laporan WHERE id_laporan = 5;