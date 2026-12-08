# Checklist OWASP API Security Top 10 (2023)

Tandai setiap poin: ✅ aman · ⚠️ perlu perbaikan · ❓ belum bisa dicek. Kolom "Cara uji" untuk sistem milik user saja.

## API1 Broken Object Level Authorization (BOLA / IDOR)

Celah API nomor satu. Penyerang mengganti ID di URL/body dan mendapat data orang lain. Dengan AI, enumerasi ID berurutan (`/orders/1001`, `/orders/1002`, …) atau UUID yang bocor di response lain jadi sangat cepat.

- [ ] Setiap endpoint yang menerima ID (path, query, body, header) mengecek kepemilikan/tenant di server.
- [ ] Cek berlaku juga untuk ID di dalam body (`{"address_id": 7}`), nested resource (`/users/{u}/posts/{p}`), file/attachment, dan ID di endpoint bulk (`ids[]=`).
- [ ] Respons untuk "bukan milikmu" sama dengan "tidak ada" (404), agar tidak bisa dipakai menebak.
- [ ] ID acak (UUID/ULID) dipakai untuk resource sensitif, tapi tetap dianggap bukan pengganti otorisasi.

Cara uji: login sebagai A dan B. Ambil ID resource milik A, panggil dengan token B. Ulangi untuk GET, PUT/PATCH, DELETE, dan endpoint download.

## API2 Broken Authentication

- [ ] Login, OTP, reset password, refresh token diberi rate limit per akun dan per IP, plus penundaan bertahap. Credential stuffing sekarang otomatis dan murah.
- [ ] Pesan error login seragam; endpoint "cek email terdaftar" tidak bisa dipakai enumerasi tanpa batas.
- [ ] JWT: signature diverifikasi, algoritma dikunci, `exp` pendek, `iss`/`aud` dicek, secret ≥ 32 byte acak. Token bisa dicabut (logout, ganti password).
- [ ] Token API (Sanctum/personal access token) punya kedaluwarsa dan abilities minimal; tidak dikirim lewat query string.
- [ ] OTP: 6 digit, sekali pakai, kedaluwarsa ≤ 5 menit, maksimal ±5 percobaan lalu kunci.
- [ ] Endpoint ganti email/password/nomor HP meminta password lama atau OTP.

## API3 Broken Object Property Level Authorization

Gabungan "mass assignment" dan "excessive data exposure".

- [ ] Request: hanya field whitelist yang diterima. Field sensitif di-set server.
- [ ] Response: field eksplisit lewat Resource/DTO. Cek juga respons error, relasi yang ikut ter-load (`with('user')`), dan data di props Inertia/Next.
- [ ] Field per role: admin boleh melihat `email` user lain, user biasa tidak.

Cara uji: kirim `{"role":"admin","is_admin":true,"price":1}` ke endpoint update profil/order; cek apakah tersimpan. Bandingkan field di response dengan yang dipakai UI.

## API4 Unrestricted Resource Consumption

- [ ] Rate limit global dan per endpoint mahal.
- [ ] `per_page`/`limit` dibatasi maksimum (mis. 100). Filter tanggal dibatasi rentangnya.
- [ ] Batas ukuran body JSON, upload, jumlah item batch, dan panjang string.
- [ ] Timeout ke database dan layanan luar. Endpoint export/laporan berat lewat queue.
- [ ] Endpoint yang memakan biaya (SMS/WA, email, LLM, ongkir API berbayar) punya kuota per user per hari.
- [ ] GraphQL: batas depth, complexity, dan jumlah alias/batching.

## API5 Broken Function Level Authorization (BFLA)

- [ ] Semua endpoint admin di grup route dengan middleware role/permission, ditambah Policy.
- [ ] Endpoint yang "hanya dipanggil oleh admin panel" tetap dicek di server.
- [ ] Mengganti method (GET → DELETE) atau path (`/api/users` → `/api/admin/users`) tidak membuka akses.

Cara uji: panggil setiap endpoint admin dengan token user biasa; harus 403.

## API6 Unrestricted Access to Sensitive Business Flows

Bot (sering dibantu AI) menyalahgunakan alur yang sah: borong stok/tiket, spam voucher, register massal, scraping harga, spam OTP untuk menguras saldo SMS.

- [ ] Alur bernilai diberi batas per akun/perangkat/IP, CAPTCHA/Turnstile pada titik rawan, dan deteksi pola (banyak akun dari satu IP/perangkat).
- [ ] Kupon/voucher sekali pakai per user, dicek dalam transaksi dengan lock.
- [ ] Checkout memakai idempotency key; stok dikurangi atomik.

## API7 Server Side Request Forgery (SSRF)

- [ ] Fitur "ambil dari URL" (avatar dari URL, preview link, webhook tujuan user, import file, fetch oleh agen AI) memakai whitelist host atau resolver yang menolak IP privat, loopback, link-local, dan metadata cloud (`169.254.169.254`), termasuk setelah redirect dan DNS rebinding.
- [ ] Hanya skema `http`/`https`; redirect dibatasi; timeout dan ukuran respons dibatasi.

## API8 Security Misconfiguration

- [ ] CORS origin eksplisit; tidak memantulkan `Origin` apa pun bersama `Access-Control-Allow-Credentials: true`.
- [ ] Debug mati; error tanpa stack trace/SQL/path.
- [ ] Header keamanan dan HTTPS; method yang tidak dipakai (TRACE) ditolak.
- [ ] Dokumentasi API dan GraphQL introspection/playground tidak publik di production.

## API9 Improper Inventory Management

- [ ] Ada daftar endpoint dan versi aktif. Versi lama dimatikan atau punya kontrol keamanan yang sama.
- [ ] Endpoint staging/dev/debug (`/api/test`, `/api/debug`, route bawaan starter kit yang tidak dipakai) tidak ada di production.
- [ ] Endpoint yang tersembunyi dari UI tetap diamankan; bundle JS dan APK dianggap peta lengkap API.

## API10 Unsafe Consumption of APIs

- [ ] Data dari API pihak ketiga (payment, ongkir, WA gateway, LLM) divalidasi skemanya sebelum disimpan/ditampilkan.
- [ ] Callback/webhook diverifikasi signature (HMAC constant-time), timestamp, dan anti replay; status dicek ulang ke API provider.
- [ ] TLS diverifikasi; timeout dan retry terbatas; redirect dari API luar tidak diikuti membabi buta.
- [ ] Output LLM diperlakukan sebagai input tidak tepercaya (lihat `secure-web/references/ai-features.md`).
