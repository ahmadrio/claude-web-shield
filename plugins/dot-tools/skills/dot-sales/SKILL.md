---
name: dot-sales
description: Standar dan template sales/account di DOT — proposal komersial, penawaran harga (quotation), dan follow-up klien. Gunakan saat membuat penawaran, quotation, email penawaran, follow-up calon klien, atau saat diminta "bikin penawaran", "quotation", "surat penawaran", "proposal harga", "follow up klien".
argument-hint: "[quotation|penawaran|followup]"
---

# DOT · Sales & Account

Standar untuk sales/account di DOT. Sisi lingkup & timeline proyek ambil dari `dot-project`; invoice dari `dot-finance`. Skill ini fokus pada penawaran komersial dan komunikasi klien. Bahasa mengikuti `bahasa-id:bahasa-jelas`.

## Prinsip
- Harga selalu disertai lingkup yang jelas dan masa berlaku penawaran.
- Satu penawaran = satu halaman ringkas; detail teknis menyusul di proposal (`dot-project`).
- Follow-up menambah nilai (jawaban, info baru), bukan sekadar menagih balasan.
- Jangan janjikan tanggal/harga tanpa cek ke delivery.

## Template: Quotation
```markdown
# Penawaran Harga — <Proyek> untuk <Klien>
No: <QUO/DOT/bulan/urut> · Tanggal: <tanggal> · Berlaku s.d.: <tanggal>

| # | Item | Qty | Harga satuan | Subtotal |
| :- | :- | :-: | --: | --: |

Subtotal: <Rp>
PPN (bila ada): <Rp>
Total: <Rp>

## Termin pembayaran
<mis. 50% di muka, 50% saat serah terima>
## Lingkup singkat
<poin utama; detail di proposal>
## Catatan
<masa garansi, di luar lingkup, asumsi>
```

## Template: Email penawaran
```markdown
Subjek: Penawaran <Proyek> — PT DOT Indonesia

Halo <nama>,

Terima kasih atas waktunya <saat meeting/diskusi>. Berikut penawaran untuk <kebutuhan klien>:
- Lingkup: <ringkas>
- Estimasi waktu: <rentang>
- Investasi: <total> (detail di lampiran quotation)

Penawaran berlaku sampai <tanggal>. Saya siap menyesuaikan lingkup bila ada prioritas tertentu.

Salam,
<nama> · PT DOT Indonesia · <kontak>
```

## Template: Follow-up
```markdown
Halo <nama>, menindaklanjuti penawaran <proyek> (<tanggal>).
Apakah ada yang bisa saya perjelas soal lingkup atau timeline?
Bila membantu, saya bisa <tawarkan: demo singkat / sesuaikan paket / kirim contoh kerja>.
```

## Keterkaitan
- Lingkup & timeline detail → `dot-project`. Invoice setelah deal → `dot-finance`.
- Jangan masukkan data pribadi/komersial sensitif klien ke tempat yang tidak semestinya.
