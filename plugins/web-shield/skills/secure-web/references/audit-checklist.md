# Checklist Audit (berbasis OWASP Top 10:2025)

Tandai setiap poin: ✅ aman · ⚠️ perlu perbaikan · ❓ belum bisa dicek.

## A01 Broken Access Control (termasuk SSRF)
- [ ] Setiap route butuh auth kecuali yang memang publik (`php artisan route:list`, atau baca file router).
- [ ] Otorisasi per resource: ganti ID di URL/body ke milik user lain, aksesnya ditolak.
- [ ] Role admin dicek di server, bukan hanya di UI.
- [ ] Mass assignment field sensitif (`role`, `user_id`, `price`, `status`) tertutup.
- [ ] CORS memakai origin eksplisit.
- [ ] Server-side fetch URL dari user: whitelist host, IP privat dan metadata ditolak.
- [ ] File privat tidak bisa diakses langsung lewat URL.

## A02 Security Misconfiguration
- [ ] Debug mati, error generik, stack trace tidak bocor.
- [ ] HTTPS + HSTS dan security headers terpasang.
- [ ] `.env`, `.git`, backup (`*.sql`, `*.zip`), dan log tidak bisa diakses lewat web.
- [ ] Panel dev (Telescope, Horizon, phpMyAdmin, Adminer, Swagger) tidak terbuka ke publik.
- [ ] Port database/Redis tidak terbuka ke internet.
- [ ] Cookie memakai `Secure`, `HttpOnly`, `SameSite`.

## A03 Software Supply Chain Failures
- [ ] Lockfile di-commit. Audit dependency bersih dari temuan Kritis/Tinggi.
- [ ] Framework dan runtime (Laravel, PHP, Next.js, React, Node, Go) di versi yang masih mendapat patch keamanan.
- [ ] Pipeline CI (kalau ada) tidak membocorkan secret; image dan skrip pihak ketiga di-pin.
- [ ] Tidak ada package asing atau typosquat.

## A04 Cryptographic Failures
- [ ] Password memakai bcrypt/argon2.
- [ ] Data sensitif (NIK, nomor rekening) dienkripsi kalau perlu. Semua trafik lewat HTTPS.
- [ ] Secret, `APP_KEY`, dan JWT secret kuat dan tidak ada di repo, termasuk di riwayat git (`git log -p -S 'KATA_KUNCI'`).

## A05 Injection
- [ ] Semua query memakai parameter. Raw query memakai binding.
- [ ] Output di-escape. Tidak ada HTML dari user tanpa sanitasi.
- [ ] Tidak ada eval/exec/shell dengan input user.
- [ ] Header injection (CRLF) di redirect, header, dan email dicegah.

## A06 Insecure Design
- [ ] Rate limit untuk login, OTP, reset password, form kontak, dan endpoint mahal.
- [ ] Logika bisnis tidak bisa diakali: harga/qty dari client, kupon dipakai berulang, race condition saldo/stok (pakai transaksi + lock).
- [ ] Status pembayaran dari webhook terverifikasi, bukan dari redirect browser.

## A07 Authentication Failures
- [ ] Session di-regenerate setelah login, logout menghapus session/token.
- [ ] Token reset password sekali pakai dan kedaluwarsa.
- [ ] MFA untuk akun admin bila memungkinkan.

## A08 Software or Data Integrity Failures
- [ ] Webhook diverifikasi signature-nya.
- [ ] Tidak ada deserialisasi data dari user (`unserialize`, pickle, dsb.).
- [ ] Script dari CDN pihak ketiga memakai SRI atau di-host sendiri.
- [ ] Upload: tipe dan ukuran divalidasi, nama acak, tidak bisa dieksekusi.

## A09 Logging & Alerting Failures
- [ ] Login gagal, perubahan role, dan akses ditolak tercatat di log, tanpa password/token.
- [ ] Ada alert sederhana (lonjakan error, login admin dari tempat baru).

## A10 Mishandling of Exceptional Conditions
- [ ] Error di pengecekan izin tidak berakhir "fail open" (akses tetap diberikan).
- [ ] Timeout dan batas (ukuran body, upload, query) terpasang.
- [ ] Transaksi database di-rollback kalau proses gagal di tengah.

## API (detail: skill `web-shield:api-security`)
- [ ] Inventaris endpoint lengkap; versi lama dan route debug/test tidak hidup di production.
- [ ] Setiap endpoint ber-ID lolos uji dua akun (token B ke resource A → 403/404).
- [ ] Response lewat Resource/DTO; tidak ada field rahasia.
- [ ] Dokumentasi API dan GraphQL introspection tidak publik.

## Fitur AI/LLM (detail: [ai-features.md](ai-features.md))
- [ ] Kunci API LLM hanya di server; endpoint AI butuh login, rate limit, dan kuota.
- [ ] Output model tidak dirender sebagai HTML mentah dan tidak dieksekusi.
- [ ] Tool calling dicek otorisasinya per user; dokumen RAG difilter per hak akses.
