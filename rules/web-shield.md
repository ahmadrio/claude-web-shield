# Standar keamanan web (web-shield)

Berlaku untuk setiap proyek web/API (Laravel, PHP, React, Next.js, Node, Go, dll.). Abaikan untuk proyek non-web.

- Saat menulis, mengubah, atau me-review kode web/API, pakai skill `web-shield:secure-web` sebagai standar default tanpa menunggu diminta.
- Saat membuat atau mengubah endpoint API (routes/api.php, controller API, route handler, Server Action, handler Go, GraphQL, webhook), pakai juga `web-shield:api-security`.
- Saat memperbaiki celah di kode yang sudah berjalan (hasil audit, temuan plugin security-guidance, /security-review, laporan bug), pakai `web-shield:safe-fix`: rekam baseline test dulu, perubahan minimal, bandingkan sesudahnya, dan laporkan dampaknya ke pengguna. Perbaikan keamanan tidak boleh merusak fitur yang sudah berjalan tanpa sepengetahuan user.
- Saat diminta me-review pull request / merge request / branch sebelum merge, pakai `web-shield:pr-review`.
- Saat menyiapkan website publik untuk production (landing page, company profile, toko online, portofolio), atau saat ada pembahasan scraping, bot AI, atau penjiplakan, pakai skill `web-shield:anti-clone`.
- Anggap penyerang memakai AI: semua endpoint akan ditemukan dan ID akan dienumerasi. Tidak ada keamanan lewat endpoint tersembunyi.
- Jangan menonaktifkan proteksi bawaan framework (CSRF, auto-escaping, middleware auth, verifikasi TLS, CORS ketat) tanpa izin eksplisit dan penjelasan risikonya.
- Secret (termasuk API key LLM) tidak boleh masuk kode, bundle frontend, atau git.
- Sebelum menyebut fitur auth, upload, pembayaran, fitur AI, atau endpoint publik "selesai": pastikan ada validasi input, otorisasi per resource, dan rate limit.
