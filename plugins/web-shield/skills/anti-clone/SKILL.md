---
name: anti-clone
description: Lindungi website dari penjiplakan template/konten oleh AI dan scraper. Blokir crawler dan agen AI (robots.txt, Nginx, middleware Laravel, proxy/middleware Next.js, Vercel Firewall, Cloudflare), anti-scraping, matikan source map, obfuscation, deteksi kloning (canary), watermark, dan bukti hukum (hak cipta, DMCA). Gunakan saat diminta "blokir bot AI", "anti scraping", "lindungi template", "jangan sampai ditiru/di-copy", "proteksi konten", "block GPTBot/ClaudeBot", atau saat menyiapkan website publik (landing page, company profile, portofolio, toko online) untuk production.
argument-hint: "[training|clone|strict] [url]"
---

# Anti-Clone

## Sampaikan batasannya sekali, dengan jujur

HTML, CSS, dan JS yang tampil di browser selalu bisa dibaca, dan siapa pun bisa screenshot halaman lalu menyuruh AI membuat ulang tampilannya. Itu tidak bisa diblokir. Skill ini menargetkan tiga hal yang bisa dikendalikan:

1. Penyalinan otomatis (crawler AI, agen AI, scraper) diblokir dan dipersulit.
2. Aset bernilai (logika bisnis, data, gambar resolusi penuh, kode yang mudah dibaca) tidak ikut terbawa.
3. Ada bukti kepemilikan dan jalur hukum kalau situs tetap dijiplak.

Jangan menjanjikan "tidak bisa di-copy". Jangan menyarankan trik yang mudah dilewati dan merusak UX (blok klik kanan, blok seleksi teks, deteksi DevTools). Kalau user tetap memintanya, kerjakan dan sebutkan bahwa itu hanya penghalang ringan.

## Langkah 1: tentukan level

Pakai level dari argumen (`$ARGUMENTS`). Kalau tidak ada, tanyakan sekali. Kalau tidak bisa bertanya, pakai `clone` dan sebutkan dampaknya.

| Level | Yang diblokir | Dampak |
| :- | :- | :- |
| `training` | Crawler pelatihan model: GPTBot, ClaudeBot, CCBot, Google-Extended, Bytespider, Meta-ExternalAgent, dll. | Situs tetap bisa muncul dan dikutip di ChatGPT/Claude/Perplexity search |
| `clone` (default) | `training` + agen AI dan alat scraping yang membuka halaman atas perintah orang ("tiru website ini"): ChatGPT-User, Claude-User, Perplexity-User, Firecrawl, Crawl4AI, Apify, Scrapy, Cursor, Devin, dll. | Indexer AI search masih boleh masuk. AI coding tools milik user sendiri juga ikut terblokir saat membuka situs ini |
| `strict` | Semua bot di daftar ai.robots.txt (±200), termasuk indexer AI search | Situs tidak muncul di jawaban AI search |

Googlebot, Bingbot, Applebot, dan facebookexternalhit (preview link Facebook/Messenger) tidak pernah diblokir oleh skill ini karena memblokirnya merusak SEO dan preview link.

## Langkah 2: buat daftar bot

```bash
bash "${CLAUDE_SKILL_DIR}/scripts/ai-bots.sh" <level> <format> [--update]
```

Format: `robots`, `nginx`, `php` (config Laravel), `ts` (Next.js/Node), `regex`, `list`. `--update` memakai daftar terbaru dari github.com/ai-robots-txt/ai.robots.txt. Tanpa itu, script memakai snapshot bawaan.

## Langkah 3: pasang berlapis

Pilih sesuai stack. Kode lengkap ada di [references/blocking.md](references/blocking.md).

1. **robots.txt**: sinyal yang dipatuhi bot yang sopan. Gabungkan dengan robots.txt yang sudah ada, jangan hapus aturan `User-agent: *` dan `Sitemap:`.
2. **Blokir di server** berdasarkan User-Agent (tetap berlaku walau bot mengabaikan robots.txt): Nginx `map`, middleware Laravel, `proxy.ts`/`middleware.ts` Next.js. `/robots.txt` tetap bisa diakses.
3. **Edge/CDN**, paling kuat karena bisa mendeteksi bot yang menyamar sebagai browser: Cloudflare atau Vercel Firewall. Tulis langkah dashboard untuk user. Claude tidak bisa mengubah dashboard mereka.
4. **Rate limit dan anti-scraping**: rate limit per IP di halaman dan API, Turnstile/captcha di form, pagination dengan batas, data bernilai di balik login.

## Langkah 4: kurangi yang bisa dicuri

- Source map production mati (Vite `build.sourcemap: false`, Next `productionBrowserSourceMaps: false`). Komentar dan kode mati tidak ikut ke bundle.
- Logika bernilai (kalkulasi harga, algoritma, data mentah) dipindah ke server/API. Frontend hanya menampilkan hasil.
- Obfuscation JS hanya untuk modul proprietary (`javascript-obfuscator` atau plugin Vite/webpack-nya). Sebutkan dampaknya ke ukuran bundle dan performa, dan bahwa obfuscation tidak melindungi desain HTML/CSS.
- Gambar bernilai (foto produk, desain, karya portofolio): tampilkan versi resolusi web + watermark, simpan file asli di storage privat, aktifkan hotlink protection.
- API publik tidak mengembalikan seluruh data sekaligus.

## Langkah 5: pasang deteksi kloning

Detail di [references/blocking.md](references/blocking.md) bagian "Deteksi kloning":
- Script domain-lock: mengirim laporan ke endpoint milik user kalau halaman berjalan di domain yang tidak terdaftar.
- CSS canary: `background-image` ke URL canary milik user. Header Referer di log menunjukkan domain penjiplak.
- Penanda unik (atribut `data-*`) untuk dicari berkala di Google/GitHub.

Hanya mengirim laporan atau menampilkan pemberitahuan. Jangan buat kode yang merusak situs atau perangkat pengunjung situs kloningan.

## Langkah 6: siapkan bukti dan jalur hukum

Lihat [references/legal.md](references/legal.md): footer hak cipta, Terms of Use yang melarang scraping dan pelatihan AI, bukti kepemilikan, template DMCA, dan pencatatan ciptaan di DJKI. Sebutkan bahwa ini bukan nasihat hukum.

## Langkah 7: verifikasi

```bash
bash "${CLAUDE_SKILL_DIR}/scripts/check-ai-block.sh" https://domainanda.com
```

Script mengecek robots.txt dan respons server untuk beberapa User-Agent bot AI dibanding browser biasa. Hanya untuk situs milik user.

## Laporan ke user

Ringkas: level yang dipakai, file yang diubah, langkah dashboard yang harus mereka klik sendiri (Cloudflare/Vercel), hasil verifikasi, dan batasan yang tersisa.
