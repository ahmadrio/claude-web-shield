#!/usr/bin/env bash
# web-shield · scan-desktop.sh
# Cari pola rawan di aplikasi desktop: macOS native (Swift/Info.plist/entitlements) dan Electron/Tauri.
# Hasilnya KANDIDAT: setiap temuan wajib diverifikasi dengan membaca konteks kodenya.
#
#   scan-desktop.sh [folder-proyek]        (default: folder saat ini)
#   WEB_SHIELD_MAX_HITS=30 scan-desktop.sh .   ubah batas baris per aturan (default 15)
#   WEB_SHIELD_NO_RG=1 scan-desktop.sh .       paksa pakai grep walau ripgrep ada

set -f
ROOT="${1:-.}"
[ -d "$ROOT" ] || { echo "Folder tidak ditemukan: $ROOT" >&2; exit 2; }
MAX="${WEB_SHIELD_MAX_HITS:-15}"
EXCLUDES="node_modules .git dist build out release Pods Carthage .build DerivedData target coverage"

HAS_RG=0
if [ -z "${WEB_SHIELD_NO_RG:-}" ] && command -v rg >/dev/null 2>&1; then HAS_RG=1; fi
TOTAL=0

search() { # i|- regex glob...
  local icase="$1" regex="$2"; shift 2
  if [ "$HAS_RG" -eq 1 ]; then
    local args="-n --no-heading --color never" g x gl=""
    [ "$icase" = "i" ] && args="$args -i"
    for g in "$@"; do gl="$gl -g $g"; done
    for x in $EXCLUDES; do gl="$gl -g !$x"; done
    # shellcheck disable=SC2086
    rg $args $gl -g '!*.min.js' -g '!*.map' -e "$regex" -- "$ROOT" 2>/dev/null
  else
    local args="-rnE" g x gl=""
    [ "$icase" = "i" ] && args="-rniE"
    for g in "$@"; do gl="$gl --include=$g"; done
    for x in $EXCLUDES; do gl="$gl --exclude-dir=$x"; done
    # shellcheck disable=SC2086
    grep $args $gl --exclude='*.min.js' --exclude='*.map' -e "$regex" -- "$ROOT" 2>/dev/null
  fi
}

report() { # severity judul hasil
  local sev="$1" title="$2" hits="$3" n
  [ -z "$hits" ] && return
  n="$(printf '%s\n' "$hits" | grep -c .)"
  TOTAL=$((TOTAL + n))
  printf '\n[%s] %s (%s)\n' "$sev" "$title" "$n"
  printf '%s\n' "$hits" | head -n "$MAX" | cut -c1-220 | sed 's/^/  /'
  [ "$n" -gt "$MAX" ] && printf '  ... dan %s lainnya\n' "$((n - MAX))"
}
rule() { local sev="$1" title="$2" icase="$3" regex="$4"; shift 4; report "$sev" "$title" "$(search "$icase" "$regex" "$@")"; }

SWIFT='*.swift'; PLIST='*.plist'; ENT='*.entitlements'
JS='*.js'; TS='*.ts'; JSON='*.json'

echo "== web-shield scan-desktop: $ROOT =="
echo "Mesin: $([ "$HAS_RG" -eq 1 ] && echo ripgrep || echo grep) · batas $MAX baris per aturan"

# ---------- Secret / penyimpanan ----------
rule KRITIS "Private key di dalam proyek" - '-----BEGIN [A-Z ]*PRIVATE KEY-----'
rule KRITIS "API key ter-hardcode (OpenAI/Anthropic/Google/AWS/Stripe)" - \
  '(sk-ant-api[0-9]{2}-[A-Za-z0-9_-]{20,}|sk-proj-[A-Za-z0-9_-]{20,}|AKIA[0-9A-Z]{16}|AIza[0-9A-Za-z_-]{35}|sk_live_[0-9A-Za-z]{16,})'
rule TINGGI "Secret/token disimpan di UserDefaults/@AppStorage (pakai Keychain)" i \
  '(UserDefaults|@AppStorage).{0,60}(token|secret|password|api[_-]?key|credential)' "$SWIFT"
rule TINGGI "Secret disimpan di localStorage (Electron: pakai safeStorage)" i \
  'localStorage\.setItem\(.{0,40}(token|secret|password|api[_-]?key)' "$JS" "$TS"

# ---------- Jaringan / TLS ----------
rule TINGGI "ATS dinonaktifkan (NSAllowsArbitraryLoads)" - 'NSAllowsArbitraryLoads' "$PLIST" "$SWIFT"
rule TINGGI "Verifikasi TLS dimatikan" i '(rejectUnauthorized[[:space:]]*:[[:space:]]*false|InsecureSkipVerify[[:space:]]*:[[:space:]]*true)' "$JS" "$TS" '*.go'

# ---------- Perintah sistem / file ----------
rule TINGGI "Proses via shell (/bin/sh -c) — risiko command injection dari path/nama file" - \
  '(/bin/sh|/bin/bash)["'"'"'[:space:],]+-c' "$SWIFT" "$JS" "$TS"
# Di Swift, path shell dan "-c" biasanya ada di baris berbeda, jadi yang dicari adalah isi skripnya.
rule TINGGI "Skrip shell dirakit dari variabel (kirim nilainya sebagai argumen terpisah)" - \
  '"-l?c"[[:space:]]*,[[:space:]]*("([^"\\]|\\[^(])*\\\(|[A-Za-z_][A-Za-z0-9_.]*[[:space:]]*[],])' "$SWIFT"
rule TINGGI "AppleScript dirakit dari variabel (injeksi lewat nama file/teks user)" - \
  '(NSAppleScript\(source:|"-e"[[:space:]]*,)[^]]*\\\(' "$SWIFT"
rule SEDANG "Perintah dengan hak admin (pastikan argumennya tetap, bukan dari input)" - \
  '(with administrator privileges|AuthorizationExecuteWithPrivileges|/usr/bin/sudo)' "$SWIFT"
rule TINGGI "Node child_process.exec dengan string (pakai execFile/spawn + array)" - \
  '(child_process|require\(.child_process.\))?\.?exec\(' "$JS" "$TS"

# ---------- Auto-update dan kunci penanda tangan ----------
rule KRITIS "Feed Sparkle lewat HTTP (update bisa dipalsukan)" - 'http://[^<"]*(appcast|\.xml)' "$PLIST" "$SWIFT"
UNDUH="$(search - 'releases/(latest|download)' "$SWIFT")"
if [ -n "$UNDUH" ] && [ -z "$(search - '(SecStaticCodeCheckValidity|SecCodeCheckValidity|SUPublicEDKey|codesign)' "$SWIFT" "$PLIST" '*.sh' '*.command')" ]; then
  report KRITIS "Aplikasi mengunduh rilis tanpa memeriksa tanda tangan (abaikan kalau hanya mengecek versi)" "$UNDUH"
fi
KUNCI="$(find "$ROOT" \( -name node_modules -o -name .git \) -prune -o -type f \( -iname '*.p12' -o -iname '*.pfx' -o -iname '*.keychain-db' \) -print 2>/dev/null)"
report KRITIS "Berkas kunci penanda tangan ada di folder proyek (pindahkan ke backup terenkripsi)" "$KUNCI"

# ---------- Electron hardening ----------
rule KRITIS "Electron nodeIntegration: true" - 'nodeIntegration[[:space:]]*:[[:space:]]*true' "$JS" "$TS"
rule KRITIS "Electron contextIsolation: false" - 'contextIsolation[[:space:]]*:[[:space:]]*false' "$JS" "$TS"
rule TINGGI "Electron webSecurity/sandbox dimatikan" - '(webSecurity[[:space:]]*:[[:space:]]*false|sandbox[[:space:]]*:[[:space:]]*false|allowRunningInsecureContent[[:space:]]*:[[:space:]]*true)' "$JS" "$TS"
rule SEDANG "shell.openExternal dengan variabel (whitelist skema/host)" - 'shell\.openExternal\(' "$JS" "$TS"

# ---------- Tauri ----------
rule TINGGI "Tauri allowlist/shell/fs dibuka lebar (scope seperlunya)" i '("all"[[:space:]]*:[[:space:]]*true|"shell"[[:space:]]*:.{0,40}"all")' "$JSON"

# ---------- Entitlement berbahaya ----------
rule SEDANG "Entitlement melonggarkan validasi kode (cek jangan ikut rilis)" - \
  '(disable-library-validation|allow-unsigned-executable-memory|allow-dyld-environment-variables|get-task-allow)' "$ENT" "$PLIST"

echo
echo "== Selesai: $TOTAL kandidat. Semua perlu diverifikasi manual (baca konteks kode). =="
echo "Lihat SKILL.md + references/ untuk kontrol yang sesuai. Audit ini bukan pengganti pentest."
