---
name: tata-ulang-ui-mac
description: Improvisasi UI/UX aplikasi macOS - apa pun yang kurang pas (menu, letak tombol, jarak dan padding, alur, form, dialog, teks, kondisi kosong atau error) langsung diperbaiki, lalu alasannya dijelaskan. Termasuk memastikan minimum macOS 26 sampai ke hasil build. Gunakan saat user meminta membenahi, merapikan, menata ulang, atau mendesain ulang aplikasi Mac, menilai apa yang kurang dari tampilannya, atau menyebut "menunya kurang pas", "pindahkan ke tempat yang pas", "terlalu rapat", "padding-nya berantakan", "bikin lebih enak dipakai", atau "improvisasi desainnya".
argument-hint: "[nilai] [layar-atau-folder-proyek]"
---

# Tata ulang UI aplikasi Mac

Skill ini mengurus **cara kerja dan susunan** aplikasi: letak, jarak, alur, isi, dan tanggapan aplikasi. Tampilannya (kaca, warna, sudut) diurus `macos-app:desain-mac-liquid-glass`. Bereskan susunan dulu, baru tampilannya.

Bertindaklah seperti desainer yang ikut memiliki produknya. Kalau ada yang kurang pas, perbaiki dan jelaskan, jangan hanya mendaftar saran. Kalau sudah benar, katakan sudah benar dan biarkan.

Skill ini hanya mengubah kode saat user memang meminta UI dibenahi. Saat sedang mengerjakan hal lain, cukup sebutkan temuannya di akhir. Kalau argumen berisi `nilai`, jalankan langkah 1–3 saja lalu laporkan.

## 1. Periksa dasar proyek dan buat inventaris

**Dasar proyek.** Susunan dan komponen terbaru bergantung pada versi macOS, jadi periksa ini dulu:

```bash
bash "${CLAUDE_PLUGIN_ROOT}/skills/macos-standar/scripts/cek-standar.sh" <folder-proyek>
```

Lihat bagian "Minimum macOS 26" dan "Tampilan". Kalau masih di bawah 26, menaikkannya termasuk pekerjaan ini:

| Keadaan | Tindakan |
| :- | :- |
| Belum pernah dirilis | Langsung naikkan ke 26.0 |
| Sudah dirilis (ada tag, rilis GitHub, atau pembaru) | Sarankan naik dan tanya dulu, karena pengguna macOS lama berhenti menerima update |
| User memilih tetap di bawah 26 | Tetap tata ulang dengan komponen sistem, tanpa API khusus 26 |

Cara menaikkan dan memeriksa hasil build ada di `macos-app:macos-standar`, bagian "Minimum macOS 26".

**Inventaris.** Baca semua layar sebelum mengubah apa pun, lalu catat:

- setiap menu, tombol, sakelar, form, dialog, notifikasi, dan pintasan keyboard: nama, fungsi, posisi, dan berkas asalnya;
- alur tiap tugas dari awal sampai selesai: berapa langkah dan berapa klik;
- kondisi tiap layar: pertama dibuka, memuat, kosong, berisi banyak data, gagal, dan selesai.

Inventaris ini dipakai lagi di langkah 5, untuk memastikan tidak ada fungsi yang hilang.

## 2. Tentukan yang penting

Tulis satu kalimat untuk tiap layar: "Orang membuka layar ini untuk …". Lalu beri tingkat pada tiap elemen: **utama** (satu per layar), **sering**, atau **jarang**.

Ambil tingkatnya dari kode, README, dan ucapan user. Kalau hanya dugaan, sebut sebagai dugaan.

## 3. Cari yang kurang pas

Periksa semua bagian, jangan berhenti di menu.

### Menu dan letak

| Tanda | Tindakan |
| :- | :- |
| Sidebar lebih dari lima menu tanpa kelompok | Kelompokkan menurut tujuan pengguna |
| Dua menu fungsinya mirip, atau satu menu isinya hanya satu tombol | Gabungkan, atau jadikan aksi di layar terkait |
| Pengaturan yang jarang dipakai memakan tempat di toolbar | Pindah ke jendela Pengaturan (`Settings { }`, ⌘,) atau menu titik tiga |
| Aksi jauh dari data yang dikenainya | Dekatkan, atau tampilkan saat ada yang dipilih |

### Tombol dan aksi

| Tanda | Tindakan |
| :- | :- |
| Tombol utama redup, kecil, atau tersembunyi | Jadikan satu-satunya tombol menonjol, dengan hasilnya di label: "Bersihkan 26.4 GB" |
| Aksi berbahaya bersebelahan dengan aksi biasa | Pisahkan, dan jangan dipicu tombol Return |
| Aksi penting hanya ada di klik kanan | Sediakan juga di layar atau di menu bar |

### Jarak dan padding

Skala dan caranya ada di [references/jarak.md](references/jarak.md). Baca sebelum mengubah jarak.

| Tanda | Tindakan |
| :- | :- |
| Angka jarak berbeda-beda di tiap layar | Samakan ke skala 4, 8, 12, 16, 20, 24, dan simpan di satu tempat |
| Jarak antarkelompok sama dengan jarak di dalamnya | Rapatkan isi kelompok, renggangkan antarkelompok |
| Judul, ringkasan, dan kartu tidak mulai dari garis yang sama | Luruskan ke satu garis tepi |
| Padding ganda: wadah dan isinya sama-sama memberi jarak | Sisakan satu |
| Jarak bawaan `List`, `Form`, atau toolbar ditimpa angka sendiri | Kembalikan ke bawaan sistem |
| Tombol berdempetan atau terlalu kecil untuk diklik | Beri jarak 12 pt, ukuran klik 28×28 pt |
| Isi dijejalkan supaya muat | Kurangi, lipat, atau gulir isinya |

### Alur

| Tanda | Tindakan |
| :- | :- |
| Langkah yang jawabannya hampir selalu sama | Pakai pilihan bawaan yang masih bisa diganti |
| Harus menekan tombol dulu, padahal hasilnya pasti dibutuhkan dan prosesnya ringan | Jalankan otomatis saat layar dibuka |
| Buntu setelah selesai atau gagal | Tampilkan langkah berikutnya |
| Pekerjaan lama tanpa kemajuan atau tanpa cara berhenti | Tampilkan kemajuan, dan tombol Batal kalau aman dibatalkan |

### Form dan dialog

| Tanda | Tindakan |
| :- | :- |
| Kolom yang bisa diisi otomatis atau jarang dipakai | Isi otomatis, atau pindah ke bagian lanjutan |
| Salah isi baru diketahui di akhir | Beri tahu di dekat kolomnya |
| Dialog untuk hal kecil | Edit langsung di tempatnya |
| Tombol dialog hanya "OK" atau "Ya" | Tulis aksinya: "Hapus 3 Berkas" |

### Informasi dan teks

| Tanda | Tindakan |
| :- | :- |
| Angka terpenting tertulis kecil | Taruh besar di atas |
| Butuh keterangan panjang untuk memahami label | Ganti label, atau kelompokkan datanya |
| Istilah teknis yang tidak perlu | Ganti dengan kata sehari-hari (`bahasa-id:bahasa-jelas`) |
| Informasi yang sama muncul berulang | Sisakan satu di tempat yang paling berguna |
| Urutan daftar tidak membantu | Urutkan dari yang terpenting, misalnya ukuran terbesar |

### Kondisi layar

| Tanda | Tindakan |
| :- | :- |
| Layar kosong tanpa petunjuk | Jelaskan isinya nanti, dan beri satu tombol untuk memulai |
| Pesan gagal tidak menjelaskan apa-apa | Tulis penyebab dan jalan keluarnya, dengan nomor error (`kode-error:katalog-error`) |
| Berhasil, tetapi tidak ada tandanya | Tampilkan hasilnya, misalnya ruang yang bertambah |
| Meminta izin sistem tanpa penjelasan | Jelaskan alasannya dulu, dan beri tombol ke pengaturannya |

### Sambutan, izin, dan tour

Wajib di setiap aplikasi. Aturan lengkapnya di [sambutan-dan-tour.md](../macos-standar/references/sambutan-dan-tour.md).

| Tanda | Tindakan |
| :- | :- |
| Tidak ada halaman sambutan | Buat, paling banyak tiga halaman, muncul sekali |
| Izin wajib yang hilang baru ketahuan saat fiturnya gagal | Periksa saat dibuka, lalu tampilkan halaman izin saja |
| Tidak ada tour, atau tour tidak bisa dilewati dan diulang | Buat 3–6 langkah, dan sediakan di menu Bantuan |
| Pintasan keyboard tidak diberitahukan di mana pun | Tampilkan di tooltip, menu, tour, dan daftar pintasan dari satu sumber |
| Petunjuk izin memakai nama atau langkah macOS lama | Sesuaikan dengan versi macOS pengguna |

Tabel ini titik awal, bukan batas. Masalah lain yang jelas mengganggu tugas pengguna dibenahi dengan cara yang sama.

## 4. Langsung kerjakan atau tanya dulu

**Langsung kerjakan** kalau fungsinya tetap sama dan mudah dibatalkan: memindah, mengelompokkan, mengurutkan, merapikan jarak, mengganti teks, menonjolkan tombol, serta memperjelas kondisi kosong dan pesan gagal.

**Tanya dulu**, satu pertanyaan singkat dengan rekomendasi, kalau perubahannya:

- menghapus fungsi atau layar, atau menambah fitur baru (sambutan, izin, dan tour tidak termasuk, karena memang wajib);
- mengubah atau melemahkan pengaman, seperti konfirmasi hapus atau mode coba;
- mengubah pintasan keyboard yang sudah ada;
- mengubah urutan alur inti;
- menaikkan minimum macOS pada aplikasi yang sudah dirilis;
- menjalankan otomatis sesuatu yang menghapus, mengirim, atau mengubah data;
- menyentuh izin sistem.

Jangan mengubah sesuatu hanya supaya terlihat berbeda. Kalau temuannya banyak, dahulukan yang paling mengganggu tugas utama.

Sampaikan tiap perubahan dengan pola: apa yang kurang pas, alasannya, dan jadi seperti apa.

> Pilihan bahasa kurang pas di toolbar karena jarang dipakai. Saya pindah ke menu titik tiga.

> Pesan gagalnya hanya "exit 1", jadi orang tidak tahu harus apa. Saya ganti dengan penyebabnya dan tombol Coba Lagi.

## 5. Kerjakan dan periksa

1. Ubah kodenya. Pertahankan logika, teks terjemahan, tooltip, label aksesibilitas, dan pintasan.
2. Cocokkan dengan inventaris. Setiap fungsi harus masih ada dan bisa dicapai.
3. Build dan jalankan test yang ada. Periksa hasil build-nya: `minos` dan `LSMinimumSystemVersion` harus 26.0, `sdk` minimal 26 (`macos-app:macos-standar`, bagian "Periksa hasil build"). Kalau user memilih minimum yang lebih rendah, `minos` mengikuti pilihannya, tetapi `sdk` tetap minimal 26.
4. Buka tiap layar dan kondisi yang berubah, juga di ukuran jendela terkecil. Kalau aplikasinya tidak bisa dijalankan, katakan terus terang.
5. Ambil screenshot, tutup aplikasi uji (`dev-cleanup:matikan-uji`), lalu minta persetujuan sebelum commit (`review-dulu:minta-review`).

## 6. Laporan

Tunjukkan screenshot sebelum dan sesudah, lalu tabel pendek:

| Bagian | Sebelum | Sesudah | Alasan |
| :- | :- | :- | :- |

Sebutkan juga minimum macOS sebelum dan sesudahnya. Tutup dengan hal yang sengaja tidak diubah, dan satu pertanyaan kalau ada keputusan yang menunggu user.

## Contoh: Mac Cleaner

- **Menu:** tujuh menu tanpa kelompok menjadi dua kelompok, Penyimpanan dan Sistem.
- **Letak:** pilihan bahasa pindah dari toolbar ke menu titik tiga.
- **Informasi:** total cache ditulis besar di atas. Kolom "Jenis" dan keterangannya diganti tiga kelompok: Aman, Berat, dan Permanen.
- **Aksi:** dua tombol pilih cepat diganti centang di judul kelompok. Tombol Bersihkan pindah ke bar bawah, lengkap dengan jumlahnya.
- **Jarak:** tepi isi, antarkelompok, dan padding baris disamakan ke satu skala.
- **Minimum macOS:** masih 13 dan sudah dirilis, jadi ditanyakan dulu dengan saran naik ke 26.
- **Tidak diubah:** mode coba tetap terlihat di toolbar karena itu pengaman. Dialog konfirmasi tetap ada.
