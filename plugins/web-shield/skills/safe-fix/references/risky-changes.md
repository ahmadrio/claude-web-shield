# Perubahan keamanan yang sering merusak fitur

Setiap baris: apa yang bisa rusak, cara mengecek sebelum rilis, dan cara rilis aman.

## HTTP dan browser

| Perubahan | Yang bisa rusak | Cek dulu | Rilis aman |
| :- | :- | :- | :- |
| CSP baru/diperketat | Inline script, Google Analytics/Tag Manager, Midtrans Snap, reCAPTCHA/Turnstile, font/gambar CDN, Livewire/Alpine, Vite dev | Daftar semua domain script/style/img/frame/connect yang dipakai halaman | `Content-Security-Policy-Report-Only` dulu, kumpulkan pelanggaran, baru tegakkan |
| CORS dipersempit | Frontend di domain/subdomain lain, aplikasi mobile web view, preview Vercel, localhost dev | Daftar origin sah dari env/deploy | Ambil origin dari env (`CORS_ALLOWED_ORIGINS`), sertakan semua origin sah |
| `SameSite=Strict` | Kembali dari payment gateway/OAuth (Midtrans, Google login) jadi logout | Alur redirect dari domain luar | Pakai `Lax` (cukup untuk CSRF umum) |
| HSTS `includeSubDomains`/`preload` | Subdomain yang masih HTTP | Daftar semua subdomain | Mulai `max-age=300` tanpa subdomain, naikkan bertahap |
| `X-Frame-Options: DENY` | Halaman yang sengaja di-embed (widget, iframe internal) | Cari pemakaian iframe | `SAMEORIGIN` atau `frame-ancestors` dengan daftar domain |
| Cookie `Secure` | Login di lingkungan lokal HTTP | `.env` lokal | Atur via env (`SESSION_SECURE_COOKIE`), true hanya di production |

## Auth dan sesi

| Perubahan | Yang bisa rusak | Cek dulu | Rilis aman |
| :- | :- | :- | :- |
| Route jadi butuh auth | Halaman/endpoint publik yang memang sah (landing, webhook, cron, health check) | Siapa pemanggilnya: frontend publik, layanan luar | Pindahkan hanya route yang memang privat; webhook pakai signature, bukan auth user |
| Rate limit baru | User di balik NAT kantor/kampus/operator seluler berbagi IP, aplikasi mobile yang polling, import massal | Trusted proxies benar; pola trafik normal dari log | Kunci per user+IP untuk login, mulai longgar (mis. 120/menit API umum), pantau 429 di log |
| Token kedaluwarsa (Sanctum/JWT) | Aplikasi mobile tanpa alur refresh jadi logout paksa | Apakah client punya refresh/relogin | Kedaluwarsa panjang dulu untuk token lama, umumkan, atau sediakan refresh token |
| Regenerate session / invalidate token saat ganti password | User lain di perangkat lain ikut logout (memang tujuannya) | - | Sebutkan di laporan sebagai perubahan perilaku |
| Policy/Gate ditambahkan | Admin/staff yang tadinya bisa akses jadi 403 | Daftar role yang sah memakai endpoint | Policy dengan `before()` untuk super admin; test untuk setiap role sah |

## Data dan response

| Perubahan | Yang bisa rusak | Cek dulu | Rilis aman |
| :- | :- | :- | :- |
| Field dihapus dari response (API3) | Frontend/mobile yang membaca field itu | `rg "nama_field"` di frontend; tanya soal client mobile | Hapus field sensitif saja; field lain biarkan, atau versi baru endpoint |
| `$fillable` diperketat / DTO whitelist | Form admin, seeder, factory, import yang mengisi field itu | `rg "create\(|update\("` untuk model terkait | Field sensitif di-set eksplisit di service/admin controller; jalankan seeder & factory di test |
| Pagination dibatasi maksimum | Fitur export/"tampilkan semua" yang minta `per_page=10000` | Cari pemanggil dengan per_page besar | Export lewat job/queue terpisah |
| Validasi input diperketat | Data lama yang tidak lolos aturan baru saat diedit | Cek data existing (`select ... where ...`) | Validasi ketat untuk input baru; migrasi data lama terpisah |
| Escape output (`{!! !!}` → `{{ }}`) | Konten HTML sah (artikel, deskripsi produk) tampil sebagai teks mentah | Kolom mana berisi HTML sah | Sanitasi (`clean()`/DOMPurify) alih-alih escape total |
| Upload: whitelist MIME/ukuran | Format yang sah dipakai user (HEIC dari iPhone, PDF besar) | Statistik file yang sudah ada | Whitelist berdasar data nyata; pesan error jelas |

## Infra dan dependency

| Perubahan | Yang bisa rusak | Cek dulu | Rilis aman |
| :- | :- | :- | :- |
| Port DB/Redis tidak di-publish | Tool admin dari laptop (TablePlus/DBeaver), app lain di host | Siapa yang konek ke port itu | `127.0.0.1:5432:5432` + SSH tunnel |
| Trusted proxies diubah | Rate limit, `isSecure()`, URL HTTPS, IP di log | Topologi: Cloudflare → Nginx → app | Uji di staging, cek `request()->ip()` dan skema URL |
| Upgrade framework/dependency | Breaking change API | Changelog/upgrade guide | Patch/minor terdekat yang memperbaiki CVE; test lengkap |
| Debug dimatikan | Developer kehilangan error detail | Logging/Sentry terpasang | Pastikan error tetap tercatat di log/Sentry |

## Prinsip toggle

Untuk perubahan Berdampak, sediakan saklar env agar bisa dimatikan tanpa deploy ulang kode:

```php
// config/security.php
return ['enforce_csp' => env('SECURITY_ENFORCE_CSP', false)];
```

```ts
const enforce = process.env.SECURITY_ENFORCE_CORS === 'true'
```

Setelah stabil (tidak ada keluhan/pelanggaran di log), jadikan default aktif dan hapus saklarnya di rilis berikut.
