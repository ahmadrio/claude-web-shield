---
name: e2e-ego
description: Uji end-to-end (E2E) aplikasi web memakai ego lite / ego-browser, BUKAN Playwright - menjalankan alur pengguna (login, form, checkout, CRUD) di browser yang sudah terbuka sehingga hemat memori dan CPU. Gunakan saat diminta "e2e", "test e2e", "uji alur", "smoke test", "regression test UI", "QA halaman", "cek fitur masih jalan", saat membuat atau menjalankan file *.e2e.mjs, atau saat user menyebut ego, ego lite, atau ego-browser. Jangan memasang atau menjalankan Playwright kecuali user memintanya.
argument-hint: "[init | run | buat <alur> | jelajah <url>] [--only teks] [--base-url url]"
---

# E2E dengan ego lite

ego lite adalah browser berbasis Chromium untuk manusia dan agen AI. Skenario E2E berjalan sebagai **task space** (tab terpisah) di ego lite yang sudah terbuka, satu per satu, lalu tab ditutup. Tidak ada browser baru yang diluncurkan per test atau per worker seperti Playwright, jadi pemakaian memori dan CPU jauh lebih rendah.

## Aturan

- **Jangan memasang atau mengimpor Playwright/Puppeteer/Cypress**, dan jangan meluncurkan Chrome lain. Semua otomasi lewat `ego-browser`.
- **API ego bukan API Playwright.** Tidak ada `locator()`, `getByRole()`, `expect()` milik Playwright, atau `route()`. Pakai API Page ego (lihat [references/api-skenario.md](references/api-skenario.md)) dan helper `expect` dari harness ini.
- **Uji di lokal atau staging dengan akun khusus testing.** Jangan menjalankan skenario yang mengubah data (checkout, hapus, kirim email/WA) ke production kecuali user memintanya secara eksplisit.
- **ego lite memakai profil browser user.** Sarankan user membuat profil khusus (misalnya "E2E") lalu isi `"profile": "E2E"` di config agar cookie dan login pribadi tidak tersentuh. Jangan pernah menjalankan `Network.clearBrowserCookies`, `Network.clearBrowserCache`, atau `Storage.clearCookies` tanpa `browserContextId`: ketiganya menghapus data seluruh profil dan tidak bisa dikembalikan.
- Kalau muncul CAPTCHA, 2FA, atau login yang butuh manusia: hentikan, beri tahu user. Jangan mencoba menembusnya.

## Persiapan (sekali)

1. Cek `command -v ego-browser` (kalau tidak ada, coba `export PATH="$HOME/.local/bin:$PATH"`).
2. Kalau belum terpasang: `install.sh` claude-web-shield sudah memasang plugin resmi `ego@ego-agent-skills` dan (di macOS) aplikasi ego lite lewat installer resmi citrolabs. Minta user menjalankan ulang `install.sh`, lalu menyelesaikan onboarding di aplikasi ego lite. Manual: `/plugin marketplace add citrolabs/ego-lite`, `/plugin install ego@ego-agent-skills`, lalu ikuti panduan instal skill `ego-browser`. ego lite hanya tersedia untuk **macOS dan Windows**.
3. Sekali per sesi, jalankan `ego-browser skill` dan baca keluarannya: panduan API resmi yang sesuai versi ego lite yang terpasang. Kalau ada perbedaan dengan referensi di skill ini, ikuti keluaran `ego-browser skill`.

## Mode kerja

### `init`: siapkan folder E2E di proyek
```bash
bash "${CLAUDE_SKILL_DIR}/scripts/run-e2e.sh" init .
```
Membuat `e2e/ego/` berisi `config.json`, `.env.e2e.example`, contoh skenario, dan `.gitignore` (agar `.env.e2e` tidak ter-commit). Bantu user mengisi `baseUrl` dan akun uji.

### `buat <alur>`: tulis skenario baru
1. **Jelajahi dulu, jangan menebak selector.** Buka halamannya lewat `ego-browser nodejs` (satu task space, lihat panduan resmi), ambil `page.snapshot()`, catat selector yang stabil: atribut `name`, `id`, `data-testid`, `loc=role:button[name='…']`, atau `text="…"`. Hindari selector rapuh (kelas CSS hasil build, urutan `nth`). Tutup task space dengan `task.finish({ keep: [] })` setelah selesai menjelajah.
2. Tulis `e2e/ego/<nama-alur>.e2e.mjs` dengan format di [references/api-skenario.md](references/api-skenario.md): langkah kecil bernama jelas, setiap langkah diakhiri pengecekan hasil (`expect.url`, `expect.text`, `expect.visible`).
3. Jalankan skenario itu saja (`--only <nama>`), perbaiki sampai lulus, lalu jalankan sekali lagi untuk memastikan hasilnya stabil.
4. Untuk fitur yang menyentuh data milik user, tambahkan satu langkah keamanan: akses data milik akun lain harus ditolak (`expect.status(page, "/api/…/ID-lain", [403, 404])`).

### `run`: jalankan regresi
```bash
bash "${CLAUDE_SKILL_DIR}/scripts/run-e2e.sh" --dir e2e/ego [--only teks] [--base-url url]
```
Skenario berjalan berurutan (bukan paralel) agar ringan. Untuk skenario yang gagal, baca file JSON laporannya dan lihat screenshot di folder laporan, cari penyebabnya di kode aplikasi, lalu laporkan. Perbaiki skenario hanya kalau memang skenarionya yang salah (selector berubah karena desain baru), bukan untuk menyembunyikan bug. Perbaikan kode aplikasi mengikuti `web-shield:safe-fix` kalau terpasang.

### `jelajah <url>`: QA eksploratif tanpa file skenario
Jalankan alur langsung lewat `ego-browser nodejs` sesuai panduan resmi, dalam **satu task space** dan maksimal beberapa tab. Catat setiap alur: langkah, hasil yang diharapkan, hasil sebenarnya, dan screenshot hanya saat ada masalah. Di akhir, tawarkan untuk mengubah alur yang penting menjadi file `*.e2e.mjs` agar bisa diulang.

## Hemat sumber daya

- Satu skenario = satu task space dengan satu tab (`p1`); pindah halaman dengan `goto()` di tab yang sama, jangan membuka tab baru kecuali alurnya memang membuka popup.
- Pakai `snapshot()` atau `expect.text()` untuk memeriksa halaman; screenshot hanya saat gagal (sudah otomatis), atau satu screenshot hasil akhir untuk ditunjukkan ke user (`review-dulu:minta-review`).
- Jangan memakai `waitForTimeout()`; tunggu kondisi yang jelas (`waitForSelector`, `expect.url`).
- Pastikan setiap task space ditutup (`finish`). Harness melakukannya otomatis, termasuk saat skenario gagal.

- Setelah semua skenario selesai, matikan server yang dinyalakan untuk pengujian (`dev-cleanup:matikan-uji`). Aplikasi ego lite sendiri tidak ditutup, karena itu browser user.

## Laporan ke user

```
## Hasil E2E (ego lite) · <baseUrl>
✅ 5 lulus · ❌ 1 gagal · ⏱ 48 detik

| Skenario | Hasil | Langkah gagal | Penyebab |
|---|---|---|---|
| checkout | ❌ | "bayar dengan transfer" | Tombol "Bayar" tidak muncul setelah pilih bank: error 500 dari /api/payments (lihat log Laravel) |

Screenshot: <path>
```

## Batasan yang harus disampaikan jujur

- ego lite belum ada untuk Linux, jadi suite ini tidak bisa jalan di runner CI Linux (GitHub Actions/GitLab umum). Untuk CI, perlu runner macOS/Windows sendiri atau alat lain.
- ego lite sendiri tetap browser Chromium. Penghematannya datang dari memakai browser yang sudah terbuka dan menjalankan skenario berurutan dalam tab, bukan dari mesin browser yang lebih kecil.
