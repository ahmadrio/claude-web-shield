# Jarak dan padding aplikasi Mac

Prinsipnya: **pakai jarak bawaan sistem dulu, angka sendiri belakangan.** `List`, `Table`, `Form` + `.formStyle(.grouped)`, `.toolbar`, dan sidebar sudah punya jarak yang benar dan ikut berubah saat macOS diperbarui. Jangan menimpanya.

## Skala

Untuk tata letak buatan sendiri, hanya enam angka ini yang dipakai:

| Jarak | Nama | Dipakai untuk |
| -: | :- | :- |
| 4 | `rapat` | Ikon dengan labelnya, judul dengan keterangan di bawahnya |
| 8 | `dekat` | Elemen dalam satu baris yang membahas hal yang sama |
| 12 | `kontrol` | Antar tombol atau kolom isian, padding mendatar baris dalam kartu |
| 16 | `kelompok` | Antar kelompok, padding kartu |
| 20 | `tepi` | Tepi isi jendela |
| 24 | `bagian` | Antar bagian besar, sekeliling tombol ikon tanpa bingkai |

Angka 12 dan 24 di sekitar kontrol mengikuti Human Interface Guidelines Apple. Angka lainnya ketetapan standar ini, supaya semua aplikasi seragam.

Simpan di satu tempat, bukan tersebar di tiap layar. Kalau proyeknya sudah punya konstanta jarak, pakai yang ada.

```swift
enum Jarak {
    static let rapat: CGFloat = 4
    static let dekat: CGFloat = 8
    static let kontrol: CGFloat = 12
    static let kelompok: CGFloat = 16
    static let tepi: CGFloat = 20
    static let bagian: CGFloat = 24
}
```

## Aturan

- **Dekat berarti berhubungan.** Jarak di dalam kelompok selalu lebih kecil daripada jarak ke kelompok lain.
- **Satu garis tepi.** Judul, ringkasan, dan kartu mulai dari garis kiri yang sama. Baris anak boleh menjorok supaya terlihat sebagai bagian dari induknya.
- **Padding dipasang sekali.** Tentukan siapa yang memberi jarak: wadahnya atau isinya, jangan keduanya.
- **Ukuran klik:** kontrol 28×28 pt, minimum 20×20 pt. Kalau ikonnya kecil, perbesar area kliknya dengan `.frame` + `.contentShape`.
- **Teks:** ukuran dasar 13 pt, paling kecil 10 pt.
- **Tidak muat?** Kurangi isi, lipat, atau gulir. Jangan merapatkan jarak atau mengecilkan huruf.
- **Jendela kecil:** tetapkan ukuran minimum jendela, dan tepi isi tetap 20.

## Cara yang benar di SwiftUI

| Hindari | Pakai |
| :- | :- |
| `.padding(.bottom, 80)` supaya isi tidak tertutup bar | `.safeAreaBar(edge: .bottom)`, atau `.safeAreaInset(edge: .bottom)` kalau minimumnya di bawah 26 |
| Padding di dalam `ScrollView` yang memotong scrollbar | `.contentMargins(.horizontal, Jarak.tepi, for: .scrollContent)` |
| `.offset` atau padding negatif untuk meluruskan | `alignment:` pada stack, atau `Grid` |
| `Spacer().frame(height: 13)` | `spacing:` pada stack |
| Tinggi baris dikunci dengan `.frame(height:)` | Biarkan mengikuti isi, atau `.frame(minHeight:)` |

## Menghitung angka yang tersebar

```bash
grep -rhoE '(\.padding\([^)]*|spacing: *)[0-9]+' --include='*.swift' . | grep -oE '[0-9]+$' | sort -n | uniq -c
```

Lebih dari enam angka berbeda, atau angka seperti 5, 7, 13, dan 18, menandakan jaraknya belum konsisten. Ganti ke angka terdekat di skala, lalu lihat hasilnya di layar.

Sumber: [Human Interface Guidelines, Accessibility](https://developer.apple.com/design/human-interface-guidelines/accessibility) dan [Layout](https://developer.apple.com/design/human-interface-guidelines/layout).
