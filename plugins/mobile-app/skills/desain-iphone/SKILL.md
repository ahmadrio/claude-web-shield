---
name: desain-iphone
description: Gaya tampilan dan susunan layar aplikasi iPhone (SwiftUI/UIKit, juga Flutter dan React Native) - Liquid Glass iOS 26 dan 27, tab bar, toolbar, sheet, letak tombol, Dynamic Type, mode gelap, haptic, ikon berlapis, dan iPhone Duo. Gunakan saat merancang layar baru, mendesain ulang, atau membuat mockup aplikasi iPhone, atau saat user menyebut "desain aplikasi iPhone", "desain iOS", "tampilan iOS terbaru", "Human Interface Guidelines", "HIG", atau "iPhone Duo". Untuk menilai desain yang sudah jadi, pakai audit-desain-mobile.
argument-hint: "[layar-atau-folder-proyek]"
---

# Desain iPhone: Liquid Glass agak solid

Skill ini menentukan **seperti apa layarnya** di iPhone, satu keluarga dengan aplikasi Mac (`macos-app:desain-mac-liquid-glass`). Pembagian tugasnya:

| Perlu | Baca |
| :- | :- |
| API glass, kesalahan umum, iPhone Duo, dan ikon | [references/liquid-glass-ios.md](references/liquid-glass-ios.md), **wajib dibaca sebelum menulis kode** |
| Sambutan, izin, dan tour | [sambutan-izin-tour.md](../../references/sambutan-izin-tour.md) |
| Flutter atau React Native | [lintas-platform.md](../../references/lintas-platform.md) |
| Menilai desain yang sudah jadi | `mobile-app:audit-desain-mobile` |
| Keamanan | `web-shield:secure-mobile` |

Larangan blur atau glassmorphism di skill desain web (misalnya `anti-slop`) tidak berlaku untuk glass native. Aturan keterbacaannya tetap berlaku.

## Dasar proyek

| Bagian | Standar |
| :- | :- |
| Minimum iOS | Proyek baru: 26.0. Yang sudah dirilis: tanya dulu sebelum menaikkan |
| SDK | Build dengan Xcode 27. Mulai April 2027 App Store mewajibkan SDK iOS 27 dan minimum iOS 15 |
| `UIDesignRequiresCompatibility` | Dilarang. Kunci ini memakai tampilan lama dan diabaikan di SDK 27 |
| Komponen | `TabView`, `NavigationStack`, `.toolbar`, `.sheet`, `List`, dan `Form` dari sistem. Glass datang sendiri |

## Tentukan dulu isinya

Tulis satu kalimat untuk tiap layar: "Orang membuka layar ini untuk …". Dari kalimat itu, pilih satu aksi utama. Yang lain menjadi aksi biasa, masuk menu Lainnya, atau pindah ke Pengaturan.

## Susunan layar

```
┌──────────────────────────┐
│ 9:41       ▬▬▬      ▮▮▮  │
│ ‹                  ⋯  ✓  │  toolbar: kembali · aksi · satu aksi utama
│ Judul Besar              │  mengecil sendiri saat digulir
│                          │
│ Rp1.250.000              │  ringkasan: satu angka terpenting
│ ┌──────────────────────┐ │
│ │ Nama item      12 rb │ │  isi: latar biasa, tanpa glass
│ │ Nama item       8 rb │ │  geser baris untuk aksi cepat
│ └──────────────────────┘ │
│ ( ⌂  Beranda  ▤  ☺ ) (⌕) │  tab bar mengambang, cari terpisah
└──────────────────────────┘
```

- **Tab bar untuk berpindah, bukan untuk aksi.** Paling banyak lima, label satu kata, ikon terisi. Jangan menyembunyikan atau mematikan tab. Kalau isinya kosong, jelaskan alasannya di dalam.
- **Toolbar untuk aksi.** Hanya yang terpenting, paling banyak tiga kelompok. Satu aksi utama di kanan dengan gaya menonjol. Sisanya masuk menu Lainnya.
- **Judul** kurang dari 15 karakter dan bukan nama aplikasi.
- **Pencarian** yang penting mendapat tab sendiri (`Tab(role: .search)`).
- **Jangkauan jempol:** aksi penting ada di tengah ke bawah. Geser dari tepi untuk kembali harus selalu berfungsi.

## Letak glass

- **Pakai glass:** tab bar, toolbar, sheet, menu, dan satu atau dua tombol yang mengambang.
- **Pakai latar biasa:** daftar, kartu, teks panjang, angka, dan latar halaman.
- "Agak solid" berarti memakai `.regular`. Varian `.clear` hanya untuk kontrol di atas foto atau video, dengan lapisan gelap 35% kalau gambarnya terang.
- Warna hanya untuk latar aksi utama. Jangan mewarnai beberapa tombol sekaligus.
- Jangan memberi latar buatan di belakang toolbar atau tab bar.

## Sheet, dialog, dan peringatan

| Keperluan | Pakai |
| :- | :- |
| Tugas singkat yang terkait layar ini | Sheet. Satu dalam satu waktu |
| Isi bertahap | Sheet setengah layar yang bisa ditarik penuh, dengan gagang |
| Mengisi atau mengedit panjang | Satu layar penuh |
| Pilihan setelah aksi yang disengaja, misalnya membuang draf | `.confirmationDialog` |
| Masalah yang harus diketahui sekarang | `.alert`, jarang dipakai dan tidak muncul saat aplikasi dibuka |

Batal di kiri, Selesai di kanan. Sheet bisa ditutup dengan digeser ke bawah. Kalau ada isian yang belum disimpan, minta konfirmasi dulu. Untuk hal yang mudah dibatalkan, sediakan Urungkan, bukan peringatan.

## Huruf, warna, dan ukuran

- **Gaya teks sistem** (`.largeTitle`, `.headline`, `.body`), supaya ikut membesar. Isi utama 17 pt, paling kecil 11 pt. Jangan memakai huruf tipis untuk teks kecil.
- **Warna semantik** (`.primary`, `.secondary`, `Color(.systemBackground)`, warna aksen), supaya mode gelap dan kontras tinggi ikut benar.
- **Mode terang dan gelap mengikuti sistem.** Jangan menambah sakelar tema sendiri, kecuali user memintanya.
- **Area ketuk 44×44 pt**, paling kecil 28×28 pt. Beri jarak 12 pt di sekitar tombol berbingkai dan 24 pt di sekitar tombol tanpa bingkai.
- **Skala jarak** sama dengan aplikasi Mac: 4, 8, 12, 16, 20, 24. Tepi isi mengikuti margin sistem.
- **Jangan mengunci lebar.** Tata letak mengikuti size class, margin, dan safe area.

## Gerak dan umpan balik

- **Haptic** (`.sensoryFeedback`) menurut artinya: berhasil, peringatan, gagal, pilihan berubah. Jangan dipakai di setiap ketukan, dan harus selalu ditemani tanda di layar.
- **Animasi** singkat dan bisa dipotong. Saat Reduce Motion menyala, ganti dengan pudar.
- **Memuat:** tampilkan kerangka isi segera, dan biarkan orang melakukan hal lain.
- **Kosong:** `ContentUnavailableView` dengan satu tombol untuk memulai.
- **Gagal:** penyebab, jalan keluar, dan nomor error (`kode-error:katalog-error`).

## Sebelum selesai

- [ ] `bash "${CLAUDE_PLUGIN_ROOT}/skills/audit-desain-mobile/scripts/cek-desain.sh" <folder-proyek>` tanpa `GAGAL`.
- [ ] Ukuran teks terbesar: urutan dan isinya tetap utuh, tidak ada tombol yang hilang.
- [ ] Kontras 4,5:1 untuk teks biasa, 3:1 untuk teks 18 pt ke atas atau tebal, di mode terang dan gelap.
- [ ] Reduce Transparency, Increase Contrast, dan Reduce Motion sudah dicoba.
- [ ] VoiceOver membaca semua tombol ikon dengan nama aksinya.
- [ ] iPhone terkecil, iPhone terbesar, dan iPhone Duo (layar luar, layar dalam, setengah terlipat).
- [ ] Screenshot terang dan gelap ditunjukkan ke user sebelum commit (`review-dulu:minta-review`).

Sebagian aturan diringkas dari [apple-design-skill](https://github.com/dickwu/apple-design-skill) (MIT, © 2026 Peilin Wu) dan [Human Interface Guidelines](https://developer.apple.com/design/human-interface-guidelines), terutama [Designing for iOS](https://developer.apple.com/design/human-interface-guidelines/designing-for-ios), [Tab bars](https://developer.apple.com/design/human-interface-guidelines/tab-bars), [Toolbars](https://developer.apple.com/design/human-interface-guidelines/toolbars), dan [Accessibility](https://developer.apple.com/design/human-interface-guidelines/accessibility). Syarat SDK dari [App Store submissions](https://developer.apple.com/app-store/submissions/). Skala jarak adalah ketetapan standar ini, karena Apple tidak menerbitkannya.
