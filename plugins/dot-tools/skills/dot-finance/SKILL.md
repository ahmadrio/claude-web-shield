---
name: dot-finance
description: Standar dan template keuangan/admin di DOT — invoice, konversi quotation menjadi invoice, pelacakan budget proyek, dan laporan pengeluaran. Gunakan saat membuat invoice, menghitung pajak/total, melacak budget, membuat laporan biaya, atau saat diminta "bikin invoice", "tagihan", "budget proyek", "laporan pengeluaran", "rekap keuangan".
argument-hint: "[invoice|budget|expense]"
---

# DOT · Finance & Admin

Standar untuk finance/admin di DOT. Angka harus konsisten dan bisa ditelusuri. Untuk tabel hitung-hitungan (budget, rekap), hasil akhir lebih baik berupa spreadsheet (skill `xlsx` atau tipe Sheets) daripada teks.

## Prinsip
- Setiap total dihitung ulang, bukan diketik manual; tunjukkan rumus/komponennya.
- Invoice merujuk ke quotation/PO yang disetujui (`dot-sales`).
- Nomor dokumen berurutan dan unik; simpan jejak tanggal dan status pembayaran.
- Jangan menaruh nomor rekening/pembayaran lengkap di tempat yang tidak semestinya.

## Template: Invoice
```markdown
# INVOICE — PT DOT Indonesia
No: <INV/DOT/bulan/urut> · Tanggal: <tanggal> · Jatuh tempo: <tanggal>
Kepada: <Klien, alamat, NPWP bila ada>
Referensi: <No. Quotation/PO>

| # | Deskripsi | Qty | Harga satuan | Subtotal |
| :- | :- | :-: | --: | --: |

Subtotal: <Rp>
PPN <11%> (bila berlaku): <Rp>
Total tagihan: <Rp>
Terbilang: <... rupiah>

## Pembayaran
<metode & tujuan transfer sesuai kebijakan DOT> · Termin: <mis. 50/50>
## Catatan
<masa pembayaran, denda keterlambatan bila ada>
```

## Template: Budget proyek (lebih baik sebagai Sheets)
```markdown
| Kategori | Rencana | Aktual | Selisih | Catatan |
| :- | --: | --: | --: | :- |
| Tim (hari-orang × rate) | | | | |
| Infra/tools | | | | |
| Pihak ketiga | | | | |
| Lain-lain | | | | |
| TOTAL | | | | |
```
Margin = (Nilai kontrak − Total aktual) / Nilai kontrak. Tandai bila aktual mendekati/melewati rencana.

## Template: Laporan pengeluaran
```markdown
# Laporan Pengeluaran — <periode/proyek>
| Tanggal | Keterangan | Kategori | Jumlah | Bukti |
| :- | :- | :- | --: | :- |
Total: <Rp>
```

## Keterkaitan
- Sumber nilai & termin → quotation `dot-sales`. Lingkup/effort → `dot-project`.
- Untuk model/rekap dengan rumus, bangun sebagai Sheets atau file `.xlsx` (skill `xlsx`).
