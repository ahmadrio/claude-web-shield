#!/usr/bin/env bash
# web-shield · run-checks.sh
# Jalankan test/typecheck/lint/build yang tersedia di proyek, simpan sebagai baseline,
# lalu bandingkan setelah perbaikan untuk memastikan tidak ada yang baru rusak.
#
#   run-checks.sh baseline [folder]   rekam kondisi SEBELUM perubahan
#   run-checks.sh compare  [folder]   jalankan lagi dan bandingkan dengan baseline
#   run-checks.sh list     [folder]   tampilkan perintah yang akan dijalankan
#
#   WEB_SHIELD_SKIP_BUILD=1   lewati build (mis. next build yang lama)
#   WEB_SHIELD_TIMEOUT=900    batas detik per perintah (butuh `timeout`/`gtimeout`)
#
# Hasil disimpan di .git/web-shield/ (tidak ikut ter-commit), atau di /tmp kalau bukan repo git.

MODE="${1:-}"; ROOT="${2:-.}"
case "$MODE" in baseline|compare|list) ;; *) sed -n '2,12p' "$0" | sed 's/^# \{0,1\}//'; exit 2 ;; esac
[ -d "$ROOT" ] || { echo "Folder tidak ditemukan: $ROOT" >&2; exit 2; }
ROOT="$(cd "$ROOT" && pwd)"
LIMIT="${WEB_SHIELD_TIMEOUT:-900}"
TO=""
if command -v timeout >/dev/null 2>&1; then TO="timeout $LIMIT"
elif command -v gtimeout >/dev/null 2>&1; then TO="gtimeout $LIMIT"; fi

if GITDIR="$(git -C "$ROOT" rev-parse --absolute-git-dir 2>/dev/null)"; then
  STORE="$GITDIR/web-shield"
else
  STORE="${TMPDIR:-/tmp}/web-shield-$(printf '%s' "$ROOT" | cksum | cut -d' ' -f1)"
fi
mkdir -p "$STORE"

# ---------- deteksi perintah ----------
NAMES=(); CMDS=()
add() { NAMES+=("$1"); CMDS+=("$2"); }

has_script() { # nama script di package.json, abaikan placeholder npm init
  [ -f "$ROOT/package.json" ] || return 1
  node -e '
    const s = (require(process.argv[1]).scripts) || {};
    const v = s[process.argv[2]];
    process.exit(v && !/no test specified/.test(v) ? 0 : 1);
  ' "$ROOT/package.json" "$1" 2>/dev/null
}

if [ -f "$ROOT/composer.json" ]; then
  if [ -f "$ROOT/artisan" ] && [ -d "$ROOT/tests" ]; then add "php:test" "php artisan test"
  elif [ -x "$ROOT/vendor/bin/pest" ]; then add "php:test" "vendor/bin/pest"
  elif [ -x "$ROOT/vendor/bin/phpunit" ]; then add "php:test" "vendor/bin/phpunit"; fi
  if [ -x "$ROOT/vendor/bin/phpstan" ] && ls "$ROOT"/phpstan.neon* >/dev/null 2>&1; then add "php:phpstan" "vendor/bin/phpstan analyse --no-progress"; fi
  [ -f "$ROOT/artisan" ] && add "php:routes" "php artisan route:list"
fi

if [ -f "$ROOT/package.json" ] && command -v node >/dev/null 2>&1; then
  PM="npm"
  if [ -f "$ROOT/pnpm-lock.yaml" ]; then PM="pnpm"
  elif [ -f "$ROOT/yarn.lock" ]; then PM="yarn"
  elif [ -f "$ROOT/bun.lockb" ] || [ -f "$ROOT/bun.lock" ]; then PM="bun"; fi
  for s in typecheck type-check check-types tsc; do
    if has_script "$s"; then add "js:$s" "$PM run $s"; break; fi
  done
  if ! has_script typecheck && ! has_script type-check && ! has_script check-types && ! has_script tsc \
     && [ -f "$ROOT/tsconfig.json" ] && [ -x "$ROOT/node_modules/.bin/tsc" ]; then
    add "js:tsc" "node_modules/.bin/tsc --noEmit"
  fi
  has_script lint && add "js:lint" "$PM run lint"
  has_script test && add "js:test" "$PM run test"
  if [ -z "${WEB_SHIELD_SKIP_BUILD:-}" ] && has_script build; then add "js:build" "$PM run build"; fi
fi

if [ -f "$ROOT/go.mod" ] && command -v go >/dev/null 2>&1; then
  add "go:build" "go build ./..."
  add "go:vet" "go vet ./..."
  add "go:test" "go test ./..."
fi

# Swift (SwiftPM boleh di root atau satu tingkat di bawahnya, misalnya app/Package.swift)
PKG="$(find "$ROOT" -maxdepth 2 -name Package.swift -not -path '*/.build/*' 2>/dev/null | sort | head -1)"
if [ -n "$PKG" ] && command -v swift >/dev/null 2>&1; then
  D="$(dirname "$PKG")"; [ "$D" = "$ROOT" ] && D="." || D="${D#"$ROOT"/}"
  [ -z "${WEB_SHIELD_SKIP_BUILD:-}" ] && add "swift:build" "swift build --package-path '$D'"
  [ -d "$ROOT/$D/Tests" ] && add "swift:test" "swift test --package-path '$D'"
elif [ -z "$PKG" ] && [ -z "${WEB_SHIELD_SKIP_BUILD:-}" ] && xcodebuild -version >/dev/null 2>&1; then
  PROJ="$(find "$ROOT" -maxdepth 2 -name '*.xcodeproj' -not -path '*/Pods/*' 2>/dev/null | sort | head -1)"
  if [ -n "$PROJ" ]; then
    SCHEME="$(xcodebuild -list -project "$PROJ" 2>/dev/null | awk '/Schemes:/ { f=1; next } f && NF { sub(/^ +/, ""); print; exit }')"
    [ -n "$SCHEME" ] && add "xcode:build" "xcodebuild -quiet -project '${PROJ#"$ROOT"/}' -scheme '$SCHEME' -destination generic/platform=macOS build CODE_SIGNING_ALLOWED=NO"
  fi
fi

# Rust/Tauri, Android, Flutter
CARGO="$(find "$ROOT" -maxdepth 2 -name Cargo.toml -not -path '*/target/*' 2>/dev/null | sort | head -1)"
if [ -n "$CARGO" ] && command -v cargo >/dev/null 2>&1; then
  add "cargo:check" "cargo check --manifest-path '${CARGO#"$ROOT"/}'"
  add "cargo:test" "cargo test --manifest-path '${CARGO#"$ROOT"/}'"
fi
[ -x "$ROOT/gradlew" ] && add "gradle:test" "./gradlew --no-daemon -q test"
if [ -f "$ROOT/pubspec.yaml" ] && command -v flutter >/dev/null 2>&1; then
  add "flutter:analyze" "flutter analyze"
  [ -d "$ROOT/test" ] && add "flutter:test" "flutter test"
fi

# Katalog nomor error (plugin kode-error), kalau skripnya disalin ke proyek
[ -f "$ROOT/scripts/kode_error.py" ] && [ -f "$ROOT/errors.json" ] && add "kode-error" "python3 scripts/kode_error.py cek"

if [ "${#NAMES[@]}" -eq 0 ]; then
  echo "Tidak menemukan test/typecheck/lint/build di $ROOT."
  echo "Perbaikan tetap boleh dilakukan, tapi sertakan langkah uji manual yang spesifik di laporan."
  exit 0
fi

if [ "$MODE" = "list" ]; then
  i=0; while [ "$i" -lt "${#NAMES[@]}" ]; do printf '  %-14s %s\n' "${NAMES[$i]}" "${CMDS[$i]}"; i=$((i + 1)); done
  exit 0
fi

# ---------- jalankan ----------
OUT="$STORE/$MODE.txt"
: > "$OUT"
echo "== web-shield run-checks ($MODE): $ROOT =="
i=0
while [ "$i" -lt "${#NAMES[@]}" ]; do
  n="${NAMES[$i]}"; c="${CMDS[$i]}"
  LOG="$STORE/$MODE-${n//:/-}.log"
  printf '  %-14s %s ... ' "$n" "$c"
  start=$(date +%s)
  # shellcheck disable=SC2086
  (cd "$ROOT" && CI=true $TO bash -c "$c") > "$LOG" 2>&1
  code=$?
  dur=$(( $(date +%s) - start ))
  [ "$code" -eq 0 ] && echo "lulus (${dur}s)" || { [ "$code" -eq 124 ] && echo "TIMEOUT (${dur}s)" || echo "GAGAL exit $code (${dur}s)"; }
  printf '%s|%s|%s\n' "$n" "$code" "$c" >> "$OUT"
  i=$((i + 1))
done
echo "Log: $STORE/$MODE-*.log"

if [ "$MODE" = "baseline" ]; then
  if grep -q '|[1-9][0-9]*|' "$OUT"; then
    echo
    echo "Catatan: ada yang sudah gagal SEBELUM perubahan. Itu bukan akibat perbaikan, tapi sebutkan di laporan."
  fi
  exit 0
fi

# ---------- bandingkan ----------
BASE="$STORE/baseline.txt"
[ -f "$BASE" ] || { echo; echo "Belum ada baseline. Jalankan: run-checks.sh baseline $ROOT (sebelum mengubah kode)."; exit 1; }
echo
echo "Perbandingan dengan baseline ($(date -r "$BASE" '+%F %T' 2>/dev/null || echo 'tersimpan')):"
REG=0
while IFS='|' read -r n code _; do
  b="$(grep "^$n|" "$BASE" | head -1 | cut -d'|' -f2)"
  if [ -z "$b" ]; then printf '  %-14s baru (exit %s)\n' "$n" "$code"
  elif [ "$b" -eq 0 ] && [ "$code" -ne 0 ]; then printf '  %-14s REGRESI: tadinya lulus, sekarang gagal (lihat %s)\n' "$n" "$STORE/compare-${n//:/-}.log"; REG=$((REG + 1))
  elif [ "$b" -ne 0 ] && [ "$code" -eq 0 ]; then printf '  %-14s membaik: tadinya gagal, sekarang lulus\n' "$n"
  elif [ "$b" -ne 0 ]; then printf '  %-14s masih gagal seperti baseline (bandingkan log untuk kegagalan baru)\n' "$n"
  else printf '  %-14s tetap lulus\n' "$n"; fi
done < "$OUT"
echo
if [ "$REG" -gt 0 ]; then
  echo "ADA $REG REGRESI. Perbaiki atau kembalikan perubahan. Jangan ubah/skip test lama agar lulus."
  exit 1
fi
echo "Tidak ada regresi pada pemeriksaan otomatis. Lanjutkan dengan uji manual alur penting."
