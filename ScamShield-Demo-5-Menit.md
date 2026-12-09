# ScamShield | Skenario Live Demo 5 Menit

**Skenario:** Pembeli sudah transfer Rp750.000, tetapi pesanan tidak dikirim. Laporan dibuat tanpa bukti. Verifikasi pertama gagal; setelah catatan bukti ditambahkan, verifikasi berhasil dan log tercatat. Ikuti **satu ID laporan** dari awal sampai akhir.

## Sebelum maju

1. Gunakan **MariaDB lokal dengan data dummy saja**. Pastikan skema dan data contoh dari `database/scamshield_master.sql` sudah siap. Jangan impor ulang skema ke database yang berisi data tim.
2. Nyalakan MySQL/MariaDB di XAMPP. Jika web belum berjalan dan PHP tersedia di PATH, buka terminal di folder repo dan jalankan `php -S localhost:8000`. Biarkan terminalnya terbuka. Jika sudah memakai Apache XAMPP, gunakan URL proyek yang sudah jalan.
3. Siapkan tiga tab: **Publik** `http://localhost:8000/index.php` → **Admin** `http://localhost:8000/admin.php` → **phpMyAdmin** `http://localhost/phpmyadmin/` (tab **SQL**). Siapkan juga tangkapan layar `ERROR 1213` atau log deadlock asli dari latihan.
4. Jalankan dua blok persiapan di bawah. Catat ID yang keluar, lalu cari judul **DEMO UAS - Penipuan Toko Online** di kedua halaman web. Kalau ada beberapa laporan latihan dengan judul sama, tunjuk **ID terbaru** di admin. Jangan buka formulir pelaporan saat demo; laporan sudah dibuat di tahap ini.

### A. Cek prosedur dan trigger

```sql
USE scamshield;
SHOW PROCEDURE STATUS WHERE Db = 'scamshield' AND Name = 'sp_verifikasi_atomik';
SHOW TRIGGERS WHERE `Trigger` = 'trg_before_update_laporan';
```

Pastikan keduanya ada. Kalau prosedur belum terpasang, jalankan bagian awal `database/milestone4/01_sp_verifikasi_atomik.sql` sampai `DELIMITER ;`, termasuk definisi `log_verifikasi`. Jangan ikut menjalankan contoh `CALL` di bagian bawah file.

### B. Buat satu laporan baru tanpa bukti

```sql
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
     'Simulasi: pembayaran dilakukan, tetapi barang tidak dikirim.', 750000);

SELECT id_laporan, judul_laporan
FROM laporan WHERE id_laporan = LAST_INSERT_ID();
```

Kalau sudah menyelesaikan satu putaran latihan, jalankan ulang **hanya blok B** sebelum demo. Blok live di bawah selalu memilih laporan dummy terbaru dan menetapkan ulang variabelnya, jadi tidak bergantung pada sesi phpMyAdmin sebelumnya.

## Saat live

### 0:00–0:45 | Halaman publik: tunjuk masalah dan laporannya

**Buka:** `index.php` → scroll ke **Daftar Laporan Penipuan** → cari judul demo. Tunjuk **Kategori**, **Rp750.000**, dan **Menunggu Verifikasi**.

**Bilang:** “Seorang pembeli sudah transfer, tapi pesanan tidak dikirim. Ini laporan simulasinya. Laporan dan bukti disimpan terpisah karena satu laporan bisa punya beberapa bukti.”

### 0:45–1:15 | phpMyAdmin: blok 1, tunjuk sumber data web

**Buka:** tab SQL, tempel blok ini dan klik **Go/Kirim**.

```sql
USE scamshield;
SET @id = (SELECT MAX(id_laporan) FROM laporan
           WHERE judul_laporan = 'DEMO UAS - Penipuan Toko Online');
SELECT v.id_laporan, v.status_laporan, v.tingkat_risiko,
       (SELECT COUNT(*) FROM bukti_laporan WHERE id_laporan = @id) AS jumlah_bukti,
       (SELECT COUNT(*) FROM log_verifikasi WHERE id_laporan = @id) AS jumlah_log
FROM view_laporan_penipuan v
WHERE v.id_laporan = @id;
```

**Tunjuk:** ID laporan yang sama, status **Menunggu Verifikasi**, bukti **0**, log **0**.

**Bilang:** “Daftar di web membaca data dari view yang menggabungkan laporan dengan kategori, status, dan data terlapor.”

### 1:15–2:15 | Admin → phpMyAdmin: blok 2, coba tanpa bukti

**Buka:** `admin.php` → **Panel Verifikasi Laporan** → baris ID demo. Tunjuk **Status Saat Ini** dan **Kelayakan: Tidak Layak (Belum Ada Bukti)**. Jangan klik **Proses**; jalankan prosedurnya dari tab SQL.

```sql
USE scamshield;
SET @id = (SELECT MAX(id_laporan) FROM laporan
           WHERE judul_laporan = 'DEMO UAS - Penipuan Toko Online');
SELECT fn_cek_kelayakan_verifikasi(@id) AS kelayakan;
CALL sp_verifikasi_atomik(@id, 3);
SELECT v.id_laporan, v.status_laporan, v.tingkat_risiko,
       (SELECT COUNT(*) FROM bukti_laporan WHERE id_laporan = @id) AS jumlah_bukti,
       (SELECT COUNT(*) FROM log_verifikasi WHERE id_laporan = @id) AS jumlah_log
FROM view_laporan_penipuan v
WHERE v.id_laporan = @id;
```

**Tunjuk:** `GAGAL` (rollback), status tetap **Menunggu Verifikasi**, bukti **0**, log **0**.

**Bilang:** “Tiga adalah ID status Terverifikasi. Trigger menolak perubahan karena belum ada bukti. Setelah rollback, status tetap sama dan log verifikasi tidak bertambah.”

### 2:15–3:40 | phpMyAdmin → admin: blok 3, tambah bukti dan verifikasi

**Buka:** tab SQL, jalankan blok ini sekali. Ini hanya membuat **catatan lampiran dummy di database**, bukan mengunggah file fisik.

```sql
USE scamshield;
SET @id = (SELECT MAX(id_laporan) FROM laporan
           WHERE judul_laporan = 'DEMO UAS - Penipuan Toko Online');
INSERT INTO bukti_laporan (id_laporan, nama_file, lokasi_file)
VALUES (@id, 'demo_bukti.txt', 'uploads/demo_bukti.txt');

SELECT fn_cek_kelayakan_verifikasi(@id) AS kelayakan;
CALL sp_verifikasi_atomik(@id, 3);
SELECT v.id_laporan, v.status_laporan, v.tingkat_risiko,
       (SELECT COUNT(*) FROM bukti_laporan WHERE id_laporan = @id) AS jumlah_bukti,
       (SELECT COUNT(*) FROM log_verifikasi WHERE id_laporan = @id) AS jumlah_log
FROM view_laporan_penipuan v
WHERE v.id_laporan = @id;

SELECT id_laporan, status_lama, status_baru, waktu
FROM log_verifikasi
WHERE id_laporan = @id ORDER BY id_log DESC;
```

**Tunjuk di SQL:** **Siap Diverifikasi** pada hasil cek *sebelum* CALL, lalu **BERHASIL** (commit), log **1**, serta perubahan status **1 → 3**.  
**Tunjuk di web:** refresh `admin.php`, tunjuk **Status Saat Ini: Terverifikasi** pada ID tadi. Kolom Kelayakan dapat berubah menjadi **Sudah Selesai Diproses**.

**Bilang:** “Sekarang bukti sudah tercatat. Prosedur mengunci laporan, memperbarui status dan risiko, lalu menulis log dalam satu transaksi. Setelah refresh, status baru juga muncul di web.”

> Tunjukkan log dari hasil SQL. Tabel Audit Trail di admin membaca `riwayat_status`, sedangkan prosedur demo menulis ke `log_verifikasi`. Di versi repo yang diperiksa, tombol **Proses** juga masih memanggil nama prosedur yang berbeda.

### 3:40–4:40 | Tunjukkan bukti deadlock dari latihan

**Buka:** tangkapan layar atau jalankan query baca ini di phpMyAdmin jika akun punya izin **PROCESS**.

```sql
SHOW ENGINE INNODB STATUS;
```

**Tunjuk:** bagian `LATEST DETECTED DEADLOCK`, jika itu log dari latihan kalian. Query ini tidak membuat deadlock baru. Kalau log tidak ada atau sudah tertimpa, pakai screenshot latihan yang menunjukkan `ERROR 1213`.

**Bilang:** “Sesi A sudah mengunci baris 1, sesi B mengunci baris 2. Begitu keduanya meminta baris yang dipegang sesi lain, terbentuk deadlock. Kalau keduanya mulai dari baris 1 lalu lanjut ke baris 2, salah satunya masih bisa menunggu, tapi tidak terbentuk lingkaran pada skenario ini.”

### 4:40–5:00 | Tutup

“Dari satu laporan tadi, kita lihat bagaimana database menolak verifikasi tanpa bukti dan menyimpan jejak audit begitu verifikasi berhasil.”

**Kalau waktu mepet:** pertahankan blok **2 → 3** dan satu kali refresh admin. Indexing, DCL, dan event scheduler simpan untuk tanya jawab.

---

**Status pengecekan:** Nama tabel, kolom, trigger, dan prosedur dicocokkan dengan [kode ScamShield di commit 1f41359](https://github.com/nabilah-nugroho/scamshield/tree/1f41359992ef515ac87a107f2a0c6c63686c4700). Hasil di atas adalah ekspektasi; lakukan satu putaran latihan di MariaDB lokal sebelum tampil.
