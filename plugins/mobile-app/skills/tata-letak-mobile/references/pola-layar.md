# Pola layar siap pakai

Mulai dari pola terdekat, lalu sesuaikan. Gambar di bawah berlaku untuk Android dan iPhone. Bentuk bar dan tombolnya mengikuti platform masing-masing.

## Beranda

```
┌──────────────────────┐
│ Halo, Rina        ◔  │  sapaan atau judul + profil
│ 3 tagihan            │  satu angka terpenting,
│ jatuh tempo minggu   │  langsung bisa ditindak
│ ini    [ Lihat ]     │
│                      │
│ ▤ Bayar  ⌕ Cari  ＋  │  2–4 jalan pintas tersering
│                      │
│ Terakhir             │  lanjutkan yang belum selesai
│ • Kamar 12    450 rb │
│ • Kamar 07    500 rb │
├──────────────────────┤
│  ⌂     ▤     ☺       │
└──────────────────────┘
```

Jawab satu pertanyaan: "Apa yang perlu saya lakukan sekarang?" Beranda bukan daftar semua fitur.

## Daftar

```
┌──────────────────────┐
│ Penyewa         ⌕ ⋮  │
│ (Semua)(Aktif)(Telat)│  saringan tersering, bisa digeser
│ Rina · Kamar 12      │  nama tebal, keterangan satu baris
│ Jatuh tempo 5 Jan  › │
│ Budi · Kamar 07      │  geser baris: aksi cepat
│ Telat 3 hari ●     › │  status: warna + teks
│                ( ＋ ) │
├──────────────────────┤
```

- Baris setinggi 56–72, seluruh barisnya bisa diketuk.
- Urutkan dari yang paling perlu ditindak, bukan dari yang terbaru saja.
- Di tablet dan layar lipat, daftar dan detail tampil bersebelahan.

## Detail

```
┌──────────────────────┐
│ ‹                 ⋯  │
│ Kamar 12             │  nama + status
│ Rina · Aktif         │
│ Sewa      450.000    │  label kiri, nilai kanan
│ Jatuh tempo   5 Jan  │
│ Riwayat            › │
│                      │
│ [  Catat Bayar     ] │  aksi utama, tetap di bawah
└──────────────────────┘
```

Aksi hapus ada di menu ⋯ atau di paling bawah, tidak bersebelahan dengan aksi utama.

## Form

```
┌──────────────────────┐
│ Batal  Penyewa Baru  │
│ Nama                 │
│ [ Rina             ] │
│ Nomor WhatsApp       │
│ [ 0812…            ] │  papan ketik angka
│  Kurang 2 angka      │  kesalahan di bawah kolom
│ ▸ Opsional           │
│ [     Simpan       ] │  naik bersama papan ketik
│ ▒▒▒▒ papan ketik ▒▒▒ │
└──────────────────────┘
```

- Urutan kolom mengikuti cara orang mengingatnya, dari yang paling mudah.
- Tombol papan ketik: Lanjut sampai kolom terakhir, lalu Selesai.
- Tombol simpan jangan dimatikan tanpa penjelasan. Biarkan bisa ditekan, lalu tunjukkan kolom yang kurang.

## Pencarian

1. Kolom langsung aktif saat layar pencarian dibuka.
2. Sebelum mengetik: pencarian terakhir dan saran.
3. Saat mengetik: hasil muncul tanpa menekan tombol cari.
4. Tidak ketemu: sebutkan kata yang dicari, lalu tawarkan jalan lain, misalnya menghapus saringan atau menambah data baru.

## Pengaturan

- Kelompokkan menurut tujuan: Akun, Notifikasi, Tampilan, Bantuan, Tentang.
- Tampilkan nilai sekarang di kanan baris, supaya tidak perlu dibuka satu per satu.
- Jangan menyalin pengaturan yang sudah ada di ponsel, seperti ukuran huruf.
- Bantuan berisi tour, pemeriksa izin, dan nomor versi.
- Hapus akun dan keluar ada di paling bawah, terpisah.

## Kondisi khusus tiap layar

| Kondisi | Isi |
| :- | :- |
| Pertama kali, belum ada data | Gambar kecil, satu kalimat, satu tombol untuk memulai |
| Memuat | Kerangka dengan bentuk yang sama seperti isinya |
| Gagal | Apa yang terjadi, tombol Coba Lagi, dan nomor error |
| Tanpa internet | Data terakhir dengan keterangan waktunya |
| Sangat banyak data | Pencarian dan saringan, dimuat bertahap |
| Nama atau angka sangat panjang | Turun baris, tidak mendorong tombol keluar layar |
