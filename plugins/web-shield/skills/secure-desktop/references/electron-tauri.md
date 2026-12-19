# Electron & Tauri (desktop lintas platform)

Setiap poin: **ancaman → kontrol.**

## Electron — isolasi renderer
- `nodeIntegration: true` atau `contextIsolation: false` → halaman (apalagi yang memuat konten jarak jauh) bisa memanggil Node dan menjalankan perintah = RCE. Kontrol: untuk setiap `BrowserWindow`/`webPreferences`: `contextIsolation: true`, `nodeIntegration: false`, `sandbox: true`. Buka hanya API tertentu lewat `contextBridge` di preload.
- `webSecurity: false` atau `allowRunningInsecureContent: true` → mematikan same-origin/CSP di dalam app. Kontrol: jangan matikan; pakai CSP ketat (lihat `web-shield:secure-web`).
- `@electron/remote` / modul `remote` aktif → renderer mengakses objek main. Kontrol: jangan pakai; lewatkan hanya data lewat IPC.

## Electron — IPC dan navigasi
- Handler `ipcMain` menerima perintah/path dari renderer tanpa validasi → renderer yang disusupi menyetir main process. Kontrol: validasi setiap argumen IPC (tipe, whitelist aksi, path di dalam folder yang diizinkan); jangan ekspos handler "jalankan apa saja".
- `shell.openExternal(url)` / `loadURL(url)` dengan URL dari konten → buka skema berbahaya atau situs jahat. Kontrol: whitelist skema (`https:` saja) dan host; tangani `will-navigate`/`setWindowOpenHandler` untuk menolak navigasi tak dikenal.
- `webview`/`<iframe>` ke konten pihak ketiga → jalur masuk. Kontrol: hindari; kalau perlu, batasi `allowpopups` off dan preload minimal.

## Electron — secret, update, kemasan
- Secret disimpan via `localStorage`/file config → plaintext. Kontrol: `safeStorage.encryptString` (didukung Keychain/credential store OS), atau token per-user dari server.
- Auto-update (`electron-updater`/Squirrel) tanpa paket bertanda tangan + feed HTTPS → update palsu = RCE. Kontrol: tanda tangani installer (Developer ID/Authenticode), feed HTTPS, biarkan verifikasi signature aktif.
- Mengira `asar` menyembunyikan kode → mudah diekstrak. Kontrol: jangan taruh secret di dalam bundle; aktifkan integrity fuse bila dipakai.
- Fuses melonggar (`runAsNode`, `nodeCliInspect` aktif di rilis) → bisa dipakai menjalankan kode. Kontrol: matikan fuse yang tidak perlu untuk build rilis.

## Tauri
- `tauri.conf.json` → `allowlist`/capability dibuka lebar (mis. `fs`/`shell`/`process` ke semua path) → frontend yang disusupi mengakses file/shell. Kontrol: aktifkan hanya command dan scope path yang dipakai; `shell` scope ke perintah tertentu dengan argumen tetap, bukan sembarang.
- Command Rust yang diekspos (`#[tauri::command]`) menerima path/perintah mentah dari frontend → path traversal/command injection. Kontrol: validasi argumen di sisi Rust (whitelist, path di dalam folder izin), jangan rakit perintah shell dari input.
- CSP Tauri kosong/longgar, atau memuat remote origin → XSS menjangkau command native. Kontrol: set CSP ketat; muat aset lokal; perlakukan remote origin seperti web tak tepercaya.
- Updater Tauri tanpa `pubkey` (verifikasi tanda tangan) → update palsu. Kontrol: isi public key updater dan tanda tangani rilis.

## Berlaku untuk keduanya
- Konten di dalam WebView tetap aplikasi web: aturan `web-shield:secure-web` (escaping, CSP, no `eval`, SSRF saat fetch) berlaku penuh.
- Semua panggilan ke backend/API tetap harus diamankan di server (`web-shield:api-security`). "Hanya app-ku yang memanggil" bukan proteksi.
