---
name: katalog-error
description: Standar nomor dan deskripsi error untuk semua aplikasi dan website, supaya error yang muncul mudah dikenali. Gunakan setiap kali membuat proyek baru, menambah fitur yang bisa gagal, menulis error handling, exception, validasi, toast/dialog error, respons error API, atau halaman 404/500; dan saat user meminta "kode error", "nomor error", "dokumentasi error", "daftar error", "arti error KOS-2003", atau melaporkan error yang muncul di aplikasi.
argument-hint: "[init | tambah | cek | cari <kode>]"
---

# Katalog error

Setiap error yang bisa dilihat pengguna punya **nomor tetap** dan **penjelasan tertulis**. Pengguna cukup menyebut "KOS-2003", dan penyebabnya langsung bisa dicari.

```bash
K="${CLAUDE_PLUGIN_ROOT}/skills/katalog-error/scripts/kode_error.py"
python3 "$K" --root . init --awalan KOS --nama "Kost Malang" --preset web   # web | macos | mobile
```

## Format

`KOS-2003` = awalan aplikasi (2–6 huruf besar) + 4 angka.

| Angka pertama | Jenis |
| :- | :- |
| 1 | Input pengguna |
| 2 | Login dan izin |
| 3 | Data tidak ada atau bentrok |
| 4 | Layanan luar dan koneksi |
| 5 | Server |
| 6 | Perangkat, izin sistem, dan file |
| 7 | Pembaruan aplikasi |
| 9 | Tak terduga (`9000`) |

## Alur

1. **Proyek belum punya `errors.json`:** jalankan `init`, lalu daftarkan konstanta sesuai stack:
   `buat ts src/lib/kode-error.ts` · `buat php app/Enums/KodeError.php` · `buat go internal/galat/kode.go` · `buat swift Sources/<App>/KodeError.swift`
2. **Menambah error:** jangan menulis nomor sendiri. Nomor dipilih skrip:
   ```bash
   python3 "$K" --root . tambah KAMAR_PENUH --jenis 3 --http 409 \
     --pesan "Kamar ini baru saja terisi." --penyebab "Dua penyewa memesan bersamaan; pemesanan kedua ditolak lock." \
     --solusi "Pilih kamar lain atau tanggal lain."
   ```
3. **Pakai konstantanya** di kode, jangan mengetik nomor atau pesan ulang. Pola per stack: [references/pola-stack.md](references/pola-stack.md).
4. **Sebelum menyebut pekerjaan selesai:** `python3 "$K" --root . cek`. Supaya ikut diperiksa `run-checks.sh`, salin skripnya ke `scripts/kode_error.py` di proyek.
5. **User menyebut sebuah kode:** `cari KOS-2003`, lalu cari kode itu di log dan di kode sumber.

`errors.json` adalah satu-satunya sumber. `docs/KODE-ERROR.md` dan berkas konstanta dibuat darinya; jangan diedit langsung. Tautkan `docs/KODE-ERROR.md` dari README proyek.

## Aturan

- **Nomor tidak pernah berubah arti dan tidak dipakai ulang.** Error yang dihapus dipindah dengan `pensiunkan`, supaya laporan dan log lama tetap bisa dibaca.
- **Beri nomor untuk masalah yang butuh tindakan berbeda**, bukan untuk setiap exception. Dua error dengan solusi yang sama cukup satu kode.
- **Error yang tidak dikenali** ditampilkan sebagai `9000` + ID kejadian. ID yang sama ditulis di log bersama detail aslinya. Kalau sebuah penyebab sering muncul di balik 9000, beri kode sendiri.
- **Yang tampil ke pengguna:** pesan, cara mengatasi, dan kode yang bisa disalin. Contoh: "Sesi Anda sudah berakhir. Masuk lagi untuk melanjutkan. (KOS-2002)".
- **Error validasi form** tetap tampil di samping isiannya. Kode 1001 dipakai di respons API dan log, bukan ditempel di setiap isian.
- Pesan mengikuti `bahasa-id:bahasa-jelas`: tidak menyalahkan pengguna, tanpa istilah teknis.

## Keamanan

- Stack trace, query SQL, path server, isi exception, dan nama tabel hanya masuk log, tidak pernah ke respons atau layar.
- Login, lupa password, dan OTP memakai satu kode untuk semua penyebab gagal. Kode yang berbeda untuk "email tidak ada" dan "password salah" membocorkan email yang terdaftar.
- Data milik orang lain dijawab `3001` (tidak ditemukan), bukan `2003` (tidak berhak), supaya keberadaannya tidak bocor.
- Kolom `penyebab` masuk dokumentasi. Jangan menulis secret, IP server, atau celah yang belum ditutup di situ, apalagi kalau repo-nya publik.

## Proyek yang sudah berjalan

Jangan mengubah semua error sekaligus. Pasang katalog, tangani `9000` di penangkap error global, lalu beri kode pada error yang disentuh atau yang paling sering dilaporkan. Status HTTP dan bentuk respons yang sudah dipakai client lama jangan diubah; cukup tambahkan field `kode` (ikuti `web-shield:safe-fix`).
