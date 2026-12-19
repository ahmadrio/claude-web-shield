# Android (Kotlin / Java)

Setiap poin: **ancaman → kontrol.**

## Secret di APK
- Key di `BuildConfig`, `strings.xml`, `local.properties` yang ter-bundle, atau kode → diekstrak dengan `jadx`/`apktool`. Kontrol: panggil layanan berbayar/rahasia lewat backend-mu; app hanya pegang token user yang bisa dicabut. NDK/`.so` juga bisa dibongkar — bukan tempat aman untuk secret.
- `android:debuggable="true"` ikut ke rilis → memudahkan inspeksi/injeksi. Kontrol: pastikan rilis tidak debuggable (jangan set manual; biarkan build type release).

## Komponen (AndroidManifest.xml)
- `activity`/`service`/`receiver`/`provider` dengan `android:exported="true"` tanpa alasan → dipicu app lain (sejak Android 12 wajib eksplisit). Kontrol: `exported="false"` untuk komponen internal. Yang publik: lindungi dengan `android:permission` dan validasi semua extra intent.
- `ContentProvider` exported atau `query()` menyambung `selection` dari input → kebocoran/SQLi. Kontrol: `exported="false"`; pakai `selectionArgs`, bukan string.
- `intent-filter` di activity sensitif membuatnya implicitly exported. Kontrol: sadari ini; set `exported` sesuai dan validasi data masuk.
- Deep link / App Link (`scheme`/`host`) dipercaya mentah → aksi dari link luar. Kontrol: verifikasi App Links (`autoVerify`), perlakukan parameter sebagai input tak tepercaya, konfirmasi aksi berdampak.

## PendingIntent & broadcast
- `PendingIntent` tanpa `FLAG_IMMUTABLE` → intent bisa diisi ulang oleh app lain. Kontrol: `FLAG_IMMUTABLE` (atau `FLAG_MUTABLE` hanya bila wajib, mis. untuk notifikasi inline reply).
- Broadcast dinamis sensitif tanpa permission → disusupi. Kontrol: `RECEIVER_NOT_EXPORTED` saat register, atau batasi permission.

## Penyimpanan
- `SharedPreferences`/SQLite/file plaintext berisi token/PII → terbaca di perangkat root atau via backup. Kontrol: `EncryptedSharedPreferences` + MasterKey (Keystore), atau SQLCipher. Simpan sesedikit mungkin.
- `android:allowBackup="true"` → data ditarik lewat `adb backup`/auto-backup. Kontrol: `allowBackup="false"` untuk data sensitif, atau `fullBackupContent`/`dataExtractionRules` yang mengecualikannya.
- External storage untuk data privat → dibaca app lain (pra-scoped storage). Kontrol: simpan di internal storage/app-specific; pakai scoped storage.

## WebView
- `settings.javaScriptEnabled = true` + `addJavascriptInterface(obj, ...)` lalu `loadUrl` ke konten jarak jauh → RCE dalam konteks app. Kontrol: hindari `addJavascriptInterface`; jika perlu, batasi ke konten lokal dan minimalkan method yang diekspos. Muat hanya HTTPS tepercaya.
- `setAllowFileAccess(true)`, `setAllowFileAccessFromFileURLs`/`UniversalAccessFromFileURLs(true)` → baca file lintas origin. Kontrol: matikan yang tidak dipakai.
- Memuat URL dari intent/extern ke WebView → phishing/konten jahat. Kontrol: whitelist host sebelum `loadUrl`.

## Jaringan
- `android:usesCleartextTraffic="true"` atau Network Security Config mengizinkan cleartext → sniffing. Kontrol: `false`; kalau butuh host dev HTTP, kecualikan domain spesifik di `network_security_config.xml`.
- `TrustManager`/`HostnameVerifier` kustom yang menerima semua → MITM. Kontrol: jangan override. Pinning (OkHttp `CertificatePinner` atau NSC `<pin-set>`) untuk app sensitif, dengan rencana rotasi agar app tidak mati saat sertifikat ganti.

## Rilis
- R8/ProGuard mati → kode mudah dibaca (bukan soal secret, tapi mempermudah analisis & pembuatan versi modifikasi). Kontrol: aktifkan `minifyEnabled`/`shrinkResources` di release.
- Tapjacking pada layar sensitif → overlay menipu tap. Kontrol: `filterTouchesWhenObscured="true"` pada view sensitif.
