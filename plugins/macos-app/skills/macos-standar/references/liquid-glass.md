# Tampilan terbaru: Liquid Glass (macOS 26 dan 27)

Prinsipnya: **pakai komponen sistem, glass datang sendiri.** Glass adalah lapisan untuk navigasi dan kontrol yang mengambang di atas konten, bukan hiasan untuk semua kotak.

## Urutan kerja

1. **Hapus yang menghalangi.** Latar buatan di toolbar, sidebar, sheet, dan popover (`.background(...)`, `NSVisualEffectView`, `.ultraThinMaterial`), judul jendela palsu, dan sudut dengan angka tetap.
2. **Pakai struktur sistem:** `NavigationSplitView`, `.toolbar`, `.inspector`, `Form` + `.formStyle(.grouped)`, `Settings { }`, `MenuBarExtra`, `.searchable`, `.sheet`, `.confirmationDialog`.
3. **Baru tambahkan glass** pada sedikit kontrol penting yang benar-benar mengambang di atas konten.

## API

| Kebutuhan | SwiftUI | AppKit |
| :- | :- | :- |
| Tombol | `.buttonStyle(.glass)`, `.buttonStyle(.glassProminent)` (satu aksi utama per layar) | `NSButton.BezelStyle.glass` |
| Kontrol buatan sendiri | `.glassEffect(.regular.interactive(), in: .capsule)` | `NSGlassEffectView` |
| Beberapa glass berdekatan | bungkus dengan `GlassEffectContainer(spacing:)`; `glassEffectID(_:in:)` untuk perubahan bentuk yang halus | `NSGlassEffectContainerView` |
| Kelompok toolbar | `ToolbarSpacer(.fixed)` di antara kelompok | `NSToolbarItem.Identifier.space` |
| Konten sampai ke bawah sidebar | `.backgroundExtensionEffect()` | `NSBackgroundExtensionView` |
| Bar buatan sendiri di atas konten yang digulir | `.safeAreaBar(edge:)`, `.scrollEdgeEffectStyle(_:for:)` | |
| Sudut mengikuti wadah | `ConcentricRectangle`, `.rect(corners: .concentric)` | |

Panel mengambang (launcher, HUD, notch): satu `NSGlassEffectView` sebagai latar panel, isi biasa di dalamnya. Jangan menumpuk glass di atas glass.

## Yang sering salah

- `Menu` di macOS mengabaikan `.buttonStyle(.glass)`: pasang `.glassEffect(.regular.interactive(), in: .capsule)` langsung pada `Menu`.
- Glass untuk isi (kartu, baris daftar, latar halaman) membuat teks sulit dibaca. Isi memakai latar biasa.
- Teks dan ikon dicampur dalam satu kelompok toolbar. Pilih ikon SF Symbols, dengan `Label` atau label aksesibilitas.
- Tint di semua tombol. Warna hanya untuk aksi utama atau status.
- `UIDesignRequiresCompatibility` di `Info.plist`: dilarang. Kunci ini memakai tampilan lama dan diabaikan mulai Xcode 27.

## macOS 27

Build dengan SDK 27 otomatis memakai tampilan Liquid Glass yang diperbarui, termasuk mengikuti slider kepekatan glass milik pengguna. Karena itu jangan memaksa opasitas sendiri. API baru yang berguna: `reorderable()` + `reorderContainer(for:isEnabled:move:)` untuk mengurutkan isi dengan drag, `concentricCornerRadii` di `GeometryProxy`, serta `visibilityPriority(_:)` dan `ToolbarOverflowMenu` untuk toolbar di jendela sempit (pastikan dulu tersedia untuk macOS di dokumentasinya). Pakai di balik `#available(macOS 27, *)` kalau minimumnya 26.

Sebelum memakai API yang belum pernah dipakai di proyek, baca dokumentasi Apple versi terbaru (tambahkan `.md` di akhir alamat halaman developer.apple.com). Apple memperbarui desain setiap tahun; kalau ada versi macOS yang lebih baru dari 27, cari dulu perubahannya.

## Ikon aplikasi

Buat berlapis dengan Icon Composer (`.icon`), supaya tampil benar dalam mode terang, gelap, clear, dan tinted. Jangan menggambar bayangan, kilap, atau sudut membulat sendiri. Build tanpa Xcode memakai `.icns`: gambar tetap satu bentuk penuh tanpa bayangan.

## Uji sebelum selesai

- Terang dan gelap, di atas wallpaper terang dan ramai.
- Accessibility › Display: Reduce Transparency, Increase Contrast, dan Reduce Motion.
- Jendela paling kecil dan layar penuh.
- Navigasi keyboard, dan VoiceOver pada tombol yang hanya berisi ikon.
