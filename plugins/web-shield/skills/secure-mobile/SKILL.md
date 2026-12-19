---
name: secure-mobile
description: Standar keamanan default untuk membangun, mengubah, dan mengaudit aplikasi mobile (Android native Kotlin/Java sebagai fokus utama, plus catatan iOS/Swift dan lintas platform Flutter/React Native). Gunakan setiap kali menulis atau me-review kode aplikasi mobile yang menyimpan data lokal, memanggil API, memuat WebView, menangani intent/deep link, meminta permission, atau mengakses perangkat (USB, kamera, lokasi), dan saat diminta "amankan aplikasi Android", "audit app mobile", "cek celah APK", "hardening Android", "WebView aman", "exported component", atau "secret di APK".
argument-hint: "[audit] [folder-proyek]"
---

# Secure Mobile

Standar ini berlaku otomatis saat mengerjakan aplikasi mobile. Tujuannya: tidak ada aplikasi mobile dari sesi ini yang membawa celah yang sebenarnya bisa dicegah.

**Asumsikan APK/IPA ada di tangan penyerang.** Aplikasi mobile dipasang di perangkat orang lain, bisa di-decompile, dibaca string-nya, dan dijalankan di perangkat yang sudah di-root. Penyerang (dibantu AI untuk membaca hasil decompile dan memetakan endpoint) akan mengekstrak API key dari APK, memanggil komponen yang ter-export, dan menyadap trafik. Akibatnya: secret tidak boleh di-embed di aplikasi, komponen tidak boleh ter-export tanpa alasan, dan trafik harus TLS. Keamanan sebenarnya ada di server (lihat `web-shield:api-security`), bukan di aplikasi.

## Skill pendamping

- `web-shield:api-security`: **wajib** — otorisasi, BOLA/IDOR, rate limit, dan validasi ada di server. Aplikasi mobile tidak bisa menjaga ini sendiri.
- `web-shield:secure-web`: kalau app memuat WebView berisi halaman web, aturan web (CSP, escaping, no `eval`) berlaku di dalamnya.
- `web-shield:safe-fix`: wajib saat memperbaiki celah di aplikasi yang sudah rilis — app versi lama di HP user tidak bisa dipaksa update, jadi perubahan API harus memikirkan client lama.

## Mode kerja

- **Build** (default): saat menulis atau mengubah kode, terapkan [Aturan Inti](#aturan-inti) tanpa menunggu diminta. Celah kecil dan jelas di file yang disentuh: perbaiki. Yang besar atau di luar scope: tulis di **Catatan keamanan** (maksimal 3 poin).
- **Audit**: kalau `$ARGUMENTS` berisi `audit` atau user minta audit/review, jalankan [Alur Audit](#alur-audit).
- **Memperbaiki temuan**: ikuti `web-shield:safe-fix`, dengan perhatian khusus pada client versi lama.

## Langkah 1: kenali stack, baca referensi yang relevan saja

| Tanda di proyek | Baca |
| :- | :- |
| `AndroidManifest.xml`, `build.gradle(.kts)`, file `.kt`/`.java` | [references/android.md](references/android.md) |
| Proyek Xcode iOS, `Info.plist`, Flutter (`pubspec.yaml`), React Native (`package.json` + `android/`+`ios/`) | [references/ios-crossplatform.md](references/ios-crossplatform.md) |

## Aturan Inti

Setiap baris: **ancaman → kontrol yang harus dipasang.**

**Secret di aplikasi**
- API key/secret di-embed di kode, `BuildConfig`, `strings.xml`, atau `.env` yang ikut di-bundle → bisa diekstrak dari APK dengan apktool/jadx dalam menit. Kontrol: jangan taruh secret di aplikasi. Kunci pihak ketiga yang butuh rahasia dipanggil lewat backend-mu, bukan langsung dari app. Token user adalah hasil login yang bisa dicabut.
- Mengira ProGuard/R8 atau obfuscation menyembunyikan secret → hanya mempersulit baca kode, tidak menyembunyikan string/kunci. Kontrol: obfuscation untuk mempersulit, bukan sebagai tempat menyimpan rahasia.

**Penyimpanan data lokal**
- Token/PII disimpan di `SharedPreferences`/file/SQLite plaintext → terbaca di perangkat root atau lewat backup. Kontrol: `EncryptedSharedPreferences` / Android Keystore (Android), Keychain (iOS); `flutter_secure_storage` / Keychain+Keystore (lintas platform). Jangan simpan yang tidak perlu.
- `android:allowBackup="true"` pada app berisi data sensitif → data ikut ter-backup dan bisa ditarik. Kontrol: `allowBackup="false"` atau atur aturan backup yang mengecualikan data sensitif.
- Data sensitif tertulis ke log (`Log.d`, `print`, `console.log`) → terbaca via logcat/alat. Kontrol: jangan log token, password, OTP, atau PII; matikan log verbose di rilis.

**Komponen antar-aplikasi (khas Android)**
- Activity/Service/Receiver/Provider `exported` tanpa perlu → aplikasi lain memicu aksi atau membaca data. Kontrol: `android:exported="false"` kecuali memang harus publik; yang publik diberi permission dan memvalidasi input.
- `ContentProvider` ter-export atau query-nya menyambung input → kebocoran data / SQL injection. Kontrol: provider internal `exported=false`; query pakai parameter.
- `PendingIntent` mutable (`FLAG_MUTABLE`/tanpa flag di API lama) → bisa dibajak. Kontrol: `FLAG_IMMUTABLE` kecuali benar-benar perlu mutable.
- Implicit intent membawa data sensitif → ditangkap aplikasi lain. Kontrol: pakai explicit intent untuk komponen internal; batasi dengan package/permission.

**WebView**
- `setJavaScriptEnabled(true)` + `addJavascriptInterface` lalu memuat konten tak tepercaya → halaman jahat memanggil kode native. Kontrol: hindari `addJavascriptInterface`; kalau perlu, hanya untuk konten lokal/tepercaya dan di API modern. Muat hanya URL tepercaya (HTTPS).
- `setAllowFileAccess`/`setAllowUniversalAccessFromFileURLs(true)` → akses file lintas origin. Kontrol: matikan akses file yang tidak perlu.

**Jaringan**
- Cleartext HTTP diizinkan (`android:usesCleartextTraffic="true"` atau Network Security Config longgar) → trafik bisa disadap/diubah. Kontrol: HTTPS saja; `usesCleartextTraffic="false"`; kecualikan host dev secara spesifik kalau perlu.
- Semua sertifikat diterima (TrustManager kustom, `ATS NSAllowsArbitraryLoads`) → MITM. Kontrol: jangan override validasi sertifikat. Pertimbangkan certificate pinning untuk app sensitif (dengan rencana rotasi).

**Otorisasi (tidak bisa dijaga di client)**
- Mengandalkan UI/flag di aplikasi untuk membatasi akses atau harga → bisa diakali karena request langsung ke API. Kontrol: semua cek milik-siapa, boleh-atau-tidak, harga, dan kuota ada di server (`web-shield:api-security`). Anggap semua request bisa dipalsukan.

**Permission dan perangkat**
- Permission diminta berlebihan (lokasi, kontak, storage, SMS) → risiko privasi dan penolakan store. Kontrol: minta seperlunya, saat dibutuhkan; jelaskan alasannya. Untuk akses perangkat (USB/OTG, kamera), pakai izin runtime dan scope sempit.

## Larangan tanpa izin eksplisit user

Menaruh secret/API key di dalam aplikasi; `exported="true"` pada komponen internal; `usesCleartextTraffic="true"` atau TrustManager yang menerima semua sertifikat; `addJavascriptInterface` ke WebView yang memuat konten jarak jauh; `allowBackup="true"` untuk data sensitif; menyimpan token di SharedPreferences plaintext. Kalau user tetap meminta, jelaskan risikonya dalam 1–2 kalimat dan tawarkan alternatif aman.

## Alur Audit

1. Scan otomatis: `bash "${CLAUDE_SKILL_DIR}/scripts/scan-mobile.sh" <folder-proyek>`. Hasilnya kandidat; buka setiap temuan dan pastikan bisa dieksploitasi sebelum dilaporkan.
2. Baca referensi stack yang cocok ([android.md](references/android.md) atau [ios-crossplatform.md](references/ios-crossplatform.md)).
3. Review manual, prioritas: secret di APK, komponen exported, penyimpanan token, WebView, cleartext/TLS, permission.
4. Jalankan audit `web-shield:api-security` untuk backend yang dipanggil app — di situlah otorisasi sebenarnya dicek.
5. Laporan, urut dari paling parah:

| # | Severity | Lokasi | Masalah | Dampak | Perbaikan |
| :- | :- | :- | :- | :- | :- |

Severity: **Kritis** (akun/data user bisa diambil alih, secret yang memberi akses backend bocor), **Tinggi**, **Sedang**, **Rendah**. Tutup dengan 3 perbaikan prioritas, sebutkan apa yang belum dicek (mis. butuh analisis APK terpasang / uji di perangkat), lalu tawarkan perbaikan lewat `web-shield:safe-fix`.

## Batasan

- Scan ini membaca source. Analisis dinamis (APK terpasang, perangkat root, intercept trafik) di luar cakupan dan hanya untuk aplikasi milik user.
- Celah otorisasi yang sebenarnya ada di server, bukan di app — audit API wajib dilakukan terpisah.
- Jangan klaim "100% aman". Sebutkan apa yang sudah dicek dan apa yang belum.
