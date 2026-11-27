#!/usr/bin/env bash
# web-shield · check-headers.sh
# Cek security header, cookie, redirect HTTPS, dan file sensitif yang terbuka.
# HANYA untuk domain milik sendiri / staging / localhost.
#
#   check-headers.sh https://domainanda.com [--no-probe]
#   --no-probe : lewati pengecekan file sensitif (/.env, /.git, dll.)

URL=""
PROBE=1
for a in "$@"; do
  case "$a" in
    --no-probe) PROBE=0 ;;
    -h|--help) sed -n '2,7p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
    *) URL="$a" ;;
  esac
done
[ -n "$URL" ] || { echo "Pakai: check-headers.sh https://domainanda.com [--no-probe]" >&2; exit 2; }
case "$URL" in http://*|https://*) ;; *) URL="https://$URL" ;; esac
ORIGIN="$(printf '%s' "$URL" | sed -E 's#^(https?://[^/]+).*#\1#')"
HOST="$(printf '%s' "$ORIGIN" | sed -E 's#^https?://##')"
UA='Mozilla/5.0 (compatible; web-shield-check/1.0)'

ok()   { printf '  [OK]     %s\n' "$1"; }
warn() { printf '  [PERLU]  %s\n' "$1"; ISSUES=$((ISSUES + 1)); }
bad()  { printf '  [BAHAYA] %s\n' "$1"; ISSUES=$((ISSUES + 1)); }
ISSUES=0

RAW="$(curl -sS -L -D - -o /dev/null --max-time 20 -A "$UA" "$URL" 2>&1)" || { echo "Gagal mengakses $URL"; echo "$RAW" | tail -2; exit 1; }
# Ambil blok header terakhir (setelah redirect).
H="$(printf '%s\n' "$RAW" | tr -d '\r' | awk '/^HTTP\//{blk=""} {blk = blk $0 "\n"} END {printf "%s", blk}')"
hdr() { printf '%s\n' "$H" | grep -i "^$1:" | head -1 | cut -d: -f2- | sed 's/^ *//'; }

echo "== web-shield: cek header · $URL =="
echo "  Status: $(printf '%s\n' "$H" | head -1)"
echo
echo "Security headers"
case "$URL" in
  https://*) [ -n "$(hdr strict-transport-security)" ] && ok "Strict-Transport-Security: $(hdr strict-transport-security)" || warn "Strict-Transport-Security tidak ada (HSTS)" ;;
  *) warn "URL memakai http://. Cek versi https:// juga." ;;
esac
CSP="$(hdr content-security-policy)"
if [ -n "$CSP" ]; then ok "Content-Security-Policy ada"
elif [ -n "$(hdr content-security-policy-report-only)" ]; then warn "CSP masih Report-Only (belum ditegakkan)"
else warn "Content-Security-Policy tidak ada"; fi
[ "$(hdr x-content-type-options | tr 'A-Z' 'a-z')" = "nosniff" ] && ok "X-Content-Type-Options: nosniff" || warn "X-Content-Type-Options: nosniff tidak ada"
if [ -n "$(hdr x-frame-options)" ] || printf '%s' "$CSP" | grep -qi 'frame-ancestors'; then ok "Proteksi clickjacking (X-Frame-Options / frame-ancestors)"
else warn "X-Frame-Options atau CSP frame-ancestors tidak ada (rawan clickjacking)"; fi
[ -n "$(hdr referrer-policy)" ] && ok "Referrer-Policy: $(hdr referrer-policy)" || warn "Referrer-Policy tidak ada"
[ -n "$(hdr permissions-policy)" ] && ok "Permissions-Policy ada" || warn "Permissions-Policy tidak ada"

echo
echo "Kebocoran info"
[ -n "$(hdr x-powered-by)" ] && warn "X-Powered-By: $(hdr x-powered-by) (matikan: expose_php=Off / poweredByHeader:false / app.disable('x-powered-by'))" || ok "Tidak ada X-Powered-By"
SRV="$(hdr server)"
if printf '%s' "$SRV" | grep -q '[0-9]'; then warn "Header Server menampilkan versi: $SRV (nginx: server_tokens off)"; else ok "Header Server tanpa versi${SRV:+ ($SRV)}"; fi

echo
echo "Cookie"
COOKIES="$(printf '%s\n' "$H" | grep -i '^set-cookie:')"
if [ -z "$COOKIES" ]; then ok "Tidak ada cookie di halaman ini"
else
  printf '%s\n' "$COOKIES" | while IFS= read -r c; do
    name="$(printf '%s' "$c" | cut -d: -f2- | sed 's/^ *//' | cut -d= -f1)"
    miss=""
    printf '%s' "$c" | grep -qi '; *secure' || miss="$miss Secure"
    printf '%s' "$c" | grep -qi '; *httponly' || miss="$miss HttpOnly"
    printf '%s' "$c" | grep -qi '; *samesite' || miss="$miss SameSite"
    if [ -z "$miss" ]; then printf '  [OK]     %s\n' "$name"
    else printf '  [PERLU]  %s tanpa:%s%s\n' "$name" "$miss" "$( [ "$name" = "XSRF-TOKEN" ] && printf ' (XSRF-TOKEN memang tanpa HttpOnly, wajar)')"; fi
  done
fi

case "$URL" in
  https://*)
    echo
    echo "Redirect HTTP ke HTTPS"
    R="$(curl -s -o /dev/null -w '%{http_code} %{redirect_url}' --max-time 15 -A "$UA" "http://$HOST/")"
    case "$R" in
      30[1278]\ https://*) ok "http:// diarahkan ke https:// ($R)" ;;
      *) warn "http://$HOST/ tidak redirect ke https:// (hasil: ${R:-gagal})" ;;
    esac
    ;;
esac

if [ "$PROBE" -eq 1 ]; then
  echo
  echo "File/panel sensitif (GET ke situs Anda sendiri)"
  TMP="$(mktemp)"; trap 'rm -f "$TMP"' EXIT
  probe() { # path, pola isi yang membuktikan bocor
    local r code ctype
    r="$(curl -s -o "$TMP" -w '%{http_code}|%{content_type}' --max-time 15 -A "$UA" "$ORIGIN$1")"
    code="${r%%|*}"; ctype="${r#*|}"
    if [ "$code" = "200" ] && grep -Eqi "$2" "$TMP" 2>/dev/null; then bad "$1 terbuka (HTTP 200, isinya cocok)"; return; fi
    [ "$code" = "200" ] && ! printf '%s' "$ctype" | grep -qi 'text/html' && { warn "$1 HTTP 200 ($ctype), periksa manual"; return; }
    return 0
  }
  probe "/.env" '^[A-Z_]+=.'
  probe "/.git/HEAD" '^ref: '
  probe "/.git/config" '\[core\]'
  probe "/storage/logs/laravel.log" '(local|production)\.(ERROR|WARNING|INFO)'
  probe "/phpinfo.php" 'phpinfo\(\)|PHP Version'
  probe "/info.php" 'phpinfo\(\)|PHP Version'
  probe "/telescope" 'Laravel Telescope|telescope'
  probe "/horizon" 'Horizon'
  probe "/phpmyadmin/" 'phpMyAdmin'
  probe "/adminer.php" 'Adminer'
  probe "/.DS_Store" 'Bud1'
  probe "/backup.sql" '(CREATE TABLE|INSERT INTO)'
  probe "/database.sql" '(CREATE TABLE|INSERT INTO)'
  probe "/docker-compose.yml" '^(services|version):'
  echo "  (yang tidak tercantum = tidak ditemukan)"
fi

echo
if [ "$ISSUES" -eq 0 ]; then echo "Selesai: tidak ada temuan."; else echo "Selesai: $ISSUES poin perlu dicek (cookie dihitung terpisah)."; fi
