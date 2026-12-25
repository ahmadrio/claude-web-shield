#!/usr/bin/env bash
# Uji plugins/review-dulu/scripts/review.sh dengan repo sementara.
set -u
unset CI
REPO="$(cd "$(dirname "$0")/.." && pwd)"
S="$REPO/plugins/review-dulu/scripts/review.sh"
T="$(cd "$(mktemp -d "${TMPDIR:-/tmp}/uji-review.XXXXXX")" && pwd -P)" || exit 1
trap 'rm -rf "${T:?}"' EXIT
export REVIEW_DULU_STATE="$T/state"
P="$T/proyek saya"; mkdir -p "$P"; git -C "$P" init -q; echo a > "$P/a.txt"
LULUS=0; GAGAL=0
cek() { if [ "$2" = "$3" ]; then LULUS=$((LULUS + 1)); echo "ok    $1"; else GAGAL=$((GAGAL + 1)); echo "GAGAL $1 (harap: $2, dapat: $3)"; fi; }
hook() { # perintah [cwd] → boleh | tahan
  local k
  k="$(python3 -c 'import json,sys; print(json.dumps({"session_id":"s","cwd":sys.argv[2],"tool_name":"Bash","tool_input":{"command":sys.argv[1],"description":"Buat git commit"}}))' "$1" "${2:-$P}" | bash "$S" hook-commit)"
  if [ -z "$k" ]; then echo boleh; else printf '%s' "$k" | python3 -c 'import json,sys; d=json.load(sys.stdin)["hookSpecificOutput"]; assert d["permissionDecision"]=="deny" and d["permissionDecisionReason"]; print("tahan")'; fi
}
jawab() { echo '{"prompt":"ok"}' | bash "$S" hook-jawab; }
printf 'gambar' > "$T/layar.png"; printf '<b>12 lulus</b>\n' > "$T/test.txt"

cek "perintah lain tidak ditahan" boleh "$(hook 'git status && git log --oneline')"
cek "menyebut kata commit tidak ditahan" boleh "$(hook 'echo "git commit nanti"; git log --grep=commit')"
cek "commit tanpa review ditahan" tahan "$(hook 'git add -A && git commit -m "feat: a"')"
cek "commit dengan opsi global ditahan" tahan "$(hook 'git -c user.name=x commit -m a')"
cek "commit multi-baris ditahan" tahan "$(hook $'git add .\ngit commit -F - <<EOF\nhalo\nEOF')"
cek "git -C folder berspasi ditahan" tahan "$(hook "git -C \"$P\" commit -m a" "$T")"
cek "cd lalu commit ditahan" tahan "$(hook "cd '$P' && git commit -m a" "$T")"
cek "di luar repo git tidak ditahan" boleh "$(hook 'git commit -m a' "$T")"
cek "CI tidak ditahan" boleh "$(CI=true hook 'git commit -m a')"

bash "$S" minta --root "$P" --judul x >/dev/null 2>&1; cek "review tanpa lampiran ditolak" 2 "$?"
bash "$S" minta --root "$P" --judul x --gambar "$T/tidak-ada.png" >/dev/null 2>&1; cek "lampiran yang tidak ada ditolak" 2 "$?"
K="$(bash "$S" minta --root "$P" --judul 'Login <baru>' --gambar "$T/layar.png" --teks "$T/test.txt" --diam)"; cek "minta review" 0 "$?"
H="$(sed -n 's/^Halaman review: //p' <<<"$K")"
cek "halaman memuat gambar" ya "$([ -s "$(dirname "$H")/1.png" ] && grep -q 'src="1.png"' "$H" && echo ya || echo tidak)"
cek "isi halaman di-escape" ya "$(grep -q 'Login &lt;baru&gt;' "$H" && grep -q '&lt;b&gt;12 lulus' "$H" && echo ya || echo tidak)"
cek "halaman tidak masuk git" "?? a.txt" "$(git -C "$P" status --short)"
cek "sebelum user menjawab ditahan" tahan "$(hook 'git commit -m a')"
jawab
cek "setelah user menjawab boleh" boleh "$(hook 'git add -A && git commit -m a')"
cek "gambar review dihapus setelah disetujui" tidak "$([ -e "$H" ] && echo ya || echo tidak)"
cek "staging area user tidak tersentuh" "?? a.txt" "$(git -C "$P" status --short)"
echo b >> "$P/a.txt"
cek "berubah setelah review ditahan" tahan "$(hook 'git commit -am a')"
bash "$S" disetujui --root "$P" >/dev/null
cek "perintah langsung dari user" boleh "$(hook 'git commit -am a')"
git -C "$P" add -A && git -C "$P" -c user.name=x -c user.email=x@x.id commit -qm a
cek "amend setelah commit tetap boleh" boleh "$(hook 'git commit --amend -m b')"
echo c > "$P/c.txt"; jawab
cek "tugas berikutnya butuh review baru" tahan "$(hook 'git add . && git commit -m c')"

echo; echo "review-dulu: $LULUS lulus, $GAGAL gagal"
[ "$GAGAL" -eq 0 ]
