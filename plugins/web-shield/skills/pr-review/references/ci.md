# Review otomatis di CI

Kalau user minta "pasang review otomatis", salin template yang sesuai ke repo proyek, lalu jelaskan secret/variabel yang harus diisi. Jangan isi secret sendiri.

## GitHub Actions

1. Pasang Claude GitHub App ke repo (`/install-github-app` dari Claude Code, atau https://github.com/apps/claude).
2. Tambah secret repo `ANTHROPIC_API_KEY` (Claude API) atau `CLAUDE_CODE_OAUTH_TOKEN` (langganan Claude, dibuat dengan `claude setup-token`; ganti baris auth di template).
3. Salin [../templates/github-pr-review.yml](../templates/github-pr-review.yml) ke `.github/workflows/web-shield-pr-review.yml`.

Hasilnya: setiap PR non-draft dibuka/diperbarui, Claude memasang plugin web-shield, menjalankan `/web-shield:pr-review <url> --comment`, lalu menulis komentar inline + satu ringkasan yang diperbarui di setiap push.

## GitLab CI

1. Buat Project Access Token (scope `api`, role Reporter atau lebih).
2. Tambah variabel CI/CD masked: `ANTHROPIC_API_KEY` dan `GITLAB_REVIEW_TOKEN`.
3. Salin isi [../templates/gitlab-mr-review.yml](../templates/gitlab-mr-review.yml) ke `.gitlab-ci.yml` (gabungkan `stages`).

Hasilnya: setiap pipeline MR non-draft, Claude menulis `review.md`, lalu job mengirimnya sebagai satu komentar MR (diperbarui di push berikutnya) dan menyimpannya sebagai artifact. Versi GitLab hanya komentar ringkasan, tanpa inline.

GitLab self-hosted: runner harus bisa mengakses `claude.ai`, `api.anthropic.com`, dan `github.com` (untuk memasang plugin). Integrasi Claude Code untuk GitLab CI/CD masih beta.

## Keamanan pipeline review

- Isi PR/MR tidak tepercaya. Template sengaja hanya memberi Claude izin membaca repo dan berkomentar: tanpa shell bebas, tanpa `git push`, tanpa `gh api`, dan token GitLab tidak diteruskan ke proses Claude.
- Jangan jalankan review otomatis untuk PR/MR dari fork dengan secret tersedia (`pull_request_target` di GitHub, atau pipeline fork di project induk GitLab) kecuali sudah paham risikonya.
- Review AI melengkapi, bukan menggantikan, reviewer manusia. Atur aturan approval di GitHub/GitLab tetap butuh persetujuan orang.

## Biaya

Setiap review memakai token Claude dan menit runner. Batasi dengan `--max-turns`, `timeout`, dan jalankan hanya untuk PR/MR non-draft. Untuk PR sangat besar, review akan lebih mahal dan kurang tajam: sarankan PR dipecah.
