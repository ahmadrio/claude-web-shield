# Sambutan, izin, dan tour di ponsel

Setiap aplikasi ponsel punya tiga hal ini, versi ringkas dari standar Mac (`macos-app:macos-standar`). Bedanya: orang membuka aplikasi ponsel untuk hal yang cepat, jadi izin diminta saat dibutuhkan dan petunjuk muncul sedikit demi sedikit.

```
Aplikasi dibuka
 ├─ pertama kali → Sambutan (1–3 halaman, bisa dilewati) → langsung ke layar utama
 └─ sudah pernah → langsung masuk, di tempat terakhir ditinggalkan

Fitur pertama kali dipakai
 └─ butuh izin? → alasan singkat → dialog sistem → fitur berjalan
                                        └─ ditolak → fitur menjelaskan yang kurang + tombol ke Pengaturan
```

## Sambutan

- Paling banyak tiga halaman: manfaat aplikasinya, bukan daftar fitur. Tombol Lewati selalu ada.
- Muncul sekali. Pengguna lama yang baru mendapat versi dengan sambutan tidak melihatnya.
- Jangan meminta login, rating, atau langganan sebelum orang melihat manfaatnya, kecuali aplikasinya memang tidak bisa dipakai tanpa akun.
- Layar pembuka (*splash*) hanya sekejap dan tanpa iklan. Android memakai SplashScreen API. iPhone memakai layar yang mirip halaman pertama.

## Izin

| Aturan | Alasan |
| :- | :- |
| Minta saat fiturnya dipakai. Di awal hanya kalau aplikasi tidak bisa jalan tanpanya | Orang paham gunanya, jadi lebih sering setuju |
| Tulis alasan dengan kegunaannya: "Kamera dipakai untuk memindai kuitansi" | "Butuh izin kamera" tidak menjelaskan apa-apa |
| Hindari izin kalau ada jalan lain | Pemilih foto bawaan Android dan `PhotosPicker` di iPhone tidak butuh izin galeri |
| Ditolak? Aplikasi tetap berjalan | Fitur lain tidak boleh ikut mati |

**iPhone.** Halaman penjelasan sebelum dialog hanya berisi satu tombol "Lanjut" yang membuka dialog sistem. Jangan menulis "Izinkan", jangan memberi tombol Batal, dan jangan meniru dialognya. Dialog hanya muncul sekali. Setelah ditolak, arahkan ke Pengaturan. Isi `NS…UsageDescription` memakai kalimat alasan yang sama.

**Android.** Notifikasi butuh izin sejak Android 13. Kalau ditolak sekali dan `shouldShowRequestPermissionRationale` bernilai `true`, jelaskan alasannya sebelum meminta lagi. Setelah ditolak dua kali, dialognya tidak muncul lagi, jadi arahkan ke Pengaturan.

## Tour

- Petunjuk kecil di tombol aslinya, **satu dalam satu waktu**, muncul saat orang sampai di layar itu. Paling banyak tiga untuk satu layar.
- Jelaskan yang khas dari aplikasi ini, misalnya gestur tersembunyi. Jangan menjelaskan cara memakai ponsel.
- Gestur penting selalu punya tombol yang melakukan hal sama.
- Hilang setelah tombolnya dipakai atau ditutup, dan tidak muncul sendiri lagi.
- Bisa dibuka lagi dari **Pengaturan › Bantuan**: Mulai Tour Lagi dan Periksa Izin.

iPhone memakai TipKit (`Tips.configure()`, `TipGroup(.ordered)`, `.popoverTip`). Android memakai `TooltipBox` dengan `RichTooltip`.

## Uji sebelum selesai

- [ ] Pasang baru: sambutan muncul, bisa dilewati, dan tidak muncul lagi.
- [ ] Tolak semua izin: aplikasi tetap terbuka dan menjelaskan apa yang kurang.
- [ ] Ubah izin dari Pengaturan, lalu kembali ke aplikasi: statusnya ikut berubah.
- [ ] Petunjuk bisa diulang dari Bantuan, dan terbaca TalkBack atau VoiceOver.

Sumber: Human Interface Guidelines [Onboarding](https://developer.apple.com/design/human-interface-guidelines/onboarding) dan [Privacy](https://developer.apple.com/design/human-interface-guidelines/privacy); [izin runtime Android](https://developer.android.com/training/permissions/requesting).
