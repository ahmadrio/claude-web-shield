---
name: dot-project
description: Standar dan template manajemen proyek/delivery di DOT (Project Manager, Delivery Lead, Scrum Master). Gunakan saat membuat atau merapikan proposal proyek, estimasi effort, timeline/milestone, status report ke klien, notulen meeting, risk log, atau saat diminta "bikin proposal proyek", "estimasi", "timeline", "laporan status", "notulen", "update klien", "kick-off".
argument-hint: "[proposal|estimasi|status|notulen|risk]"
---

# DOT · Project & Delivery

Standar untuk peran Project Manager / Delivery di DOT. Tujuannya: dokumen klien konsisten, estimasi jujur, dan status selalu jelas. Bahasa default Indonesia yang baik (skill `bahasa-id:bahasa-jelas`); versi klien internasional pakai Inggris bila diminta.

## Prinsip
- Estimasi selalu punya asumsi tertulis dan rentang (optimis–realistis–pesimis), bukan satu angka.
- Scope yang tidak masuk ditulis eksplisit ("Di luar lingkup"), supaya tidak jadi scope creep.
- Setiap status report menjawab tiga hal: progres, risiko/blocker, dan yang dibutuhkan dari klien.
- Tanggal dan angka yang berubah ditulis sebagai rentang/relatif, dan diverifikasi sebelum dikirim.

## Template: Proposal proyek
```markdown
# Proposal: <Nama Proyek> untuk <Klien>
Tanggal · <tanggal> · Disiapkan oleh <nama>, PT DOT Indonesia

## 1. Latar belakang & tujuan
<masalah klien, hasil yang diharapkan>

## 2. Lingkup pekerjaan
- <modul/fitur utama>
### Di luar lingkup
- <yang tidak dikerjakan di fase ini>

## 3. Pendekatan & teknologi
<metodologi (agile/sprint), stack, integrasi>

## 4. Timeline & milestone
| Fase | Durasi | Keluaran |
| :- | :- | :- |

## 5. Tim & peran
| Peran | Alokasi |
| :- | :- |

## 6. Investasi
<ringkas; detail angka di quotation — lihat dot-sales/dot-finance>

## 7. Asumsi & ketergantungan
- <akses, aset, keputusan dari klien, SLA>

## 8. Langkah selanjutnya
<cara menerima, kontak>
```

## Template: Estimasi
```markdown
# Estimasi: <Proyek/Fitur>
Asumsi: <daftar asumsi yang memengaruhi angka>

| Item pekerjaan | Optimis (hari) | Realistis | Pesimis | Catatan |
| :- | :-: | :-: | :-: | :- |

Total realistis: <X> hari-orang · buffer risiko <+20%> · rekomendasi komitmen: <Y> hari.
Belum termasuk: QA mendalam / revisi di luar <n> putaran / infra produksi.
```

## Template: Status report (mingguan)
```markdown
# Status · <Proyek> · Minggu <n> (<tanggal>)
Kesehatan: 🟢 on-track / 🟡 perlu perhatian / 🔴 bermasalah

## Progres minggu ini
- <selesai>
## Rencana minggu depan
- <akan dikerjakan>
## Risiko / blocker
- <risiko> → <mitigasi>
## Dibutuhkan dari klien
- <keputusan/aset + tenggat>
```

## Template: Notulen meeting
```markdown
# Notulen · <topik> · <tanggal>
Hadir: <nama> · Tidak hadir: <nama>

## Keputusan
- <keputusan>
## Action items
| Tugas | PIC | Tenggat |
| :- | :- | :- |
## Dibahas berikutnya
- <agenda lanjutan>
```

## Template: Risk log
```markdown
| # | Risiko | Dampak | Kemungkinan | Mitigasi | PIC | Status |
| :- | :- | :- | :- | :- | :- | :- |
```

## Keterkaitan
- Harga/quotation detail → `dot-sales`, invoice → `dot-finance`.
- Kebutuhan produk/PRD → `dot-product`. Rencana uji → `dot-qa`.
- Notulen dari rekaman meeting bisa dibantu aplikasi "Catat" milik Pace.
