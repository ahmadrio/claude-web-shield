# macOS native (Swift / SwiftUI / AppKit)

Fokus untuk aplikasi Xcode. Setiap poin: **ancaman → kontrol.**

## Penyimpanan secret dan data
- Token login/API disimpan di `UserDefaults`/`@AppStorage` → tersimpan sebagai plist plaintext di `~/Library/Preferences`, terbaca siapa pun. Kontrol: simpan di **Keychain** (`kSecClassGenericPassword`), atau pakai pustaka tipis seperti KeychainAccess. `@AppStorage` hanya untuk preferensi non-sensitif (tema, ukuran window).
- Data sensitif di file di `~/Library/Application Support` tanpa enkripsi → terbaca kalau disk diakses. Kontrol: enkripsi (CryptoKit) atau jangan simpan. Set `FileProtection` bila relevan.
- Secret statis ditulis di source (`let apiKey = "sk-..."`) → ikut ter-compile dan bisa dibaca dari binary dengan `strings`. Kontrol: jangan embed; pakai token per-user dari server yang bisa dicabut.

## Code signing, notarization, Hardened Runtime
- Build tidak ditandatangani Developer ID dan tidak dinotarisasi → Gatekeeper menolak, dan pengguna terbiasa menimpa peringatan (membiasakan menjalankan app tak tepercaya). Kontrol: tanda tangani dengan Developer ID, notarize, dan staple. Aktifkan **Hardened Runtime**.
- Entitlement berbahaya aktif tanpa alasan: `com.apple.security.cs.disable-library-validation`, `allow-unsigned-executable-memory`, `get-task-allow` (debug) ikut ke rilis → memudahkan injeksi kode. Kontrol: matikan untuk build rilis; nyalakan hanya bila ada alasan teknis yang jelas.
- App Sandbox mati padahal tidak perlu akses luas → permukaan serangan besar. Kontrol: aktifkan App Sandbox; minta entitlement spesifik seperlunya.

## Auto-update (Sparkle)
- Feed `SUFeedURL` lewat HTTP, atau `SUEnableAutomaticChecks` tanpa kunci publik EdDSA → update bisa dipalsukan = eksekusi kode. Kontrol: feed **HTTPS**, isi `SUPublicEDKey`, tanda tangani tiap rilis dengan EdDSA (`sign_update`). Jangan pakai DSA lama. Aktifkan juga `SUVerifyUpdateBeforeExtraction` (2.7.3+) dan `SURequireSignedFeed` (2.9+).

## Auto-update buatan sendiri (GitHub Releases)
- Berkas yang diunduh aplikasi sendiri tidak dikarantina, jadi Gatekeeper tidak memeriksanya. Kontrol: `SecStaticCodeCheckValidity` dengan designated requirement milik aplikasi yang berjalan, flag strict + nested + semua arsitektur, tepat sebelum dipasang.
- Alamat unduhan diambil dari jawaban server → bisa diarahkan ke tempat lain. Kontrol: susun URL dari konstanta repo + versi yang sudah divalidasi `x.y.z`.
- Repo rilis privat + token di aplikasi → token bocor dari binary. Kontrol: repo rilis publik terpisah tanpa kode sumber.

## Perintah sistem dan file (cleaner, formatter, printer)
- `Process()` dijalankan via `/bin/sh -c "rm \(path)"` dengan `path` dari user/isi folder → command injection. Kontrol: `process.executableURL = .init(fileURLWithPath: "/bin/rm")`, `process.arguments = ["-f", path]`. Jangan lewat shell; jangan interpolasi ke string perintah. Kalau shell memang perlu, skripnya tetap dan nilainya dikirim sebagai argumen posisi: `["-c", "exec /usr/bin/open \"$1\"", "sh", path]`. Hal yang sama berlaku untuk AppleScript (`on run argv`).
- Operasi hapus/format menerima path mentah → bisa kena folder sistem, ikut symlink, atau diarahkan ke volume lain. Kontrol: resolusikan dengan `URL.resolvingSymlinksInPath()`/`realpath`, pastikan berada di dalam folder target yang dipilih user, tampilkan path yang akan dihapus, dan minta konfirmasi untuk aksi destruktif. Untuk format disk, cocokkan identifier perangkat yang dipilih, bukan tebak dari nama.
- Membuka file yang diseret user dan menjalankan isinya (script, `.command`) → eksekusi kode. Kontrol: jangan jalankan file dari user; perlakukan sebagai data.

## URL scheme / Apple Events
- Mendaftarkan `myapp://` lalu memakai parameternya untuk aksi sensitif → link di browser/chat memicu aksi. Kontrol: validasi dan whitelist aksi; konfirmasi untuk yang berdampak.
- Mengirim Apple Events ke app lain (otomasi) tanpa batas → bisa disalahgunakan. Kontrol: minta entitlement automation spesifik; jangan eksekusi perintah dinamis dari input.

## Jaringan
- `NSAppTransportSecurity` → `NSAllowsArbitraryLoads = true` → menonaktifkan ATS, trafik bisa disadap. Kontrol: biarkan ATS aktif; kecualikan host tertentu hanya bila wajib.
- `URLSession` dengan delegate yang menerima semua sertifikat → MITM. Kontrol: jangan override validasi sertifikat; kalau butuh pinning, pin dengan benar.

## Privasi
- TCC permission (kamera, mikrofon, Full Disk Access, Accessibility, Screen Recording) diminta lebih dari yang dipakai → risiko dan penolakan user. Kontrol: minta seperlunya, beri `NSUsageDescription` yang jujur.
- Log/crash report memuat path berisi nama user atau token. Kontrol: redaksi sebelum log/kirim.
