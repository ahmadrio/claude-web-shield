# Rubrik audit desain mobile

Tiap bagian punya lima pertanyaan. Setiap jawaban "ya" bernilai 2, "sebagian" bernilai 1, dan "tidak" bernilai 0. Lewati pertanyaan yang tidak berlaku, lalu sesuaikan ke skala 10. Setelah itu terapkan batas nilai dari tingkat keparahan.

## 1. Tujuan dan hierarki

- Uji lima detik: jelas ini layar apa dan apa aksi pertamanya.
- Hanya ada satu aksi utama yang paling menonjol.
- Informasi terpenting terlihat tanpa menggulir di ponsel kecil.
- Yang jarang dipakai tidak bersaing dengan yang utama.
- Ada ciri khas dari produknya, bukan tampilan contoh bawaan.

## 2. Navigasi

- Tujuan utama 3–5, terlihat, dan berlabel.
- Posisi sekarang selalu terlihat.
- Kembali selalu membawa ke tempat yang diduga, lewat gestur maupun tombol.
- Tugas utama tercapai paling banyak tiga tingkat dari layar utama.
- Bar bawah untuk berpindah, bukan untuk aksi.

## 3. Tata letak dan jangkauan

- Aksi yang sering dipakai ada di tengah ke bawah.
- Tidak ada yang tertutup status bar, bar bawah, kamera, atau papan ketik.
- Jarak memakai satu skala, dan kelompoknya terlihat jelas.
- Judul, isi, dan tombol lurus di satu garis tepi.
- Aksi berbahaya terpisah dari aksi biasa.

## 4. Ukuran layar

- Ponsel kecil: tidak ada yang terpotong.
- Mendatar: masih bisa digulir dan tugasnya bisa selesai.
- Layar lipat: fungsinya sama di kedua layar, lipatannya bebas dari tombol.
- Tablet: isi tidak sekadar ditarik melebar.
- Posisi gulir dan isian tidak hilang saat ukuran atau arah layar berubah.

## 5. Warna dan mode gelap

- Teks biasa 4,5:1, teks besar dan batas kontrol 3:1, di kedua mode.
- Warna diambil dari tema atau warna semantik.
- Satu warna punya satu arti.
- Status tidak hanya dibedakan dengan warna.
- Gambar, ikon, dan grafik tetap jelas di mode gelap.

## 6. Huruf

- Isi utama 16 sp atau 17 pt, tidak ada teks di bawah 11.
- Memakai gaya teks dari tema atau sistem.
- Teks terbesar: urutan dan isi tetap utuh.
- Paling banyak dua jenis huruf, dan tingkatannya jelas.
- Angka yang dibandingkan rata kanan dengan lebar sama.

## 7. Komponen dan gaya platform

| Android | iPhone |
| :- | :- |
| Material 3, tanpa sisa Material 2 | Komponen sistem, tanpa bar tiruan |
| Tidak memakai komponen yang sudah ditinggalkan | Glass hanya di navigasi dan kontrol mengambang |
| Layar penuh sampai tepi | Tidak memakai `UIDesignRequiresCompatibility` |
| Animasi intip saat kembali berjalan | Geser dari tepi untuk kembali berjalan |
| Tidak meniru iPhone | Tidak meniru Android |

## 8. Aksesibilitas

- Area ketuk 48 dp atau 44 pt, dengan jarak yang cukup.
- Setiap tombol ikon dan gambar penting punya nama.
- Urutan baca pembaca layar mengikuti urutan tugasnya.
- Setiap gestur punya tombol yang melakukan hal sama.
- Pengaturan kurangi gerak, kontras tinggi, dan kurangi transparansi dihormati.

## 9. Gerak dan umpan balik

- Setiap ketukan langsung ada tandanya.
- Proses lama menampilkan kemajuan dan bisa dibatalkan kalau aman.
- Berhasil dan gagal terlihat jelas bedanya.
- Hal yang mudah dibatalkan memakai Urungkan, bukan konfirmasi.
- Animasi singkat, punya tujuan, dan tidak menahan pekerjaan.

## 10. Kondisi layar, teks, dan izin

- Kosong, memuat, gagal, dan tanpa internet semuanya dirancang.
- Pesan gagal berisi penyebab, jalan keluar, dan nomor error.
- Tombol menyebut aksinya: "Simpan Penyewa", bukan "OK".
- Izin diminta saat dibutuhkan, dengan alasan yang jelas.
- Sambutan bisa dilewati, dan petunjuknya bisa dibuka lagi.
