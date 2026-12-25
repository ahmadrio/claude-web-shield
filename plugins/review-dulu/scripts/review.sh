#!/usr/bin/env bash
# review-dulu · review.sh
# Tunjukkan hasil pekerjaan ke user lewat screenshot, dan tahan `git commit` sampai user menjawab.
#
#   review.sh minta --judul "Halaman login baru" --gambar a.png [--gambar b.png]
#                   [--teks hasil-test.txt] [--catatan "yang perlu dicek"] [--diam]
#   review.sh minta --judul "..." --teks hasil.txt     untuk pekerjaan tanpa tampilan (API, CLI, skrip)
#   review.sh disetujui     catat persetujuan untuk keadaan sekarang (hanya atas perintah jelas dari user)
#   review.sh status
#
# Opsi: --root FOLDER (default: repo dari folder saat ini)
# Lewati penahan commit untuk satu lingkungan: REVIEW_DULU_SKIP=1 (otomatis kalau CI=true).
# Hook: hook-commit (PreToolUse Bash), hook-jawab (UserPromptSubmit).
set -u
umask 077
STATE="${REVIEW_DULU_STATE:-${CLAUDE_CONFIG_DIR:-$HOME/.claude}/review-dulu}"
CMD="${1:-status}"; [ $# -gt 0 ] && shift

kunci_repo() { printf '%s' "$1" | cksum | tr ' ' '-'; }
# Sidik jari seluruh isi folder kerja (tanpa berkas yang di-ignore), tanpa menyentuh staging area user.
sidik() {
  local idx t
  idx="$(mktemp "${TMPDIR:-/tmp}/review-idx.XXXXXX")" || return 1
  cp "$(git -C "$1" rev-parse --absolute-git-dir)/index" "$idx" 2>/dev/null || rm -f "$idx"
  GIT_INDEX_FILE="$idx" git -C "$1" add -A >/dev/null 2>&1
  t="$(GIT_INDEX_FILE="$idx" git -C "$1" write-tree 2>/dev/null)"
  rm -f "$idx" "$idx.lock"
  printf '%s' "$t"
}
tulis() { mkdir -p "$STATE" && printf '%s\n%s\n%s\n' "$2" "$(sidik "$1")" "$1" > "$STATE/$(kunci_repo "$1")"; }
baris() { sed -n "$2p" "$STATE/$(kunci_repo "$1")" 2>/dev/null; }

tolak() {
  printf '{"hookSpecificOutput":{"hookEventName":"PreToolUse","permissionDecision":"deny","permissionDecisionReason":"%s"}}\n' \
    "$(printf '%s' "$1" | awk 'BEGIN { ORS="" } { gsub(/\\/, "\\\\"); gsub(/"/, "\\\""); if (NR > 1) print "\\n"; print }')"
  exit 0
}

case "$CMD" in
  hook-jawab)
    cat >/dev/null
    for f in "$STATE"/*; do
      [ -f "$f" ] && [ "$(sed -n 1p "$f")" = menunggu ] || continue
      { echo dijawab; sed -n '2,3p' "$f"; } > "$f.baru" && mv "$f.baru" "$f"
    done
    exit 0 ;;

  hook-commit)
    J="$(tr '\n' ' ')"
    [ -z "${REVIEW_DULU_SKIP:-}${CI:-}" ] || exit 0
    # Cepat keluar: hook ini dipanggil untuk setiap perintah Bash.
    case "$J" in *commit*) ;; *) exit 0 ;; esac
    P="$(printf '%s' "$J" | grep -oE '"command"[[:space:]]*:[[:space:]]*"(\\.|[^"\\])*"' | head -n 1 | sed -E 's/^"command"[[:space:]]*:[[:space:]]*"//; s/"$//')"
    KATA='(\\"[^"]*\\"|'"'[^']*'"'|[^[:space:]\\"]+)'
    AWAL='(^|[;&|(]|\\n)[[:space:]]*([A-Za-z_][A-Za-z0-9_]*=[^[:space:]]*[[:space:]]+)*'
    printf '%s' "$P" | grep -qE "${AWAL}git([[:space:]]+(-C|-c)[[:space:]]+$KATA|[[:space:]]+--[a-z-]+(=[^[:space:]]*)?)*[[:space:]]+commit([[:space:];&|)]|\\\\n|\$)" || exit 0

    D="$(printf '%s' "$J" | sed -n 's/.*"cwd"[[:space:]]*:[[:space:]]*"\([^"]*\)".*/\1/p')"
    [ -d "$D" ] || D="$PWD"
    # Repo lain lewat `cd folder && git commit` atau `git -C folder commit`.
    for pola in "s/.*git[[:space:]]+-C[[:space:]]+${KATA}.*/\\1/p" "s/^[[:space:]]*cd[[:space:]]+${KATA}[[:space:]]*(&&|;).*/\\1/p"; do
      X="$(printf '%s' "$P" | sed -nE "$pola" | sed -E "s/^(\\\\\"|')//; s/(\\\\\"|')\$//")"
      case "$X" in "") continue ;; "~"*) X="$HOME${X#\~}" ;; /*) ;; *) X="$D/$X" ;; esac
      [ -d "$X" ] && { D="$X"; break; }
    done
    ROOT="$(git -C "$D" rev-parse --show-toplevel 2>/dev/null)" || exit 0

    case "$(baris "$ROOT" 1)" in
      dijawab)
        if [ "$(baris "$ROOT" 2)" = "$(sidik "$ROOT")" ]; then
          # Sudah disetujui: halaman review dan salinan gambarnya tidak diperlukan lagi.
          G="$(git -C "$ROOT" rev-parse --absolute-git-dir)" && rm -rf "${G:?}/review-dulu"
          exit 0
        fi
        tolak "Isi proyek berubah setelah user melihat hasilnya. Ambil screenshot baru dan minta review lagi: bash \"$0\" minta --root \"$ROOT\" --judul \"...\" --gambar ... . Kalau perubahannya hanya hasil formatter/pre-commit dari pekerjaan yang sudah disetujui: bash \"$0\" disetujui --root \"$ROOT\"" ;;
      menunggu)
        tolak "Hasilnya sudah ditunjukkan, tetapi user belum menjawab. Berhenti di sini dan tunggu: commit kalau disetujui, kerjakan revisi kalau tidak." ;;
      *)
        tolak "Belum boleh commit: tunjukkan hasilnya dulu ke user. Ambil screenshot, jalankan bash \"$0\" minta --root \"$ROOT\" --judul \"...\" --gambar hasil.png (atau --teks untuk pekerjaan tanpa tampilan), lampirkan gambarnya, lalu tunggu jawaban. Kalau ini subagent, serahkan commit ke agen utama. Hanya kalau user sudah jelas meminta commit tanpa review: bash \"$0\" disetujui --root \"$ROOT\"" ;;
    esac ;;
esac

JUDUL=""; CATATAN=""; DIAM=""; ROOT=""; GAMBAR=(); TEKS=()
while [ $# -gt 0 ]; do
  case "$1" in
    --judul) JUDUL="${2:-}"; shift 2 || exit 2 ;;
    --catatan) CATATAN="${2:-}"; shift 2 || exit 2 ;;
    --gambar) GAMBAR[${#GAMBAR[@]}]="${2:-}"; shift 2 || exit 2 ;;
    --teks) TEKS[${#TEKS[@]}]="${2:-}"; shift 2 || exit 2 ;;
    --root) ROOT="${2:-}"; shift 2 || exit 2 ;;
    --diam) DIAM=1; shift ;;
    *) echo "Opsi tidak dikenal: $1" >&2; exit 2 ;;
  esac
done
ROOT="$(git -C "${ROOT:-.}" rev-parse --show-toplevel 2>/dev/null)" || { echo "Bukan repo git." >&2; exit 2; }

html() { sed -e 's/&/\&amp;/g' -e 's/</\&lt;/g' -e 's/>/\&gt;/g' -e 's/"/\&quot;/g'; }

case "$CMD" in
  minta)
    [ -n "$JUDUL" ] || { echo "Tulis --judul" >&2; exit 2; }
    [ $(( ${#GAMBAR[@]} + ${#TEKS[@]} )) -gt 0 ] || { echo "Lampirkan hasilnya: --gambar <png> (tampilan) atau --teks <berkas> (API, CLI, skrip)" >&2; exit 2; }
    for f in ${GAMBAR[@]+"${GAMBAR[@]}"} ${TEKS[@]+"${TEKS[@]}"}; do [ -s "$f" ] || { echo "Berkas kosong atau tidak ada: $f" >&2; exit 2; }; done
    # Di dalam folder .git: tidak pernah ikut ter-commit.
    INDUK="$(git -C "$ROOT" rev-parse --absolute-git-dir)/review-dulu"
    H="$INDUK/$(date +%Y%m%d-%H%M%S)-$$"; mkdir -p "$H" || exit 1
    {
      echo '<!doctype html><html lang="id"><meta charset="utf-8"><meta name="viewport" content="width=device-width"><title>Review</title><style>'
      echo ':root{color-scheme:light dark}body{font:16px/1.5 -apple-system,system-ui,sans-serif;max-width:1100px;margin:40px auto;padding:0 20px}'
      echo 'h1{font-size:26px;margin:0}h2{font-size:17px;margin:32px 0 8px}img{max-width:100%;border:1px solid #8884;border-radius:10px}figure{margin:0 0 24px}figcaption{color:#888;font-size:14px;margin-top:6px}'
      echo 'pre{background:#8881;border-radius:10px;padding:14px;overflow:auto;font:13px/1.5 ui-monospace,monospace;white-space:pre-wrap}.redup{color:#888}</style>'
      printf '<h1>%s</h1><p class="redup">%s · branch %s · %s</p>\n' "$(printf '%s' "$JUDUL" | html)" "$(basename "$ROOT" | html)" \
        "$(git -C "$ROOT" branch --show-current | html)" "$(date '+%d-%m-%Y %H.%M')"
      [ -n "$CATATAN" ] && printf '<p>%s</p>\n' "$(printf '%s' "$CATATAN" | html)"
      n=0
      for f in ${GAMBAR[@]+"${GAMBAR[@]}"}; do
        n=$((n + 1)); e="$(printf '%s' "${f##*.}" | tr -cd 'A-Za-z0-9')"; cp "$f" "$H/$n.$e"
        printf '<figure><img src="%s.%s" alt=""><figcaption>%s</figcaption></figure>\n' "$n" "$e" "$(basename "$f" | html)"
      done
      for f in ${TEKS[@]+"${TEKS[@]}"}; do printf '<h2>%s</h2><pre>' "$(basename "$f" | html)"; head -c 60000 "$f" | html; echo '</pre>'; done
      echo '<h2>Berkas yang berubah</h2><pre>'; git -C "$ROOT" status --short | head -200 | html; echo '</pre></html>'
    } > "$H/index.html"
    find "$INDUK" -mindepth 1 -maxdepth 1 -type d -mtime +3 -exec rm -rf {} + 2>/dev/null
    tulis "$ROOT" menunggu
    if [ -z "$DIAM" ] && [ "$(uname -s)" = Darwin ]; then open "$H/index.html" 2>/dev/null || true; fi
    echo "Halaman review: $H/index.html"
    echo "Lampirkan gambarnya di jawaban, lalu berhenti dan tunggu: disetujui = commit, tidak = revisi." ;;
  disetujui) tulis "$ROOT" dijawab; echo "Dicatat. Commit boleh dilanjutkan selama isi proyek tidak berubah." ;;
  status)
    case "$(baris "$ROOT" 1)" in
      menunggu) echo "Menunggu jawaban user." ;;
      dijawab) if [ "$(baris "$ROOT" 2)" = "$(sidik "$ROOT")" ]; then echo "User sudah menjawab; isi proyek belum berubah sejak itu."; else echo "Ada perubahan baru yang belum ditunjukkan."; fi ;;
      *) echo "Belum ada review." ;;
    esac ;;
  *) sed -n '2,15p' "$0" | sed 's/^# \{0,1\}//'; exit 2 ;;
esac
