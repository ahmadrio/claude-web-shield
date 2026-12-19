#!/usr/bin/env bash
# web-shield · scan-mobile.sh
# Cari pola rawan di aplikasi mobile: Android (Manifest/Kotlin/Java), plus pola umum iOS/Flutter/React Native.
# Hasilnya KANDIDAT: setiap temuan wajib diverifikasi dengan membaca konteks kodenya.
#
#   scan-mobile.sh [folder-proyek]        (default: folder saat ini)
#   WEB_SHIELD_MAX_HITS=30 scan-mobile.sh .   ubah batas baris per aturan (default 15)
#   WEB_SHIELD_NO_RG=1 scan-mobile.sh .       paksa pakai grep walau ripgrep ada

set -f
ROOT="${1:-.}"
[ -d "$ROOT" ] || { echo "Folder tidak ditemukan: $ROOT" >&2; exit 2; }
MAX="${WEB_SHIELD_MAX_HITS:-15}"
EXCLUDES="node_modules .git build .gradle Pods DerivedData .dart_tool ios/Pods android/build coverage"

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

XML='*.xml'; KT='*.kt'; JAVA='*.java'; SWIFT='*.swift'; DART='*.dart'
JS='*.js'; TS='*.ts'; JSX='*.jsx'; TSX='*.tsx'

echo "== web-shield scan-mobile: $ROOT =="
echo "Mesin: $([ "$HAS_RG" -eq 1 ] && echo ripgrep || echo grep) · batas $MAX baris per aturan"

# ---------- Secret ----------
rule KRITIS "Private key di dalam proyek" - '-----BEGIN [A-Z ]*PRIVATE KEY-----'
rule KRITIS "API key ter-hardcode (Google/AWS/Stripe/OpenAI/Anthropic)" - \
  '(AIza[0-9A-Za-z_-]{35}|AKIA[0-9A-Z]{16}|sk_live_[0-9A-Za-z]{16,}|sk-ant-api[0-9]{2}-[A-Za-z0-9_-]{20,}|sk-proj-[A-Za-z0-9_-]{20,})'
rule SEDANG "Kemungkinan secret (api_key/secret/password berisi string) di kode/sumber daya" i \
  '(api[_-]?key|secret|password|access[_-]?token)["'"'"']?[[:space:]]*[:=][[:space:]]*["'"'"'][^"'"'"'[:space:]$]{12,}' \
  "$KT" "$JAVA" "$DART" "$JS" "$TS" '*.properties' "$XML"

# ---------- Android Manifest ----------
rule TINGGI "Cleartext traffic diizinkan (usesCleartextTraffic=true)" - 'usesCleartextTraffic[[:space:]]*=[[:space:]]*"true"' "$XML"
rule TINGGI "allowBackup=true (data bisa ditarik via backup)" - 'allowBackup[[:space:]]*=[[:space:]]*"true"' "$XML"
rule TINGGI "debuggable=true (jangan di rilis)" - 'debuggable[[:space:]]*=[[:space:]]*"true"' "$XML"
rule SEDANG "Komponen exported=true (pastikan memang publik + divalidasi)" - 'exported[[:space:]]*=[[:space:]]*"true"' "$XML"

# ---------- WebView ----------
rule TINGGI "addJavascriptInterface (jembatan JS->native)" - 'addJavascriptInterface' "$KT" "$JAVA"
rule SEDANG "WebView akses file lintas origin diaktifkan" - 'setAllow(File|UniversalAccessFromFileURLs|FileAccessFromFileURLs)' "$KT" "$JAVA"
rule SEDANG "RN WebView tanpa originWhitelist ketat / injectedJavaScript" - '(injectedJavaScript|originWhitelist)' "$JS" "$TS" "$JSX" "$TSX"

# ---------- TLS ----------
rule TINGGI "TrustManager/HostnameVerifier menerima semua sertifikat" i '(checkServerTrusted[^;]*\{[[:space:]]*\}|ALLOW_ALL_HOSTNAME_VERIFIER|verify[[:space:]]*\([^)]*\)[[:space:]]*\{[[:space:]]*return[[:space:]]+true)' "$KT" "$JAVA"
rule TINGGI "iOS ATS NSAllowsArbitraryLoads / Flutter badCertificateCallback" i '(NSAllowsArbitraryLoads|badCertificateCallback[^;]*=>[^;]*true)' "$XML" "$SWIFT" "$DART"

# ---------- Penyimpanan plaintext ----------
rule SEDANG "Token/PII di SharedPreferences/AsyncStorage/UserDefaults (pakai storage terenkripsi)" i \
  '(getSharedPreferences|AsyncStorage\.setItem|UserDefaults)\b.{0,60}(token|secret|password|auth)' "$KT" "$JAVA" "$JS" "$TS" "$SWIFT"

# ---------- Logging ----------
rule RENDAH "Log yang mungkin memuat data sensitif" i '(Log\.[dv]|console\.log|print)\(.{0,40}(token|password|secret|otp)' "$KT" "$JAVA" "$JS" "$TS" "$DART"

echo
echo "== Selesai: $TOTAL kandidat. Semua perlu diverifikasi manual (baca konteks kode). =="
echo "Otorisasi sebenarnya ada di server: jalankan juga audit web-shield:api-security. Ini bukan pengganti pentest."
