# Auto-update dan auto-install

Yang wajib: aplikasi **mengecek sendiri, mengunduh, memeriksa tanda tangan, memasang, dan membuka ulang** tanpa klik. Pengguna tidak perlu mengunduh DMG lagi atau menyeret aplikasi ke Applications.

```
cek GitHub Releases → unduh zip → periksa (bundle ID + sertifikat + versi) → tunggu saat aman → tukar app → buka lagi
                                                 └─ gagal di mana pun: app lama tetap terpasang
```

## Pilih jalurnya

| Kondisi proyek | Lakukan |
| :- | :- |
| Aplikasi baru | Salin [templates/PembaruOtomatis.swift](../templates/PembaruOtomatis.swift). Tanpa pustaka luar |
| Sudah punya `UpdateChecker`/`UpdateInstaller` sendiri | Pertahankan. Panggil `install` otomatis setelah versi baru ditemukan, dengan aturan "saat aman" di bawah |
| Sudah memakai Sparkle | Pertahankan. Lihat [Sparkle](#sparkle) |
| Electron / Tauri | `electron-updater` atau updater Tauri dengan `pubkey`; pasang otomatis saat aplikasi tidak dipakai |

## Memasang template

```swift
@main
struct NamaApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var delegate
    // ...
}

final class AppDelegate: NSObject, NSApplicationDelegate {
    let pembaru = PembaruOtomatis(.init(repo: "ahmadrio/nama-app-release", awalanBerkas: "Nama-App"))

    func applicationDidFinishLaunching(_ notification: Notification) {
        pembaru.alasanMenunggu = { [weak self] in self?.perekam.sedangMerekam == true ? "Sedang merekam" : nil }
        pembaru.mulai()
    }
}
```

Di Settings dan menu:

```swift
Toggle("Perbarui otomatis", isOn: $pembaru.otomatis)      // @Bindable var pembaru
Button("Periksa Pembaruan…") { pembaru.cekSekarang() }
if case .gagal(let pesan) = pembaru.status { Text(pesan).foregroundStyle(.secondary) }
```

Setelah terbuka lagi, `baruDiperbaruiKe` berisi versi barunya. Tampilkan sekali, singkat: "Diperbarui ke 1.2.0".

## Aturan yang tidak boleh dilanggar

- **Tanda tangan diperiksa terhadap aplikasi yang sedang berjalan** (designated requirement: bundle ID + sertifikat) sebelum dipasang. Berkas yang diunduh aplikasi sendiri tidak dikarantina, jadi Gatekeeper tidak ikut memeriksa. Checksum dari server yang sama tidak menggantikan ini.
- **Versi di dalam aplikasi harus sama dengan tag.** Tanpa itu, rilis lama yang sah bisa disodorkan sebagai versi baru.
- **Repo rilis harus publik.** Kalau kode sumbernya privat, pakai dua repo: `nama-app` (privat) dan `nama-app-release` (publik, hanya rilis). Token GitHub tidak pernah ditanam di aplikasi.
- **Pasang hanya saat aman.** Isi `alasanMenunggu` untuk rekaman, ekspor, proses berjalan, dan dokumen yang belum disimpan. Template juga menunggu sampai aplikasi tidak dipakai.
- **Penukaran satu langkah** (`renamex_np` + `RENAME_SWAP` atau `replaceItemAt`), bukan hapus lalu salin.
- **Build debug tidak memperbarui diri.** `mulai()` tidak melakukan apa-apa saat `DEBUG`. Build dengan `swiftc` langsung perlu `-DDEBUG`.
- **Sertifikat tidak pernah diganti.** Rilis dengan sertifikat lain ditolak semua aplikasi yang sudah terpasang, dan izin privasi pengguna hilang.

## Format rilis di GitHub

- Tag `v1.2.0`, bukan draft atau pre-release; `CFBundleShortVersionString` persis `1.2.0`.
- Berkas `Nama-App-1.2.0.zip` berisi tepat satu `.app`: `ditto -c -k --keepParent "Nama App.app" Nama-App-1.2.0.zip`.
- DMG boleh ikut dilampirkan untuk pemasangan pertama.

## Batasan yang harus disampaikan

- Tanpa Apple Developer Program (sertifikat self-signed, tidak dinotarisasi), **pemasangan pertama** tetap melewati System Settings › Privacy & Security › Open Anyway. Update berikutnya tidak.
- Aplikasi yang dibuka langsung dari Downloads atau DMG tidak bisa memperbarui diri (kode 7002). Minta pengguna memindahkannya ke Applications.
- Aplikasi dari Mac App Store diperbarui App Store dan tidak boleh memakai pembaru sendiri.

## Sparkle

`Info.plist`:

| Kunci | Nilai | Guna |
| :- | :- | :- |
| `SUFeedURL` | `https://…/appcast.xml` | Wajib HTTPS |
| `SUPublicEDKey` | kunci publik dari `generate_keys` | Verifikasi EdDSA |
| `SUEnableAutomaticChecks` | `YES` | Mengecek tanpa bertanya |
| `SUAutomaticallyUpdate` | `YES` | Mengunduh dan memasang di latar belakang |
| `SUVerifyUpdateBeforeExtraction` | `YES` | Periksa sebelum diekstrak (2.7.3+) |
| `SURequireSignedFeed` | `YES` | Appcast ikut ditandatangani (2.9+) |

Sparkle memasang saat aplikasi ditutup. Untuk aplikasi menu bar yang jarang ditutup, pasang langsung lewat `updater(_:willInstallUpdateOnQuit:immediateInstallationBlock:)`: kembalikan `true`, lalu panggil bloknya saat aman. Kunci privat EdDSA ada di Keychain, jadi ikut wajib dicadangkan.
