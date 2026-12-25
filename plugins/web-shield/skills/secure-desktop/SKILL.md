---
name: secure-desktop
description: Standar keamanan default untuk membangun, mengubah, dan mengaudit aplikasi desktop (macOS/SwiftUI/AppKit via Xcode, dan lintas platform Electron/Tauri). Gunakan setiap kali menulis atau me-review kode aplikasi desktop yang menyimpan data/secret lokal, menjalankan perintah sistem, membaca/menghapus/memformat file, memasang auto-update, membuka URL scheme/deep link, atau memuat WebView, dan saat diminta "amankan aplikasi macOS", "audit app desktop", "cek celah aplikasi", "hardening Electron", "code signing", "notarization", atau "auto-update aman".
argument-hint: "[audit] [folder-proyek]"
---

# Secure Desktop

Standar ini berlaku otomatis saat mengerjakan aplikasi desktop. Tujuannya: tidak ada aplikasi desktop dari sesi ini yang membawa celah yang sebenarnya bisa dicegah.

**Asumsikan penyerang memegang aplikasimu.** Aplikasi desktop berjalan di komputer orang lain, jadi binary, bundle, dan file pendukungnya bisa dibuka, dibaca string-nya, dan diubah. Penyerang (dibantu AI untuk membaca disassembly dan string) akan menemukan API key yang di-embed, mengubah file konfigurasi/update, dan memancing aplikasi menjalankan perintah atau membuka file berbahaya. Akibatnya: secret tidak boleh di-embed di binary, update harus bertanda tangan, dan setiap perintah sistem serta jalur file dianggap bisa disisipi input berbahaya.

## Skill pendamping

- `web-shield:api-security`: hampir semua app desktop memanggil API. Amankan sisi server dengan skill ini; jangan pernah percaya bahwa "hanya aplikasiku yang memanggil endpoint".
- `web-shield:secure-web`: kalau app memuat konten web (WebView/Electron), aturan web (CSP, escaping, SSRF) tetap berlaku di dalamnya.
- `macos-app:macos-standar` dan `macos-app:backup-keychain` (kalau terpasang): standar aplikasi macOS, template auto-update yang sudah memeriksa tanda tangan, dan cadangan sertifikat. Pakai template itu daripada menulis pembaru dari nol.
- `web-shield:safe-fix`: wajib saat memperbaiki celah di aplikasi yang sudah dirilis, agar fitur dan auto-update tidak rusak.

## Mode kerja

- **Build** (default): saat menulis atau mengubah kode, terapkan [Aturan Inti](#aturan-inti) tanpa menunggu diminta. Celah kecil dan jelas di file yang disentuh: perbaiki. Yang besar atau di luar scope: tulis di bagian **Catatan keamanan** di akhir jawaban (maksimal 3 poin, hanya yang butuh tindakan user).
- **Audit**: kalau `$ARGUMENTS` berisi `audit` atau user minta audit/review, jalankan [Alur Audit](#alur-audit).
- **Memperbaiki temuan**: ikuti `web-shield:safe-fix`.

## Langkah 1: kenali stack, baca referensi yang relevan saja

| Tanda di proyek | Baca |
| :- | :- |
| `*.xcodeproj`/`*.xcworkspace`, file `.swift`, `Info.plist`, `*.entitlements` | [references/macos-swift.md](references/macos-swift.md) |
| `package.json` berisi `electron`, atau `src-tauri/` + `tauri.conf.json` | [references/electron-tauri.md](references/electron-tauri.md) |

## Aturan Inti

Setiap baris: **ancaman → kontrol yang harus dipasang.**

**Secret dan data lokal**
- Secret/token di-embed di binary → bisa diekstrak dari bundle. Kontrol: jangan embed API key statis; pakai token per-user hasil login yang bisa dicabut. Kalau terpaksa ada secret, taruh di server.
- Token/password disimpan di `UserDefaults`, `plist`, file JSON, atau `localStorage` → terbaca siapa saja yang memegang disk. Kontrol: simpan di **Keychain** (macOS) atau secret store OS (`safeStorage` di Electron, keyring/credential manager di Tauri), bukan di preferences atau file biasa.
- Database/file cache lokal berisi data sensitif → terbaca kalau laptop hilang. Kontrol: enkripsi at-rest atau simpan seminimal mungkin; jangan cache data yang tidak perlu.

**Integritas kode dan update (jalur serangan paling berbahaya di desktop)**
- Aplikasi tidak ditandatangani/notarisasi → bisa diganti atau disusupi tanpa ketahuan. Kontrol: **code signing** dengan Developer ID + **notarization** (macOS); Authenticode (Windows). Aktifkan Hardened Runtime.
- Auto-update mengunduh dan menjalankan paket tanpa verifikasi tanda tangan → penyerang di jaringan/DNS bisa mengirim update palsu (ini jalur RCE penuh). Kontrol: feed update lewat **HTTPS** dan paket **diverifikasi tanda tangannya** sebelum dipasang — Sparkle dengan EdDSA (macOS), `electron-updater` dengan paket bertanda tangan. Pembaru buatan sendiri memeriksa designated requirement (bundle ID + sertifikat) dan versi. Jangan matikan verifikasi signature.
- Rilis lama yang sah disodorkan sebagai versi baru (downgrade ke versi bercelah). Kontrol: versi di dalam paket harus sama dengan versi yang ditawarkan dan lebih baru dari yang terpasang.
- Kunci penanda tangan hilang atau bocor → update berhenti untuk semua pengguna, atau orang lain bisa merilis atas nama aplikasi. Kontrol: cadangan terenkripsi di luar repo, tidak pernah di CI log atau git.

**Perintah sistem dan file (relevan untuk app cleaner/format/print/file)**
- Nama file/path dari user atau dari isi direktori disambung ke string perintah shell → command injection lewat nama file berisi `;`, `$()`, spasi. Kontrol: jalankan proses dengan **argumen terpisah (array)**, bukan string shell. Swift: `Process` dengan `arguments: [...]`, hindari `sh -c`. Node: `execFile`/`spawn` dengan array, bukan `exec`.
- Operasi hapus/format/pindah menerima path mentah → bisa keluar dari folder yang dimaksud (path traversal), ikut symlink, atau kena file sistem. Kontrol: resolusikan path (`realpath`), pastikan tetap di dalam folder target, tolak symlink yang keluar, dan untuk operasi destruktif minta konfirmasi dengan path yang ditampilkan jelas.
- Mengekstrak arsip/zip dari luar → "zip slip" menulis file ke luar folder tujuan. Kontrol: validasi setiap entry tetap di dalam folder tujuan sebelum menulis.

**Privilege**
- Aplikasi minta hak admin/root untuk semua hal → sekali disusupi, dampaknya penuh. Kontrol: jalankan dengan hak sekecil mungkin; minta elevation hanya untuk operasi yang benar-benar perlu, lewat API resmi (Authorization Services/`SMAppService` di macOS), bukan menyimpan password admin sendiri.
- Entitlement/permission diminta berlebihan → permukaan serangan membesar. Kontrol: aktifkan App Sandbox bila bisa; minta entitlement (kamera, mikrofon, full disk, Apple Events) hanya yang dipakai.

**Konten web di dalam app**
- WebView memuat URL jarak jauh yang tidak tepercaya, atau mengizinkan JS bridge ke semua halaman → halaman jahat memanggil fungsi native. Kontrol: muat hanya konten lokal/tepercaya; Electron wajib `contextIsolation: true`, `nodeIntegration: false`, `sandbox: true`, validasi pesan IPC, dan CSP. Jangan buka URL dari user langsung ke jendela native.
- Deep link / URL scheme (`myapp://…`) dipercaya mentah → memicu aksi sensitif dari link di browser/chat. Kontrol: perlakukan parameter deep link sebagai input tidak tepercaya; validasi dan minta konfirmasi untuk aksi berdampak.

**Jaringan dan privasi**
- Trafik tanpa TLS atau verifikasi sertifikat dimatikan (`NSAllowsArbitraryLoads`, `rejectUnauthorized:false`) → bisa disadap/diubah. Kontrol: HTTPS untuk semua panggilan; jangan longgarkan ATS/verifikasi TLS.
- Log/crash report/telemetri memuat token, path berisi nama user, atau isi file → bocor lewat log. Kontrol: jangan log secret atau data pribadi; minta izin untuk telemetri.

## Larangan tanpa izin eksplisit user

Mematikan verifikasi tanda tangan auto-update; menjalankan perintah sistem dari string shell berisi input/nama file; menyimpan secret di `UserDefaults`/plist/file biasa/`localStorage`; `NSAllowsArbitraryLoads`/`rejectUnauthorized:false`/`webSecurity:false`; `nodeIntegration:true` atau `contextIsolation:false` di Electron; meminta hak admin/root untuk seluruh aplikasi. Kalau user tetap meminta, jelaskan risikonya dalam 1–2 kalimat dan tawarkan alternatif aman sebelum mengerjakan.

## Alur Audit

1. Scan otomatis: `bash "${CLAUDE_SKILL_DIR}/scripts/scan-desktop.sh" <folder-proyek>`. Hasilnya kandidat; buka setiap temuan dan pastikan bisa dieksploitasi sebelum dilaporkan.
2. Baca referensi stack yang cocok ([macos-swift.md](references/macos-swift.md) atau [electron-tauri.md](references/electron-tauri.md)).
3. Review manual, prioritas: penyimpanan secret, auto-update, perintah sistem/operasi file destruktif, WebView/IPC, entitlement/privilege.
4. Kalau app memanggil API, jalankan juga audit `web-shield:api-security` untuk sisi servernya.
5. Laporan, urut dari paling parah:

| # | Severity | Lokasi | Masalah | Dampak | Perbaikan |
| :- | :- | :- | :- | :- | :- |

Severity: **Kritis** (RCE lewat update/perintah, secret bisa diambil, data user terbaca), **Tinggi**, **Sedang**, **Rendah**. Tutup dengan 3 perbaikan prioritas, sebutkan apa yang belum dicek, lalu tawarkan perbaikan lewat `web-shield:safe-fix`.

## Batasan

- Code signing, notarization, dan verifikasi update hanya bisa dipastikan sebagian dari kode; sebagian butuh cek konfigurasi build/CI dan sertifikat yang tidak terlihat di repo. Sebutkan yang belum bisa dicek.
- Jangan klaim "100% aman". Sebutkan apa yang sudah dicek dan apa yang belum.
