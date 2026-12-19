---
name: dot-product
description: Standar dan template manajemen produk / business analysis di DOT (Product Owner, Business Analyst). Gunakan saat menulis PRD/spec, user story, acceptance criteria, backlog, atau saat diminta "bikin PRD", "user story", "kriteria penerimaan", "spesifikasi fitur", "requirement", "backlog".
argument-hint: "[prd|story|backlog]"
---

# DOT · Product & Business Analysis

Standar untuk Product Owner / BA di DOT. Tujuannya: kebutuhan jelas, bisa diuji, dan bisa diestimasi. Satu fitur tidak dianggap siap tanpa acceptance criteria yang terukur.

## Prinsip
- Tulis kebutuhan dari sudut pengguna dan hasil, bukan solusi teknis.
- Setiap story punya acceptance criteria dalam format Given/When/Then yang bisa dijadikan test (`dot-qa`).
- Edge case dan empty state ditulis, bukan hanya happy path.
- Tandai dependensi ke tim lain dan ke keputusan yang belum diambil.

## Template: PRD ringkas
```markdown
# PRD: <Nama Fitur>
Status: draft/review/final · PIC: <nama> · Terkait: <proyek>

## 1. Masalah & tujuan
<masalah pengguna, metrik sukses yang diukur>

## 2. Pengguna & use case
<persona, skenario utama>

## 3. Lingkup
### Masuk
- <fitur>
### Tidak masuk (sekarang)
- <fitur>

## 4. Requirement fungsional
| # | Kebutuhan | Prioritas (MoSCoW) |
| :- | :- | :- |

## 5. Alur & state
<alur utama, kondisi loading/kosong/error — lihat juga vectorlab empty-states>

## 6. Non-fungsional
<performa, keamanan (lihat web-shield), aksesibilitas, perangkat>

## 7. Acceptance criteria
<ringkasan; detail per story di bawah>

## 8. Dependensi & pertanyaan terbuka
- <keputusan yang ditunggu>
```

## Template: User story + acceptance criteria
```markdown
## <Judul story>
Sebagai <peran>, saya ingin <aksi>, agar <manfaat>.

Prioritas: Must/Should/Could · Estimasi: <poin/hari> (lihat dot-project)

### Acceptance criteria
- Given <kondisi awal>, When <aksi>, Then <hasil yang diharapkan>.
- Given <...>, When <...>, Then <...>.

### Edge case
- <input kosong / gagal jaringan / tanpa izin>
```

## Template: Backlog item
```markdown
| ID | Story | Prioritas | Estimasi | Status | Catatan |
| :- | :- | :- | :- | :- | :- |
```

## Keterkaitan
- Timeline & estimasi proyek → `dot-project`. Test dari acceptance criteria → `dot-qa`.
- Keamanan kebutuhan (auth, data pribadi) → `web-shield`. Desain layar → `dot-design`.
