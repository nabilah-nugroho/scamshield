# ScamShield: setup SQL dan live demo 5 menit

Database: `scamshield`, memakai dump asli [repo ScamShield](https://github.com/nabilah-nugroho/scamshield) (`database/scamshield_master.sql`). Jalankan hanya pada **XAMPP lokal untuk latihan**. Tidak perlu membuat `scamshield_demo`, mengganti nama database di config, atau menjalankan simulasi deadlock.

## 1. Sambungkan web ke database

1. Nyalakan **Apache** dan **MySQL** di XAMPP.
2. Kalau project belum ada di `C:\xampp\htdocs\scamshield`, salin folder repo ke sana. Pastikan `index.php` langsung berada di dalamnya. Jangan timpa salinan yang punya perubahan lokal; pakai lokasi project yang sudah berfungsi jika ada.
3. Buka [phpMyAdmin](http://localhost/phpmyadmin/). Jika database `scamshield` belum ada, jalankan di tab **SQL**:

```sql
CREATE DATABASE scamshield
  CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci;
```

4. Pilih **scamshield → Import**, lalu pilih `database/scamshield_master.sql` dari repo. Kalau tabel dan data sudah ada, **jangan impor ulang**.
5. Cek `config/database.php`: `$db = 'scamshield';`. Host, port, dan kredensial harus cocok dengan MySQL lokalmu. [Dashboard publik](http://localhost/scamshield/index.php) yang menampilkan daftar laporan menandakan koneksinya berjalan.

## 2. Pasang bagian Milestone 4 sebelum demo

### Transaksi atomik

Cek dulu apakah prosedurnya sudah ada:

```sql
USE scamshield;
SHOW PROCEDURE STATUS WHERE Db = 'scamshield' AND Name = 'sp_verifikasi_atomik';
```

Kalau belum ada, buka `database/milestone4/01_sp_verifikasi_atomik.sql`. Salin dari awal hingga `DELIMITER ;` pertama (tepat setelah definisi prosedur) ke tab SQL. **Jangan salin bagian contoh CALL setelahnya**, karena contoh itu mengubah laporan yang sudah ada. Biarkan `USE scamshield;` seperti di repo.

### DCL dan Event Scheduler

- **DCL:** kalau akun latihan sudah terpasang, cukup tunjuk query izin di bawah. Kalau belum, jalankan `database/milestone4/02_grants_roles.sql` hanya di server XAMPP latihan yang kamu kelola. Ganti password contoh terlebih dahulu dan jangan jalankan ulang pada akun yang izinnya masih dipakai: skrip juga mendemokan `REVOKE UPDATE` pada verifier.
- **Event Scheduler:** kalau belum ada, jalankan `database/milestone4/03_event_scheduler.sql` versi repo di server latihan. Cek status scheduler. Saat `OFF`, event bisa terdaftar tetapi tidak berjalan. Jika memang perlu mengaktifkannya, `SET GLOBAL event_scheduler = ON;` hanya boleh dijalankan sebagai admin di server latihan; ini berlaku **untuk seluruh server**, bukan hanya satu database.
- **Konkurensi:** tidak perlu mengimpor atau menjalankan `04_demo_deadlock.sql`. Tunjukkan fungsi `FOR UPDATE` dari prosedur verifikasi lewat query cek di bawah.

## 3. Buat dua laporan dummy (copas satu blok sebelum tampil)

```sql
USE scamshield;

SET @pelapor = (SELECT MIN(id_user) FROM users);
SET @url = CONCAT('https://demo-', UUID(), '.invalid');

INSERT INTO terlapor (jenis_identitas, nilai_identitas)
VALUES ('URL Website', @url);
SET @terlapor = LAST_INSERT_ID();

INSERT INTO laporan
  (id_user, id_kategori, id_terlapor, id_status,
   judul_laporan, kronologi, nominal_kerugian)
VALUES
  (@pelapor, 3, @terlapor, 1,
   'DEMO 1 - Tanpa Bukti', 'Data simulasi tugas basis data.', 750000),
  (@pelapor, 3, @terlapor, 1,
   'DEMO 2 - Dengan Bukti', 'Data simulasi tugas basis data.', 750000);

SET @tanpa = (SELECT MAX(id_laporan) FROM laporan
  WHERE id_terlapor = @terlapor AND judul_laporan = 'DEMO 1 - Tanpa Bukti');
SET @dengan = (SELECT MAX(id_laporan) FROM laporan
  WHERE id_terlapor = @terlapor AND judul_laporan = 'DEMO 2 - Dengan Bukti');

CALL sp_verifikasi_atomik(@tanpa, 3);

INSERT INTO bukti_laporan (id_laporan, nama_file, lokasi_file)
VALUES (@dengan, 'demo_bukti.txt', 'uploads/demo_bukti.txt');

CALL sp_verifikasi_atomik(@dengan, 3);

SELECT v.id_laporan, v.judul_laporan, v.identitas_terlapor, v.status_laporan,
       fn_cek_kelayakan_verifikasi(v.id_laporan) AS kelayakan,
       (SELECT COUNT(*) FROM log_verifikasi g
        WHERE g.id_laporan = v.id_laporan) AS log_baru
FROM view_laporan_penipuan v
WHERE v.id_laporan IN (@tanpa, @dengan)
ORDER BY v.id_laporan;
```

Hasil yang diharapkan:

| Laporan | Status | Log baru |
|---|---|---:|
| DEMO 1 - Tanpa Bukti | Menunggu Verifikasi | 0 |
| DEMO 2 - Dengan Bukti | Terverifikasi | 1 |

Simpan **URL dummy dan kedua ID** dari hasil query. Kalau blok dijalankan ulang, hasilnya membuat dua laporan baru dengan URL baru. SQL di atas hanya menambah catatan lampiran. Bila perlu membuka file di web, siapkan juga `uploads/demo_bukti.txt` di salinan lokal.

## 4. Query cek Milestone 4 (boleh dibuka sebelum demo)

```sql
USE scamshield;

-- Transaksi dan konkurensi: tunjuk FOR UPDATE, COMMIT, dan ROLLBACK.
SHOW CREATE PROCEDURE sp_verifikasi_atomik;

-- DCL: admin dapat hak pada skema; verifier dan viewer pada tabel.
SELECT GRANTEE, PRIVILEGE_TYPE
FROM information_schema.SCHEMA_PRIVILEGES
WHERE TABLE_SCHEMA = 'scamshield'
ORDER BY GRANTEE, PRIVILEGE_TYPE;

SELECT GRANTEE, TABLE_NAME, PRIVILEGE_TYPE
FROM information_schema.TABLE_PRIVILEGES
WHERE TABLE_SCHEMA = 'scamshield'
ORDER BY GRANTEE, TABLE_NAME, PRIVILEGE_TYPE;

-- Event Scheduler: terpasang tidak sama dengan sudah dijalankan.
SHOW VARIABLES LIKE 'event_scheduler';

SELECT EVENT_NAME, STATUS, INTERVAL_VALUE, INTERVAL_FIELD, LAST_EXECUTED
FROM information_schema.EVENTS
WHERE EVENT_SCHEMA = 'scamshield'
ORDER BY EVENT_NAME;
```

## 5. Naskah dan tab yang dibuka (5 menit, tanpa terminal)

| Waktu | Buka dan tunjuk | Naskah singkat |
|---|---|---|
| 0:00–0:50 | [Dashboard publik](http://localhost/scamshield/index.php) → Cek Rekam Jejak → cari URL dummy | “ScamShield menyatukan laporan dan bukti. Dengan mencari satu URL, kita bisa melihat laporan terkait dan statusnya.” |
| 0:50–1:35 | [Form laporan](http://localhost/scamshield/report.php) → tunjuk kategori, kronologi, nominal, bukti | “Satu laporan bisa punya banyak bukti. Bukti disimpan terpisah dan dihubungkan lewat ID laporan.” |
| 1:35–3:25 | [Panel Verifikasi](http://localhost/scamshield/admin.php) → cari kedua judul dummy → tunjuk status dan kelayakan | “Contoh pertama tetap menunggu karena tidak punya bukti. Contoh kedua sudah terverifikasi. Prosedurnya mengunci baris laporan dengan FOR UPDATE lalu menyimpan perubahan status, risiko, dan log dalam satu transaksi.” |
| 3:25–4:40 | phpMyAdmin → hasil query izin dan event yang sudah disiapkan | “Hak admin, verifier, dan viewer dibedakan dengan GRANT dan REVOKE. Scheduler menyiapkan rekap, arsip logis, dan pembaruan risiko. Untuk konkurensi, kami konsisten dengan urutan penguncian, tanpa menjalankan dua sesi live.” |
| 4:40–5:00 | Kembali ke dashboard → tunjuk dua status | “Status hasil verifikasi terlihat di daftar publik. Ini dua kondisi yang sudah kami siapkan untuk dibandingkan.” |

**Jangan klik Proses kalau belum dites.** Pada revisi repo yang menjadi rujukan, tombol web memanggil `sp_verifikasi_laporan_atomik`, sedangkan skrip Milestone 4 mendefinisikan `sp_verifikasi_atomik`. Gunakan dua laporan yang sudah disiapkan lewat SQL. Audit prosedur ini dibaca dari `log_verifikasi`; panel riwayat web membaca `riwayat_status`.

Panduan disesuaikan dengan skema dan kode repo. Jalankan satu kali di XAMPP lokal untuk memastikan hasil sebelum presentasi.

