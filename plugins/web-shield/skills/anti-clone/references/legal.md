# Bukti dan Jalur Hukum

Ini informasi umum, bukan nasihat hukum. Untuk kasus serius, sarankan user berkonsultasi dengan konsultan kekayaan intelektual atau advokat.

## Pasang sejak awal

- Footer: `© 2026 Nama/Perusahaan. Hak cipta dilindungi undang-undang.`
- Halaman Terms of Use: melarang scraping otomatis, penyalinan desain/kode/konten, dan penggunaan konten untuk melatih model AI tanpa izin tertulis.
- Komentar lisensi di file CSS/JS utama: `/*! © 2026 Nama. Dilarang menyalin tanpa izin. */` (komentar `/*!` biasanya dipertahankan minifier).
- Kode di GitHub: repo private, atau public dengan lisensi yang jelas. Repo tanpa lisensi berarti semua hak dilindungi.

## Simpan bukti kepemilikan

- Riwayat git (tanggal commit), file desain dengan riwayat versi (Figma), kontrak/invoice dengan klien.
- Snapshot publik bertanggal di Wayback Machine (`https://web.archive.org/save/https://domainanda.com`) setiap rilis besar.
- Indonesia: hak cipta timbul otomatis saat karya diwujudkan (UU No. 28 Tahun 2014 tentang Hak Cipta), termasuk program komputer. Pencatatan ciptaan di DJKI (e-hakcipta.dgip.go.id) tidak wajib, tapi memperkuat bukti.

## Kalau menemukan jiplakan

1. **Dokumentasikan**: screenshot bertanggal, URL, simpan HTML/CSS mereka, catat kesamaan spesifik (struktur, aset, teks, penanda unik/canary).
2. **Cari hosting**: `whois domainpenjiplak.com`, `dig +short domainpenjiplak.com`, lalu `whois <IP>` untuk melihat pemilik IP. Kalau di belakang Cloudflare, laporkan lewat formulir abuse Cloudflare (diteruskan ke hosting aslinya).
3. **Kirim takedown**:
   - Hosting di AS (Vercel, Netlify, GitHub Pages, AWS, dll.): DMCA notice ke kontak DMCA/abuse mereka (template di bawah).
   - Google Search: formulir permintaan penghapusan DMCA dari Google agar halaman jiplakan hilang dari hasil pencarian.
   - Hosting Indonesia: laporan pelanggaran hak cipta ke abuse hosting, dan somasi ke pemilik situs.
4. **Jangan membalas** dengan menyerang atau merusak situs mereka. Itu melanggar hukum.

## Template DMCA (bahasa Inggris, untuk hosting di AS)

```text
Subject: DMCA Takedown Notice

I am the copyright owner of the website https://ORIGINAL.com, including its design,
source code, text, and images.

The following material copies my work without authorization:
https://INFRINGING.com/...

Evidence of copying: [matching elements, unique marker "ws-xxxx", links to screenshots]

I have a good faith belief that use of the material in the manner complained of is not
authorized by the copyright owner, its agent, or the law.

The information in this notice is accurate, and under penalty of perjury, I am the owner,
or authorized to act on behalf of the owner, of the copyright that is allegedly infringed.

Name:
Address:
Email:
Phone:
Signature: /Full Name/
Date:
```
