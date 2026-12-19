# iOS & lintas platform (Flutter, React Native)

Setiap poin: **ancaman → kontrol.**

## iOS (Swift / SwiftUI / UIKit)
- Secret di kode atau `Info.plist` → terbaca dari IPA (`strings`, Hopper). Kontrol: jangan embed; panggil lewat backend; token user di Keychain.
- Token/PII di `UserDefaults` → plaintext di container, ikut backup. Kontrol: **Keychain** (`kSecAttrAccessibleWhenUnlockedThisDeviceOnly` untuk yang paling sensitif). `UserDefaults` hanya untuk preferensi.
- `NSAppTransportSecurity` → `NSAllowsArbitraryLoads = true` → cleartext/sniffing. Kontrol: biarkan ATS aktif; kecualikan host tertentu bila wajib.
- URL scheme / Universal Links dipercaya mentah → aksi dari link luar. Kontrol: validasi parameter, konfirmasi aksi berdampak, pakai Universal Links terverifikasi.
- Data sensitif di clipboard/`UIPasteboard` umum → dibaca app lain. Kontrol: hindari menaruh rahasia; pakai pasteboard lokal + expiry.
- `WKWebView` memuat konten tak tepercaya + message handler → jembatan ke native. Kontrol: muat konten tepercaya; batasi handler; jangan `evaluateJavaScript` dengan input user.
- Biometrik untuk "membuka kunci" tanpa menautkan ke data terenkripsi → bisa di-bypass di perangkat jailbreak. Kontrol: ikat rahasia ke item Keychain dengan access control biometrik (LAContext + `SecAccessControl`).

## Flutter
- Secret di `--dart-define` yang diperlakukan rahasia, atau di kode → tetap ada di binary. Kontrol: lewat backend; `flutter_secure_storage` untuk token (Keychain/Keystore di belakang layar).
- `http://` atau `HttpClient.badCertificateCallback => true` → MITM. Kontrol: HTTPS; jangan terima sertifikat buruk; pinning untuk app sensitif.
- WebView plugin (`webview_flutter`) dengan JavaScript channel ke konten jarak jauh → jembatan native. Kontrol: konten tepercaya, channel minimal.
- Platform channel yang menjalankan perintah/baca path dari argumen Dart → injection di sisi native. Kontrol: validasi argumen di sisi native (Kotlin/Swift).

## React Native
- Secret di kode JS → ada di bundle, mudah dibaca. Kontrol: lewat backend; token di `react-native-keychain`, bukan `AsyncStorage` (AsyncStorage = plaintext).
- `AsyncStorage` untuk token/PII → plaintext. Kontrol: Keychain/Keystore via `react-native-keychain` atau `expo-secure-store`.
- WebView (`react-native-webview`) dengan `injectedJavaScript`/`onMessage` + konten jarak jauh → jembatan. Kontrol: `originWhitelist` ketat, konten tepercaya.
- Native module custom yang mengeksekusi perintah/path dari JS → injection. Kontrol: validasi di sisi native; jangan rakit shell dari input.
- Debug/metro atau remote JS loading aktif di rilis → kode bisa diganti. Kontrol: matikan debugging dan remote bundle di build rilis.

## Berlaku untuk semua
- Otorisasi, kepemilikan resource (BOLA/IDOR), rate limit, harga, dan kuota **ada di server** — app apa pun bisa dipalsukan requestnya. Audit backend dengan `web-shield:api-security`.
- Trafik selalu HTTPS. Logging tanpa secret/PII. Permission seperlunya.
