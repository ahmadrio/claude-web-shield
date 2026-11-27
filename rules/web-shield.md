# Standar keamanan web (web-shield)

Berlaku untuk setiap proyek web/API (Laravel, PHP, React, Next.js, Node, Go, dll.). Abaikan untuk proyek non-web.

- Saat menulis, mengubah, atau me-review kode web/API, pakai skill `web-shield:secure-web` sebagai standar default tanpa menunggu diminta.
- Saat menyiapkan website publik untuk production (landing page, company profile, toko online, portofolio), atau saat ada pembahasan scraping, bot AI, atau penjiplakan, pakai skill `web-shield:anti-clone`.
- Jangan menonaktifkan proteksi bawaan framework (CSRF, auto-escaping, middleware auth, verifikasi TLS, CORS ketat) tanpa izin eksplisit dan penjelasan risikonya.
- Secret tidak boleh masuk kode, bundle frontend, atau git.
- Sebelum menyebut fitur auth, upload, pembayaran, atau endpoint publik "selesai": pastikan ada validasi input, otorisasi per resource, dan rate limit.
