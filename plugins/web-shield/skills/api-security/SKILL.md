---
name: api-security
description: Standar dan audit keamanan khusus API (REST, GraphQL, webhook, API untuk aplikasi mobile/SPA) berbasis OWASP API Security Top 10 (2023), untuk Laravel (Sanctum/Passport), Node (Express/Nest/Next route handler), dan Go (net/http, Gin, Echo, Fiber). Gunakan saat membuat atau mengubah endpoint API, auth token/JWT, route group, controller API, resource/DTO response, pagination, rate limit, webhook, atau saat diminta "audit API", "review API", "cek endpoint", "IDOR", "BOLA", "API bocor", "API dijebol", "rate limit", "OWASP API".
argument-hint: "[audit] [folder] [url-api]"
---

# API Security

API adalah pintu yang paling sering dijebol karena tidak punya "tampilan" yang membatasi apa yang bisa diklik. Penyerang sekarang memakai AI untuk membaca bundle JavaScript/APK, menemukan semua endpoint, menebak ID, dan mencoba ribuan variasi payload dalam hitungan menit. Jadi anggap setiap endpoint sudah diketahui penyerang, termasuk yang tidak dipakai di UI.

Skill ini melengkapi `web-shield:secure-web` (aturan umum web). Kalau keduanya relevan, pakai keduanya.

## Mode kerja

- **Build** (default): saat menulis atau mengubah endpoint, terapkan [Aturan Wajib per Endpoint](#aturan-wajib-per-endpoint). Celah kecil di file yang disentuh: perbaiki. Celah besar atau di luar scope: tulis di **Catatan keamanan** (maksimal 3 poin).
- **Audit**: kalau `$ARGUMENTS` berisi `audit` atau user minta audit/review API, jalankan [Alur Audit](#alur-audit).
- **Memperbaiki kode yang sudah berjalan**: ikuti `web-shield:safe-fix` agar perbaikan tidak merusak client (web, mobile, integrasi pihak ketiga).

## Baca referensi yang relevan saja

| Tanda di proyek | Baca |
| :- | :- |
| Selalu (mode audit) | [references/owasp-api-top10.md](references/owasp-api-top10.md) |
| `artisan` + `routes/api.php`, Sanctum/Passport | [references/laravel-api.md](references/laravel-api.md) |
| Express/Nest/Fastify/Hono, Next.js `app/api` atau Server Actions, `go.mod`, GraphQL | [references/node-go-graphql.md](references/node-go-graphql.md) |

## Aturan Wajib per Endpoint

Sebelum menyebut endpoint selesai, semua poin ini harus terjawab "ya":

1. **Siapa yang boleh memanggil?** Auth middleware terpasang di level route group, bukan diingat satu per satu. Endpoint publik ditandai jelas dan sengaja.
2. **Resource ini milik siapa?** Setiap ID dari path, query, atau body dicek kepemilikan/tenant-nya di server (BOLA, API1). Query di-scope ke user: `$request->user()->orders()->findOrFail($id)`, `WHERE id = $1 AND user_id = $2`. Kalau tidak ditemukan, balas 404 (jangan bedakan "tidak ada" dan "bukan milikmu").
3. **Aksi ini boleh untuk role ini?** Endpoint admin, hapus, ubah role, refund, export, impersonate dicek permission-nya di server (BFLA, API5). Mengganti `GET` jadi `DELETE` atau `/user/` jadi `/admin/` tidak boleh membuka akses.
4. **Field mana yang boleh diubah client?** Input lewat whitelist/DTO. `role`, `is_admin`, `user_id`, `tenant_id`, `price`, `total`, `balance`, `status`, `email_verified_at` tidak pernah diambil dari body (mass assignment, API3).
5. **Field mana yang dikirim balik?** Response lewat Resource/DTO dengan field eksplisit. Tidak ada model utuh, hash password, token, field internal, atau data user lain (API3).
6. **Berapa banyak dan seberapa sering?** Rate limit per user dan per IP; pagination dengan batas maksimum; batas ukuran body/upload; timeout (API4). Endpoint dengan efek nyata (OTP, email/WA, checkout, kupon, voting, register, AI/LLM) diberi batas alur bisnis tambahan (API6).
7. **Input apa yang diterima?** Validasi tipe, panjang, format di server; tolak field tak dikenal. SQL selalu binding.
8. **Data dari pihak lain dipercaya?** Webhook diverifikasi signature + idempoten; respons API pihak ketiga (payment, LLM, ongkir) divalidasi sebelum dipakai (API10). URL dari user yang di-fetch server dicegah SSRF (API7).
9. **Errornya bocor?** Error generik untuk client (tanpa stack trace, SQL, path). Detail ke log, tanpa token/password.

## Larangan tanpa izin eksplisit user

Menghapus auth dari route yang sebelumnya terlindungi; membuka dokumentasi API (Swagger, Scribe, GraphQL introspection/playground) di production tanpa auth; CORS `*` atau origin dipantulkan bersama credentials; JWT tanpa verifikasi signature atau dengan algoritma `none`; mematikan rate limit login/OTP. Kalau user tetap meminta, jelaskan risikonya dalam 1–2 kalimat dan tawarkan alternatif aman.

## Alur Audit

1. **Inventaris endpoint** (API9). Laravel: `php artisan route:list --json` (script di bawah memakainya otomatis). Lainnya: baca file router. Tandai endpoint versi lama (`/v1` yang masih hidup), endpoint debug/test, dan endpoint yang ada di server tapi tidak dipakai client.
2. **Scan statis**: `bash "${CLAUDE_SKILL_DIR}/scripts/api-scan.sh" <folder-proyek>`. Hasilnya kandidat; buka setiap temuan dan pastikan bisa dieksploitasi sebelum dilaporkan.
3. **Review manual per endpoint** dengan [Aturan Wajib](#aturan-wajib-per-endpoint) dan [references/owasp-api-top10.md](references/owasp-api-top10.md). Prioritas: endpoint dengan ID di path, endpoint tulis (POST/PUT/PATCH/DELETE), auth (login/OTP/reset), pembayaran/webhook, export/list besar, upload, admin.
4. **Uji live (hanya domain milik user, localhost, atau staging, dan hanya kalau user memintanya)**: `bash "${CLAUDE_SKILL_DIR}/scripts/api-probe.sh" https://api.domain.com`. Cek CORS, dokumentasi terbuka, GraphQL introspection, error verbose, versi lama, dan (opsional, `--rate`) rate limit.
5. **Uji BOLA dengan dua akun** kalau user menyediakan dua token uji: panggil endpoint milik akun A memakai token akun B, harus 403/404. Tuliskan sebagai test otomatis (lihat `web-shield:safe-fix`) supaya tidak kambuh.
6. **Laporan**, urut dari paling parah:

| # | Severity | Endpoint | OWASP API | Masalah | Bukti/cara uji | Perbaikan | Dampak ke client |
| :- | :- | :- | :- | :- | :- | :- | :- |

Severity: **Kritis** (data user lain terbaca/terubah, ambil alih akun, akses admin), **Tinggi**, **Sedang**, **Rendah**. Kolom "Dampak ke client" wajib diisi: apakah perbaikan mengubah perilaku untuk web/mobile yang sah. Tutup dengan 3 perbaikan prioritas, sebutkan apa yang belum dicek, lalu tawarkan perbaikan lewat `web-shield:safe-fix`.

## Batasan

- Pengujian aktif hanya ke sistem milik user dan atas permintaan user. `api-probe.sh` hanya mengirim GET, OPTIONS, TRACE, dan satu query introspection GraphQL (ditambah GET berulang kalau `--rate` diminta); tidak ada brute force, fuzzing, atau payload exploit.
- Jangan klaim API "aman 100%". Sebutkan endpoint yang sudah dan belum dicek.
