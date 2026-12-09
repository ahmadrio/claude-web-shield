# Mengirim hasil review ke PR/MR

Kirim hanya kalau ada `--comment` atau user meminta. Jangan approve, request changes (sebagai status), atau merge.

Aturan isi:
- Komentar inline hanya untuk temuan Blocker/Major/Minor yang sudah lolos verifikasi, di baris versi baru (`side: RIGHT` / `new_line`). Satu komentar per temuan: masalah, skenario gagal, saran (pakai blok ```suggestion di GitHub kalau perbaikannya ≤ 10 baris di baris yang sama).
- Satu komentar ringkasan berisi kesimpulan, tabel temuan, pertanyaan, dan sudah/belum dicek. Baris pertama komentar ringkasan: `<!-- web-shield:pr-review -->`.
- Kalau komentar ringkasan dengan penanda itu sudah ada, **perbarui** komentar tersebut, jangan buat baru. Jangan ulangi komentar inline untuk temuan yang sama.

## GitHub

Data yang dibutuhkan (`meta.md` dari `pr-context.sh` sudah memuatnya): `owner/repo`, nomor PR, `headRefOid` (SHA commit terakhir).

Di GitHub Actions (claude-code-action): pakai tool `mcp__github_inline_comment__create_inline_comment` untuk inline, dan untuk ringkasan `gh pr comment NUM --repo OWNER/REPO --edit-last --create-if-none --body '...'` (memperbarui komentar terakhir milik bot, atau membuat baru kalau belum ada).

Di lokal dengan `gh`:

```bash
# inline
gh api repos/OWNER/REPO/pulls/NUM/comments \
  -f body='**Major**: ...' -f commit_id=HEAD_SHA -f path='app/Http/Controllers/OrderController.php' -F line=42 -f side=RIGHT

# cari komentar ringkasan lama
ID=$(gh api repos/OWNER/REPO/issues/NUM/comments --paginate \
  --jq '.[] | select(.body | contains("<!-- web-shield:pr-review -->")) | .id' | tail -1)

# buat atau perbarui ringkasan (review.md berisi hasil review)
if [ -n "$ID" ]; then
  gh api -X PATCH repos/OWNER/REPO/issues/comments/$ID -F body=@review.md
else
  gh pr comment NUM --repo OWNER/REPO --body-file review.md
fi
```

## GitLab

Dengan `glab` (sudah login ke instance GitLab yang benar, termasuk self-hosted lewat `GITLAB_HOST`). Ganti `PROJECT` dengan path proyek ter-URL-encode (`group%2Fsubgroup%2Fproject`) atau ID numerik.

```bash
# SHA untuk posisi inline
glab api projects/PROJECT/merge_requests/IID | jq '.diff_refs'
# -> base_sha, start_sha, head_sha

# inline (diskusi di baris baru)
glab api -X POST projects/PROJECT/merge_requests/IID/discussions \
  -f body='**Major**: ...' \
  -f 'position[position_type]=text' \
  -f "position[base_sha]=$BASE_SHA" -f "position[start_sha]=$START_SHA" -f "position[head_sha]=$HEAD_SHA" \
  -f 'position[new_path]=app/Http/Controllers/OrderController.php' -f 'position[new_line]=42'

# cari ringkasan lama
NOTE=$(glab api "projects/PROJECT/merge_requests/IID/notes?per_page=100" \
  | jq -r '.[] | select(.body | contains("<!-- web-shield:pr-review -->")) | .id' | tail -1)

# buat atau perbarui ringkasan
if [ -n "$NOTE" ]; then
  glab api -X PUT "projects/PROJECT/merge_requests/IID/notes/$NOTE" -F body=@review.md
else
  glab api -X POST "projects/PROJECT/merge_requests/IID/notes" -F body=@review.md
fi
```

Tanpa `glab`, pakai `curl` dengan `PRIVATE-TOKEN` (Project/Personal Access Token scope `api`) ke `https://HOST/api/v4/...` dengan path yang sama; kirim isi file dengan `--data-urlencode "body@review.md"`.

Kalau posting inline gagal (baris tidak ada di diff, SHA berubah karena ada push baru), masukkan temuan itu ke komentar ringkasan saja.
