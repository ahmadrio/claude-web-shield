---
name: safe-fix
description: Terapkan perbaikan keamanan pada aplikasi yang sudah berjalan tanpa merusak fitur, client (web, mobile, integrasi), atau data. Gunakan setiap kali akan mengubah kode/konfigurasi untuk menutup celah hasil audit, temuan security-guidance, /security-review, api-security, atau laporan bug keamanan, dan saat diminta "perbaiki celah", "patch keamanan", "hardening", "fix vulnerability", "amankan tanpa merusak", atau "jangan sampai fitur rusak".
argument-hint: "[baseline|compare] [folder]"
---

# Safe Fix

Perbaikan keamanan yang merusak login, checkout, atau aplikasi mobile sama buruknya dengan celahnya. Tujuan skill ini: celah tertutup, fitur sah tetap jalan, dan kalau ada yang tetap berubah, user tahu sebelum rilis.

## Alur (wajib berurutan)

### 1. Amankan titik kembali
- Cek `git status`. Kalau ada perubahan user yang belum di-commit, jangan dicampur: kerjakan di atasnya tanpa menyentuh file itu, atau tanya dulu. Jangan `git stash`/`reset` perubahan user.
- Satu celah = satu commit kecil dengan pesan jelas (`fix(security): scope order show ke pemilik`), supaya bisa di-`git revert` satu per satu.

### 2. Rekam baseline sebelum mengubah apa pun
```bash
bash "${CLAUDE_SKILL_DIR}/scripts/run-checks.sh" baseline <folder-proyek>
```
Script mendeteksi stack (Laravel/PHP, Node/Next/Vite, Go, Swift/Xcode, Rust/Tauri, Android, Flutter) lalu menjalankan test, typecheck, lint, dan build yang tersedia, dan menyimpan hasilnya. Test yang sudah gagal sebelum perubahan dicatat sebagai "sudah gagal", bukan kesalahan perbaikan ini. Kalau proyek tidak punya test sama sekali, sebutkan itu ke user dan lanjut ke langkah 3 dengan test minimal.

### 3. Pahami pemakai jalur yang akan diubah
Sebelum mengubah endpoint, field, middleware, atau konfigurasi, cari siapa yang memakainya:
- Frontend di repo yang sama (`rg "orders/" resources/js src app`), aplikasi mobile/pihak ketiga (tanyakan kalau tidak terlihat di repo), job/queue, seeder/factory, command artisan, test.
- Untuk penghapusan field dari response: cari setiap pemakaian nama field di frontend sebelum menghapus.

### 4. Tulis test yang membuktikan dua hal
Sebelum (atau bersamaan dengan) perbaikan, tambahkan test yang:
- **Jalur sah tetap jalan**: pemilik bisa membaca/mengubah resource-nya, admin tetap bisa, client resmi tetap diterima.
- **Jalur serangan tertolak**: user lain dapat 403/404, field sensitif dari body diabaikan, input berbahaya ditolak, request ke-N kena 429.

Contoh siap pakai ada di [references/regression-tests.md](references/regression-tests.md).

### 5. Perbaiki seminimal mungkin
- Ubah hanya yang perlu untuk menutup celah. Tidak ada refactor, rename, format ulang, atau upgrade dependency "sekalian".
- Pertahankan kontrak publik: URL, nama field, format response, kode status untuk jalur sah.
- Upgrade dependency keamanan: naikkan ke patch/minor terdekat yang sudah diperbaiki, bukan major terbaru. Baca changelog untuk breaking change.

### 6. Klasifikasikan dampak, pilih cara rilis
Lihat [references/risky-changes.md](references/risky-changes.md) untuk daftar perubahan keamanan yang sering merusak fitur dan cara rilis amannya.

| Kelas | Arti | Tindakan |
| :- | :- | :- |
| **Aman** | Client sah tidak merasakan perbedaan (binding SQL, escape output, scope query ke pemilik yang memang sudah dipakai UI) | Rilis langsung setelah test hijau |
| **Berdampak** | Sebagian client sah bisa terpengaruh (CORS, CSP, rate limit, SameSite, field response dihapus, kedaluwarsa token, route jadi butuh auth) | Rilis bertahap: mode report-only/log dulu, atau toggle lewat env, atau batas longgar lalu diperketat. Sebutkan siapa yang terdampak |
| **Breaking** | Client lama pasti rusak (mobile versi lama, integrasi pihak ketiga) | Jangan diterapkan diam-diam. Jelaskan ke user, tawarkan versi endpoint baru atau masa transisi, tunggu keputusan |

Untuk celah **Kritis** yang sedang dieksploitasi, tutup dulu walau Berdampak, lalu laporkan dampaknya dengan jelas.

### 7. Bandingkan dengan baseline
```bash
bash "${CLAUDE_SKILL_DIR}/scripts/run-checks.sh" compare <folder-proyek>
```
Semua yang lulus di baseline harus tetap lulus. Kalau ada yang baru gagal, perbaiki atau kembalikan perubahan; jangan mengubah/menghapus test lama supaya hijau. Jalankan juga test baru dari langkah 4.

### 8. Laporan singkat ke user
- Celah yang ditutup dan file yang berubah.
- Hasil baseline vs sesudah (lulus/gagal per perintah).
- **Dampak ke pengguna**: "tidak ada" atau siapa yang terpengaruh dan bagaimana.
- Langkah uji manual 2–5 poin untuk alur penting yang tidak tercakup test (login, checkout, upload, aplikasi mobile).
- Cara rollback: `git revert <commit>` atau env toggle yang disiapkan.

## Larangan

- Menyebut perbaikan "aman, tidak berdampak" tanpa menjalankan test/build atau tanpa memeriksa pemakai jalur yang diubah.
- Menghapus, melewati (`skip`), atau melonggarkan test yang gagal agar perbaikan terlihat lulus.
- Menjalankan migrasi yang menghapus/mengubah data production, `git push --force`, atau deploy, kecuali user memintanya.
- Mencampur perbaikan keamanan dengan fitur baru atau refactor dalam satu commit.
