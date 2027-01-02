# Flutter dan React Native

Satu kode untuk dua platform tidak berarti satu tampilan. **Merek dan isinya sama, kebiasaannya mengikuti platform.** Orang paling cepat merasa asing pada navigasi, sheet, dialog, dan cara kembali.

## Yang mengikuti platform

| Bagian | Android | iPhone |
| :- | :- | :- |
| Navigasi utama | Navigation bar Material, label selalu ada | Tab bar sistem, mengambang |
| Kembali | Gestur dari kiri atau kanan, dengan animasi intip | Geser dari tepi kiri, tombol ‹ tanpa teks |
| Aksi utama | FAB atau tombol penuh | Kanan atas di toolbar |
| Dialog | Tombol teks di kanan bawah | Peringatan sistem |
| Pemilih tanggal dan waktu | Material | Sistem |
| Tampilan bar | Warna permukaan, tanpa blur | Liquid Glass dari sistem |
| Area ketuk | 48 dp | 44 pt |
| Huruf | Roboto atau huruf merek | San Francisco atau huruf merek |

Yang sama di keduanya: warna merek, ilustrasi, nama fitur, susunan isi, dan kata-kata di tombol.

Utamakan komponen navigasi **native** dari pustakanya. Tab bar yang digambar sendiri tidak mendapat glass asli dan tidak pindah ke samping di iPhone Duo.

## Cara membaca pengaturan pengguna

| Pengaturan | Flutter | React Native |
| :- | :- | :- |
| Terang atau gelap | `MediaQuery.platformBrightnessOf`, `themeMode: ThemeMode.system` | `useColorScheme()` |
| Ukuran teks | `MediaQuery.textScalerOf`, jangan dikunci | `allowFontScaling` dibiarkan menyala |
| Kurangi gerak | `MediaQuery.disableAnimationsOf` | `AccessibilityInfo.isReduceMotionEnabled()` |
| Ukuran jendela | `MediaQuery.sizeOf` atau `LayoutBuilder` | `useWindowDimensions()`, bukan `Dimensions.get` |
| Tepi aman | `SafeArea` | `react-native-safe-area-context` |
| Nama untuk pembaca layar | `Semantics(label:)`, `tooltip` | `accessibilityLabel`, `accessibilityRole` |

## Catatan Flutter

- Mulai Flutter 3.50, `package:flutter/material.dart` dan `cupertino.dart` ditandai usang. Penggantinya paket `material_ui` dan `cupertino_ui`. Pindahkan dengan `dart fix --apply --code=migrate_design_widgets`.
- Buat tema dari `ColorScheme.fromSeed`, lengkap dengan `darkTheme`.
- Tidak semua komponen Expressive tersedia. Periksa catatan rilis `material_ui`, jangan meniru komponen yang belum ada.

Sumber: [panduan migrasi Flutter](https://docs.flutter.dev/release/breaking-changes/material-ui-and-cupertino-ui). Sebagian tabel diringkas dari [apple-design-skill](https://github.com/dickwu/apple-design-skill) (MIT, © 2026 Peilin Wu) dan [material-3-skill](https://github.com/hamen/material-3-skill) (MIT, © 2026 CWTI Ltd).
