# Aplikasi desktop macOS (macos-app)

- Setiap membuat atau mengubah aplikasi macOS, pakai skill `macos-app:macos-standar`. Minimum macOS 26, tampilan Liquid Glass terbaru lewat komponen sistem.
- Saat diminta membenahi atau merancang UI aplikasi macOS, pakai `macos-app:tata-ulang-ui-mac` untuk susunan dan alurnya, lalu `macos-app:desain-mac-liquid-glass` untuk tampilannya.
- Setiap aplikasi macOS wajib punya auto-update yang memasang dan membuka ulang aplikasinya sendiri tanpa klik, dengan pemeriksaan tanda tangan. Pembaru yang sudah ada dilengkapi, bukan diganti.
- Setiap aplikasi macOS wajib punya halaman sambutan yang memeriksa izin, serta tour yang menjelaskan tombol dan pintasannya dan bisa diulang dari menu Bantuan. Ikuti `references/sambutan-dan-tour.md` di `macos-standar`.
- Sertifikat penanda tangan dibuat dan dicadangkan lewat `macos-app:backup-keychain`. Jangan merilis dengan sertifikat yang belum dicadangkan ke iCloud Drive.
- Kunci privat, `.p12`, dan kata sandi cadangan tidak pernah masuk repo, log, atau chat.
