# Istilah teknis: kapan diterjemahkan, kapan dibiarkan

Prinsip: pilih kata yang paling cepat dipahami **pembaca ini**. Developer lebih cepat paham *deploy* daripada *menggelar*; warga RT lebih cepat paham *masuk ke aplikasi* daripada *login*.

## Untuk semua pembaca, pakai padanan Indonesia

| Inggris | Indonesia |
| :- | :- |
| user | pengguna |
| password | kata sandi |
| upload / download | unggah / unduh |
| update (kata kerja) | perbarui |
| update (kata benda) | pembaruan |
| setting(s) | pengaturan |
| feature | fitur |
| file | berkas (formal) / file (umum, sudah lazim) |
| folder | folder (lazim) / map |
| search | cari / pencarian |
| filter | saring / filter (lazim) |
| report | laporan |
| dashboard | dasbor |
| notification | notifikasi / pemberitahuan |
| delete / remove | hapus |
| save | simpan |
| submit | kirim |
| cancel | batal |
| edit | ubah / sunting (formal) |
| preview | pratinjau |
| error | galat (formal) / kesalahan / error (lazim di kalangan developer) |
| warning | peringatan |
| backup | cadangan / pencadangan |
| restore | pulihkan |
| maintenance | pemeliharaan |
| deadline | tenggat |
| meeting | rapat |
| follow up | tindak lanjut |
| feedback | masukan |
| request (permintaan) | permintaan |
| approve / approval | setujui / persetujuan |

## Untuk pembaca awam, ganti atau jelaskan

| Istilah | Tulis untuk awam |
| :- | :- |
| login / logout | masuk / keluar |
| server | server (komputer yang menjalankan aplikasi 24 jam) |
| database | basis data / tempat penyimpanan data |
| deploy | memasang versi baru aplikasi ke server |
| bug | kesalahan pada aplikasi |
| downtime | aplikasi tidak bisa diakses |
| hosting / VPS | sewa server |
| domain | alamat website (contoh: namatoko.com) |
| SSL / HTTPS | gembok di browser / koneksi aman |
| cache | data sementara agar aplikasi lebih cepat |
| API | jalur penghubung antaraplikasi |
| bandwidth | kuota lalu lintas data |
| responsive | tampilan menyesuaikan layar HP dan komputer |
| OTP | kode verifikasi sekali pakai |
| celah keamanan / vulnerability | kelemahan yang bisa dimanfaatkan orang untuk membobol |

## Untuk developer, biarkan istilah aslinya

API, endpoint, request, response, server, database, query, migration, deploy, build, branch, commit, merge, pull request, merge request, rebase, cache, queue, job, middleware, route, controller, token, framework, library, package, dependency, bug, test, unit test, lint, CI/CD, container, Docker, staging, production.

Menerjemahkan istilah ini justru memperlambat pembaca developer (*permintaan gabung* untuk *merge request* membuat orang berhenti dan menebak). Cukup pastikan kalimat di sekitarnya tetap bahasa Indonesia yang benar.

## Cara menulis istilah asing

- Kata kerja dari istilah asing: pakai awalan Indonesia dengan tanda hubung: *di-deploy*, *di-merge*, *men-deploy*. Kalau ada padanan yang lazim, utamakan padanannya: *diperbarui* (bukan *di-update*), *diunduh* (bukan *di-download*).
- Dalam dokumen resmi, istilah asing yang belum diserap ditulis miring: *pull request*. Di chat, README, dan komentar kode tidak perlu.
- Singkatan dijelaskan sekali saat pertama muncul kalau pembaca mungkin belum tahu: "OTP (kode verifikasi sekali pakai)".
- Jangan menerjemahkan nama produk, perintah, nama file, atau teks tombol yang memang tertulis dalam bahasa Inggris di aplikasinya. Tulis apa adanya agar pembaca bisa menemukannya: klik **Settings**, lalu **Billing**.
