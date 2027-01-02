# Liquid Glass di iPhone (iOS 26 dan 27)

Prinsipnya sama dengan di Mac: **pakai komponen sistem, glass datang sendiri.** Glass adalah lapisan untuk navigasi dan kontrol yang mengambang di atas isi.

## Urutan kerja

1. **Hapus yang menghalangi.** Latar toolbar dan tab bar buatan sendiri, `UIBarAppearance` yang pekat, `.ultraThinMaterial` tiruan, tab bar dari `HStack`, dan sudut dengan angka tetap.
2. **Pakai struktur sistem:** `TabView`, `NavigationStack`, `NavigationSplitView`, `.toolbar`, `.sheet`, `.searchable`, `List`, `Form`.
3. **Baru tambahkan glass** pada sedikit kontrol penting yang benar-benar mengambang.

## API

| Kebutuhan | SwiftUI | UIKit |
| :- | :- | :- |
| Tombol mengambang | `.buttonStyle(.glass)`, `.buttonStyle(.glassProminent)` | `.glass()`, `.prominentGlass()` |
| Kontrol buatan sendiri | `.glassEffect(.regular.interactive(), in: .capsule)` | `UIGlassEffect` di `UIVisualEffectView` |
| Beberapa glass berdekatan | `GlassEffectContainer(spacing:)` | `UIGlassContainerEffect` |
| Tab bar mengecil saat digulir | `.tabBarMinimizeBehavior(.onScrollDown)` | `tabBarMinimizeBehavior` |
| Kontrol tetap di atas tab bar, misalnya pemutar | `.tabViewBottomAccessory { }` | `UITabAccessory` |
| Bar buatan sendiri di atas isi | `.safeAreaBar(edge:)` | |
| Pudar di tepi bar | `.scrollEdgeEffectStyle(_:for:)` | |
| Kelompok toolbar | `ToolbarItemGroup`, `ToolbarSpacer(.fixed)` | `UIBarButtonItemGroup` |
| Sheet bertahap | `.presentationDetents([.medium, .large])`, `.presentationDragIndicator(.visible)` | `detents`, `prefersGrabberVisible` |
| Tab bar menjadi sidebar di iPad | `.tabViewStyle(.sidebarAdaptable)` | `UITabBarController` |

Sebelum memakai API yang belum pernah dipakai di proyek, baca dokumentasi Apple versi terbaru (tambahkan `.md` di akhir alamat halaman developer.apple.com). API iOS 27 dipakai lewat `if #available(iOS 27, *)` kalau minimumnya 26.

## Yang sering salah

- Glass di kartu, baris daftar, atau latar halaman. Isi memakai latar biasa.
- Glass di atas glass, atau beberapa glass berdekatan tanpa `GlassEffectContainer`.
- `.clear` di atas teks atau daftar.
- Lebih dari satu tombol `.glassProminent` di satu layar.
- Tombol toolbar berisi gambar saja, tanpa nama. Tulis `Label("Bagikan", systemImage: "square.and.arrow.up")`, karena namanya dipakai VoiceOver dan menu luapan.
- Tombol Kembali dan Tutup diberi teks. Pakai simbol bawaannya.
- Teks dan ikon berdempetan di satu kelompok toolbar, sehingga terbaca sebagai satu tombol.
- `.toolbarBackground(...)` dengan warna pekat. Ini menutup efek tepi bawaan.
- Glass buatan sendiri tidak berubah saat Reduce Transparency menyala. Baca `accessibilityReduceTransparency`, lalu ganti dengan warna solid.

## iPhone Duo

iPhone Duo punya layar luar dan layar dalam dengan engsel di tengah. Aplikasi yang memakai komponen sistem dan mau berubah ukuran menyesuaikan diri sendiri.

| Hindari | Pakai |
| :- | :- |
| `UIScreen.main.bounds`, `.frame(width: 390)`, atau memeriksa jenis perangkat | Size class, margin, dan safe area |
| Tab bar dan toolbar buatan sendiri | Milik sistem. Di layar luar dan mode mendatar, sistem memindahkannya ke samping |
| Memaksa bar kembali ke bawah | Biarkan letak bawaannya |
| `Spacer()` antartombol toolbar | `ToolbarItemGroup` |
| Fungsi yang hanya ada di salah satu layar | Fungsi sama di kedua layar. Layar dalam boleh menampilkan satu tingkat lebih banyak, misalnya daftar dan detail |
| Tombol atau teks penting di garis lipatan | Kisi berkolom genap, atau `ReservedRegion` untuk komponen buatan sendiri |
| Menu titik tiga buatan sendiri | `ToolbarOverflowMenu` |

Coba semua posisi di Device Hub (Xcode): layar luar, layar dalam, setengah terlipat, dan dua aplikasi berdampingan.

## Ikon aplikasi

- Buat berlapis dengan Icon Composer (`.icon`): satu latar dan satu atau beberapa lapisan depan, kotak penuh tanpa sudut membulat.
- Bentuk terisi dengan tepi tegas. Hindari garis tipis, foto, tiruan tombol, dan teks.
- Jangan menggambar bayangan, kilap, atau blur sendiri.
- Periksa versi terang, gelap, clear, dan tinted. Versi gelap dibuat dari versi terang.

## Uji di simulator

```bash
xcrun simctl ui booted appearance dark
xcrun simctl ui booted content_size accessibility-extra-extra-extra-large
xcrun simctl io booted screenshot gelap-teks-besar.png
# kembalikan setelah selesai
xcrun simctl ui booted appearance light
xcrun simctl ui booted content_size large
```

Sumber: Human Interface Guidelines [Materials](https://developer.apple.com/design/human-interface-guidelines/materials), [Designing for iPhone Duo](https://developer.apple.com/design/human-interface-guidelines/designing-for-iphone-duo), [Sheets](https://developer.apple.com/design/human-interface-guidelines/sheets), dan [App icons](https://developer.apple.com/design/human-interface-guidelines/app-icons); [pembaruan SwiftUI](https://developer.apple.com/documentation/updates/swiftui).
