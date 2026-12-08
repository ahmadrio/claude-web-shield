#!/usr/bin/env bash
# web-shield · api-scan.sh
# Cari kandidat celah API (OWASP API Top 10 2023) di proyek Laravel, Node/Next.js, dan Go.
# Hasilnya KANDIDAT: setiap temuan wajib diverifikasi dengan membaca konteks kodenya.
#
#   api-scan.sh [folder-proyek]          (default: folder saat ini)
#   WEB_SHIELD_MAX_HITS=30 api-scan.sh .   batas baris per aturan (default 15)
#   WEB_SHIELD_NO_ARTISAN=1 api-scan.sh .  jangan jalankan php artisan route:list
#   WEB_SHIELD_NO_RG=1 api-scan.sh .       paksa pakai grep walau ripgrep ada

set -f
ROOT="${1:-.}"
[ -d "$ROOT" ] || { echo "Folder tidak ditemukan: $ROOT" >&2; exit 2; }
ROOT="$(cd "$ROOT" && pwd)"
MAX="${WEB_SHIELD_MAX_HITS:-15}"
EXCLUDES="node_modules vendor .git dist build .next .nuxt .svelte-kit .output .turbo .vercel out coverage storage target tests test __tests__"

HAS_RG=0
if [ -z "${WEB_SHIELD_NO_RG:-}" ] && command -v rg >/dev/null 2>&1; then HAS_RG=1; fi

N_KRITIS=0; N_TINGGI=0; N_SEDANG=0; N_RENDAH=0; TOTAL=0

# search <i|-> <regex> <glob>...
search() {
  local icase="$1" regex="$2"; shift 2
  local g x gl=""
  if [ "$HAS_RG" -eq 1 ]; then
    local args="-n --no-heading --color never"
    [ "$icase" = "i" ] && args="$args -i"
    for g in "$@"; do gl="$gl -g $g"; done
    for x in $EXCLUDES; do gl="$gl -g !$x"; done
    # shellcheck disable=SC2086
    rg $args $gl -g '!*.min.js' -g '!*.map' -e "$regex" -- "$ROOT" 2>/dev/null
  else
    local args="-rnE" pf
    [ "$icase" = "i" ] && args="-rniE"
    pf="$(pathfrag "$@")"
    for g in "$@"; do case "$g" in */*) ;; *) gl="$gl --include=$g" ;; esac; done
    for x in $EXCLUDES; do gl="$gl --exclude-dir=$x"; done
    # shellcheck disable=SC2086
    grep $args $gl --exclude='*.min.js' --exclude='*.map' -e "$regex" -- "$ROOT" 2>/dev/null | grep -E "${pf:-.}"
  fi
}

# files_with <regex> <glob>...   daftar file yang cocok
files_with() {
  local regex="$1"; shift
  local g x gl=""
  if [ "$HAS_RG" -eq 1 ]; then
    for g in "$@"; do gl="$gl -g $g"; done
    for x in $EXCLUDES; do gl="$gl -g !$x"; done
    # shellcheck disable=SC2086
    rg -l --color never $gl -e "$regex" -- "$ROOT" 2>/dev/null
  else
    local pf
    pf="$(pathfrag "$@")"
    for g in "$@"; do case "$g" in */*) ;; *) gl="$gl --include=$g" ;; esac; done
    for x in $EXCLUDES; do gl="$gl --exclude-dir=$x"; done
    # shellcheck disable=SC2086
    grep -rlE $gl -e "$regex" -- "$ROOT" 2>/dev/null | grep -E "${pf:-.}"
  fi
}

# pathfrag <glob>...: glob berfolder (**/Http/Controllers/**) -> regex path untuk mode grep
pathfrag() {
  local g out=""
  for g in "$@"; do
    case "$g" in
      */*) g="${g#\*\*/}"; g="${g%/\*\*}"; out="$out${out:+|}/$g/" ;;
    esac
  done
  printf '%s' "$out"
}

rel() { sed "s#^$ROOT/##"; }

report() { # severity, judul, hasil
  local sev="$1" title="$2" hits="$3" n
  [ -z "$hits" ] && return
  n="$(printf '%s\n' "$hits" | grep -c .)"
  TOTAL=$((TOTAL + n))
  case "$sev" in
    KRITIS) N_KRITIS=$((N_KRITIS + n)) ;;
    TINGGI) N_TINGGI=$((N_TINGGI + n)) ;;
    SEDANG) N_SEDANG=$((N_SEDANG + n)) ;;
    RENDAH) N_RENDAH=$((N_RENDAH + n)) ;;
  esac
  printf '\n[%s] %s (%s)\n' "$sev" "$title" "$n"
  printf '%s\n' "$hits" | rel | head -n "$MAX" | cut -c1-220 | sed 's/^/  /'
  [ "$n" -gt "$MAX" ] && printf '  ... dan %s lainnya\n' "$((n - MAX))"
}

rule() { # severity, judul, i|-, regex, glob...
  local sev="$1" title="$2" icase="$3" regex="$4"; shift 4
  report "$sev" "$title" "$(search "$icase" "$regex" "$@")"
}

# without <files> <regex>: dari daftar file, ambil yang TIDAK berisi regex
without() {
  local f out=""
  while IFS= read -r f; do
    [ -n "$f" ] || continue
    grep -Eq -e "$2" -- "$f" 2>/dev/null || out="$out$f
"
  done <<EOF
$1
EOF
  printf '%s' "$out" | sed '/^$/d'
}

PHP='*.php'
JS='*.js'; TS='*.ts'; MJS='*.mjs'; CJS='*.cjs'; JSX='*.jsx'; TSX='*.tsx'
GO='*.go'

echo "== web-shield api-scan: $ROOT =="
echo "Mesin: $([ "$HAS_RG" -eq 1 ] && echo ripgrep || echo grep) · batas $MAX baris per aturan"

# =====================================================================
# Laravel
# =====================================================================
if [ -f "$ROOT/artisan" ]; then
  echo
  echo "-- Laravel terdeteksi --"

  # API9 + API2/API5: inventaris route API tanpa middleware auth
  if [ -z "${WEB_SHIELD_NO_ARTISAN:-}" ] && command -v php >/dev/null 2>&1; then
    TO=""; command -v timeout >/dev/null 2>&1 && TO="timeout 90"
    # shellcheck disable=SC2086
    JSON="$(cd "$ROOT" && $TO php artisan route:list --json 2>/dev/null)"
    if [ -n "$JSON" ] && printf '%s' "$JSON" | head -c1 | grep -q '\['; then
      NOAUTH="$(printf '%s' "$JSON" | php -r '
        $routes = json_decode(stream_get_contents(STDIN), true) ?: [];
        foreach ($routes as $r) {
          $uri = $r["uri"] ?? "";
          if (strpos($uri, "api") !== 0) continue;
          $mw = implode(" ", (array)($r["middleware"] ?? []));
          if (preg_match("/(Authenticate|auth:|^auth$|\\bauth\\b|EnsureFrontendRequestsAreStateful|signed|ValidateSignature)/i", $mw)) continue;
          $throttle = preg_match("/throttle/i", $mw) ? "" : "  [tanpa throttle]";
          printf("%-8s /%s  -> %s%s\n", $r["method"] ?? "", $uri, $r["action"] ?? "", $throttle);
        }' 2>/dev/null)"
      report SEDANG "Route API tanpa middleware auth (pastikan memang sengaja publik: login, register, webhook bersignature)" "$NOAUTH"
      NOTHROTTLE="$(printf '%s' "$JSON" | php -r '
        foreach (json_decode(stream_get_contents(STDIN), true) ?: [] as $r) {
          $uri = $r["uri"] ?? ""; $mw = implode(" ", (array)($r["middleware"] ?? []));
          if (strpos($uri, "api") === 0 && preg_match("/(login|otp|register|password|reset|forgot|verify|token)/i", $uri) && !preg_match("/throttle/i", $mw))
            printf("%-8s /%s\n", $r["method"] ?? "", $uri);
        }' 2>/dev/null)"
      report TINGGI "Route login/OTP/reset tanpa throttle (rawan brute force & credential stuffing)" "$NOTHROTTLE"
    else
      echo "  (php artisan route:list gagal dijalankan; cek manual routes/api.php)"
    fi
  fi

  # API1 BOLA
  rule SEDANG "Model::find/findOrFail dengan ID mentah di controller (cek ada Policy/scope pemilik)" - \
    '[A-Z][A-Za-z0-9_]*::(find|findOrFail|findMany|firstWhere)\([[:space:]]*\$(id|request|[a-z][A-Za-z0-9_]*Id)' '**/Http/Controllers/**' '**/Livewire/**'
  rule RENDAH "Daftar data tanpa scope user (Model::all/paginate/get langsung di controller)" - \
    '[A-Z][A-Za-z0-9_]*::(all|paginate|simplePaginate|cursorPaginate)\(' '**/Http/Controllers/**'
  # API3
  rule TINGGI "Mass assignment dari \$request->all()/input()" - \
    '(create|update|fill|forceFill|insert|updateOrCreate|firstOrCreate)\([[:space:]]*\$request->(all|input)\(\)' "$PHP"
  rule SEDANG "\$guarded = [] (semua kolom bisa diisi massal)" - '\$guarded[[:space:]]*=[[:space:]]*\[[[:space:]]*\]' "$PHP"
  rule RENDAH "Model dikembalikan langsung sebagai JSON (pastikan lewat API Resource, bukan model utuh)" - \
    '(response\(\)->json\([[:space:]]*\$[a-zA-Z_]+[[:space:]]*\)|return[[:space:]]+[A-Z][A-Za-z0-9_]*::(all|find|findOrFail|where)\()' '**/Http/Controllers/**'
  # API4
  rule SEDANG "Ukuran halaman dari request tanpa batas maksimum" - \
    '->(paginate|simplePaginate|cursorPaginate|take|limit)\([[:space:]]*\$request' "$PHP"
  # FormRequest authorize() return true
  AUTH_TRUE=""
  while IFS= read -r f; do
    [ -n "$f" ] || continue
    if grep -A3 -E 'function[[:space:]]+authorize\(' "$f" | grep -qE 'return[[:space:]]+true;'; then
      AUTH_TRUE="$AUTH_TRUE$f: authorize() return true
"
    fi
  done <<EOF
$(files_with 'function[[:space:]]+authorize\(' '**/Requests/**')
EOF
  report RENDAH "FormRequest authorize() selalu true (pastikan izin dicek di Policy/controller)" "$(printf '%s' "$AUTH_TRUE" | sed '/^$/d')"
  # API2
  if [ -f "$ROOT/config/sanctum.php" ]; then
    report SEDANG "Token Sanctum tidak pernah kedaluwarsa (config/sanctum.php)" \
      "$(grep -nE "'expiration'[[:space:]]*=>[[:space:]]*(null|env\('SANCTUM_EXPIRATION'\))" "$ROOT/config/sanctum.php" | sed "s#^#$ROOT/config/sanctum.php:#")"
  fi
  # API8
  if [ -f "$ROOT/config/cors.php" ]; then
    CORS_ALL="$(grep -nE "'allowed_origins'[[:space:]]*=>[[:space:]]*\[[[:space:]]*'\*'" "$ROOT/config/cors.php")"
    if [ -n "$CORS_ALL" ] && grep -qE "'supports_credentials'[[:space:]]*=>[[:space:]]*true" "$ROOT/config/cors.php"; then
      report TINGGI "CORS allowed_origins '*' + supports_credentials true" "$(printf '%s' "$CORS_ALL" | sed "s#^#$ROOT/config/cors.php:#")"
    else
      report RENDAH "CORS allowed_origins '*' (aman hanya untuk API publik tanpa cookie)" "$(printf '%s' "$CORS_ALL" | sed "s#^#$ROOT/config/cors.php:#")"
    fi
  fi
  if [ -f "$ROOT/composer.json" ]; then
    report RENDAH "Package dokumentasi API terpasang (pastikan route-nya tidak publik di production)" \
      "$(grep -noE '"(knuckleswtf/scribe|darkaonline/l5-swagger|dedoc/scramble|vyuldashev/laravel-openapi)"' "$ROOT/composer.json" | sed "s#^#$ROOT/composer.json:#")"
  fi
  if [ -f "$ROOT/routes/api.php" ] && ! grep -q 'throttle' "$ROOT/routes/api.php" && ! grep -rqE "throttleApi|throttle:api" "$ROOT/bootstrap/app.php" "$ROOT/app/Http/Kernel.php" 2>/dev/null; then
    report SEDANG "Tidak ada throttle di routes/api.php maupun middleware grup api" "$ROOT/routes/api.php: tidak ditemukan 'throttle'"
  fi
fi

# =====================================================================
# Node / Next.js
# =====================================================================
if [ -f "$ROOT/package.json" ]; then
  echo
  echo "-- Node/JS terdeteksi --"
  # API3 mass assignment
  rule TINGGI "Body request langsung ke ORM (mass assignment: role/userId/price bisa diisi client)" - \
    '(create|update|updateMany|upsert|insert|insertOne|updateOne|findOneAndUpdate|findByIdAndUpdate|save)\([^)]*(data:[[:space:]]*)?req\.body[[:space:]]*[,})]' \
    "$JS" "$TS" "$MJS" "$CJS"
  rule SEDANG "Spread ...req.body ke object (pastikan sudah lewat skema whitelist)" - '\.\.\.(req|request|ctx\.request)\.body' "$JS" "$TS" "$MJS" "$CJS"
  # API1 BOLA
  rule SEDANG "Ambil resource hanya dari ID request (cek scope pemilik: where { id, userId })" - \
    '(findById|findByPk|findUnique|findOneBy|findOne)\([^)]*(req\.params|req\.query|params\.id|params\.[a-zA-Z]+Id)' "$JS" "$TS" "$MJS" "$CJS"
  # API2 JWT
  rule TINGGI "JWT di-decode tanpa verifikasi / alg none / ignoreExpiration" - \
    '(jwt\.decode\(|jwtDecode\(|ignoreExpiration[[:space:]]*:[[:space:]]*true|algorithms[[:space:]]*:[[:space:]]*\[[^]]*["'"'"']none["'"'"'])' "$JS" "$TS" "$MJS" "$CJS"
  JWTV="$(without "$(files_with 'jwt\.verify\(' "$JS" "$TS" "$MJS" "$CJS")" 'algorithms')"
  report RENDAH "jwt.verify tanpa opsi algorithms (kunci algoritma yang diterima)" "$JWTV"
  # API4
  rule RENDAH "Limit/take dari query tanpa batas (pakai Math.min(..., 100))" - \
    '(take|limit|perPage|pageSize)[[:space:]]*[:=][[:space:]]*(Number|parseInt|\+)[[:space:]]*\(?[[:space:]]*(req\.query|searchParams\.get|query\.)' "$JS" "$TS" "$MJS" "$CJS"
  if grep -qE '"(express|fastify|koa|hono|@nestjs/core)"' "$ROOT/package.json" && \
     ! grep -qE '"(express-rate-limit|rate-limiter-flexible|@fastify/rate-limit|@nestjs/throttler|hono-rate-limiter|koa-ratelimit|@upstash/ratelimit)"' "$ROOT/package.json"; then
    report SEDANG "Server API tanpa library rate limit di package.json" "$ROOT/package.json: tidak ada express-rate-limit / @nestjs/throttler / rate-limiter-flexible / @upstash/ratelimit"
  fi
  # API8
  rule SEDANG "CORS memantulkan origin apa pun (origin: true / '*')" - 'origin[[:space:]]*:[[:space:]]*(true([^A-Za-z0-9_]|$)|["'"'"']\*["'"'"'])' "$JS" "$TS" "$MJS" "$CJS"
  rule SEDANG "GraphQL introspection/playground aktif" - '(introspection|playground)[[:space:]]*:[[:space:]]*true' "$JS" "$TS" "$MJS" "$CJS"
  rule RENDAH "Stack trace dikirim ke client" - '(res\.(status\([0-9]+\)\.)?(json|send)\([^)]*(err|error)\.stack|stack:[[:space:]]*(err|error)\.stack)' "$JS" "$TS" "$MJS" "$CJS"
  # Next.js: route handler & server action tanpa cek session
  AUTHRX='(auth\(|getServerSession|getSession|currentUser|requireUser|requireAuth|validateRequest|verifySession|getUser\(|clerk|getKindeServerSession|supabase\.auth|verify(Token|Jwt|Signature)|webhook|signature|cron)'
  RH="$(without "$(files_with 'export (async )?function (GET|POST|PUT|PATCH|DELETE)' 'route.ts' 'route.js')" "$AUTHRX")"
  report RENDAH "Next.js Route Handler tanpa cek session (pastikan memang publik)" "$RH"
  SA="$(without "$(files_with "^[[:space:]]*['\"]use server['\"]" "$TS" "$TSX" "$JS" "$JSX")" "$AUTHRX")"
  report SEDANG "File Server Action ('use server') tanpa cek session (Server Action = endpoint POST publik)" "$SA"
fi

# =====================================================================
# Go
# =====================================================================
if [ -f "$ROOT/go.mod" ]; then
  echo
  echo "-- Go terdeteksi --"
  JWTGO="$(without "$(files_with 'jwt\.(Parse|ParseWithClaims)\(' "$GO")" '(WithValidMethods|SigningMethodHMAC|SigningMethodRSA|SigningMethodECDSA|SigningMethodEd25519)')"
  report TINGGI "jwt.Parse tanpa membatasi algoritma (pakai jwt.WithValidMethods)" "$JWTGO"
  rule SEDANG "CORS Go terlalu longgar (AllowAllOrigins / origin *)" - \
    '(AllowAllOrigins:[[:space:]]*true|AllowOrigins:[[:space:]]*\[\]string\{"\*"\}|AllowedOrigins:[[:space:]]*\[\]string\{"\*"\}|Access-Control-Allow-Origin",[[:space:]]*"\*")' "$GO"
  BODY="$(without "$(files_with '(json\.NewDecoder\(r\.Body\)|ShouldBindJSON|BindJSON|c\.Bind\(|BodyParser)' "$GO")" '(MaxBytesReader|MaxMultipartMemory|BodyLimit|MaxBodySize|LimitReader)')"
  report RENDAH "Body request dibaca tanpa batas ukuran di file ini (cek apakah ada middleware global)" "$BODY"
  rule SEDANG "Query by ID tanpa kolom pemilik (cek BOLA: tambahkan AND user_id = ...)" i \
    '"select [^"]* from [a-z_]+ where id[[:space:]]*=[[:space:]]*(\$1|\?)[[:space:]]*"' "$GO"
  rule RENDAH "gin.Default()/Debug mode (pastikan gin.SetMode(gin.ReleaseMode) di production)" - 'gin\.(Default\(\)|SetMode\(gin\.DebugMode\))' "$GO"
fi

# =====================================================================
# Umum
# =====================================================================
echo
echo "-- Umum --"
SPECS="$(find "$ROOT" \( -name node_modules -o -name vendor -o -name .git \) -prune -o -type f \( -name 'openapi*.json' -o -name 'openapi*.y*ml' -o -name 'swagger*.json' -o -name 'swagger*.y*ml' -o -name 'api-docs.json' \) -print 2>/dev/null | grep -E '/(public|static|dist|www|docs)/' )"
report RENDAH "Spesifikasi OpenAPI di folder publik (peta lengkap API untuk penyerang)" "$SPECS"
VERS="$(search - '["'"'"'/]v1/' "$PHP" "$JS" "$TS" "$GO" | head -3)"
if [ -n "$VERS" ] && [ -n "$(search - '["'"'"'/]v2/' "$PHP" "$JS" "$TS" "$GO" | head -1)" ]; then
  report RENDAH "Ada API v1 dan v2 sekaligus (pastikan v1 dimatikan atau punya kontrol yang sama)" "$VERS"
fi
rule SEDANG "Route debug/test di kode" i '(Route::(get|post|any)\([[:space:]]*["'"'"']/?(api/)?(test|debug|phpinfo|dev)|\.(get|post|all)\([[:space:]]*["'"'"']/(api/)?(test|debug|dev)["'"'"'/])' "$PHP" "$JS" "$TS" "$GO"

echo
echo "Ringkasan: $TOTAL kandidat · Kritis $N_KRITIS · Tinggi $N_TINGGI · Sedang $N_SEDANG · Rendah $N_RENDAH"
echo "Hasil ini kandidat. Baca konteks setiap temuan, lalu review manual dengan references/owasp-api-top10.md."
echo "Paling penting dan tidak bisa dideteksi otomatis: uji BOLA dengan dua akun (token A mengakses ID milik B)."
