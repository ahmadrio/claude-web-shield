---
name: dot-design
description: Standar kerja desainer UI/UX di DOT — design brief, alur kerja desain, dan handoff ke developer. Gunakan saat membuat brief desain, menyiapkan handoff/spec untuk developer, atau saat diminta "brief desain", "handoff", "spec desain", "serah terima ke dev".
argument-hint: "[brief|handoff]"
---

# DOT · Design (UI/UX)

Standar untuk desainer di DOT. Kritik dan pembuatan desain punya perkakas sendiri; skill ini soal brief dan serah terima yang rapi.

## Perkakas desain (jangan ditulis ulang)
- Membuat/menyempurnakan UI, art direction, komponen, layar native: `impeccable`.
- Aturan UX detail (spacing, tipografi, form, loader, empty state, keyboard): `vectorlab-ux-skills`.
- Review UI/UX menyeluruh + aksesibilitas WCAG: `comprehensive-design-review`.

## Template: Design brief
```markdown
# Design Brief: <Fitur/Layar>
Proyek: <nama> · Terkait PRD: <link/judul>

## Tujuan & pengguna
<apa yang harus bisa dilakukan pengguna, persona>

## Konteks & batasan
<platform (web/mobile/desktop), brand, komponen yang sudah ada, teknis>

## Layar & state yang dibutuhkan
- <layar> — state: default, loading, kosong, error, sukses

## Konten & data
<teks utama, data yang tampil, sumbernya>

## Referensi
<inspirasi, design system yang dipakai>

## Kriteria selesai
<aksesibilitas (kontras, target sentuh), responsif 375–1280px>
```

## Template: Handoff ke developer
```markdown
# Handoff: <Layar>
- Link file desain: <Figma/aset>
- Design token: warna, tipografi, spacing (rujuk design system)
- Komponen & varian: <daftar + state>
- Interaksi & animasi: <transisi, durasi — rujuk vectorlab:motion>
- Breakpoint: <perilaku di mobile/tablet/desktop>
- Aksesibilitas: label, fokus, kontras, target sentuh ≥44px
- Edge case: teks panjang, data kosong, gambar gagal muat
- Catatan khusus: <hal yang mudah salah dipahami>
```

## Prinsip DOT
- Setiap layar punya state kosong dan error yang dirancang, bukan hanya happy path.
- Konsisten dengan design system yang ada sebelum membuat komponen baru.
- Sertakan patokan aksesibilitas di setiap handoff; dev memverifikasi lewat `comprehensive-design-review`.
