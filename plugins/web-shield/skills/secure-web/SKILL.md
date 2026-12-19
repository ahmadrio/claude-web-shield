---
name: secure-web
description: Standar keamanan default untuk membangun, mengubah, dan mengaudit aplikasi web/API (Laravel, PHP, React/Vite, Next.js, Node/Express, Go/Gin, Docker, Nginx, VPS). Gunakan setiap kali menulis atau me-review kode web (endpoint, form, login/auth, upload, pembayaran/webhook, query database, konfigurasi deploy/server), dan saat diminta "audit keamanan", "cek celah", "security review", "hardening", "amankan website", "anti hack", "pentest", atau "OWASP".
argument-hint: "[audit] [folder-atau-url]"
---

# Secure Web

Standar ini berlaku otomatis. Tujuannya: tidak ada kode web dari sesi ini yang membawa celah yang sebenarnya bisa dicegah.

**Asumsikan penyerang memakai AI.** Mereka membaca bundle JS, source map, APK, sitemap, dan pesan error untuk memetakan semua endpoint, lalu mencoba variasi payload dan ID secara otomatis dalam hitungan menit. Akibatnya: endpoint "tersembunyi" tetap ditemukan, celah kecil cepat dirangkai jadi besar, dan rate limit, otorisasi per resource, serta error generik jadi wajib, bukan tambahan.

## Skill pendamping

- `web-shield:api-security`: aturan dan audit khusus API (OWASP API Top 10). Pakai juga saat menyentuh endpoint API.
- `web-shield:secure-desktop`: aplikasi desktop (macOS native/SwiftUI, Electron, Tauri) — penyimpanan secret, auto-update, perintah sistem, WebView.
- `web-shield:secure-mobile`: aplikasi mobile (Android, iOS, Flutter, React Native) — secret di APK, komponen exported, storage, WebView, TLS.
- `web-shield:safe-fix`: wajib saat memperbaiki celah di kode yang sudah berjalan, agar fitur tidak rusak.
- `web-shield:pr-review`: review pull request / merge request sebelum merge (GitHub, GitLab, atau branch lokal).

Peta cepat ancaman→kontrol untuk kelima permukaan (web, auth, API, desktop, mobile): [references/peta-ancaman-kontrol.md](references/peta-ancaman-kontrol.md).
- Plugin resmi `security-guidance` (dipasang oleh install.sh) me-review setiap edit dan commit Claude memakai panduan web-shield di `~/.claude/claude-security-guidance.md`. Kalau plugin itu memberi temuan, perbaiki dengan alur `safe-fix`.

## Mode kerja

- **Build** (default): saat menulis atau mengubah kode, terapkan Aturan Inti tanpa menunggu diminta. Celah di file yang sedang disentuh: perbaiki kalau kecil dan jelas. Kalau besar atau di luar scope, tulis di bagian **Catatan keamanan** di akhir jawaban (maksimal 3 poin, hanya yang butuh tindakan user).
- **Audit**: kalau argumen berisi `audit` (`$ARGUMENTS`) atau user minta audit/review keamanan, jalankan [Alur Audit](#alur-audit).
- **Memperbaiki temuan**: ikuti `web-shield:safe-fix` (baseline test, perubahan minimal, bandingkan sesudahnya).

## Langkah 1: kenali stack, baca referensi yang relevan saja

| Tanda di proyek | Baca |
| :- | :- |
| `composer.json` + `artisan` | [references/laravel.md](references/laravel.md) |
| `package.json` berisi `react`, `vite`, atau `next` | [references/frontend-nextjs.md](references/frontend-nextjs.md) |
| Express/Fastify/Nest/Hono, atau `go.mod` | [references/api-node-go.md](references/api-node-go.md) |
| `Dockerfile`, `docker-compose*.yml`, `nginx*.conf`, deploy ke VPS | [references/server-vps.md](references/server-vps.md) |
| Memanggil API LLM (`@anthropic-ai/sdk`, `openai`, `@google/genai`, `ai`, `openai-php/client`, `anthropic-sdk-go`), chatbot, RAG, agen | [references/ai-features.md](references/ai-features.md) |
| Mode audit | [references/audit-checklist.md](references/audit-checklist.md) ditambah referensi stack di atas |

## Aturan Inti (semua stack)

**Input dan output**
- Validasi semua input di server: tipe, panjang, format, whitelist nilai. Validasi di frontend hanya untuk UX.
- Query database selalu lewat parameter binding/ORM. Tidak ada input user yang disambung ke string SQL. Nama kolom untuk sort/filter: whitelist.
- Escape output sesuai konteks. HTML mentah hanya dari sumber terpercaya yang sudah disanitasi (HTMLPurifier/DOMPurify).
- Jangan jalankan input user lewat `eval`, template string, atau shell. Kalau perlu menjalankan perintah, pakai argumen terpisah (array), bukan string shell.

**Auth dan akses**
- Cek otorisasi di setiap endpoint, per resource (cegah IDOR): query selalu di-scope ke user/tenant pemilik, bukan hanya `findOrFail($id)`.
- Role admin dicek di server. Menyembunyikan menu bukan proteksi.
- Password memakai bcrypt/argon2 bawaan framework. Rate limit untuk login, OTP, reset password, form kontak, dan endpoint mahal.
- Cookie session: `HttpOnly`, `Secure`, `SameSite=Lax`. Regenerate session setelah login; logout benar-benar menghapus session/token.
- CSRF tetap aktif untuk form berbasis cookie.

**Data dan secret**
- Secret hanya di env atau secret manager. `.env` masuk `.gitignore`. Semua yang ada di bundle frontend dianggap publik.
- Mass assignment: whitelist field. Field seperti `role`, `user_id`, `price`, `status`, `balance` di-set manual di server.
- Response API hanya berisi field yang dibutuhkan (Resource/DTO). Jangan kirim hash password, token, atau data internal.
- Production: debug mati, pesan error generik, detail ke log. Jangan log password, token, OTP, atau data kartu.

**Upload file**
- Whitelist ekstensi dan cek MIME dari isi file, batasi ukuran, simpan dengan nama acak di storage privat (bukan folder publik yang bisa mengeksekusi script). SVG dari user dianggap berbahaya kecuali disanitasi.

**HTTP**
- HTTPS + HSTS. Security headers: CSP, `X-Content-Type-Options: nosniff`, `Referrer-Policy`, `X-Frame-Options`/`frame-ancestors`, `Permissions-Policy`. Sembunyikan versi server dan `X-Powered-By`.
- CORS: origin eksplisit. Jangan `*` bersama credentials.
- Pagination wajib punya batas maksimum. Body request punya batas ukuran.

**SSRF dan redirect**
- URL dari user yang di-fetch oleh server: whitelist host, tolak IP privat/loopback/metadata (`127.0.0.0/8`, `10.0.0.0/8`, `172.16.0.0/12`, `192.168.0.0/16`, `169.254.169.254`).
- Redirect hanya ke path relatif atau domain yang di-whitelist.

**Pembayaran dan webhook**
- Status bayar hanya dari webhook yang diverifikasi signature-nya (plus cek ulang ke API provider), bukan dari redirect browser. Harga dan total dihitung di server.
- Operasi saldo/stok/kupon pakai transaksi database + lock agar tidak bisa di-race.

**Dependency**
- Lockfile di-commit. Jalankan `composer audit`, `npm audit --omit=dev`, atau `govulncheck ./...` sebelum rilis. Cek nama package sebelum install (waspada typosquat dan nama package "halusinasi" AI yang lalu didaftarkan penyerang): pastikan package ada, populer, dan repo-nya jelas. Jangan tambah dependency tanpa alasan jelas.

**Fitur AI/LLM**
- Kunci API LLM hanya di server. Endpoint AI butuh login, rate limit, dan kuota per user. Output model diperlakukan sebagai input tidak tepercaya; tool calling dicek otorisasinya per user. Detail: [references/ai-features.md](references/ai-features.md).

## Larangan tanpa izin eksplisit user

Mematikan CSRF, auto-escaping, middleware auth, atau verifikasi TLS (`rejectUnauthorized: false`, `InsecureSkipVerify`, `verify=False`); melonggarkan CORS ke `*`; menaruh secret di kode, frontend, atau commit; menjalankan input user lewat eval/shell. Kalau user tetap meminta, jelaskan risikonya dalam 1–2 kalimat dan tawarkan alternatif aman sebelum mengerjakan.

## Alur Audit

1. Scan otomatis: `bash "${CLAUDE_SKILL_DIR}/scripts/scan.sh" <folder-proyek>`. Hasilnya kandidat. Buka setiap temuan dan pastikan memang bisa dieksploitasi sebelum dilaporkan.
2. Dependency: `composer audit`, `npm audit --omit=dev` (atau `pnpm audit --prod`), `govulncheck ./...` kalau tersedia. Cek versi framework terhadap advisory keamanan terbaru (cari di web kalau perlu).
3. Secret di riwayat git: `gitleaks git <folder> --redact` kalau `gitleaks` terpasang (v8.19+; versi lama: `gitleaks detect --source <folder> --redact`). Kalau tidak ada: `git -C <folder> log --all --oneline --name-only -G '(APP_KEY=base64:|sk_live_|sk-ant-api|AKIA[0-9A-Z]{16}|BEGIN [A-Z ]*PRIVATE KEY|Mid-server-)' | head -50`, lalu buka commit yang muncul. Secret yang pernah ter-commit wajib dirotasi, menghapus file saja tidak cukup.
4. Proyek dengan API (routes/api.php, route handler, server Go/Express): jalankan juga alur audit `web-shield:api-security`.
5. Review manual dengan [references/audit-checklist.md](references/audit-checklist.md). Prioritas: auth, otorisasi per resource, upload, query, endpoint publik, pembayaran.
6. Kalau ada URL production/staging milik user: `bash "${CLAUDE_SKILL_DIR}/scripts/check-headers.sh" https://domain`.
7. Laporan, urut dari paling parah:

| # | Severity | Lokasi | Masalah | Dampak | Perbaikan |
| :- | :- | :- | :- | :- | :- |

Severity: **Kritis** (akun/server bisa diambil alih atau data bocor tanpa login), **Tinggi**, **Sedang**, **Rendah**. Tutup dengan 3 perbaikan prioritas, sebutkan apa yang belum sempat dicek, lalu tawarkan untuk langsung memperbaiki lewat alur `web-shield:safe-fix`.

## Batasan

- Pengujian aktif (scan port, fuzzing, brute force, mencoba exploit) hanya ke localhost, staging, atau domain milik user, dan hanya kalau user memintanya.
- Jangan klaim "100% aman". Sebutkan apa yang sudah dicek dan apa yang belum.
