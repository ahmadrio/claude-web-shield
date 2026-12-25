---
name: dot-devops
description: Standar DevOps/infrastruktur di DOT (DevOps, SysAdmin) — runbook deploy, checklist rilis, dan postmortem insiden. Gunakan saat menyiapkan deploy, menulis runbook/checklist rilis, menangani insiden produksi, atau saat diminta "runbook", "cara deploy", "checklist rilis", "postmortem", "incident report", "rollback".
argument-hint: "[deploy|release|postmortem]"
---

# DOT · DevOps & Infra

Standar untuk DevOps di DOT. Keamanan server/konfigurasi mengikuti `web-shield:secure-web` (referensi `server-vps.md`). Skill ini soal prosedur deploy, rilis, dan penanganan insiden.

## Prinsip
- Setiap deploy bisa di-rollback; cara rollback ditulis sebelum deploy, bukan saat panik.
- Secret lewat env/secret manager, tidak pernah di repo atau image (lihat `web-shield`).
- Perubahan produksi punya jejak: siapa, kapan, apa, dan cara membalikkannya.

## Template: Runbook deploy
```markdown
# Runbook Deploy: <Layanan>
Target: <server/VPS/Vercel> · Branch: <main> · Pemilik: <nama>

## Prasyarat
- Pemeriksaan (lint, test, build) lulus, migrasi ditinjau, backup DB terbaru ada.
## Langkah
1. <tag/rilis>
2. <migrasi DB: perintah>
3. <deploy: perintah>
4. <health check: url/endpoint>
## Verifikasi pasca-deploy
- <cek header & endpoint: web-shield check-headers.sh>
- <log error, metrik>
## Rollback
- <langkah balik ke versi sebelumnya + migrasi down bila ada>
```

## Template: Checklist rilis
```markdown
- [ ] Lint, test, dan build lulus
- [ ] Migrasi DB aman & punya rollback
- [ ] Secret & env produksi terisi, tidak ada di repo
- [ ] Backup DB sebelum rilis
- [ ] Audit keamanan ringan (web-shield) untuk perubahan sensitif
- [ ] Health check & monitoring aktif
- [ ] Catatan rilis & cara rollback dikomunikasikan
```

## Template: Postmortem insiden
```markdown
# Postmortem: <Insiden> (<tanggal>)
Dampak: <durasi, pengguna/layanan terdampak> · Severity: <tingkat>

## Lini masa
<waktu → kejadian → tindakan>
## Akar masalah
<penyebab teknis & proses, tanpa menyalahkan orang>
## Yang berjalan baik / kurang baik
## Tindak lanjut
| Aksi | PIC | Tenggat |
| :- | :- | :- |
```

## Keterkaitan
- Hardening server, Docker, Nginx, header → `web-shield:secure-web`.
- VPS Pace (Helipod) memakai Docker Compose + Postgres bersama — perlakukan tiap layanan terisolasi env-nya.
