<?php
require_once 'config/database.php';
include 'includes/header.php';

$kategoriList = $pdo->query("SELECT id_kategori, nama_kategori FROM kategori_penipuan")->fetchAll();
$terlaporList = $pdo->query("SELECT id_terlapor, jenis_identitas, nilai_identitas FROM terlapor")->fetchAll();
$pelaporList  = $pdo->query("SELECT id_user, nama_lengkap FROM users WHERE role = 'Pelapor'")->fetchAll();
?>

<section class="max-w-2xl mx-auto bg-white p-6 rounded-xl shadow-sm border border-stone-200">
    <h1 class="text-xl font-bold mb-1">Buat Laporan Penipuan Digital</h1>
    <p class="text-sm text-stone-500 mb-6">
        Data dikirim menggunakan <code>CALL sp_tambah_laporan()</code> dan divalidasi otomatis oleh <code>trg_before_insert_laporan</code>.
    </p>

    <form action="actions/submit_report.php" method="POST" enctype="multipart/form-data" class="space-y-4 text-sm">
        <div>
            <label class="block font-medium mb-1">Akun Pelapor (Simulasi Role Pelapor)</label>
            <select name="id_user" required class="w-full border border-stone-300 rounded-lg px-3 py-2">
                <?php foreach ($pelaporList as $u): ?>
                    <option value="<?= $u['id_user'] ?>"><?= htmlspecialchars($u['nama_lengkap']) ?></option>
                <?php endforeach; ?>
            </select>
        </div>

        <div class="grid grid-cols-1 md:grid-cols-2 gap-4">
            <div>
                <label class="block font-medium mb-1">Kategori Penipuan</label>
                <select name="id_kategori" required class="w-full border border-stone-300 rounded-lg px-3 py-2">
                    <?php foreach ($kategoriList as $k): ?>
                        <option value="<?= $k['id_kategori'] ?>"><?= htmlspecialchars($k['nama_kategori']) ?></option>
                    <?php endforeach; ?>
                </select>
            </div>
            <div>
                <label class="block font-medium mb-1">Identitas Terlapor</label>
                <select name="id_terlapor" required class="w-full border border-stone-300 rounded-lg px-3 py-2">
                    <?php foreach ($terlaporList as $t): ?>
                        <option value="<?= $t['id_terlapor'] ?>">
                            <?= htmlspecialchars($t['jenis_identitas'] . ' - ' . $t['nilai_identitas']) ?>
                        </option>
                    <?php endforeach; ?>
                </select>
            </div>
        </div>

        <div>
            <label class="block font-medium mb-1">Judul Laporan</label>
            <input type="text" name="judul_laporan" required placeholder="Contoh: Penipuan Phishing Mengatasnamakan Bank"
                   class="w-full border border-stone-300 rounded-lg px-3 py-2">
        </div>

        <div>
            <label class="block font-medium mb-1">Nominal Kerugian (Rp)</label>
            <input type="number" step="0.01" name="nominal_kerugian" required value="0"
                   class="w-full border border-stone-300 rounded-lg px-3 py-2">
            <span class="text-xs text-stone-400">*Coba isi angka negatif (misal -50000) saat demo untuk menguji blokir <code>SIGNAL SQLSTATE '45000'</code> dari Trigger.</span>
        </div>

        <div>
            <label class="block font-medium mb-1">Kronologi Kejadian</label>
            <textarea name="kronologi" rows="4" required placeholder="Ceritakan kronologi penipuan secara rinci..."
                      class="w-full border border-stone-300 rounded-lg px-3 py-2"></textarea>
        </div>

        <div>
            <label class="block font-medium mb-1">Unggah Bukti Pendukung (Opsional)</label>
            <input type="file" name="bukti_file" accept=".jpg,.jpeg,.png,.pdf,.mp3"
                   class="w-full border border-stone-300 rounded-lg px-3 py-2 bg-stone-50">
        </div>

        <div class="pt-2 flex justify-end gap-3">
            <a href="index.php" class="px-4 py-2 rounded-lg border border-stone-300 hover:bg-stone-100">Batal</a>
            <button type="submit" class="bg-emerald-600 hover:bg-emerald-500 text-white px-6 py-2 rounded-lg font-medium">
                Kirim Laporan
            </button>
        </div>
    </form>
</section>

<?php include 'includes/footer.php'; ?>