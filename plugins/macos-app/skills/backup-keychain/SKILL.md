---
name: backup-keychain
description: Cadangkan Keychain macOS, terutama sertifikat penanda tangan aplikasi, secara terenkripsi ke iCloud Drive, dan pulihkan di Mac baru. Gunakan sebelum merilis aplikasi macOS, saat membuat sertifikat atau kunci penanda tangan baru (termasuk kunci Sparkle), saat pindah atau reset Mac, dan saat user meminta "backup keychain", "cadangkan sertifikat", "sertifikat hilang", "pulihkan keychain", atau "pindah Mac".
argument-hint: "[cek | cadangkan | buat \"Nama App Signing\"]"
---

# Backup Keychain ke iCloud Drive

Sertifikat penanda tangan hanya ada di login keychain satu Mac. Kalau hilang, semua aplikasi yang sudah terpasang **menolak update berikutnya** dan pengguna harus memasang ulang manual. Karena itu cadangannya wajib.

Lokasi: **iCloud Drive › Backup Keychain** (`~/Library/Mobile Documents/com~apple~CloudDocs/Backup Keychain`). Semua berkas dienkripsi AES-256 sebelum ditulis.

```bash
B="${CLAUDE_SKILL_DIR}/scripts/backup-keychain.sh"
```

## Siapa menjalankan apa

| Perintah | Dijalankan | Guna |
| :- | :- | :- |
| `bash "$B" siapkan` | **User, di Terminal** | Membuat kata sandi cadangan (sekali) |
| `bash "$B" cadangkan --p12` | User, atau Claude setelah memberi tahu user | Sekali, untuk sertifikat yang sudah ada. macOS menampilkan dialog izin untuk setiap kunci |
| `bash "$B" cadangkan` | Claude boleh | Salinan login keychain utuh, tanpa dialog |
| `bash "$B" cek ["Nama App Signing"]` | Claude boleh | Sudah dicadangkan atau belum. Wajib sebelum rilis |
| `bash "$B" uji` | Claude boleh | Membuka cadangan terbaru untuk memastikan utuh |
| `bash "$B" pulihkan <berkas>` | **User, di Terminal** | Di Mac baru |

Saat meminta user menjalankan sesuatu, tulis path lengkap skripnya supaya tinggal disalin.

## Sertifikat aplikasi baru

```bash
bash "${CLAUDE_SKILL_DIR}/scripts/buat-sertifikat.sh" "Nama App Signing"
```

Skrip ini mencadangkan sertifikat **sebelum** memasangnya di keychain, dan menolak bekerja kalau cadangan belum siap. Satu sertifikat per aplikasi, dipakai untuk semua versi. Setelah itu catat SHA-1-nya di skrip build.

## Aturan

- **Jangan meminta, menampilkan, atau menerima kata sandi cadangan di chat.** Kalau user mengetiknya di chat, sarankan menggantinya.
- **Jangan menjalankan `security find-generic-password -w`, `security dump-keychain -d`,** atau perintah lain yang mencetak isi Keychain.
- Jangan menaruh `.p12`, `.pem`, `.key`, atau hasil `pulihkan` di folder proyek atau iCloud Drive tanpa enkripsi. Pastikan `*.p12`, `*.pem`, `*.key` ada di `.gitignore`.
- Jangan menghapus cadangan lama atau sertifikat dari Keychain tanpa permintaan user.
- Ingatkan user menyimpan kata sandi cadangan di aplikasi Passwords atau password manager. Tanpa itu, cadangan tidak bisa dibuka di Mac baru.

## Yang ikut tercadang

- `cadangkan`: login keychain utuh (sertifikat, kunci, kata sandi yang disimpan aplikasi). Sepuluh salinan terbaru disimpan. Isinya terbuka dengan password login Mac lama.
- `cadangkan --p12` dan `buat-sertifikat.sh`: sertifikat sebagai `.p12`, bisa dipasang di Mac mana pun, dan tidak pernah dihapus otomatis. Hanya ini yang dihitung `cek`.
- **Tidak ikut:** iCloud Keychain (kata sandi Safari, passkey). Itu sudah disinkronkan Apple.
- Kunci EdDSA Sparkle ikut di salinan login keychain. Untuk `.p12`-nya tidak ada; ekspor terpisah dengan `generate_keys -x`, simpan hanya di dalam arsip terenkripsi.
