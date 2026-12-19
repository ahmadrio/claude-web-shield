---
name: dot-qa
description: Standar dan template QA/testing di DOT (QA Engineer, Tester) — rencana uji, test case, dan laporan bug. Gunakan saat menyusun test plan, menulis test case dari acceptance criteria, melaporkan bug, atau saat diminta "rencana uji", "test case", "skenario tes", "lapor bug", "bug report", "regresi".
argument-hint: "[plan|case|bug]"
---

# DOT · QA & Testing

Standar untuk QA di DOT. Otomasi E2E memakai `e2e-ego` (ego lite, bukan Playwright). Skill ini soal perencanaan uji, penulisan kasus, dan pelaporan bug yang bisa ditindaklanjuti.

## Prinsip
- Test case diturunkan dari acceptance criteria (`dot-product`): tiap Given/When/Then jadi minimal satu kasus.
- Uji jalur gagal, bukan hanya jalur sukses: input kosong/salah, tanpa izin, data orang lain (BOLA — lihat `web-shield:api-security`), jaringan putus.
- Bug yang sudah diperbaiki dikunci dengan test regresi (`web-shield:safe-fix`) supaya tidak kambuh.

## Template: Rencana uji (test plan)
```markdown
# Test Plan: <Fitur/Rilis>
Lingkup: <yang diuji> · Di luar lingkup: <yang tidak>
Lingkungan: <staging/url, akun uji> · Perangkat/browser: <daftar>

## Jenis uji
- Fungsional, regresi, batas/validasi, keamanan dasar (otorisasi), responsif.

## Risiko & prioritas
<area paling kritis: auth, pembayaran, upload>

## Kriteria lolos
<mis. 0 bug kritis/tinggi terbuka; happy path semua lolos>
```

## Template: Test case
```markdown
| ID | Judul | Prasyarat | Langkah | Data | Hasil diharapkan | Status |
| :- | :- | :- | :- | :- | :- | :- |
```

## Template: Bug report
```markdown
# [<Severity>] <Judul ringkas>
Severity: Kritis/Tinggi/Sedang/Rendah · Lingkungan: <staging, browser, perangkat>

## Langkah reproduksi
1. <langkah>
## Hasil aktual
<apa yang terjadi>
## Hasil diharapkan
<apa yang seharusnya>
## Bukti
<screenshot/video/log, tanpa data sensitif>
## Catatan
<frekuensi, akun uji, dugaan penyebab>
```

## Keterkaitan
- Otomasi skenario → `e2e-ego` (buat `*.e2e.mjs`, jalankan `/e2e-ego:e2e-ego run`).
- Uji keamanan (BOLA, rate limit, header) → `web-shield:api-security` dan `web-shield:secure-web`.
- Severity dan dampak mengikuti konvensi yang sama dengan laporan audit `web-shield`.
