---
name: desain-mac-liquid-glass
description: Gaya tampilan untuk semua aplikasi macOS native (SwiftUI/AppKit) - Liquid Glass macOS 27 yang agak solid, susunan layar baku (toolbar, ringkasan, kelompok, bar aksi), serta aturan warna, sudut, dan keterbacaan. Gunakan saat merancang layar baru, mendesain ulang tampilan, atau membuat mockup aplikasi Mac, atau saat user menyebut "liquid glass", "tampilan modern", "gaya macOS terbaru", atau "samakan desainnya dengan aplikasi saya yang lain".
argument-hint: "[layar-atau-folder-proyek]"
---

# Desain Mac: Liquid Glass agak solid

Skill ini menentukan **seperti apa layarnya**, supaya semua aplikasi Mac terlihat satu keluarga. Pembagian tugasnya:

| Perlu | Baca |
| :- | :- |
| API glass, kesalahan umum, ikon aplikasi, uji aksesibilitas | [liquid-glass.md](../macos-standar/references/liquid-glass.md) di `macos-app:macos-standar`, **wajib dibaca sebelum menulis kode** |
| Menu, tombol, atau alur yang salah tempat | `macos-app:tata-ulang-ui-mac`, dikerjakan lebih dulu |
| Minimum macOS, auto-update, rilis | `macos-app:macos-standar` |

Larangan blur atau glassmorphism di skill desain web (misalnya `anti-slop`) tidak berlaku untuk glass native di aplikasi Mac. Aturan keterbacaannya tetap berlaku.

## Letak glass

- **Pakai glass:** sidebar, toolbar, bar aksi yang mengambang, tombol, dan sheet.
- **Pakai latar biasa:** tabel, daftar, kartu, teks panjang, angka, dan area slider.
- Tombol di dalam bar glass memakai isian polos atau warna aksen, bukan glass lagi.

"Agak solid" berarti memakai varian `.regular` dan tidak pernah `.clear`. Jangan memaksa opasitas sendiri, karena macOS 27 mengikuti slider kepekatan milik pengguna. Kalau teks tetap sulit dibaca, pindahkan teks itu ke latar biasa.

## Ciri macOS 27

- Sidebar menempel penuh ke tepi jendela, tidak mengambang.
- Ikon sidebar berwarna aksen, bukan abu-abu.
- Toolbar menyatu di atas, dengan garis pemisah tipis.
- Sudut jendela mengikuti sistem.

Semuanya datang sendiri dari `NavigationSplitView` dan `.toolbar`. Saat membuat mockup, gambar sesuai ciri ini.

## Susunan layar

```
┌────────────┬──────────────────────────────────────────┐
│ ● ● ●      │ Judul layar          Mode · Pindai · ⋯   │  toolbar
│            ├──────────────────────────────────────────┤
│ Kelompok A │ 31.2 GB  cache bisa dibersihkan          │  ringkasan
│  ▸ Menu    │ ████████████████████░░░░                 │
│    Menu    │ ☑ Aman   dibuat ulang otomatis   26.4 GB │  judul kelompok
│ Kelompok B │ ┌──────────────────────────────────────┐ │
│    Menu    │ │ ☑ Nama item                   9.0 GB │ │  kartu isi
│            │ └──────────────────────────────────────┘ │
│ Disk ▓▓▓░  │ ( 9 item dipilih      [Bersihkan 26.4 GB])│  bar aksi
└────────────┴──────────────────────────────────────────┘
```

1. **Toolbar:** judul layar di kiri, aksi layar di kanan. Yang jarang dipakai masuk menu titik tiga.
2. **Ringkasan:** satu angka terpenting ditulis besar. Tambahkan bar perbandingan hanya kalau membantu.
3. **Isi:** kelompok berjudul. Tiap kelompok satu kartu satu lapis, dengan garis tipis antarbaris. Nama di kiri, angka rata kanan dengan `.monospacedDigit()`.
4. **Bar aksi:** glass berbentuk kapsul di bawah, dipasang dengan `.safeAreaBar(edge: .bottom)`. Kiri berisi status pilihan, kanan satu tombol `.glassProminent` lengkap dengan jumlahnya.

Bagian bawah jendela bisa tertutup saat jendela digeser melewati tepi layar, dan Apple menyarankan tidak menaruh kontrol penting hanya di sana. Jadi aksi di bar bawah **harus** tersedia juga di menu bar dengan pintasan keyboard.

Bar aksi hanya untuk layar yang punya aksi atas item terpilih. Layar baca dan pengaturan tidak memerlukannya. Pengaturan memakai `Form` + `.formStyle(.grouped)`.

## Ukuran, warna, dan huruf

- Pakai `.controlSize` dan jarak bawaan sistem. Kontrol buatan sendiri mengikuti tinggi kontrol sistem di sebelahnya. Untuk tata letak buatan sendiri, ikuti skala di [jarak.md](../tata-ulang-ui-mac/references/jarak.md).
- Sudut di dalam wadah mengikuti wadahnya (`ConcentricRectangle`). Jangan menaruh kotak di dalam kotak.
- Huruf sistem dan warna semantik (`.primary`, `.secondary`, warna aksen), supaya mode terang dan gelap sama-sama benar.
- Warna aksen hanya untuk aksi utama, pilihan, dan ikon sidebar.
- Hijau, oranye, dan merah hanya untuk arti aman, hati-hati, dan bahaya, dan selalu ditemani teks.

## Sebelum selesai

- [ ] Lulus bagian "Uji sebelum selesai" di `liquid-glass.md`.
- [ ] Tidak ada glass di atas glass, dan tabel memakai latar biasa.
- [ ] Hanya satu tombol utama per layar.
- [ ] Teks bahasa Indonesia dan Inggris tidak terpotong di jendela terkecil.
- [ ] Baris terakhir tidak tertutup bar aksi, dan aksinya juga ada di menu bar.
- [ ] Jarak mengikuti skala, tanpa padding ganda.
- [ ] Screenshot terang dan gelap ditunjukkan ke user sebelum commit (`review-dulu:minta-review`).

Prinsip letak glass dan sudut sebagian diringkas dari [Liquid Glass Design Spec](https://github.com/Duoasa/Liquid-Glass-Design-Spec) (MIT, © 2026 Duoasa).
