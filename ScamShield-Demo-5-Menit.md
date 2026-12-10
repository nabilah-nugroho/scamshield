# Demo ScamShield 5 Menit: Satu Terminal MySQL

**Cerita:** Seorang pembeli sudah melaporkan toko online setelah transfer Rp750.000 tanpa menerima barang. Saya mulai sebagai pengguna publik yang mengecek URL toko tersebut. Lalu saya pindah ke sudut pandang petugas verifikasi untuk memeriksa bukti. Terakhir, saya kembali ke halaman publik untuk melihat hasil pemeriksaannya.

**Yang dibuka:** [Daftar publik](http://localhost/scamshield/index.php), [Panel Verifikasi](http://localhost/scamshield/admin.php), dan satu terminal yang sudah masuk prompt `mysql>` / `MariaDB>`. Tidak ada simulasi deadlock live.

## 0. Buka satu terminal MySQL (Windows + XAMPP)

Nyalakan **Apache** dan **MySQL** di XAMPP Control Panel. Apache yang menjalankan web, jadi tidak perlu terminal kedua untuk menjalankan PHP. Buka folder repo yang berisi `database` di VS Code → **Terminal**. Di prompt **PowerShell** `PS …>`, jalankan:

~~~powershell
& "C:\xampp\mysql\bin\mysql.exe" -u root -p
~~~

Masukkan password MySQL lokal. Kalau akun root XAMPP memang tidak punya password, tekan Enter saat diminta. Kalau XAMPP dipasang di lokasi lain, sesuaikan path. Kalau tim biasanya pakai XAMPP Shell dan `mysql` sudah tersedia, cukup `mysql -u root -p`.

### Setelah muncul prompt mysql> atau MariaDB>

Kalau database **sudah ada dan berisi tabel**, cukup jalankan:

~~~sql
USE scamshield;
SHOW TABLES;
~~~

Kalau database **belum ada**, dan terminal dibuka dari root repo, jalankan ini sekali:

~~~sql
CREATE DATABASE scamshield CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci;
USE scamshield;
SOURCE database/scamshield_master.sql;
SHOW TABLES;
~~~

Jangan impor ulang dump ke database yang sudah terisi. Web `config/database.php` harus menunjuk ke database asli `scamshield` dan kredensial lokal yang benar.

Cek bahwa prosedur Milestone 4 sudah tersedia:

~~~sql
SHOW PROCEDURE STATUS WHERE Db = 'scamshield' AND Name = 'sp_verifikasi_atomik';
~~~

Kalau belum tersedia, buka `database/milestone4/01_sp_verifikasi_atomik.sql` di editor, lalu **copas dari awal sampai `DELIMITER ;` pertama** ke prompt MySQL. Jangan `SOURCE` file 01 utuh: ada contoh `CALL` di bawah definisi prosedur yang mengubah laporan contoh. File 04 tidak perlu dijalankan.

Untuk DCL dan scheduler, gunakan hasil cek di Adegan 4. Bila belum terpasang, siapkan file `02_grants_roles.sql` dan `03_event_scheduler.sql` sesuai panduan setup sebelumnya, hanya di server latihan. Jangan pakai password contoh DCL atau menjalankan ulang pada akun yang masih dipakai.

## 1. Persiapan sebelum tampil

Pakai database lokal `scamshield` dari `database/scamshield_master.sql` di [repo GitHub](https://github.com/nabilah-nugroho/scamshield). Kalau sudah diimpor dan halaman publik terbuka, jangan impor ulang. Pasang prosedur dari `database/milestone4/01_sp_verifikasi_atomik.sql`, hanya sampai `DELIMITER ;` pertama. Siapkan DCL dan Event Scheduler sesuai panduan setup. Jika hendak membuka berkas bukti di web, siapkan file latihan `uploads/demo_bukti.txt`.

Buat **satu laporan baru tanpa bukti** di prompt `mysql>` / `MariaDB>`. Jalankan ulang blok ini sebelum presentasi jika laporan terakhir sudah pernah diverifikasi saat latihan.

~~~sql
USE scamshield;
INSERT INTO terlapor (jenis_identitas, nilai_identitas)
VALUES ('URL Website', CONCAT('https://demo-', UUID(), '.invalid'));
SET @terlapor = LAST_INSERT_ID();

INSERT INTO laporan
 (id_user, id_kategori, id_terlapor, id_status,
  judul_laporan, kronologi, nominal_kerugian)
VALUES
 ((SELECT MIN(id_user) FROM users), 3, @terlapor, 1,
  'DEMO UAS - Penipuan Toko Online',
  'Data simulasi: pembeli sudah transfer, tetapi barang tidak dikirim.',
  750000);

SELECT id_laporan, judul_laporan, identitas_terlapor, status_laporan
FROM view_laporan_penipuan
WHERE id_laporan = LAST_INSERT_ID();
~~~

Catat ID dan URL dummy. Pakai **laporan yang sama** di web dan query berikutnya.

## Adegan 1 • Pengguna publik cek laporan (`index.php`, 0:00–1:00)

**Buka:** `index.php` → **Cek Rekam Jejak** → cari URL dummy. Lalu di **Daftar Laporan Penipuan**, tunjuk baris **DEMO UAS - Penipuan Toko Online**, kerugian Rp750.000, dan status **Menunggu Verifikasi**.

**Bilang:** “Saya mulai sebagai pengguna publik yang mau mengecek URL sebuah toko. Saya menemukan laporan dari pembeli yang sudah transfer Rp750.000, tapi barangnya tidak datang. Statusnya masih Menunggu Verifikasi, jadi laporan ini belum terverifikasi. Daftar publik membaca `view_laporan_penipuan`. Kalau saya ingin mengirim laporan baru, saya buka formulir `report.php`, bukan halaman pengecekan ini.”

## Adegan 2 • Petugas cek kelayakan (`admin.php`, 1:00–2:20)

**Transisi:** “Sekarang saya pindah dari halaman publik ke Panel Verifikasi, dari sudut pandang petugas. Saya buka laporan yang sama untuk mengecek kelayakannya.”

**Buka:** `admin.php` → cocokkan **ID & Judul** dengan laporan demo → tunjuk **Kelayakan: Tidak Layak (Belum Ada Bukti)**. Di terminal MySQL yang sama, jalankan percobaan verifikasi supaya terlihat bahwa aturan juga berlaku di database:

~~~sql
USE scamshield;
SET @id = (SELECT MAX(id_laporan) FROM laporan
            WHERE judul_laporan = 'DEMO UAS - Penipuan Toko Online');

SELECT fn_cek_kelayakan_verifikasi(@id) AS kelayakan;
CALL sp_verifikasi_atomik(@id, 3);

SELECT v.status_laporan,
       (SELECT COUNT(*) FROM log_verifikasi g
        WHERE g.id_laporan = @id) AS jumlah_log
FROM view_laporan_penipuan v WHERE v.id_laporan = @id;
~~~

**Hasil yang diharapkan:** prosedur mengembalikan **GAGAL**. Status tetap **Menunggu Verifikasi**, log **0**.

**Bilang:** “Saya belum menerima bukti yang bisa diperiksa. Walaupun saya mencoba mengubah status lewat SQL, trigger menolak perubahan itu. Prosedur menjalankan ROLLBACK, jadi status tetap dan tidak ada log verifikasi baru.”

## Adegan 3 • Petugas verifikasi ulang, publik melihat hasil (2:20–3:55)

**Buka:** terminal MySQL yang sama. Blok berikut mensimulasikan masuknya bukti lewat metadata lampiran, lalu memverifikasi laporan. Ini **bukan** upload file fisik.

~~~sql
USE scamshield;
SET @id = (SELECT MAX(id_laporan) FROM laporan
            WHERE judul_laporan = 'DEMO UAS - Penipuan Toko Online');

INSERT INTO bukti_laporan (id_laporan, nama_file, lokasi_file)
VALUES (@id, 'demo_bukti.txt', 'uploads/demo_bukti.txt');

SELECT fn_cek_kelayakan_verifikasi(@id) AS sebelum_verifikasi;
CALL sp_verifikasi_atomik(@id, 3);

SELECT judul_laporan, status_laporan, tingkat_risiko
FROM view_laporan_penipuan WHERE id_laporan = @id;

SELECT id_laporan, status_lama, status_baru, waktu
FROM log_verifikasi WHERE id_laporan = @id ORDER BY id_log DESC;
~~~

**Tunjukkan:** satu log perubahan status **1 → 3** dari hasil SQL. Refresh `admin.php` untuk melihat **Status Saat Ini** dan **Kelayakan** yang baru. Lalu kembali ke `index.php`, refresh, dan tunjuk kolom **Status** pada baris yang sama.

**Bilang:** “Sekarang bukti sudah tercatat. Saya memverifikasi ulang sebagai petugas. Prosedur mengunci baris laporan dengan `FOR UPDATE` dan menyimpan status, risiko, serta log dalam satu transaksi. Sekarang saya kembali ke halaman publik. Untuk laporan yang sama, statusnya sudah berubah menjadi Terverifikasi.”

### Yang berubah setelah refresh

| Halaman dan kolom | Sebelum verifikasi berhasil | Sesudah verifikasi berhasil |
|---|---|---|
| Dashboard publik → **Daftar Laporan Penipuan** → **Status** | Menunggu Verifikasi | **Terverifikasi** |
| Panel admin → **Status Saat Ini** | Menunggu Verifikasi | **Terverifikasi** |
| Panel admin → **Kelayakan (Function)** | Tidak Layak (Belum Ada Bukti) | **Sudah Selesai Diproses** |
| Tab SQL → **log_verifikasi** | 0 log | **1 log**, status 1 → 3 |

Fokuskan kursor ke **Status** pada baris laporan yang sama. Judul, URL, dan kerugian **Rp750.000** tetap. Untuk satu laporan dummy Rp750.000, **Risiko tetap Sedang**: fungsi risiko menghitung kedua status tersebut dan hanya mengecualikan laporan Ditolak. Kalau ingin menunjukkan **Siap Diverifikasi**, refresh panel setelah menambahkan bukti tetapi **sebelum** menjalankan `CALL`; blok di atas menjalankan dua aksi itu sekaligus.

**Kalimat tunjuk layar:** “Ini masih baris laporan yang sama. Sebelum ada bukti, statusnya Menunggu Verifikasi. Setelah bukti masuk dan transaksi berhasil, statusnya Terverifikasi. Kerugiannya tidak berubah; yang berubah adalah hasil pemeriksaannya.”

## Adegan 4 • Pengelolaan hak akses dan jadwal di database (3:55–5:00)

**Transisi:** “Tadi kita lihat apa yang bisa dilihat publik dan apa yang diperiksa petugas. Sekarang saya tunjukkan pengaturan admin di level database.”

**Tujuan admin:** publik boleh membaca, izin verifier dibatasi, dan pekerjaan rutin dijadwalkan. Jalankan query ini dari terminal MySQL yang sama, atau siapkan hasilnya sebagai cadangan sebelum tampil.

~~~sql
USE scamshield;

SELECT GRANTEE, TABLE_NAME, PRIVILEGE_TYPE
FROM information_schema.TABLE_PRIVILEGES
WHERE TABLE_SCHEMA = 'scamshield'
ORDER BY GRANTEE, TABLE_NAME, PRIVILEGE_TYPE;

SELECT EVENT_NAME, STATUS, LAST_EXECUTED
FROM information_schema.EVENTS
WHERE EVENT_SCHEMA = 'scamshield'
ORDER BY EVENT_NAME;
~~~

**Bilang:** “Admin juga mengatur siapa yang boleh baca atau mengubah data lewat GRANT dan REVOKE. Untuk pekerjaan rutin, Event Scheduler menjadwalkan rekap, pencatatan arsip, dan hitung ulang risiko. Ini pengaturan di database, jadi buktinya saya tunjukkan di terminal MySQL, bukan di dashboard publik.”

**Penutup:** “Jadi, satu laporan bisa dilacak dari status awal, pengecekan bukti, sampai hasil verifikasi dan catatan perubahannya.”

**Catatan:** Kalau tombol **Proses** belum diuji berhasil, jangan dipakai. Pada revisi repo yang diperiksa, tombol web memanggil nama prosedur yang berbeda. Jalankan verifikasi dari terminal MySQL dan refresh web. Query ditinjau terhadap repo; tes dulu di XAMPP lokal.

