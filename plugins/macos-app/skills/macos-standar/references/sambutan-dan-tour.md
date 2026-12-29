# Sambutan, izin, dan tour

Setiap aplikasi macOS wajib punya tiga hal ini, supaya orang yang baru memasang langsung paham dan aplikasinya langsung bisa dipakai.

```
Aplikasi dibuka
 ├─ belum pernah selesai sambutan
 │    └─ Sambutan → Izin (kalau ada yang wajib) → Siap: [Mulai Tour]  [Nanti Saja]
 └─ sudah pernah dipakai
      ├─ semua izin wajib aktif → langsung masuk, tanpa sambutan
      └─ ada izin yang hilang   → halaman Izin saja: "Ada izin yang perlu diperbaiki"
```

## 1. Halaman sambutan

- Isinya ikon, nama aplikasi, satu kalimat manfaat, dan paling banyak tiga poin. Seluruh alur paling banyak tiga halaman.
- Muncul sekali. Simpan tandanya di `UserDefaults`, supaya tidak muncul lagi setelah auto-update membuka ulang aplikasi.
- Pengguna lama yang baru mendapat versi dengan sambutan **tidak** melihat sambutan penuh. Kenali dari data atau pengaturan yang sudah ada, lalu tawarkan tour sekali saja.
- Pakai pengaturan bawaan yang wajar. Jangan meminta login, rating, atau pengaturan yang bisa menunggu.
- Aplikasi menu bar: buka sambutan sebagai jendela biasa, lalu tunjukkan letak ikonnya di menu bar.

## 2. Halaman izin

Hanya izin yang **wajib** supaya aplikasi berfungsi yang diminta di sini. Izin lain diminta saat fiturnya pertama kali dipakai.

Tiap izin satu baris: nama persis seperti di Pengaturan Sistem, alasan dalam satu kalimat, status, dan satu tombol.

| Status | Tampilan |
| :- | :- |
| Aktif | Centang, tanpa tombol |
| Sebagian | Jelaskan apa yang belum bisa, dan cara melengkapinya |
| Belum | Tombol untuk memberi izin |

- **Alasan** menyebut kegunaannya: "Catat merekam suara rapat untuk dibuatkan notulen." Bukan "Butuh izin mikrofon".
- **Tombol.** Kalau macOS menampilkan dialog sendiri (mikrofon, kamera, notifikasi), pakai satu tombol "Lanjut". Jangan menulis "Izinkan" dan jangan meniru dialog sistem. Kalau harus lewat Pengaturan Sistem, tulis "Buka Pengaturan Sistem".
- **Status diperbarui sendiri** saat aplikasi aktif lagi (`NSApplication.didBecomeActiveNotification`), dan berkala selama halaman izin terbuka.
- **Rekam layar** biasanya baru berlaku setelah aplikasi dibuka ulang. Sediakan tombol "Buka Ulang Aplikasi".
- **Ditolak?** Aplikasi tetap terbuka. Fitur yang butuh izin itu menjelaskan apa yang kurang, dengan nomor error `6001` (`kode-error:katalog-error`). Jangan menampilkan halaman izin berulang-ulang dalam satu sesi.
- **Izin hilang setelah update** biasanya karena sertifikatnya berganti. Periksa `macos-app:backup-keychain`.

### Memeriksa status

| Izin | Periksa tanpa memunculkan dialog | Meminta |
| :- | :- | :- |
| Mengontrol aplikasi lain (nama lama: Accessibility) | `AXIsProcessTrusted()`, dan lihat bagian macOS 27.3 | Buka Pengaturan Sistem + langkah |
| Rekam layar | `CGPreflightScreenCaptureAccess()` | `CGRequestScreenCaptureAccess()` |
| Mikrofon, kamera | `AVCaptureDevice.authorizationStatus(for:)` | `AVCaptureDevice.requestAccess(for:)` |
| Notifikasi | `UNUserNotificationCenter.current().notificationSettings()` | `requestAuthorization(options:)` |
| Buka saat login | `SMAppService.mainApp.status` | `SMAppService.mainApp.register()` |
| Full Disk Access | Tidak ada API. Coba baca folder yang memang dibutuhkan | Buka Pengaturan Sistem + langkah |

### Perubahan di macOS 27.3

Izin untuk mengontrol aplikasi lain berganti nama dan cara. Petunjuk di aplikasi harus mengikuti versi macOS pengguna (`#available`):

| macOS | Nama di Privacy & Security | Cara memberi izin |
| :- | :- | :- |
| 26 | Accessibility | Nyalakan sakelarnya |
| 27.0–27.2 | Device Control and Data Access | Nyalakan sakelarnya |
| 27.3 ke atas | System & App Protection Override | Klik **+**, pilih aplikasinya, lalu **Choose Apps** atau **Bypass System Protections** |

- Accessibility di 27.3 hanya untuk teknologi bantu, jadi jangan mengarahkan pengguna ke sana.
- Izin yang sudah diberikan sebelum 27.3 tetap berlaku.
- Pengguna bisa memberi izin **sebagian**: hanya aplikasi tertentu, atau folder tertentu untuk Full Disk Access. Aplikasi harus tetap berjalan baik dan menampilkan status Sebagian.
- `AXIsProcessTrusted()` bisa bernilai `true` untuk izin sebagian. Dengan SDK 27.3, periksa izin penuh lewat `AXIsProcessTrustedWithOptions` dengan `kAXTrustedCheckOptionTargetBundleIdentifier` bernilai `kAXTrustedCheckTargetAllApplications`.
- `kAXTrustedCheckOptionPrompt` dilaporkan tidak lagi memunculkan dialog di 27.3. Jangan mengandalkannya.
- Tautan `?Privacy_AllFiles` **tidak didukung lagi** di 27.3. Buka halaman Privacy & Security, lalu tulis langkahnya. `?Privacy_Accessibility` dilaporkan masih membuka halaman yang benar.

Bagian ini cepat berubah. Sebelum menulis petunjuk izin, baca catatan rilis macOS terbaru dan coba sendiri di Mac. Nama dalam bahasa Indonesia diambil dari Pengaturan Sistem, jangan diterjemahkan sendiri.

## 3. Tour

- **3–6 langkah**, masing-masing menunjuk tombol yang sebenarnya. Isinya satu atau dua kalimat: gunanya apa, dan pintasannya apa.
  > **Pindai ulang.** Hitung lagi ukuran cache. Pintasannya ⌘R.
- Selalu bisa dilewati, juga dengan tombol Esc. Kalau sudah dilewati atau selesai, jangan muncul sendiri lagi.
- Biarkan orang mencoba langsung tombolnya. Langkah yang menghapus, mengirim, atau mengubah data hanya ditunjuk, atau dijalankan dalam mode coba dengan data contoh.
- Jelaskan yang khas dari aplikasi ini. Jangan menjelaskan cara memakai macOS.
- Fitur baru di versi berikutnya cukup satu tip di tombolnya, bukan mengulang seluruh tour.

### Bisa dibuka lagi

Sediakan di menu **Bantuan** (aplikasi menu bar: di menu ikonnya):

- Mulai Tour Lagi
- Pintasan Keyboard: daftar semua pintasan, dikelompokkan menurut tujuan
- Periksa Izin

### Satu sumber untuk nama dan pintasan

Tulis nama, kegunaan, dan pintasan tiap aksi **sekali**, lalu pakai di tombol, tooltip, menu, tour, dan daftar pintasan. Dengan begitu isi tour tidak pernah berbeda dari tombolnya. Kerangkanya:

```swift
enum Aksi: String, CaseIterable {
    case pindai

    var judul: String { switch self { case .pindai: "Pindai Ulang" } }
    var guna: String { switch self { case .pindai: "Hitung lagi ukuran cache" } }
    var pintasan: KeyboardShortcut { switch self { case .pindai: KeyboardShortcut("r") } }
    var teksPintasan: String { switch self { case .pindai: "⌘R" } }
}
```

Tombolnya memakai `.keyboardShortcut(aksi.pintasan)` dan `.help("\(aksi.guna) (\(aksi.teksPintasan))")`. Jangan memakai pintasan yang sudah dipakai macOS.

### TipKit

Pakai TipKit bawaan Apple, jangan membuat balon petunjuk sendiri:

- `Tips.configure()` sekali saat aplikasi mulai.
- `TipGroup(.ordered) { … }` untuk urutan langkah, dan `.popoverTip(…)` di tombolnya.
- `tip.invalidate(reason: .actionPerformed)` saat tombolnya sudah dipakai, supaya langkah berikutnya muncul.
- `await tip.resetEligibility()` pada tiap tip untuk "Mulai Tour Lagi". `Tips.resetDatastore()` hanya bisa dipanggil sebelum `configure()`, jadi itu untuk pengujian.

Electron dan Tauri memakai pustaka tour web, dengan aturan yang sama.

## Uji sebelum selesai

- [ ] Pasang baru: sambutan, izin, dan tour muncul berurutan, dan tour bisa dilewati.
- [ ] Buka kedua kali dan setelah auto-update: langsung masuk aplikasi.
- [ ] Cabut satu izin wajib, lalu buka lagi: hanya halaman izin yang muncul.
- [ ] Tolak semua izin: aplikasi tetap terbuka dan menjelaskan apa yang kurang.
- [ ] Menu Bantuan bisa membuka tour, pintasan, dan izin lagi.
- [ ] Setiap pintasan yang disebut di tour benar-benar berfungsi.
- [ ] Bisa dijalankan dengan keyboard saja, dan terbaca VoiceOver.

Sumber: Human Interface Guidelines [Onboarding](https://developer.apple.com/design/human-interface-guidelines/onboarding), [Privacy](https://developer.apple.com/design/human-interface-guidelines/privacy), [Offering help](https://developer.apple.com/design/human-interface-guidelines/offering-help); [catatan rilis macOS 27.3](https://developer.apple.com/documentation/macos-release-notes/macos-27_3-release-notes); [pengumuman perubahan izin](https://developer.apple.com/news/?id=oqng0zjk). Yang ditulis "dilaporkan" berasal dari laporan developer, belum dikonfirmasi Apple.
