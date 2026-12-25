---
name: matikan-uji
description: Matikan aplikasi, web server, dan service uji yang dinyalakan selama bekerja, lalu hapus hasil ujinya supaya tidak memakan disk. Gunakan setiap kali selesai atau menjeda pembuatan aplikasi/website setelah menjalankan dev server (npm run dev, vite, next, artisan serve, go run), membuka aplikasi macOS hasil build, menyalakan docker compose, simulator/emulator, atau tunnel; saat hook dev-cleanup melaporkan proses yang masih menyala; dan saat user meminta "matikan server", "tutup aplikasi uji", "port masih dipakai", "hapus hasil uji", "bersihkan sisa build", atau "bersihkan proses".
argument-hint: "[daftar | stop | biarkan]"
---

# Matikan aplikasi dan service uji

Aturannya: **yang dinyalakan untuk menguji, dimatikan sebelum pekerjaan ditutup atau dijeda.** Dev server, watcher, dan container yang tertinggal menghabiskan memori, CPU, dan port di laptop user.

## Alur

Kalau hasilnya perlu ditunjukkan ke user (`review-dulu:minta-review`), ambil screenshot dulu, baru matikan.

1. Setelah selesai menguji (atau saat berhenti menunggu jawaban user), jalankan dari folder proyek:
   ```bash
   bash "${CLAUDE_PLUGIN_ROOT}/scripts/matikan-uji.sh" stop
   ```
   Skrip ini mematikan dev server, watcher, tunnel, aplikasi `.app` hasil build proyek (termasuk DerivedData), dan container Docker Compose proyek yang menyala sejak sesi dimulai, lalu memeriksa ulang.
2. Matikan juga yang tidak dikenali skrip, kalau memang Anda yang menyalakannya di sesi ini:
   - container dari `docker run`: `docker stop <nama>`
   - simulator iOS: `xcrun simctl shutdown <udid>`; emulator Android: `adb -s emulator-XXXX emu kill`
   - task space ego lite: `finish` (sudah otomatis di harness `e2e-ego`)
3. Kalau versi terpasang di `/Applications` ditutup demi pengujian (bundle ID-nya sama dengan build uji), buka lagi: `open -a "<Nama Aplikasi>"`.
4. [Hapus hasil uji](#hapus-hasil-uji).
5. Tutup jawaban dengan satu kalimat: apa yang dimatikan dan dihapus, serta perintah untuk menyalakannya lagi.

Lihat dulu tanpa mematikan: ganti `stop` dengan `daftar`.

## Hapus hasil uji

Setelah uji **berhasil** dan hasilnya sudah dilihat user, hapus yang dibuat khusus untuk menguji. Kalau uji gagal, simpan dulu sampai penyebabnya ditemukan.

| Hapus | Jangan dihapus tanpa diminta |
| :- | :- |
| Laporan, log, dan rekaman uji; screenshot yang sudah disetujui | Kode, test, migrasi, aset, `.env` |
| Aplikasi uji, DMG/zip percobaan, folder sementara di `/tmp` | Berkas rilis, sertifikat, cadangan |
| DerivedData atau `--scratch-path` yang dibuat khusus untuk uji ini | Cache build utama proyek (`node_modules`, `.build`, `vendor`): menghapusnya memperlambat build berikutnya |
| Container dan image yang dibuat hanya untuk uji ini | Volume dan database |

- Taruh hasil uji di satu folder sementara sejak awal (`mktemp -d`), supaya menghapusnya satu perintah dan tidak ada yang tertinggal.
- Hapus per path yang Anda buat sendiri. Jangan memakai wildcard luas, `docker system prune`, atau `git clean -fdx`.
- Kalau ada sisa besar yang bukan buatan sesi ini, sebutkan ukurannya dan tanyakan.

## Kapan boleh dibiarkan menyala

Hanya kalau user memintanya di percakapan ("jalankan, mau saya coba", "biarkan servernya nyala"). Jalankan `... matikan-uji.sh biarkan` supaya hook tidak mengingatkan lagi, lalu sebutkan alamatnya dan cara mematikannya. Begitu user selesai mencoba, jalankan `stop`.

## Batas aman

- Jangan pernah memakai `killall node`, `pkill -f php`, `docker stop $(docker ps -q)`, atau `kill` ke semua pemakai sebuah port: itu mematikan pekerjaan user di proyek lain.
- Docker: `stop`, bukan `down -v`. Volume dan data database harus tetap ada.
- Proses yang sudah berjalan sebelum sesi, dijalankan user di terminal lain, dikelola PM2, atau berada di luar folder proyek tidak dimatikan. Kalau salah satunya menghalangi (misalnya memakai port yang sama), tanyakan ke user.
- Aplikasi terpasang di `/Applications` atau `~/Applications` adalah milik user, bukan aplikasi uji.
- Kalau skrip mengatakan catatan awal sesi tidak ada, matikan hanya PID yang Anda nyalakan sendiri: `stop --pid 123,456`.

## Hook otomatis

Plugin ini memasang tiga hook, jadi aturan di atas tetap berjalan walau terlupa:

| Kejadian | Yang dilakukan |
| :- | :- |
| Sesi dimulai | Mencatat proses yang sudah berjalan, supaya tidak ikut dimatikan |
| Claude selesai menjawab | Kalau masih ada proses uji, meminta Claude mematikannya (sekali per jawaban) |
| Sesi berakhir (keluar, `/clear`) | Mematikan sisa proses uji secara otomatis |

Hook jalan di macOS dan Linux. Di Windows, hook diam dan alur di atas dijalankan manual.
