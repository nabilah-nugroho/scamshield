-- SCAMSHIELD | Milestone 4 | 04_demo_deadlock.sql
-- Hanya untuk MariaDB/InnoDB lokal. Tidak menyentuh tabel aplikasi.
-- 1. Jalankan blok setup di bawah (sekali).
-- 2. Siapkan DUA koneksi terminal MariaDB terpisah, A dan B.
--    Windows/XAMPP: C:\xampp\mysql\bin\mysql.exe -u root
--    Tambahkan -p jika akun menggunakan password.
-- 3. Copy perintah di bagian panduan sesuai urutan; jangan impor ulang
--    seluruh file untuk menjalankan skenario. Jangan jalankan setup
--    saat transaksi demo sedang aktif.

CREATE DATABASE IF NOT EXISTS scamshield_deadlock_demo;
USE scamshield_deadlock_demo;

CREATE TABLE IF NOT EXISTS baris_latihan (
    id INT NOT NULL PRIMARY KEY,
    label VARCHAR(40) NOT NULL
) ENGINE=InnoDB;

INSERT INTO baris_latihan (id, label)
VALUES (1, 'Baris 1'), (2, 'Baris 2')
ON DUPLICATE KEY UPDATE label = VALUES(label);

SELECT * FROM baris_latihan ORDER BY id;

/*
A. DEMO DEADLOCK

Pada KEDUA terminal (A dan B):
    USE scamshield_deadlock_demo;
    SELECT CONNECTION_ID();
    SET SESSION innodb_lock_wait_timeout = 120;
Pastikan CONNECTION_ID() berbeda.

1. Terminal A mengunci baris 1:
    START TRANSACTION;
    SELECT id FROM baris_latihan WHERE id = 1 FOR UPDATE;

2. Terminal B mengunci baris 2:
    START TRANSACTION;
    SELECT id FROM baris_latihan WHERE id = 2 FOR UPDATE;

3. Kembali ke A: minta baris 2. Terminal A sekarang menunggu B.
    SELECT id FROM baris_latihan WHERE id = 2 FOR UPDATE;

4. Pindah ke B tanpa menunggu A selesai: minta baris 1.
    SELECT id FROM baris_latihan WHERE id = 1 FOR UPDATE;

5. Terbentuk siklus A -> B -> A. Salah satu sesi mendapat ERROR 1213
   (40001). InnoDB memilih korban dan me-rollback transaksinya sehingga
   sesi lain bisa lanjut. Korban bisa A atau B. Ambil screenshot error.
   Jika yang muncul 1205, itu lock wait timeout, bukan bukti deadlock;
   cek dua koneksi berbeda dan jalankan Langkah 4 saat A masih menunggu.

6. Di KEDUA sesi sesudah perintah kembali:
    ROLLBACK;

   Lalu di salah satu sesi dengan izin PROCESS:
    SHOW ENGINE INNODB STATUS\G
   Cari LATEST DETECTED DEADLOCK. Cocokkan transaksi yang memegang
   dan menunggu lock, lalu lihat transaksi yang di-rollback.
   Perintah \G digunakan di klien terminal. Untuk phpMyAdmin gunakan
   SHOW ENGINE INNODB STATUS; untuk melihat log saja.

B. PENCEGAHAN: CONSISTENT LOCK ORDERING

7. Terminal A mengunci ID 1 lalu ID 2:
    START TRANSACTION;
    SELECT id FROM baris_latihan WHERE id = 1 FOR UPDATE;
    SELECT id FROM baris_latihan WHERE id = 2 FOR UPDATE;

8. Terminal B juga mulai dari ID 1. B menunggu A:
    START TRANSACTION;
    SELECT id FROM baris_latihan WHERE id = 1 FOR UPDATE;

9. Kembali ke A, lepas lock:
    COMMIT;

10. B memperoleh baris 1, lalu lanjut ambil baris 2 dan commit:
    SELECT id FROM baris_latihan WHERE id = 2 FOR UPDATE;
    COMMIT;

Kesimpulan: menunggu lock masih bisa terjadi, tetapi untuk akses dua
baris ini tidak ada siklus karena kedua sesi selalu mengunci ID 1 lalu 2.
Tidak ada perubahan data laporan ScamShield dan tidak perlu menghapus
database demo untuk menjalankan ulang.
*/
