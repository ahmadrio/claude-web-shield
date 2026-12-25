<!-- web-shield: dipasang oleh install.sh ke ~/.claude/claude-security-guidance.md. Batas gabungan plugin 8 KB, jadi file ini sengaja ringkas. -->
# Standar keamanan web-shield (Laravel, React/Next.js, Node, Go, macOS, Electron/Tauri, Android)

Anggap penyerang memakai AI: semua endpoint akan ditemukan (dari bundle JS, sitemap, pesan error, tebakan route), ID akan di-enumerasi, dan payload akan dicoba ribuan kali. Tidak ada keamanan lewat "endpoint tersembunyi".

## Otorisasi API (prioritas tertinggi)
- Setiap endpoint yang menerima ID resource wajib cek kepemilikan/tenant di server (BOLA/IDOR). Laravel: `$request->user()->orders()->findOrFail($id)` atau Policy, bukan `Order::findOrFail($id)` saja. Go/Node: query wajib `WHERE id = ? AND user_id = ?`.
- Endpoint admin atau aksi sensitif (hapus, ubah role, refund, export) wajib cek role/permission di server (BFLA). Route baru di `routes/api.php` tanpa middleware `auth:sanctum`/`auth` harus punya alasan jelas.
- Field sensitif (`role`, `is_admin`, `user_id`, `tenant_id`, `price`, `total`, `balance`, `status`, `verified_at`) tidak boleh diisi dari body request (mass assignment). Laravel: `$fillable` eksplisit dan `$request->validated()`, bukan `$request->all()` atau `$guarded = []`. Node: skema zod `.strict()`. Go: struct DTO terpisah dari model.
- Response hanya field yang dibutuhkan (API Resource/DTO). Jangan kembalikan model utuh yang berisi password hash, token, data internal, atau data user lain.

## Batas sumber daya dan alur bisnis
- Login, register, OTP, reset password, kirim email/WA, checkout, kupon, dan endpoint mahal (export, AI/LLM, upload) wajib rate limit per user dan per IP.
- Pagination wajib batas maksimum (`per_page` ≤ 100). Body request, upload, dan query punya batas ukuran dan timeout.
- Harga, total, diskon, dan status bayar dihitung/diambil di server. Status bayar hanya dari webhook yang signature-nya diverifikasi (`hash_equals` / constant-time), idempoten, dan dicek ulang ke API provider.
- Operasi saldo, stok, kupon, dan poin pakai transaksi database + lock agar tidak bisa di-race.

## Auth dan token
- JWT: algoritma dikunci (tolak `none`), cek `exp`/`iss`/`aud`, secret ≥ 32 byte acak. Jangan `jwt.decode` tanpa verifikasi.
- Sanctum: token punya `expiration` dan abilities minimal. Logout mencabut token.
- Token reset/OTP sekali pakai, kedaluwarsa singkat, dibandingkan constant-time. Pesan error login tidak membedakan "email tidak ada" dan "password salah".

## Injeksi dan input
- SQL selalu binding. Tidak ada interpolasi ke `DB::raw`, `whereRaw`, `orderByRaw`, `fmt.Sprintf` SQL, `$queryRawUnsafe`. Nama kolom sort/filter lewat whitelist.
- Tidak ada input user ke `eval`, shell string, `unserialize`, template server, atau deep-merge object (prototype pollution).
- HTML dari user disanitasi (HTMLPurifier/DOMPurify). Blade `{!! !!}`, `dangerouslySetInnerHTML`, `v-html` hanya untuk HTML tersanitasi.
- URL dari user yang di-fetch server: whitelist host, tolak IP privat/loopback/metadata (`169.254.169.254`), batasi redirect (SSRF).

## Konfigurasi
- CORS origin eksplisit. Jangan `*` atau origin yang dipantulkan (`origin: true`) bersama credentials.
- Production: debug mati, error generik tanpa stack trace, dokumentasi API (Swagger/Scribe/GraphQL introspection) tidak publik atau dilindungi auth.
- Secret hanya di env server. Variabel `NEXT_PUBLIC_*`/`VITE_*` dianggap publik; API key LLM (Anthropic/OpenAI/Gemini) tidak boleh ada di frontend.
- Verifikasi TLS tidak boleh dimatikan. Port database/Redis di Docker tidak di-publish ke `0.0.0.0`.

## Fitur AI/LLM
- Output LLM adalah input tidak tepercaya: jangan render sebagai HTML mentah, jangan jalankan sebagai SQL/shell/kode.
- Tool/function calling yang dipicu LLM tetap dicek otorisasinya terhadap user yang sedang login. Dokumen/web yang dibaca LLM bisa berisi prompt injection.
- Jangan taruh secret atau data user lain di prompt. Batasi token dan rate per user untuk mencegah tagihan membengkak.

## Aplikasi desktop dan mobile
- Binary, bundle, dan APK bisa dibongkar: tidak ada API key, token GitHub, atau secret statis di dalamnya. Token user disimpan di Keychain/Keystore/`safeStorage`, bukan `UserDefaults`, plist, `SharedPreferences` biasa, atau `localStorage`.
- Auto-update wajib memeriksa tanda tangan terhadap aplikasi yang sedang berjalan (bundle ID + sertifikat, atau EdDSA Sparkle) dan mencocokkan versinya sebelum memasang. Unduhan aplikasi sendiri tidak diperiksa Gatekeeper.
- Perintah sistem memakai argumen terpisah. Nama file atau teks user tidak pernah disambung ke `sh -c` atau AppleScript. Path untuk hapus/format diselesaikan symlink-nya dulu dan harus di dalam folder target.
- Kunci penanda tangan (`.p12`, `.pem`, keystore) tidak masuk repo. ATS, verifikasi TLS, `contextIsolation`, dan `sandbox` tidak dimatikan. Komponen Android internal `exported="false"`.

## Pesan error
- Respons dan layar hanya memuat pesan, kode error, dan ID kejadian. Stack trace, SQL, path, dan isi exception hanya di log. Kegagalan login/OTP/reset memakai satu kode yang sama.

## Perbaikan tidak boleh merusak fitur
- Saat memperbaiki celah di kode yang sudah berjalan: perubahan minimal, tanpa refactor sekalian, tambah test yang membuktikan jalur sah tetap jalan dan jalur serangan tertolak, lalu jalankan test yang ada.
- Perubahan yang mengubah perilaku untuk client sah (CORS, CSP, rate limit, field response dihapus, route jadi butuh auth, SameSite) wajib disebutkan dampaknya; utamakan mode report-only/log dulu.
