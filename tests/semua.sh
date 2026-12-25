#!/usr/bin/env bash
# Jalankan semua pemeriksaan repo ini di laptop.
#   bash tests/semua.sh          cepat, di macOS atau Linux
#   bash tests/semua.sh --mac    + auto-update dan Keychain asli (macOS; membuka aplikasi uji kecil sekitar 1 menit)
set -u
cd "$(dirname "$0")/.." || exit 1
UJI_MAC=""; [ "${1:-}" = "--mac" ] && UJI_MAC=1
export UJI_MAC
unset CI
B="$(mktemp -d "${TMPDIR:-/tmp}/uji-semua.XXXXXX")" || exit 1
trap 'rm -rf "${B:?}"' EXIT
# Di macOS, skrip harus jalan dengan bash 3.2 bawaan, bukan bash dari Homebrew.
if [ "$(uname -s)" = Darwin ]; then ln -s /bin/bash "$B/bash"; PATH="$B:$PATH"; fi
RUSAK=""
jalankan() { # nama perintah...
  local n="$1" k; shift
  "$@" > "$B/log" 2>&1; k=$?
  if [ "$k" -eq 0 ] && tail -n 1 "$B/log" | grep -q '^Dilewati'; then printf 'LEWAT  %-22s %s\n' "$n" "$(tail -n 1 "$B/log")"
  elif [ "$k" -eq 0 ]; then printf 'LULUS  %-22s %s\n' "$n" "$(tail -n 1 "$B/log")"
  else RUSAK="$RUSAK $n"; printf 'GAGAL  %s\n' "$n"; sed 's/^/       /' "$B/log" | tail -n 60; fi
}
json() { git ls-files '*.json' | while IFS= read -r f; do python3 -m json.tool "$f" >/dev/null || { echo "$f"; exit 1; }; done; }
lint() { git ls-files -co --exclude-standard '*.sh' tests/stub/security | xargs shellcheck -S warning; }
echo "== $(uname -s) $(uname -r) · $(bash --version | head -n 1) =="
jalankan json json
if command -v shellcheck >/dev/null 2>&1; then jalankan shellcheck lint; else echo "LEWAT  shellcheck (pasang: brew install shellcheck)"; fi
if command -v claude >/dev/null 2>&1; then jalankan plugin claude plugin validate .; else echo "LEWAT  validasi plugin (claude tidak ada di PATH)"; fi
for t in tests/*.sh; do
  case "$t" in tests/semua.sh|tests/mac.sh) continue ;; esac
  jalankan "$(basename "$t" .sh)" bash "$t"
done
echo
if [ -n "$RUSAK" ]; then echo "ADA YANG GAGAL:$RUSAK"; exit 1; fi
echo "Semua lulus. Folder sementara sudah dihapus."
