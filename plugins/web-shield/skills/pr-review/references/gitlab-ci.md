# Review otomatis di GitLab CI

Kalau user minta "pasang review otomatis" di proyek GitLab, salin template ke repo proyek, lalu jelaskan variabel yang harus diisi. Jangan isi secret sendiri.

## GitHub: jalankan dari laptop

Jangan memasang GitHub Actions untuk review: menitnya terbatas per bulan. Review PR GitHub dijalankan lokal, hasilnya tetap bisa dikirim sebagai komentar:

```text
/web-shield:pr-review https://github.com/org/repo/pull/12 --comment
```

## GitLab CI

1. Buat Project Access Token (scope `api`, role Reporter atau lebih).
2. Tambah variabel CI/CD masked: `ANTHROPIC_API_KEY` dan `GITLAB_REVIEW_TOKEN`.
3. Salin isi [../templates/gitlab-mr-review.yml](../templates/gitlab-mr-review.yml) ke `.gitlab-ci.yml` (gabungkan `stages`).

Hasilnya: setiap pipeline MR non-draft, Claude menulis `review.md`, lalu job mengirimnya sebagai satu komentar MR (diperbarui di push berikutnya) dan menyimpannya sebagai artifact. Versi GitLab hanya komentar ringkasan, tanpa inline.

GitLab self-hosted: runner harus bisa mengakses `claude.ai`, `api.anthropic.com`, dan `github.com` (untuk memasang plugin). Integrasi Claude Code untuk GitLab CI/CD masih beta.

## Keamanan pipeline review

- Isi PR/MR tidak tepercaya. Template sengaja hanya memberi Claude izin membaca repo dan berkomentar: tanpa shell bebas, tanpa `git push`, tanpa `gh api`, dan token GitLab tidak diteruskan ke proses Claude.
- Jangan jalankan review otomatis untuk MR dari fork dengan secret tersedia (pipeline fork di project induk GitLab) kecuali sudah paham risikonya.
- Review AI melengkapi, bukan menggantikan, reviewer manusia. Atur aturan approval di GitHub/GitLab tetap butuh persetujuan orang.

## Biaya

Setiap review memakai token Claude dan menit runner. Batasi dengan `--max-turns`, `timeout`, dan jalankan hanya untuk PR/MR non-draft. Untuk PR sangat besar, review akan lebih mahal dan kurang tajam: sarankan PR dipecah.
