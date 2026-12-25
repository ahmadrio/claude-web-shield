# Matikan aplikasi dan service uji (dev-cleanup)

- Setiap kali selesai atau menjeda pembuatan aplikasi/website, matikan semua aplikasi, web server, watcher, container, dan service yang dinyalakan untuk menguji. Pakai skill `dev-cleanup:matikan-uji`.
- Setelah uji berhasil dan hasilnya sudah dilihat user, hapus hasil ujinya: laporan, log, screenshot, aplikasi percobaan, dan folder sementara. Jangan menghapus kode, berkas rilis, database, volume, atau cache build utama.
- Matikan hanya yang dinyalakan di sesi ini. Jangan menyentuh proses user, aplikasi terpasang di `/Applications`, atau service proyek lain. Jangan memakai `killall`/`pkill` umum, dan jangan `docker compose down -v`.
- Biarkan menyala hanya kalau user memintanya, lalu sebutkan alamat dan cara mematikannya.
- Tutup laporan dengan satu kalimat: apa yang dimatikan dan cara menyalakannya lagi.
