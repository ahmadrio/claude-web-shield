#!/usr/bin/env bash
# web-shield · api-probe.sh
# Uji ringan API yang sedang berjalan: CORS, dokumentasi/playground terbuka, GraphQL introspection,
# error verbose, method TRACE, endpoint tanpa auth, dan (opsional) rate limit.
# HANYA untuk API milik sendiri / staging / localhost. Hanya GET/OPTIONS/TRACE + satu query introspection.
#
#   api-probe.sh https://api.domain.com [opsi]
#     --protected /api/user,/api/orders   endpoint yang WAJIB butuh login; dicek tanpa token (harus 401/403)
#     --rate N[:/path]                    kirim N GET berurutan (maks 200) untuk melihat apakah ada 429
#     --graphql /path                     path GraphQL (default: /graphql)
#     --no-docs                           lewati pengecekan dokumentasi/panel

BASE=""; PROTECTED=""; RATE=""; GQL="/graphql"; DOCS=1
while [ $# -gt 0 ]; do
  case "$1" in
    --protected) PROTECTED="$2"; shift 2 ;;
    --rate) RATE="$2"; shift 2 ;;
    --graphql) GQL="$2"; shift 2 ;;
    --no-docs) DOCS=0; shift ;;
    -h|--help) sed -n '2,13p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
    *) BASE="$1"; shift ;;
  esac
done
[ -n "$BASE" ] || { echo "Pakai: api-probe.sh https://api.domain.com [--protected /a,/b] [--rate 60:/api/login]" >&2; exit 2; }
case "$BASE" in http://*|https://*) ;; *) BASE="https://$BASE" ;; esac
BASE="${BASE%/}"
ORIGIN="$(printf '%s' "$BASE" | sed -E 's#^(https?://[^/]+).*#\1#')"
UA='Mozilla/5.0 (compatible; web-shield-api-probe/1.0)'
EVIL='https://evil-web-shield-probe.example'
TMP="$(mktemp)"; trap 'rm -f "$TMP"' EXIT
ISSUES=0

ok()   { printf '  [OK]     %s\n' "$1"; }
warn() { printf '  [PERLU]  %s\n' "$1"; ISSUES=$((ISSUES + 1)); }
bad()  { printf '  [BAHAYA] %s\n' "$1"; ISSUES=$((ISSUES + 1)); }
info() { printf '  [INFO]   %s\n' "$1"; }

# req <method> <url> [header...] -> body di $TMP, header di $HDR, kode di $CODE
req() {
  local m="$1" u="$2"; shift 2
  local hargs=() h
  for h in "$@"; do hargs+=(-H "$h"); done
  HDR="$(curl -sS -X "$m" -D - -o "$TMP" --max-time 15 -A "$UA" "${hargs[@]}" "$u" 2>/dev/null | tr -d '\r')"
  CODE="$(printf '%s\n' "$HDR" | awk '/^HTTP\//{c=$2} END{print c}')"
}
hval() { printf '%s\n' "$HDR" | grep -i "^$1:" | tail -1 | cut -d: -f2- | sed 's/^ *//'; }

echo "== web-shield: api-probe · $BASE =="
req GET "$BASE"
[ -n "$CODE" ] || { echo "Gagal mengakses $BASE"; exit 1; }
echo "  Status awal: $CODE"

echo
echo "CORS"
req GET "$BASE" "Origin: $EVIL"
ACAO="$(hval access-control-allow-origin)"; ACAC="$(hval access-control-allow-credentials | tr 'A-Z' 'a-z')"
if [ "$ACAO" = "$EVIL" ] && [ "$ACAC" = "true" ]; then bad "Origin asing dipantulkan + Allow-Credentials true: situs lain bisa membaca data user yang login"
elif [ "$ACAO" = "$EVIL" ]; then warn "Origin asing dipantulkan (tanpa credentials). Pakai daftar origin eksplisit"
elif [ "$ACAO" = "*" ] && [ "$ACAC" = "true" ]; then bad "Allow-Origin * bersama Allow-Credentials true"
elif [ "$ACAO" = "*" ]; then info "Allow-Origin * (wajar hanya untuk API publik tanpa cookie/token sesi)"
else ok "Origin asing tidak diizinkan${ACAO:+ (Allow-Origin: $ACAO)}"; fi
req OPTIONS "$BASE" "Origin: $EVIL" "Access-Control-Request-Method: DELETE" "Access-Control-Request-Headers: authorization,content-type"
ACAO="$(hval access-control-allow-origin)"
if [ "$ACAO" = "$EVIL" ] || [ "$ACAO" = "*" ]; then warn "Preflight dari origin asing diterima (Allow-Methods: $(hval access-control-allow-methods))"
else ok "Preflight dari origin asing ditolak"; fi

echo
echo "Error verbose"
req GET "$BASE/__web_shield_probe__/%27%22%3C?id=%27"
if grep -Eqi '(stack ?trace|Traceback|SQLSTATE|Whoops|vendor/laravel|Illuminate\\|at [^ ]+\.(js|ts):[0-9]+|goroutine [0-9]+|panic:|node_modules/|"exception"|"file":|"line":[0-9])' "$TMP"; then
  bad "Respons error berisi detail internal (stack trace/SQL/path). Matikan debug di production"
else ok "Error tidak menampilkan detail internal (HTTP $CODE)"; fi
req TRACE "$BASE"
[ "$CODE" = "200" ] && warn "Method TRACE dijawab 200 (matikan)" || ok "TRACE tidak diizinkan (HTTP ${CODE:-?})"

echo
echo "Server & versi"
[ -n "$(hval x-powered-by)" ] && warn "X-Powered-By: $(hval x-powered-by)" || ok "Tidak ada X-Powered-By"
printf '%s' "$(hval server)" | grep -q '[0-9]' && warn "Header Server menampilkan versi: $(hval server)" || ok "Header Server tanpa versi"

if [ "$DOCS" -eq 1 ]; then
  echo
  echo "Dokumentasi, playground, dan panel (GET)"
  probe() { # path, pola isi
    req GET "$ORIGIN$1"
    if [ "$CODE" = "200" ] && grep -Eqi "$2" "$TMP" 2>/dev/null; then bad "$1 terbuka untuk publik"; fi
  }
  probe "/api/documentation" 'swagger|openapi'
  probe "/docs" 'swagger|openapi|redoc|scribe|scalar'
  probe "/docs/api" 'swagger|openapi|redoc|scribe|scalar|stoplight'
  probe "/api-docs" 'swagger|openapi'
  probe "/swagger" 'swagger'
  probe "/swagger/index.html" 'swagger'
  probe "/swagger-ui.html" 'swagger'
  probe "/swagger.json" '"(swagger|openapi)"'
  probe "/openapi.json" '"openapi"'
  probe "/v3/api-docs" '"openapi"'
  probe "/redoc" 'redoc'
  probe "/graphiql" 'graphiql'
  probe "/telescope" 'telescope'
  probe "/horizon" 'horizon'
  probe "/pulse" 'pulse'
  probe "/log-viewer" 'log viewer|log-viewer'
  probe "/debug/pprof/" 'goroutine|heap'
  probe "/actuator" '_links'
  probe "/.env" '^[A-Z_]+=.'
  echo "  (yang tidak tercantum = tidak ditemukan)"
fi

echo
echo "GraphQL ($GQL)"
req GET "$ORIGIN$GQL"
if [ "$CODE" = "404" ] || [ -z "$CODE" ]; then info "Tidak ada endpoint GraphQL di $GQL"
else
  if grep -Eqi '(graphql playground|graphiql|apollo sandbox|altair)' "$TMP"; then warn "Playground/IDE GraphQL tampil di GET $GQL"; fi
  HDR="$(curl -sS -X POST -D - -o "$TMP" --max-time 15 -A "$UA" -H 'Content-Type: application/json' \
    --data '{"query":"query WebShieldProbe { __schema { queryType { name } types { name } } }"}' "$ORIGIN$GQL" 2>/dev/null | tr -d '\r')"
  if grep -q '"__schema"' "$TMP"; then bad "Introspection aktif: seluruh skema API bisa dipetakan. Matikan di production"
  else ok "Introspection tidak menjawab skema"; fi
fi

if [ -n "$PROTECTED" ]; then
  echo
  echo "Endpoint yang wajib login (tanpa token)"
  IFS=',' read -r -a PATHS <<< "$PROTECTED"
  for p in "${PATHS[@]}"; do
    p="$(printf '%s' "$p" | sed 's/^ *//;s/ *$//')"
    [ -n "$p" ] || continue
    req GET "$ORIGIN$p" "Accept: application/json"
    case "$CODE" in
      401|403) ok "$p → $CODE" ;;
      404) info "$p → 404 (cek path-nya benar)" ;;
      30[1278]) info "$p → $CODE redirect (cek tujuan: $(hval location))" ;;
      200) bad "$p → 200 tanpa token" ;;
      *) warn "$p → ${CODE:-gagal}" ;;
    esac
  done
fi

if [ -n "$RATE" ]; then
  echo
  N="${RATE%%:*}"; RP="/"; case "$RATE" in *:*) RP="${RATE#*:}" ;; esac
  case "$N" in ''|*[!0-9]*) N=60 ;; esac
  [ "$N" -gt 200 ] && N=200
  echo "Rate limit: $N GET ke $RP"
  GOT429=0; FIRST=0; i=1
  while [ "$i" -le "$N" ]; do
    c="$(curl -s -o /dev/null -w '%{http_code}' --max-time 10 -A "$UA" "$ORIGIN$RP")"
    if [ "$c" = "429" ]; then GOT429=$((GOT429 + 1)); [ "$FIRST" -eq 0 ] && FIRST=$i; fi
    i=$((i + 1))
  done
  if [ "$GOT429" -gt 0 ]; then ok "Rate limit aktif: 429 mulai request ke-$FIRST ($GOT429 dari $N)"
  else warn "Tidak ada 429 dalam $N request ke $RP (cek rate limit, terutama login/OTP)"; fi
fi

echo
if [ "$ISSUES" -eq 0 ]; then echo "Selesai: tidak ada temuan."; else echo "Selesai: $ISSUES poin perlu dicek."; fi
echo "Probe ini tidak menguji BOLA. Uji dengan dua akun: token B mengakses ID milik A harus 403/404."
