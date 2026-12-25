---
name: dot-engineering
description: Konvensi rekayasa (engineering) DOT untuk developer dan tech lead — git flow, penamaan branch/commit, alur PR, dan definition of done. Gunakan saat memulai fitur baru, membuat branch/commit/PR, atau saat diminta "konvensi ngoding DOT", "git flow", "aturan commit", "definition of done", "standar PR".
argument-hint: ""
---

# DOT · Engineering

Konvensi kerja developer di DOT. Keamanan dan uji punya skill sendiri; skill ini soal cara kerja dan standar "selesai".

## Keamanan & uji (jangan ditulis ulang di sini)
- Keamanan web/API/desktop/mobile: `web-shield` (otomatis saat menulis/mereview kode).
- Review PR/MR: `web-shield:pr-review`. Perbaikan celah tanpa merusak fitur: `web-shield:safe-fix`.
- Uji E2E: `e2e-ego` (pakai ego lite, bukan Playwright). Rencana & kasus uji: `dot-qa`.
- Nomor dan deskripsi error: `kode-error:katalog-error`. Aplikasi macOS: `macos-app:macos-standar`.
- Tunjukkan screenshot hasil dan tunggu persetujuan sebelum commit: `review-dulu:minta-review`.
- Setelah menguji, matikan aplikasi dan service uji: `dev-cleanup:matikan-uji`.
- Desain UI: `impeccable`; aturan UX detail: `vectorlab-ux-skills`.

## Git & branch
- Branch dari `develop`: `feat/<ringkas>`, `fix/<ringkas>`, `chore/<ringkas>`, `hotfix/<ringkas>`.
- Commit: Conventional Commits — `feat: ...`, `fix: ...`, `refactor: ...`, `docs: ...`, `test: ...`, `chore: ...`. Satu commit = satu perubahan logis.
- Jangan commit secret, `.env`, atau file build. Lockfile di-commit.

## Alur PR
1. PR kecil dan fokus, judul pakai format commit, deskripsi berisi: apa, kenapa, cara uji, dampak.
2. Lolos lint, typecheck, test, dan build sebelum minta review: di laptop lewat `run-checks.sh` (`web-shield:safe-fix`), atau GitLab CI kalau proyeknya sudah memakainya. Jangan memasang GitHub Actions.
3. Minimal satu reviewer; untuk perubahan sensitif (auth, pembayaran, migrasi), wajib review dari tech lead.
4. Review memakai `web-shield:pr-review`.

## Definition of Done
Sebuah pekerjaan "selesai" bila: acceptance criteria terpenuhi (`dot-product`), ada test untuk jalur sah dan jalur gagal, lolos semua pemeriksaan, aturan `web-shield` terpenuhi (validasi input, otorisasi per resource, rate limit untuk endpoint sensitif), tidak ada secret bocor, error yang terlihat pengguna punya nomor di `errors.json`, dokumentasi/README diperbarui bila perlu, dan sudah diuji manual untuk alur penting (login, bayar, upload).

## Stack umum DOT
Laravel, React/TypeScript, Go, dan aplikasi macOS (Swift) — ikuti referensi stack di `web-shield:secure-web` dan `web-shield:api-security`.
