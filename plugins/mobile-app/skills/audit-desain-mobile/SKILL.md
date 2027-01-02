---
name: audit-desain-mobile
description: Audit desain aplikasi Android dan iPhone yang sudah dikerjakan untuk menemukan kekurangannya - skor 10 bagian (hierarki, navigasi, tata letak, ukuran layar, warna, huruf, komponen, aksesibilitas, umpan balik, kondisi layar), tingkat keparahan, bukti berkas atau screenshot, dan urutan perbaikan. Hanya menilai, tidak mengubah kode. Gunakan saat user meminta "audit desain", "nilai desain aplikasi ini", "apa yang kurang dari tampilannya", "cek UI/UX mobile", "review desain Android/iPhone", "sudah sesuai Material 3 atau HIG belum", atau sebelum aplikasi mobile dirilis. Menerima folder proyek, screenshot, atau keduanya.
argument-hint: "[folder-proyek | screenshot] [android|iphone]"
---

# Audit desain mobile

Hasilnya menjawab tiga pertanyaan: **seberapa baik desainnya, apa yang kurang, dan mana yang dibenahi dulu.** Audit ini hanya menilai. Kode baru diubah setelah user memilih temuan yang mau dikerjakan.

Aturan yang dipakai sebagai ukuran:

- Tata letak dan alur: `mobile-app:tata-letak-mobile`
- Android: `mobile-app:desain-android` dan `references/komponen-material3.md`
- iPhone: `mobile-app:desain-iphone` dan `references/liquid-glass-ios.md`
- Sambutan, izin, dan tour: [sambutan-izin-tour.md](../../references/sambutan-izin-tour.md)

Baca hanya yang cocok dengan platform dan bahannya.

## 1. Kenali bahannya

Catat platform, kerangka kerja, tugas utama aplikasi, dan penggunanya. Kalau tugas utamanya tidak jelas dari kode, README, atau ucapan user, tanyakan sekali.

| Bahan | Yang bisa dinilai | Yang tidak bisa |
| :- | :- | :- |
| Kode saja | Warna, huruf, komponen, aksesibilitas, syarat platform | Keseimbangan dan kesan layar yang sebenarnya |
| Screenshot saja | Hierarki, tata letak, teks, kesan | Ukuran ketuk, pembaca layar, mode lain yang tidak difoto |
| Keduanya | Semua, kecuali yang butuh perangkat asli | |

Yang tidak bisa dinilai ditulis di bagian "Belum diperiksa", bukan ditebak.

## 2. Periksa kodenya

```bash
bash "${CLAUDE_SKILL_DIR}/scripts/cek-desain.sh" <folder-proyek>
```

- `GAGAL` hampir pasti kekurangan. Tetap buka barisnya sebelum dilaporkan.
- `PERIKSA` adalah kandidat. Baca kodenya, lalu putuskan. Jangan menyalin semuanya ke laporan.
- Skrip tidak menilai kualitas tampilan. Lulus skrip belum berarti desainnya bagus.

## 3. Lihat layarnya

Jalankan di emulator atau simulator. Foto layar utama dan tiga sampai lima layar yang paling sering dipakai, dalam keadaan berikut:

| Keadaan | Android | iPhone |
| :- | :- | :- |
| Gelap | `adb shell cmd uimode night yes` | `xcrun simctl ui booted appearance dark` |
| Teks terbesar | `adb shell settings put system font_scale 2.0` | `xcrun simctl ui booted content_size accessibility-extra-extra-extra-large` |
| Foto | `adb exec-out screencap -p > layar.png` | `xcrun simctl io booted screenshot layar.png` |
| Kembalikan | `… night no` dan `… font_scale 1.0` | `… appearance light` dan `… content_size large` |

Tambahkan ponsel kecil, posisi mendatar, layar lipat, serta kondisi kosong, memuat, dan gagal. Pakai data contoh. Setelah selesai, kembalikan pengaturannya dan matikan emulator (`dev-cleanup:matikan-uji`).

Kalau aplikasinya tidak bisa dijalankan, minta screenshot ke user dan lanjutkan dari kodenya.

Jalankan juga **uji lima detik**: lihat layar utama sekilas, lalu jawab ini aplikasi apa, apa yang bisa dilakukan, dan tombol mana yang ditekan dulu. Kalau jawabannya tidak jelas, itu temuan hierarki.

## 4. Nilai 10 bagian

Tiap bagian 0–10. Rincian pertanyaannya ada di [references/rubrik.md](references/rubrik.md).

| # | Bagian | Pertanyaan utama |
| -: | :- | :- |
| 1 | Tujuan dan hierarki | Apakah langsung jelas ini layar apa dan apa aksi utamanya? |
| 2 | Navigasi | Apakah orang tahu sedang di mana, dan bisa pindah atau kembali dengan mudah? |
| 3 | Tata letak dan jangkauan | Apakah bisa dipakai satu tangan, rapi, dan tidak tertutup bar atau papan ketik? |
| 4 | Ukuran layar | Apakah tetap baik di ponsel kecil, mendatar, lipat, dan tablet? |
| 5 | Warna dan mode gelap | Apakah kontrasnya cukup dan kedua mode sama-sama benar? |
| 6 | Huruf | Apakah mudah dibaca dan ikut membesar? |
| 7 | Komponen dan gaya platform | Apakah terasa seperti aplikasi Android atau iPhone masa kini? |
| 8 | Aksesibilitas | Apakah bisa dipakai dengan pembaca layar dan jari yang kurang presisi? |
| 9 | Gerak dan umpan balik | Apakah setiap aksi ada tandanya? |
| 10 | Kondisi layar, teks, dan izin | Apakah layar kosong, gagal, dan permintaan izin menuntun orang? |

**Arti nilainya:** 9–10 sudah kuat · 7–8 ada perbaikan kecil · 4–6 mengganggu · 0–3 menghambat.

- Ada temuan **Kritis** di satu bagian: nilainya paling tinggi 3. Ada temuan **Tinggi**: paling tinggi 6.
- Bagian yang tidak bisa dinilai ditulis "–" dan tidak ikut dihitung.
- Nilai total = jumlah nilai ÷ jumlah bagian yang dinilai × 10.

## 5. Beri tingkat keparahan

| Tingkat | Artinya | Contoh |
| :- | :- | :- |
| **Kritis** | Tugas utama tidak bisa selesai, atau ditolak toko aplikasi | Tombol simpan tertutup papan ketik, teks tak terbaca di mode gelap, `targetSdk` di bawah syarat |
| **Tinggi** | Bisa selesai, tetapi banyak orang tersendat | Menu utama tersembunyi, tombol ikon tanpa nama, teks terpotong saat diperbesar |
| **Sedang** | Mengganggu atau terasa asing | Komponen lama, jarak tidak konsisten, dialog "Ya/Tidak" |
| **Rendah** | Penghalusan | Ikon belum punya versi bertema |

Setiap temuan butuh **bukti**: `berkas:baris`, atau nama screenshot dan letaknya. Kontras dihitung dari nilai warnanya, dan kalau hanya dari gambar ditulis "perkiraan". Selera pribadi bukan temuan. Kalau bukan dari aturan, sebut sebagai pendapat.

## 6. Laporan

```markdown
# Audit desain: <nama aplikasi> (<platform>)

**Nilai <total>/100.** <Satu kalimat: kesan utama dan kekurangan terbesarnya.>

| Bagian | Nilai | Catatan |
| :- | -: | :- |

## Yang kurang
| # | Tingkat | Layar | Masalah dan dampaknya | Perbaikan | Bukti |
| -: | :- | :- | :- | :- | :- |

## Benahi dulu
1. <paling besar dampaknya, dengan perkiraan besar pekerjaannya: kecil, sedang, besar>
2. …
3. …

## Yang sudah bagus
- <pola yang harus dipertahankan, sebutkan tepatnya>

## Belum diperiksa
- <keadaan atau perangkat yang tidak dicoba, dan alasannya>
```

- Urutkan dari yang paling parah. Gabungkan masalah yang sama di banyak layar menjadi satu temuan.
- Paling banyak 15 temuan. Sisanya diringkas satu baris.
- "Sebelum dan sesudah" lebih mudah dipahami daripada teori. Untuk tiga temuan teratas, tunjukkan screenshot bertanda atau gambar susunan yang disarankan.
- Simpan ke berkas hanya kalau user memintanya.

Tutup dengan satu pertanyaan: temuan mana yang mau dikerjakan. Perbaikan letak dan alur memakai `mobile-app:tata-letak-mobile`, dan tampilannya memakai skill desain platformnya. Setelah dibenahi, jalankan audit lagi dan tunjukkan perubahan nilainya.
