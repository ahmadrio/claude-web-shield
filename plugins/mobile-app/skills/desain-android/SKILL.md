---
name: desain-android
description: Gaya tampilan dan susunan layar aplikasi Android (Jetpack Compose, juga Flutter dan React Native) - Material 3 Expressive, navigasi, letak tombol, warna dinamis, mode gelap, layar penuh sampai tepi, gestur kembali, serta layar lipat dan tablet. Gunakan saat merancang layar baru, mendesain ulang, atau membuat mockup aplikasi Android, atau saat user menyebut "desain aplikasi Android", "Material 3", "Material You", "Jetpack Compose", atau "tampilan Android terbaru". Untuk menilai desain yang sudah jadi, pakai audit-desain-mobile.
argument-hint: "[layar-atau-folder-proyek]"
---

# Desain Android: Material 3 Expressive

Skill ini menentukan **seperti apa layarnya** di Android. Pembagian tugasnya:

| Perlu | Baca |
| :- | :- |
| Komponen, pengganti komponen lama, ukuran, dan kerangka tema | [references/komponen-material3.md](references/komponen-material3.md), **wajib dibaca sebelum menulis kode** |
| Sambutan, izin, dan tour | [sambutan-izin-tour.md](../../references/sambutan-izin-tour.md) |
| Flutter atau React Native | [lintas-platform.md](../../references/lintas-platform.md) |
| Menilai desain yang sudah jadi | `mobile-app:audit-desain-mobile` |
| Keamanan | `web-shield:secure-mobile` |

Jangan meniru iPhone di Android. Liquid Glass, tab bar mengambang, dan tombol kembali bergaya iOS terasa asing bagi pengguna Android.

## Dasar proyek

| Bagian | Standar |
| :- | :- |
| `targetSdk` | 36 ke atas. Sejak 31 Agustus 2026 Google Play menolak aplikasi baru dan update di bawahnya |
| `minSdk` | Ikuti proyeknya. Proyek baru: 26, karena ikon adaptif dimulai di sana |
| Pustaka UI | `androidx.compose.material3` lewat BOM. Jangan mencampurnya dengan Material 2 (`androidx.compose.material`) |
| Layar XML lama | Dirawat seperti adanya. Layar baru memakai Compose |

Menaikkan `minSdk` pada aplikasi yang sudah dirilis memutus update untuk sebagian pengguna, jadi tanya dulu.

## Tentukan dulu isinya

Tulis satu kalimat untuk tiap layar: "Orang membuka layar ini untuk …". Dari kalimat itu, pilih satu aksi utama. Yang lain menjadi aksi biasa, masuk menu titik tiga, atau pindah ke Pengaturan.

## Susunan layar

```
┌──────────────────────────┐
│ status bar               │  isi tetap menggulir di belakangnya
│ Judul layar        ⌕  ⋮  │  app bar: judul + 1–2 aksi
├──────────────────────────┤
│ Rp1.250.000              │  ringkasan: satu angka terpenting
│ tagihan bulan ini        │
│ ┌──────────────────────┐ │
│ │ Nama item      12 rb │ │  isi: margin 16 dp, kartu satu lapis
│ │ Nama item       8 rb │ │
│ └──────────────────────┘ │
│                  ( + )   │  FAB: satu aksi terpenting
├──────────────────────────┤
│  ⌂ Beranda  ▤ Riwayat  ☺ │  navigasi: 3–5 tujuan, label selalu ada
└──────────────────────────┘
```

- **App bar:** judul dan satu atau dua aksi. Saat digulir, warnanya yang berubah, bukan bayangannya.
- **Aksi utama:** FAB atau satu tombol `Button` penuh. Jangan keduanya untuk aksi yang sama.
- **Banyak aksi di satu halaman:** pakai toolbar. Jangan menampilkannya bersama navigation bar.
- **Jangkauan jempol:** aksi yang sering dipakai ada di tengah ke bawah.

## Navigasi

| Jumlah tujuan utama | Ponsel (< 600 dp) | 600–1199 dp | 1200 dp ke atas |
| :- | :- | :- | :- |
| 2 | Tab di bawah app bar | Tab | Tab |
| 3–5 | Navigation bar | Rail ringkas | Rail lebar |
| 6–7 | Rail modal dari tombol menu | Rail ringkas | Rail lebar |
| 8 ke atas | Terlalu banyak. Masukkan sebagian ke tujuan lain | | |

`NavigationSuiteScaffold` mengganti bar menjadi rail dengan sendirinya. Drawer samping tidak disarankan lagi.

## Yang wajib di Android sekarang

- **Layar penuh sampai tepi.** Panggil `enableEdgeToEdge()`, lalu beri jarak isi lewat `innerPadding` dari `Scaffold`. Mulai `targetSdk` 36 ini tidak bisa dimatikan di Android 16.
- **Papan ketik.** Beri `imePadding()` di layar yang berisi isian, supaya kolom dan tombol simpan tidak tertutup.
- **Gestur kembali.** Pakai `BackHandler` atau navigasi bawaan. `onBackPressed()` tidak dipanggil lagi mulai `targetSdk` 36. Animasi intip saat menggeser harus tetap berjalan.
- **Semua ukuran jendela.** Kunci orientasi dan ukuran diabaikan di layar 600 dp ke atas. Mulai `targetSdk` 37 pengecualiannya juga dihapus. Ukur **jendelanya**, bukan perangkatnya.
- **Layar lipat.** Jangan menaruh tombol atau informasi penting di lipatan.

## Warna, huruf, bentuk, dan gerak

- **Warna lewat peran, bukan kode hex.** Pakai `MaterialTheme.colorScheme` dengan pasangannya: `primary` dengan `onPrimary`, `surface` dengan `onSurface`. Kode warna hanya ada di berkas tema.
- **Warna dinamis** dari wallpaper (Android 12 ke atas) untuk aplikasi pribadi dan utilitas. Aplikasi dengan warna merek yang kuat memakai skema sendiri. Keduanya wajib punya versi gelap.
- **Kedalaman dari warna permukaan** (`surfaceContainerLow` sampai `surfaceContainerHighest`), bukan bayangan. Bayangan hanya untuk elemen di atas gambar atau isi yang ramai.
- **Huruf dari skala** `MaterialTheme.typography` dengan satuan `sp`. Isi utama 16 sp, paling kecil 11 sp.
- **Sudut dari tema:** kartu 12 dp, dialog 28 dp, tombol bulat penuh.
- **Gerak dari `MaterialTheme.motionScheme`.** Bergerak dan berubah ukuran memakai *spatial*, warna dan transparansi memakai *effects*. Kalau pengguna mematikan animasi, aplikasinya tetap jelas.

Aplikasi pemerintah, keuangan, dan alat kerja memakai skema gerak `standard` yang lebih tenang.

## Umpan balik

| Keadaan | Tampilan |
| :- | :- |
| Berhasil atau bisa dibatalkan | Snackbar, dengan tombol Urungkan kalau datanya berubah |
| Menunggu di bawah 5 detik | `LoadingIndicator` atau indikator melingkar |
| Menunggu lebih lama | Indikator dengan persen atau langkah, dan tombol Batal kalau aman |
| Kosong | Apa isinya nanti, dan satu tombol untuk memulai |
| Gagal | Penyebab, jalan keluar, dan nomor error (`kode-error:katalog-error`) |
| Menghapus permanen | Dialog dengan nama aksinya: "Hapus 3 Foto", bukan "Ya" |

## Sebelum selesai

- [ ] `bash "${CLAUDE_PLUGIN_ROOT}/skills/audit-desain-mobile/scripts/cek-desain.sh" <folder-proyek>` tanpa `GAGAL`.
- [ ] Setiap yang bisa diketuk berukuran 48×48 dp, dan ikon tanpa teks punya `contentDescription`.
- [ ] Kontras teks 4,5:1, teks besar dan batas kontrol 3:1, di mode terang dan gelap.
- [ ] Ukuran huruf sistem 200%: teks tidak terpotong dan tombol masih terjangkau.
- [ ] Dicoba di ponsel kecil, tegak dan mendatar, serta di emulator lipat atau tablet.
- [ ] Ikon adaptif punya lapisan satu warna (`monochrome`) untuk ikon bertema.
- [ ] Screenshot terang dan gelap ditunjukkan ke user sebelum commit (`review-dulu:minta-review`).

Sebagian aturan diringkas dari [material-3-skill](https://github.com/hamen/material-3-skill) (MIT, © 2026 CWTI Ltd), lalu dicocokkan dengan [catatan rilis Compose Material 3](https://developer.android.com/jetpack/androidx/releases/compose-material3), [perubahan Android 16](https://developer.android.com/about/versions/16/behavior-changes-16), [perubahan ukuran layar Android 17](https://developer.android.com/blog/posts/prepare-your-app-for-the-resizability-and-orientation-changes-in-android-17), dan [syarat Google Play](https://developer.android.com/google/play/requirements/target-sdk).
