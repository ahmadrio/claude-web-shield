# Komponen dan ukuran Material 3

Dicek Januari 2027: `material3` 1.5.0 (stabil sejak 18 November 2026). Nama API cepat berubah. Kalau versi di proyek berbeda, baca catatan rilisnya dulu dan jangan mengarang nama komponen.

## Komponen lama dan penggantinya

Komponen lama masih bisa di-build, tetapi jangan dipakai untuk layar baru:

| Jangan | Pakai | Di Compose |
| :- | :- | :- |
| Segmented button | Kelompok tombol tersambung | `ToggleButton` + `ButtonGroupDefaults` |
| Navigation drawer | Rail lebar, biasa atau modal | `WideNavigationRail`, `ModalWideNavigationRail` |
| Navigation bar 80 dp | Navigation bar 64 dp | `ShortNavigationBar` |
| Bottom app bar | Toolbar menempel di bawah | `FlexibleBottomAppBar` |
| App bar sedang dan besar versi lama | Versi fleksibel | `MediumFlexibleTopAppBar`, `LargeFlexibleTopAppBar` |
| FAB kecil 40 dp | FAB 56, 80, atau 96 dp | `FloatingActionButton` dan versi `Medium`/`Large` |
| `TabRow` | Tab utama atau tab kedua | `PrimaryTabRow`, `SecondaryTabRow` |

## Memilih komponen

| Kebutuhan | Komponen |
| :- | :- |
| Aksi utama | `Button` |
| Aksi pendamping di sebelahnya | `FilledTonalButton` atau `OutlinedButton` |
| Aksi ringan, misalnya di dialog | `TextButton` |
| Satu aksi terpenting di layar daftar | FAB. Kalau perlu teks, `SmallExtendedFloatingActionButton` |
| Beberapa aksi sejenis dari satu tombol | `FloatingActionButtonMenu` |
| Pilihan dan detail tambahan di ponsel | `ModalBottomSheet`, satu dalam satu waktu |
| Keputusan yang harus dijawab | `AlertDialog` |
| Saringan | `FilterChip` |
| Nyala atau mati, langsung berlaku | `Switch` |
| Isian | `OutlinedTextField` atau `TextField` dengan `TextFieldState`. Kata sandi: `SecureTextField` |

## Ukuran

| Bagian | Nilai |
| :- | :- |
| Area ketuk minimum | 48×48 dp, walaupun ikonnya 24 dp |
| Margin isi | 16 dp di ponsel, 24 dp mulai 600 dp |
| Skala jarak | 4, 8, 12, 16, 24, 32, 48 dp |
| Tinggi tombol | 40 dp (bawaan), 56 dp untuk aksi utama |
| App bar dan navigation bar | 64 dp |
| Lebar teks dan form di layar lebar | Dibatasi. Baris teks yang selebar tablet sulit dibaca |

Simpan skala jarak di satu tempat, bukan tersebar di tiap layar.

## Huruf

| Dipakai untuk | Gaya | Ukuran |
| :- | :- | -: |
| Angka ringkasan | `displaySmall` atau `headlineLarge` | 36 / 32 sp |
| Judul app bar | `titleLarge` | 22 sp |
| Judul kartu | `titleMedium` | 16 sp |
| Isi dan nama baris | `bodyLarge` | 16 sp |
| Keterangan | `bodyMedium` | 14 sp |
| Tombol | `labelLarge` | 14 sp |
| Label navigasi | `labelMedium` | 12 sp |

Untuk menekankan, pakai versi `Emphasized` (misalnya `titleMediumEmphasized`), bukan ukuran baru.

## Lebar jendela

| Nama | Lebar | Panel |
| :- | :- | :- |
| Compact | di bawah 600 dp | 1 |
| Medium | 600–839 dp | 1 |
| Expanded | 840–1199 dp | 2, misalnya daftar dan detail |
| Large | 1200–1599 dp | 2 |
| Extra-large | 1600 dp ke atas | 3 |

Daftar dengan detail memakai `ListDetailPaneScaffold` atau strategi adegan Navigation 3, supaya ponsel dan tablet memakai kode yang sama.

## Kerangka tema

```kotlin
@Composable
fun TemaAplikasi(
    gelap: Boolean = isSystemInDarkTheme(),
    warnaDinamis: Boolean = true,
    isi: @Composable () -> Unit,
) {
    val konteks = LocalContext.current
    val skema = when {
        warnaDinamis && Build.VERSION.SDK_INT >= 31 ->
            if (gelap) dynamicDarkColorScheme(konteks) else dynamicLightColorScheme(konteks)
        gelap -> SkemaGelap
        else -> SkemaTerang
    }
    MaterialExpressiveTheme(
        colorScheme = skema,
        typography = Typography(fontFamily = FontFamily.SansSerif),
        content = isi,
    )
}
```

- Pakai `MaterialTheme` kalau ingin gerak `standard` yang lebih tenang.
- Isi `fontFamily`. Di 1.5.0, `Typography()` kosong dilaporkan membuat gaya `Emphasized` sama persis dengan gaya biasa.
- Tetapkan `SkemaTerang` dan `SkemaGelap` sendiri, atau buat dengan Material Theme Builder.

## Masih percobaan di 1.5.0

`LoadingIndicator`, `MaterialShapes`, dan `AppBarWithSearch` masih butuh `@OptIn`. Boleh dipakai, tetapi bungkus dalam satu fungsi sendiri supaya mudah diganti.

Di 1.6.0 (masih alpha), `TextField` dengan `value` dan `onValueChange` ditandai usang. Tulis kode baru dengan `TextFieldState`.
