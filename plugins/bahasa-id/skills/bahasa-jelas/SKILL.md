---
name: bahasa-jelas
description: Menulis dan menyampaikan dalam bahasa Indonesia yang baik, jelas, dan mudah dipahami - jawaban chat, penjelasan teknis, laporan audit, review PR/MR, dokumentasi/README, pesan commit, pesan ke klien atau atasan, proposal, pengumuman, dan teks di aplikasi (tombol, pesan error, notifikasi). Gunakan setiap kali menulis untuk pembaca berbahasa Indonesia, dan saat diminta "perbaiki bahasanya", "biar mudah dipahami", "bahasa yang enak dibaca", "jelaskan untuk orang awam", "rapikan kalimat", atau "cek ejaan".
argument-hint: "[file-atau-teks] [teknis|awam|formal|santai]"
---

# Bahasa yang Jelas

Ukuran keberhasilan tulisan: pembaca langsung paham dan tahu apa yang harus dilakukan, tanpa membaca ulang. Benar secara ejaan itu wajib, tapi belum cukup. Kalimat yang baku pun bisa sulit dipahami kalau berbelit.

## 1. Kenali pembacanya dulu

Sebelum menulis, tentukan siapa yang membaca. Kalau `$ARGUMENTS` menyebut gaya, pakai itu. Kalau tidak, tebak dari konteks.

| Pembaca | Gaya | Istilah teknis |
| :- | :- | :- |
| Developer/rekan kerja (teknis) | Lugas, padat, boleh santai-sopan | Pakai istilah yang lazim (server, database, deploy, endpoint), tanpa dijelaskan |
| Klien, atasan non-teknis, warga, pengguna aplikasi (awam) | Sopan, sederhana, fokus ke dampak | Hindari. Kalau terpaksa, jelaskan sekali dengan bahasa sehari-hari |
| Surat resmi, proposal, pengumuman (formal) | Baku, kalimat lengkap, sapaan "Bapak/Ibu" | Seminimal mungkin |
| Chat ringan (santai) | Akrab, singkat, tetap sopan | Sesuai lawan bicara |

Satu tulisan, satu gaya. Jangan mencampur bahasa resmi dengan bahasa gaul dalam satu paragraf.

## 2. Susun dari yang terpenting

- **Kalimat pertama berisi inti**: jawaban, kesimpulan, atau keputusan. Latar belakang menyusul kalau perlu.
- Satu paragraf, satu gagasan. Paragraf 2–4 kalimat.
- Pakai daftar bernomor untuk langkah berurutan, daftar biasa untuk hal yang setara, tabel untuk perbandingan. Selebihnya pakai paragraf.
- Akhiri dengan langkah berikutnya yang jelas kalau pembaca harus berbuat sesuatu ("Jalankan ulang `install.sh`", "Mohon konfirmasi sebelum Jumat").
- Jangan membuka dengan basa-basi ("Baik, berikut ini saya akan menjelaskan…") dan jangan menutup dengan ringkasan yang mengulang isi.

## 3. Kalimat pendek dan aktif

- Idealnya 10–20 kata per kalimat. Di atas 25 kata, pecah jadi dua.
- Utamakan kalimat aktif yang jelas pelakunya: "Sistem mengirim email" lebih jelas daripada "Email dikirimkan oleh sistem". Kalimat pasif boleh kalau pelakunya tidak penting ("Data disimpan setiap jam").
- Satu kalimat, satu pesan. Hindari rangkaian "yang … yang … yang".
- Pakai kata kerja langsung, bukan kata benda yang dikerjakan: "memeriksa" bukan "melakukan pemeriksaan", "memperbaiki" bukan "melakukan perbaikan terhadap".
- Sebut angka dan contoh konkret: "dalam 5 menit" lebih jelas daripada "dalam waktu singkat".

## 4. Kata yang tepat dan baku

- Pakai kata baku sesuai KBBI dan ejaan EYD edisi V. Kesalahan yang paling sering ada di [references/kata-baku.md](references/kata-baku.md) (misalnya *aktivitas*, *risiko*, *praktik*, *analisis*, *silakan*, *izin*, *mengubah*).
- Hindari kata mubazir: "adalah merupakan", "agar supaya", "demi untuk", "sangat … sekali", "para … -para" (para pengguna-pengguna), "naik ke atas", "saling pukul-memukul" (cukup "saling memukul").
- Jangan pakai "dimana" sebagai kata sambung. Contoh: "aplikasi dimana user login" → "aplikasi tempat pengguna masuk". Tulis "di mana" (terpisah) hanya untuk pertanyaan tempat.
- "Daripada" hanya untuk perbandingan ("lebih cepat daripada"), bukan pengganti "dari".
- Bedakan *di-* awalan (disambung: dikirim, diperbaiki) dan *di* kata depan (dipisah: di server, di dalam).
- Hindari kata yang terdengar pintar tapi kosong: "optimal", "signifikan", "komprehensif", "sinergi", "solusi terbaik", kecuali disertai ukuran.

## 5. Istilah asing dan teknis

- Kalau padanan Indonesia lazim dan jelas, pakai padanannya. Contoh: *pengguna* (user), *unggah* (upload), *unduh* (download), *pembaruan* (update), *kata sandi* (password), *pengaturan* (setting). Untuk pembaca awam, *masuk* lebih jelas daripada *login*.
- Kalau istilah asing lebih dikenal pembaca (terutama developer), tetap pakai: API, server, database, deploy, branch, merge, commit, endpoint, cache, bug. Jangan memaksakan padanan yang membingungkan.
- Istilah asing yang belum diserap ditulis miring dalam dokumen formal (*pull request*), tidak perlu di chat atau kode.
- Untuk pembaca awam, jelaskan istilah teknis sekali dengan bahasa sehari-hari: "*server* (komputer yang menjalankan aplikasi selama 24 jam)".
- Jangan menulis kalimat utuh berbahasa Inggris di tengah tulisan Indonesia, kecuali kutipan pesan error, perintah, atau nama tombol. Kalau perlu, sertakan terjemahannya.
- Nama perintah, file, variabel, dan kode tetap apa adanya dalam `backtick`.

Daftar padanan yang disarankan: [references/istilah-teknis.md](references/istilah-teknis.md).

## 6. Nada

- Sopan dan langsung. Hindari nada menggurui ("seharusnya Anda tahu…") dan merendah berlebihan ("mohon maaf sebesar-besarnya atas ketidaknyamanan ini").
- Saat menyampaikan masalah: sebut faktanya, dampaknya, dan jalan keluarnya. Tidak menyalahkan orang ("Kode ini membuka celah…" bukan "Kamu membuat celah…").
- Sapaan konsisten: *kamu* untuk santai, *Anda* untuk umum, *Bapak/Ibu* untuk formal.
- Jujur soal ketidakpastian dengan kalimat sederhana: "Ini belum saya uji di server asli."

## 7. Teks di aplikasi (UI)

- Tombol: kata kerja yang menjelaskan hasilnya: "Simpan Perubahan", "Kirim Tagihan", "Hapus Akun". Hindari "OK", "Submit", "Proses".
- Pesan error: apa yang terjadi + cara memperbaikinya, tanpa menyalahkan pengguna: "Kata sandi minimal 8 karakter." bukan "Input tidak valid!".
- Notifikasi singkat, satu pesan, tanpa tanda seru berlebihan.
- Konsisten: kalau sudah pakai "Masuk", jangan di halaman lain pakai "Login".

## 8. Periksa sebelum dikirim

Untuk tulisan panjang (dokumentasi, laporan, proposal, README), jalankan pemeriksa otomatis:

```bash
bash "${CLAUDE_SKILL_DIR}/scripts/cek-bahasa.sh" <file.md|file.txt>
```

Script menandai kata tidak baku, kata mubazir, kalimat terlalu panjang, dan awalan *di-* yang terpisah. Hasilnya saran, bukan vonis: tetap baca ulang dengan pertanyaan ini:

1. Apakah inti tulisan ada di kalimat atau paragraf pertama?
2. Apakah pembaca tahu apa yang harus dilakukan setelah membaca?
3. Adakah kalimat yang harus dibaca dua kali untuk dipahami? Pecah atau tulis ulang.
4. Adakah istilah yang tidak dikenal pembaca? Ganti atau jelaskan.
5. Adakah kalimat yang bisa dihapus tanpa mengubah makna? Hapus.

## Saat diminta memperbaiki tulisan orang lain

- Pertahankan maksud, fakta, angka, dan gaya khas penulisnya. Perbaiki kejelasan dan ejaan, jangan mengganti isi.
- Untuk teks pendek, berikan versi perbaikannya langsung. Untuk teks panjang, berikan versi perbaikan lalu 3–5 catatan perubahan terpenting beserta alasannya, supaya penulis bisa belajar polanya.
- Jangan menambah klaim, data, atau janji yang tidak ada di teks asli.

## Contoh singkat

Sebelum:
> Dalam rangka untuk meningkatkan kualitas daripada keamanan aplikasi, maka dari itu kami telah melakukan proses analisa terhadap sistim dimana ditemukan adanya beberapa resiko yang mana perlu untuk segera dilakukan perbaikan.

Sesudah:
> Kami sudah memeriksa keamanan aplikasi dan menemukan tiga risiko yang perlu segera diperbaiki.
