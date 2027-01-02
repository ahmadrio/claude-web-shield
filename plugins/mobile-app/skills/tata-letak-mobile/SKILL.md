---
name: tata-letak-mobile
description: Tata letak dan alur aplikasi Android dan iPhone supaya mudah digunakan - zona jempol, letak tombol, menu dan navigasi, pola layar (beranda, daftar, detail, form, pencarian, pengaturan), jarak, papan ketik, dan jumlah langkah. Yang kurang pas langsung dibenahi lalu dijelaskan alasannya. Gunakan saat menyusun layar baru, atau saat user meminta membenahi, merapikan, atau menata ulang aplikasi mobile, atau menyebut "tata letak", "layout", "susah dijangkau", "menunya kurang pas", "terlalu ramai", "bingung pakainya", "formnya ribet", atau "biar mudah digunakan".
argument-hint: "[layar-atau-folder-proyek]"
---

# Tata letak mobile yang mudah digunakan

Skill ini mengurus **letak dan alur**: apa ditaruh di mana, dan berapa langkah sampai selesai. Bereskan ini dulu, baru tampilannya lewat `mobile-app:desain-android` atau `mobile-app:desain-iphone`. Untuk menilai tanpa mengubah kode, pakai `mobile-app:audit-desain-mobile`.

Ukuran berhasilnya: orang yang baru pertama kali membuka aplikasi bisa menyelesaikan tugas utamanya dengan satu tangan, tanpa bertanya.

Saat merancang layar baru, ikuti langkah 1–3 lalu pilih pola di [references/pola-layar.md](references/pola-layar.md). Saat membenahi layar yang sudah ada, ikuti semua langkah.

## 1. Tentukan tugas dan tingkatnya

1. Tulis satu kalimat untuk tiap layar: "Orang membuka layar ini untuk …".
2. Beri tingkat pada tiap elemen: **utama** (satu per layar), **sering**, atau **jarang**.
3. Hitung langkah tugas utama, dari aplikasi dibuka sampai selesai.

Ambil tingkatnya dari kode, README, dan ucapan user. Kalau hanya dugaan, sebut sebagai dugaan.

## 2. Taruh menurut jangkauan jempol

```
┌───────────────┐
│ ░░░░░░░░░░░░░ │  SULIT   judul, kembali, aksi yang jarang atau berisiko
│ ░░░░░░░░░░░░░ │
│ ▒▒▒▒▒▒▒▒▒▒▒▒▒ │  SEDANG  isi yang dibaca: ringkasan, daftar, gambar
│ ▒▒▒▒▒▒▒▒▒▒▒▒▒ │
│ ▓▓▓▓▓▓▓▓▓▓▓▓▓ │  MUDAH   aksi utama, navigasi, pencarian, isian
│ ▓▓▓▓▓▓▓▓▓▓▓▓▓ │
└───────────────┘
```

| Tingkat | Letak |
| :- | :- |
| Utama | Bagian bawah: tombol penuh, FAB (Android), atau bar bawah. Di iPhone, aksi sheet dan editor tetap di kanan atas karena itu kebiasaannya |
| Sering | Di dekat data yang dikenainya, atau dengan menggeser baris |
| Jarang | Menu titik tiga atau Pengaturan |
| Berbahaya | Jauh dari aksi utama, dan tidak di tempat jempol biasa mengetuk |

## 3. Kurangi beban

- **Satu layar, satu tugas.** Kalau ada dua tugas besar, pisahkan.
- **Yang terpenting terlihat tanpa menggulir**, juga di ponsel kecil.
- **Paling dalam tiga tingkat** dari layar utama. Lebih dari itu, sediakan jalan pintas atau pencarian.
- **Pilih daripada mengetik.** Isi otomatis yang sudah diketahui, dan pakai pilihan bawaan yang paling umum.
- **Lanjutkan di tempat terakhir.** Posisi gulir, tab, dan isian yang belum selesai tidak hilang saat pindah aplikasi.

## 4. Cari yang kurang pas

### Menu dan letak

| Tanda | Tindakan |
| :- | :- |
| Menu utama disembunyikan di balik tiga garis | Tampilkan 3–5 tujuan di bar bawah |
| Lebih dari lima tab | Gabungkan, atau pindahkan yang jarang ke Pengaturan atau Profil |
| Aksi utama di pojok atas, padahal dipakai terus | Pindah ke bawah |
| Tombol hanya ikon dan artinya tidak umum | Beri teks |
| Aksi hanya bisa lewat geser atau tekan lama | Sediakan juga tombolnya |
| Tombol mengambang menutupi baris terakhir | Beri ruang kosong di akhir daftar |
| Dua baris navigasi bertumpuk di bawah | Sisakan satu |

### Form

| Tanda | Tindakan |
| :- | :- |
| Kolom bersebelahan di ponsel | Satu kolom, dari atas ke bawah |
| Label hanya ada di dalam kolom dan hilang saat diisi | Label tetap terlihat |
| Papan ketik huruf untuk nomor HP atau nominal | Papan ketik sesuai isinya, dan isi otomatis untuk kode OTP |
| Tombol simpan tertutup papan ketik | Ikut naik di atas papan ketik |
| Salah isi baru diketahui di akhir | Beri tahu di bawah kolomnya saat pindah kolom |
| Form panjang dalam satu layar | Bagi per langkah, tampilkan kemajuannya, dan simpan drafnya |
| Kolom yang jarang diisi | Lipat ke "Opsional", atau hapus setelah bertanya |

### Jarak dan isi

| Tanda | Tindakan |
| :- | :- |
| Jarak berbeda-beda di tiap layar | Samakan ke skala 4, 8, 12, 16, 24, 32 dan simpan di satu tempat |
| Jarak antarkelompok sama dengan jarak di dalamnya | Rapatkan isinya, renggangkan kelompoknya |
| Tepi kiri judul, kartu, dan tombol tidak lurus | Luruskan ke satu garis |
| Kartu di dalam kartu | Sisakan satu lapis |
| Dua tombol berdempetan | Beri jarak minimal 8 |
| Angka sulit dibandingkan | Rata kanan, dengan lebar angka yang sama |
| Teks dipotong supaya muat | Biarkan turun baris, atau pendekkan kalimatnya |

### Alur

| Tanda | Tindakan |
| :- | :- |
| Langkah yang jawabannya hampir selalu sama | Pakai pilihan bawaan yang masih bisa diganti |
| Harus login dulu untuk melihat-lihat | Tunda login sampai benar-benar perlu |
| Buntu setelah selesai atau gagal | Tampilkan langkah berikutnya |
| Konfirmasi untuk hal yang bisa dibatalkan | Langsung jalankan, lalu sediakan Urungkan |
| Semua berhenti saat internet putus | Tampilkan data terakhir, tandai waktunya, dan coba lagi otomatis |
| Menunggu tanpa tanda | Tampilkan kerangka isi atau kemajuannya |

Tabel ini titik awal, bukan batas.

## 5. Langsung kerjakan atau tanya dulu

**Langsung kerjakan** kalau fungsinya tetap sama dan mudah dibatalkan: memindah, mengelompokkan, mengurutkan, merapikan jarak, mengganti teks, menonjolkan tombol, serta memperjelas kondisi kosong dan gagal.

**Tanya dulu**, satu pertanyaan singkat dengan rekomendasi, kalau perubahannya:

- menghapus fungsi atau kolom;
- mengubah urutan alur inti;
- melemahkan pengaman, seperti konfirmasi hapus atau PIN;
- menaikkan versi minimum aplikasi yang sudah dirilis.

Jangan mengubah sesuatu hanya supaya terlihat berbeda. Kalau sudah benar, katakan sudah benar.

Sampaikan tiap perubahan dengan pola: apa yang kurang pas, alasannya, dan jadi seperti apa.

> Tombol Tambah ada di pojok kanan atas, padahal dipakai setiap hari dan sulit dijangkau jempol. Saya pindah menjadi tombol mengambang di kanan bawah.

## 6. Periksa dan laporkan

1. Cocokkan dengan keadaan awal. Setiap fungsi harus masih ada dan bisa dicapai.
2. Coba tugas utamanya dengan satu tangan di ponsel kecil, dengan papan ketik terbuka, teks terbesar, dan posisi mendatar.
3. Hitung lagi langkahnya, lalu bandingkan dengan langkah 1.
4. Ambil screenshot, tutup aplikasi dan emulator uji (`dev-cleanup:matikan-uji`), lalu minta persetujuan sebelum commit (`review-dulu:minta-review`).

Tunjukkan screenshot sebelum dan sesudah, lalu tabel pendek:

| Bagian | Sebelum | Sesudah | Alasan |
| :- | :- | :- | :- |

Tutup dengan hal yang sengaja tidak diubah, dan satu pertanyaan kalau ada keputusan yang menunggu user.
