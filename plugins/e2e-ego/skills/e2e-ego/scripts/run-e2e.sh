#!/usr/bin/env bash
# e2e-ego · run-e2e.sh
# Jalankan skenario E2E (*.e2e.mjs) satu per satu di ego lite lewat `ego-browser nodejs`.
# Tidak memakai Playwright dan tidak membuka browser baru: setiap skenario berjalan sebagai
# satu task space (tab) di ego lite yang sudah terbuka, lalu ditutup.
#
#   run-e2e.sh init [folder-proyek]        buat e2e/ego/ berisi config, contoh skenario, .gitignore
#   run-e2e.sh [run] [opsi]                jalankan semua skenario
#     --dir e2e/ego          folder skenario (default: e2e/ego)
#     --config FILE          file config (default: <dir>/config.json)
#     --only TEKS            hanya skenario yang nama filenya memuat TEKS
#     --base-url URL         timpa baseUrl dari config
#     --profile NAMA         profil ego lite khusus E2E (timpa config)
#     --keep-on-fail         biarkan tab skenario yang gagal tetap terbuka untuk diperiksa
#     --out FOLDER           simpan laporan & screenshot di folder ini (default: folder sementara,
#                            dihapus otomatis kalau semua skenario lulus)
#
# Exit code: 0 semua lulus, 1 ada yang gagal, 2 masalah persiapan (ego-browser tidak ada, dll.).

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SKILL_DIR="$(dirname "$HERE")"
HARNESS="$SKILL_DIR/harness/ego-e2e.mjs"

die() { echo "e2e-ego: $*" >&2; exit 2; }

# Path absolut dalam format yang dipahami Node (Windows Git Bash: C:/...).
native() {
  if command -v cygpath >/dev/null 2>&1; then cygpath -m "$1"; else printf '%s' "$1"; fi
}
# String JavaScript aman (escape \ dan ").
js() { printf '"%s"' "$(printf '%s' "$1" | sed -e 's/\\/\\\\/g' -e 's/"/\\"/g')"; }

cmd_init() {
  local root="${1:-.}" dir
  [ -d "$root" ] || die "folder tidak ditemukan: $root"
  dir="$root/e2e/ego"
  mkdir -p "$dir"
  [ -f "$dir/config.json" ] || cp "$SKILL_DIR/templates/config.example.json" "$dir/config.json"
  [ -f "$dir/.env.e2e.example" ] || cp "$SKILL_DIR/templates/env.e2e.example" "$dir/.env.e2e.example"
  ls "$dir"/*.e2e.mjs >/dev/null 2>&1 || cp "$SKILL_DIR/templates/contoh-login.e2e.mjs" "$dir/contoh-login.e2e.mjs"
  if [ ! -f "$dir/.gitignore" ] || ! grep -q '^\.env\.e2e$' "$dir/.gitignore"; then
    printf '.env.e2e\n.hasil/\n' >> "$dir/.gitignore"
  fi
  echo "Dibuat: $dir"
  ls -1A "$dir" | sed 's/^/  /'
  echo
  echo "Langkah berikutnya:"
  echo "  1. Isi baseUrl di $dir/config.json (lokal/staging, jangan production)."
  echo "  2. Salin .env.e2e.example → .env.e2e, isi akun KHUSUS testing."
  echo "  3. Disarankan: buat profil 'E2E' di ego lite agar cookie pribadi tidak tersentuh."
  echo "  4. Jalankan: bash \"$0\" --dir $dir"
}

[ "${1:-}" = "init" ] && { shift; cmd_init "$@"; exit $?; }
[ "${1:-}" = "run" ] && shift

DIR="e2e/ego"; CONFIG=""; ONLY=""; BASEURL=""; PROFILE=""; KEEP=""; OUT=""
while [ $# -gt 0 ]; do
  case "$1" in
    --dir) DIR="$2"; shift 2 ;;
    --config) CONFIG="$2"; shift 2 ;;
    --only) ONLY="$2"; shift 2 ;;
    --base-url) BASEURL="$2"; shift 2 ;;
    --profile) PROFILE="$2"; shift 2 ;;
    --keep-on-fail) KEEP=1; shift ;;
    --out) OUT="$2"; shift 2 ;;
    -h|--help) sed -n '2,18p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
    *) die "opsi tidak dikenal: $1 (lihat --help)" ;;
  esac
done

[ -f "$HARNESS" ] || die "harness tidak ditemukan: $HARNESS"
[ -d "$DIR" ] || die "folder skenario tidak ada: $DIR (buat dengan: run-e2e.sh init)"
DIR="$(cd "$DIR" && pwd)"
CONFIG="${CONFIG:-$DIR/config.json}"
[ -f "$CONFIG" ] && CONFIG="$(cd "$(dirname "$CONFIG")" && pwd)/$(basename "$CONFIG")"

EGO="${EGO_BROWSER_BIN:-}"
if [ -z "$EGO" ]; then
  if command -v ego-browser >/dev/null 2>&1; then EGO="ego-browser"
  elif [ -x "$HOME/.local/bin/ego-browser" ]; then EGO="$HOME/.local/bin/ego-browser"
  else
    die "perintah ego-browser tidak ditemukan. Pasang ego lite (macOS/Windows) dari https://github.com/citrolabs/ego-lite, selesaikan onboarding di aplikasinya, lalu pastikan ~/.local/bin ada di PATH."
  fi
fi

FILES="$(find "$DIR" -maxdepth 2 -name '*.e2e.mjs' -not -path '*/.hasil/*' | sort)"
[ -n "$ONLY" ] && FILES="$(printf '%s\n' "$FILES" | grep -F -- "$ONLY")"
[ -n "$FILES" ] || die "tidak ada file *.e2e.mjs di $DIR${ONLY:+ yang memuat '$ONLY'}"

SEMENTARA=""; [ -n "$OUT" ] || SEMENTARA=1
RUN_ID="$(date +%Y%m%d-%H%M%S)"
OUT="${OUT:-${TMPDIR:-/tmp}/ego-e2e/$RUN_ID}"
mkdir -p "$OUT" || die "tidak bisa membuat $OUT"
OUT="$(cd "$OUT" && pwd)"

OVR="{ baseUrl: $(js "$BASEURL"), profile: $(js "$PROFILE")${KEEP:+, keepOnFail: true} }"
CFG_JS="null"; [ -f "$CONFIG" ] && CFG_JS="$(js "$(native "$CONFIG")")"

echo "== e2e-ego: $(printf '%s\n' "$FILES" | grep -c .) skenario · $DIR =="
PASS=0; FAIL=0; SKIP=0; ERR=0; START=$(date +%s)
while IFS= read -r F; do
  [ -n "$F" ] || continue
  BASE="$(basename "$F" .e2e.mjs)"
  REPORT="$OUT/$BASE.json"; SUMMARY="$OUT/$BASE.txt"; LOG="$OUT/$BASE.log"
  rm -f "$REPORT" "$SUMMARY"
  printf '  %-40s ' "$BASE"
  "$EGO" nodejs > "$LOG" 2>&1 <<EOF
const { pathToFileURL } = await import("node:url");
const h = await import(pathToFileURL($(js "$(native "$HARNESS")")).href);
await h.runScenario({
  scenarioPath: $(js "$(native "$F")"),
  configPath: $CFG_JS,
  reportPath: $(js "$(native "$REPORT")"),
  shotDir: $(js "$(native "$OUT/screenshots")"),
  overrides: $OVR,
});
EOF
  CODE=$?
  if [ -f "$SUMMARY" ]; then
    IFS="$(printf '\t')" read -r ST _ MS FSTEP FMSG < "$SUMMARY"
    case "$ST" in
      PASSED) PASS=$((PASS + 1)); echo "lulus (${MS} ms)" ;;
      SKIPPED) SKIP=$((SKIP + 1)); echo "dilewati" ;;
      *) FAIL=$((FAIL + 1)); echo "GAGAL di langkah \"$FSTEP\""; echo "      $FMSG" ;;
    esac
  else
    ERR=$((ERR + 1))
    echo "ERROR (exit $CODE, tanpa laporan)"
    tail -5 "$LOG" | sed 's/^/      /'
  fi
done <<EOF
$FILES
EOF

DUR=$(( $(date +%s) - START ))
echo
echo "Hasil: $PASS lulus, $FAIL gagal, $ERR error, $SKIP dilewati ($DUR detik)"
if [ -n "$SEMENTARA" ] && [ "$FAIL" -eq 0 ] && [ "$ERR" -eq 0 ]; then
  rm -rf "${OUT:?}"
  echo "Semua lulus, laporan sementara dihapus. Simpan dengan --out FOLDER kalau perlu."
  exit 0
fi
echo "Laporan: $OUT (JSON per skenario, log, screenshots/)"
if [ "$ERR" -gt 0 ]; then
  echo "Error tanpa laporan biasanya berarti ego lite belum terbuka, onboarding belum selesai, atau sintaks skenario salah. Lihat file .log."
fi
[ "$FAIL" -eq 0 ] && [ "$ERR" -eq 0 ] || exit 1
exit 0
