# Peta ancaman → kontrol (web · auth · API · desktop · mobile)

Checklist ringkas lintas permukaan. Format tiap baris: **ancaman → kontrol wajib**. Kolom terakhir menunjuk skill dengan aturan dan alur audit lengkapnya. Pakai ini sebagai peta cepat sebelum membangun; dalami di skill terkait.

Asumsi dasar untuk semua permukaan: **penyerang memakai AI** untuk membaca bundle JS, APK/IPA, binary desktop, dan source map; memetakan semua endpoint; lalu mencoba ribuan payload dan ID otomatis. Tidak ada keamanan lewat "tersembunyi".

## 1. Web (browser)
| Ancaman | Kontrol | Skill |
| :- | :- | :- |
| Injection (SQL/HTML/perintah) | Query berparameter; escape output per konteks; tidak ada eval/shell dengan input | `secure-web` |
| XSS | Auto-escaping framework aktif; HTML mentah hanya setelah sanitasi (DOMPurify); CSP | `secure-web` |
| CSRF | Token CSRF aktif untuk form berbasis cookie; `SameSite` | `secure-web` |
| Upload berbahaya | Whitelist tipe + cek MIME isi, nama acak, storage privat non-eksekusi | `secure-web` |
| Header/konfig bocor | HTTPS+HSTS, CSP, nosniff, frame-ancestors; debug mati; error generik | `secure-web` |
| SSRF/redirect terbuka | Whitelist host; tolak IP privat/metadata; redirect ke path/whitelist | `secure-web` |

## 2. Auth & session (semua permukaan)
| Ancaman | Kontrol | Skill |
| :- | :- | :- |
| Password lemah/terbongkar | bcrypt/argon2 bawaan framework | `secure-web` |
| Brute force login/OTP/reset | Rate limit per user & IP di server | `secure-web` · `api-security` |
| Session hijack/fiksasi | Cookie `HttpOnly`+`Secure`+`SameSite`; regenerate setelah login; logout hapus token | `secure-web` |
| Token reset disalahgunakan | Sekali pakai + kedaluwarsa | `secure-web` |
| JWT lemah | Verifikasi signature; tolak alg `none`; masa berlaku pendek + refresh | `api-security` |
| Akun admin | MFA bila bisa; role dicek di server | `secure-web` · `api-security` |

## 3. API
| Ancaman | Kontrol | Skill |
| :- | :- | :- |
| BOLA/IDOR (resource milik orang lain) | Query di-scope ke pemilik/tenant; 404 untuk bukan-milik | `api-security` |
| BFLA (aksi admin via ganti method/path) | Cek permission per aksi di server | `api-security` |
| Mass assignment | Whitelist/DTO; `role`/`price`/`status`/`user_id` di-set server | `api-security` |
| Over-exposure data | Response lewat Resource/DTO field eksplisit | `api-security` |
| Tanpa batas (rate/pagination/ukuran) | Rate limit, pagination maks, batas body, timeout | `api-security` |
| Webhook/data pihak ketiga palsu | Verifikasi signature + idempoten; validasi respons | `api-security` |
| Dokumentasi/introspection terbuka | Swagger/GraphQL introspection tertutup di production | `api-security` |

## 4. Desktop (macOS native, Electron, Tauri)
| Ancaman | Kontrol | Skill |
| :- | :- | :- |
| Secret di-embed di binary | Jangan embed; token per-user dari server; rahasia di server | `secure-desktop` |
| Token di UserDefaults/plist/localStorage | Keychain / `safeStorage` / keyring OS | `secure-desktop` |
| Auto-update palsu (jalur RCE) | Feed HTTPS + paket bertanda tangan (Sparkle EdDSA / installer tertandatangani) | `secure-desktop` |
| Rilis lama disodorkan sebagai update (downgrade) | Versi dalam paket = versi yang ditawarkan, dan lebih baru dari yang terpasang | `secure-desktop` |
| Sertifikat/kunci rilis hilang atau bocor | Satu sertifikat tetap; cadangan terenkripsi di luar repo | `macos-app:backup-keychain` |
| Command injection dari nama file/path | Proses dengan argumen array, bukan `sh -c`; validasi & batasi path | `secure-desktop` |
| Electron renderer bocor ke Node | `contextIsolation:true`, `nodeIntegration:false`, `sandbox:true`, CSP, IPC divalidasi | `secure-desktop` |
| Kode tak tertandatangani / entitlement lebar | Code signing + notarization + Hardened Runtime; entitlement seperlunya | `secure-desktop` |

## 5. Mobile (Android, iOS, Flutter, React Native)
| Ancaman | Kontrol | Skill |
| :- | :- | :- |
| Secret di APK/IPA/bundle | Jangan embed; panggil lewat backend; token user yang bisa dicabut | `secure-mobile` |
| Token/PII di storage plaintext | EncryptedSharedPreferences/Keystore, Keychain, secure storage | `secure-mobile` |
| Komponen `exported` disalahgunakan | `exported=false` kecuali publik; validasi intent; `PendingIntent` immutable | `secure-mobile` |
| WebView jembatan ke native | Hindari `addJavascriptInterface`; konten tepercaya; origin whitelist | `secure-mobile` |
| Trafik cleartext / MITM | HTTPS saja; jangan terima semua sertifikat; pinning untuk app sensitif | `secure-mobile` |
| Otorisasi diandalkan di client | Semua cek milik-siapa/harga/kuota di server | `api-security` |

## Lintas semua
- **Pesan error** hanya memuat pesan, kode, dan ID kejadian; detail teknis di log (`kode-error:katalog-error`).
- **Secret** hanya di env/secret manager/secure store OS — tidak pernah di kode, bundle frontend, APK, binary, atau git. Yang ada di sisi client dianggap publik.
- **Memperbaiki celah** di aplikasi yang sudah jalan: lewat `safe-fix` (baseline test, perubahan minimal, cek client lama) — perbaikan tidak boleh merusak fitur tanpa sepengetahuan user.
- **Sebelum merge**: `pr-review`. **Website publik/anti scraping**: `anti-clone`.
- Setiap aplikasi (web/desktop/mobile) yang memanggil API → keamanan sebenarnya di server: `api-security`.
