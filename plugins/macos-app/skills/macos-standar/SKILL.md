---
name: macos-standar
description: Standar wajib untuk membuat, mengubah, dan merilis aplikasi desktop macOS (Swift, SwiftUI, AppKit, SwiftPM, Xcode, juga Electron/Tauri untuk Mac) - minimum macOS 26, tampilan Liquid Glass terbaru, auto-update yang memasang sendiri tanpa klik, halaman sambutan dengan pemeriksaan izin, tour dan daftar pintasan, sertifikat tetap, dan cadangan Keychain. Gunakan setiap kali membuat aplikasi Mac baru, menambah layar atau pengaturan, mengubah desain, menyiapkan build/DMG/zip/rilis GitHub, atau saat user menyebut "aplikasi macOS", "auto update", "auto install", "liquid glass", "menu bar app", "welcome page", "onboarding", "tour", "tutorial", "izin akses", atau "rilis versi baru".
argument-hint: "[cek] [folder-proyek]"
---

# Standar aplikasi macOS

Berlaku untuk setiap aplikasi desktop macOS, tanpa menunggu diminta. Lima hal ini wajib ada sebelum aplikasi disebut selesai:

| Wajib | Ringkas | Rincian |
| :- | :- | :- |
| **macOS 26 ke atas** | Deployment target dan `LSMinimumSystemVersion` ≥ 26.0 | di bawah |
| **Tampilan terbaru** | Liquid Glass lewat komponen sistem; fitur macOS 27 lewat `#available` | [references/liquid-glass.md](references/liquid-glass.md) |
| **Auto-update + auto-install** | Aplikasi mengecek, mengunduh, memeriksa, memasang, dan membuka ulang dirinya | [references/auto-update.md](references/auto-update.md) |
| **Sambutan, izin, dan tour** | Halaman sambutan sekali di awal, izin yang kurang diperbaiki di sana, tour tombol dan pintasan yang bisa diulang | [references/sambutan-dan-tour.md](references/sambutan-dan-tour.md) |
| **Sertifikat tetap + cadangan** | Satu sertifikat per aplikasi, sudah dicadangkan ke iCloud Drive | skill `macos-app:backup-keychain` |

Skill pendamping: `macos-app:tata-ulang-ui-mac` (menu, alur, dan teks yang kurang pas), `macos-app:desain-mac-liquid-glass` (gaya dan susunan layar), `web-shield:secure-desktop` (keamanan), `kode-error:katalog-error` (nomor error, `--preset macos`), `dev-cleanup:matikan-uji` (tutup aplikasi uji setelah selesai), `impeccable` (kualitas desain).

## Alur

1. **Kenali proyek.** Baca `Package.swift` / `*.xcodeproj`, `Info.plist`, skrip build, dan pembaru yang sudah ada (`UpdateChecker`, `UpdateInstaller`, Sparkle). Ikuti cara build yang sudah dipakai; jangan memindahkan proyek SwiftPM ke Xcode atau sebaliknya.
2. **Cek standar:**
   ```bash
   bash "${CLAUDE_SKILL_DIR}/scripts/cek-standar.sh" <folder-proyek>
   ```
   `GAGAL` harus diperbaiki. `PERIKSA` harus dibaca di kodenya, karena skrip tidak bisa memastikannya.
3. **Kerjakan**, lalu jalankan cek lagi sebelum rilis.
4. **Setelah menguji**, ambil screenshot (terang dan gelap), tutup aplikasi uji (`dev-cleanup:matikan-uji`), lalu minta persetujuan user sebelum commit (`review-dulu:minta-review`).

Kalau argumen berisi `cek`, jalankan langkah 1–2 saja dan laporkan.

## Minimum macOS 26

- SwiftPM: `platforms: [.macOS(.v26)]` (atau `.v27`), dengan `// swift-tools-version: 6.2` ke atas. Skrip `swiftc`: `-target arm64-apple-macosx26.0`. Xcode: `MACOSX_DEPLOYMENT_TARGET = 26.0`. `Info.plist`: `LSMinimumSystemVersion` = `26.0`. Semua yang dipakai proyek harus sama.
- Jangan menulis jalur kode untuk macOS 15 ke bawah (`#available(macOS 26, *)` tidak perlu lagi).
- API macOS 27 dipakai lewat `if #available(macOS 27, *)` dengan padanan untuk 26, kecuali proyeknya memang khusus 27.
- Arsitektur: arm64 wajib. macOS 26 adalah versi terakhir untuk Mac Intel, jadi build universal hanya kalau penggunanya masih ada yang memakai Intel.
- **Menaikkan minimum pada aplikasi yang sudah dirilis** memutus update untuk pengguna macOS lama. Sebutkan dampaknya ke user, dan sebutkan versi terakhir yang masih mendukung macOS lama di catatan rilis.
- Build tanpa Xcode (hanya Command Line Tools): di SDK macOS 27, `@State` adalah macro yang pluginnya hanya ada di Xcode. Pakai SDK 26.x (`xcrun --sdk macosx26.5 --show-sdk-path`) atau simpan state di model `@Observable`.

### Periksa hasil build

Pengaturan yang benar belum tentu sampai ke aplikasinya. Periksa `.app` yang sudah jadi:

```bash
APP="path/ke/Nama.app"
plutil -extract LSMinimumSystemVersion raw "$APP/Contents/Info.plist"
vtool -show-build "$APP/Contents/MacOS/$(plutil -extract CFBundleExecutable raw "$APP/Contents/Info.plist")"
```

| Nilai | Harus | Kalau salah |
| :- | :- | :- |
| `LSMinimumSystemVersion` | `26.0` | Aplikasi ditawarkan ke macOS yang tidak bisa menjalankannya, atau sebaliknya |
| `minos` | `26.0`, sama dengan di atas | Biasanya target hanya dipasang saat compile, belum saat link |
| `sdk` | `26.0` ke atas | Aplikasi memakai tampilan lama walaupun kodenya sudah benar. Build dengan SDK 26 atau 27 |

Build universal menampilkan nilai untuk tiap arsitektur. Periksa semuanya.

## Aplikasi lama yang belum sesuai

Jangan mengubah semuanya diam-diam saat diminta mengerjakan hal lain. Kerjakan yang diminta, lalu sebutkan bagian standar yang belum terpenuhi dan tawarkan perbaikannya. Pembaru yang sudah ada **tidak diganti**; cukup ditambah pemasangan otomatis (lihat referensi auto-update).

## Rilis

1. Naikkan versi (`x.y.z`), tulis catatan rilis, commit.
2. `cek-standar.sh` tanpa `GAGAL`, test lulus.
3. `backup-keychain.sh cek "<Nama App Signing>"` harus `SUDAH`. **Jangan merilis dengan sertifikat yang belum dicadangkan.**
4. Build rilis, tanda tangani dengan sertifikat tetap, `codesign --verify --strict`.
5. Buat berkas rilis dengan nama yang dicari pembaru, lalu tag `vX.Y.Z` di repo rilis **publik**. Minta persetujuan user sebelum mempublikasikan.
6. **Uji update sungguhan:** pasang versi sebelumnya, tunggu ia memperbarui dirinya, pastikan terbuka lagi dan izin privasinya bertahan.
7. Tutup aplikasi uji; buka lagi versi terpasang kalau tadi berjalan.
