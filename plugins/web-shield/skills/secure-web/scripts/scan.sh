#!/usr/bin/env bash
# web-shield · scan.sh
# Cari pola kode rawan di proyek web (Laravel/PHP, JS/TS, React, Next.js, Node, Go, Docker, Nginx).
# Hasilnya KANDIDAT: setiap temuan wajib diverifikasi dengan membaca konteks kodenya.
#
#   scan.sh [folder-proyek]          (default: folder saat ini)
#   WEB_SHIELD_MAX_HITS=30 scan.sh .   ubah batas baris per aturan (default 15)
#   WEB_SHIELD_NO_RG=1 scan.sh .       paksa pakai grep walau ripgrep ada

set -f   # matikan globbing shell; pola glob diteruskan apa adanya ke rg/grep
ROOT="${1:-.}"
[ -d "$ROOT" ] || { echo "Folder tidak ditemukan: $ROOT" >&2; exit 2; }
MAX="${WEB_SHIELD_MAX_HITS:-15}"
EXCLUDES="node_modules vendor .git dist build .next .nuxt .svelte-kit .output .turbo .vercel out coverage storage target"

HAS_RG=0
if [ -z "${WEB_SHIELD_NO_RG:-}" ] && command -v rg >/dev/null 2>&1; then HAS_RG=1; fi

N_KRITIS=0; N_TINGGI=0; N_SEDANG=0; N_RENDAH=0
TOTAL=0

# search <i|-> <regex> <glob>...   (glob kosong = semua file)
search() {
  local icase="$1" regex="$2"; shift 2
  if [ "$HAS_RG" -eq 1 ]; then
    local args="-n --no-heading --color never"
    [ "$icase" = "i" ] && args="$args -i"
    local g x
    local gl=""
    for g in "$@"; do gl="$gl -g $g"; done
    for x in $EXCLUDES; do gl="$gl -g !$x"; done
    # shellcheck disable=SC2086
    rg $args $gl -g '!*.min.js' -g '!*.map' -g '!*.lock' -g '!package-lock.json' -g '!pnpm-lock.yaml' -e "$regex" -- "$ROOT" 2>/dev/null
  else
    local args="-rnE"
    [ "$icase" = "i" ] && args="-rniE"
    local g x
    local gl=""
    for g in "$@"; do gl="$gl --include=$g"; done
    for x in $EXCLUDES; do gl="$gl --exclude-dir=$x"; done
    # shellcheck disable=SC2086
    grep $args $gl --exclude='*.min.js' --exclude='*.map' --exclude='*.lock' --exclude=package-lock.json --exclude=pnpm-lock.yaml --exclude='.env*' -e "$regex" -- "$ROOT" 2>/dev/null
  fi
}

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
  printf '%s\n' "$hits" | head -n "$MAX" | cut -c1-220 | sed 's/^/  /'
  [ "$n" -gt "$MAX" ] && printf '  ... dan %s lainnya\n' "$((n - MAX))"
}

rule() { # severity, judul, i|-, regex, glob...
  local sev="$1" title="$2" icase="$3" regex="$4"; shift 4
  report "$sev" "$title" "$(search "$icase" "$regex" "$@")"
}

PHP='*.php'
JS='*.js'; JSX='*.jsx'; TS='*.ts'; TSX='*.tsx'; MJS='*.mjs'; CJS='*.cjs'; VUE='*.vue'; SVELTE='*.svelte'
B='(^|[^A-Za-z0-9_$.>:])'   # pengganti \b yang portabel (macOS grep); abaikan ->exec / ::exec

echo "== web-shield scan: $ROOT =="
echo "Mesin: $([ "$HAS_RG" -eq 1 ] && echo ripgrep || echo grep) · batas $MAX baris per aturan"

# ---------- Secret ----------
rule KRITIS "Private key di dalam proyek" - '-----BEGIN [A-Z ]*PRIVATE KEY-----'
rule KRITIS "Token/kunci ter-hardcode (AWS, GitHub, Stripe live, Slack, Google, Midtrans, Anthropic, OpenAI)" - \
  '(AKIA[0-9A-Z]{16}|gh[pousr]_[A-Za-z0-9]{36,}|sk_live_[0-9A-Za-z]{16,}|xox[baprs]-[A-Za-z0-9-]{10,}|AIza[0-9A-Za-z_-]{35}|(SB-)?Mid-server-[A-Za-z0-9_-]{10,}|sk-ant-api[0-9]{2}-[A-Za-z0-9_-]{20,}|sk-proj-[A-Za-z0-9_-]{20,})'
rule SEDANG "Kemungkinan secret ter-hardcode (password/secret/token/api_key berisi string)" i \
  '(api[_-]?key|secret|passwd|password|access[_-]?token|auth[_-]?token)["'"'"']?[[:space:]]*[:=]>?[[:space:]]*["'"'"'][^"'"'"'[:space:]$]{12,}["'"'"']' \
  "$PHP" "$JS" "$JSX" "$TS" "$TSX" "$MJS" "$CJS" '*.go' '*.py' '*.yml' '*.yaml' '*.json'
rule KRITIS "Secret di variabel publik frontend (ikut ke browser)" - \
  '(NEXT_PUBLIC|VITE|REACT_APP|EXPO_PUBLIC)_[A-Z0-9_]*(SECRET|PRIVATE|SERVER_KEY|SERVICE_ROLE|PASSWORD|OPENAI|ANTHROPIC|GEMINI|GROQ|DEEPSEEK)'
rule KRITIS "API key LLM dipakai langsung dari browser (dangerouslyAllowBrowser)" - 'dangerouslyAllowBrowser[[:space:]]*:[[:space:]]*true' \
  "$JS" "$JSX" "$TS" "$TSX" "$MJS" "$VUE" "$SVELTE"

# .env yang ikut di-commit / mode debug
if git -C "$ROOT" rev-parse --is-inside-work-tree >/dev/null 2>&1; then
  report KRITIS "File .env ikut ter-commit ke git" "$(git -C "$ROOT" ls-files 2>/dev/null | grep -E '(^|/)\.env(\.(local|production|prod|staging))?$')"
fi
ENVS="$(find "$ROOT" -maxdepth 3 \( -name node_modules -o -name vendor -o -name .git \) -prune -o -type f -name '.env*' -print 2>/dev/null)"
if [ -n "$ENVS" ]; then
  # shellcheck disable=SC2086
  report KRITIS "Secret di variabel publik frontend (file .env)" "$(grep -Hn -E '^(NEXT_PUBLIC|VITE|REACT_APP|EXPO_PUBLIC)_[A-Z0-9_]*(SECRET|PRIVATE|SERVER_KEY|SERVICE_ROLE|PASSWORD|OPENAI|ANTHROPIC|GEMINI|GROQ|DEEPSEEK)' $ENVS 2>/dev/null)"
  # shellcheck disable=SC2086
  report RENDAH "APP_DEBUG=true di file .env (wajib false di production)" "$(grep -Hn -E '^APP_DEBUG=(true|1)' $ENVS 2>/dev/null | grep -v '\.example:')"
fi

# ---------- Laravel / PHP ----------
rule TINGGI "Raw SQL dengan variabel di string/konkatenasi (SQL injection)" - \
  '(DB::raw|whereRaw|orWhereRaw|selectRaw|orderByRaw|havingRaw|groupByRaw|DB::select|DB::statement|DB::unprepared)\(([[:space:]]*"[^"]*\$|[^)]*["'"'"'][[:space:]]*\.[[:space:]]*\$)' "$PHP"
rule KRITIS "Query PHP native dengan input mentah" - \
  '(mysqli_query|mysql_query|->query|->exec)[[:space:]]*\([^)]*\$_(GET|POST|REQUEST|COOKIE)' "$PHP"
rule TINGGI "Mass assignment dari \$request->all()" - \
  '(create|update|fill|forceFill|insert|updateOrCreate|firstOrCreate)\([[:space:]]*\$request->all\(\)' "$PHP"
rule SEDANG "\$guarded = [] (semua kolom bisa diisi massal)" - '\$guarded[[:space:]]*=[[:space:]]*\[[[:space:]]*\]' "$PHP"
rule SEDANG "Blade {!! !!} (HTML tanpa escape, rawan XSS bila berisi data user)" - '\{!!' '*.blade.php'
rule TINGGI "Fungsi eksekusi kode/perintah di PHP" - "${B}(eval|assert|shell_exec|system|passthru|proc_open|popen|pcntl_exec|exec)[[:space:]]*\(" "$PHP"
rule TINGGI "unserialize() pada input user" - 'unserialize[[:space:]]*\([[:space:]]*(\$_(GET|POST|REQUEST|COOKIE)|\$request)' "$PHP"
rule RENDAH "Superglobal mentah (\$_GET/\$_POST): pastikan divalidasi" - '\$_(GET|POST|REQUEST)\[' "$PHP"
rule RENDAH "Pengecualian CSRF: pastikan hanya webhook bersignature" - '(validateCsrfTokens\([[:space:]]*except|withoutMiddleware\([^)]*Csrf)' "$PHP"

# ---------- JavaScript / TypeScript ----------
rule SEDANG "HTML mentah di React/Vue/Svelte/DOM (rawan XSS)" - \
  '(dangerouslySetInnerHTML|v-html|\{@html|\.innerHTML[[:space:]]*=|\.outerHTML[[:space:]]*=|insertAdjacentHTML\(|document\.write\()' \
  "$JS" "$JSX" "$TS" "$TSX" "$MJS" "$CJS" "$VUE" "$SVELTE"
rule TINGGI "eval / new Function" - "(${B}eval[[:space:]]*\(|new Function[[:space:]]*\()" "$JS" "$JSX" "$TS" "$TSX" "$MJS" "$CJS"
rule TINGGI "Raw query tidak aman (Prisma unsafe / template literal SQL)" - \
  '(\$queryRawUnsafe|\$executeRawUnsafe|Prisma\.raw\(|(query|execute)[[:space:]]*\([[:space:]]*`[^`]*(SELECT|INSERT|UPDATE|DELETE|select|insert|update|delete)[^`]*\$\{)' \
  "$JS" "$JSX" "$TS" "$TSX" "$MJS" "$CJS"
rule TINGGI "Perintah shell dengan template literal (command injection)" - '(exec|execSync|spawn)[[:space:]]*\([[:space:]]*`[^`]*\$\{' "$JS" "$TS" "$MJS" "$CJS"
rule TINGGI "Verifikasi TLS dimatikan" - '(rejectUnauthorized[[:space:]]*:[[:space:]]*false|NODE_TLS_REJECT_UNAUTHORIZED[[:space:]]*=[[:space:]]*["'"'"']?0)'
rule SEDANG "CORS wildcard (*)" - '(origin[[:space:]]*:[[:space:]]*["'"'"']\*["'"'"']|Access-Control-Allow-Origin["'"'"']?[[:space:]]*[,:][[:space:]]*["'"'"']\*)'
rule RENDAH "Token disimpan di localStorage (bisa dicuri lewat XSS)" i 'localStorage\.setItem\([[:space:]]*["'"'"'`][^"'"'"'`]*(token|jwt|auth)' \
  "$JS" "$JSX" "$TS" "$TSX" "$VUE" "$SVELTE"
rule RENDAH "Source map production menyala" - '(productionBrowserSourceMaps[[:space:]]*:[[:space:]]*true|sourcemap[[:space:]]*:[[:space:]]*true)' \
  'next.config.*' 'vite.config.*' 'nuxt.config.*' 'astro.config.*'
rule RENDAH "next/image remotePatterns terlalu longgar" - 'hostname[[:space:]]*:[[:space:]]*["'"'"']\*\*["'"'"']' 'next.config.*'

# ---------- Go ----------
rule TINGGI "SQL dirakit dengan fmt.Sprintf / konkatenasi" i \
  '(fmt\.Sprintf\([[:space:]]*"(select|insert|update|delete)[^"]*%|"(select|insert|update|delete) [^"]*"[[:space:]]*\+)' '*.go'
rule TINGGI "InsecureSkipVerify: true" - 'InsecureSkipVerify:[[:space:]]*true' '*.go'
rule TINGGI "exec.Command lewat shell (sh -c)" - 'exec\.Command(Context)?\([^)]*"(sh|bash)"[[:space:]]*,[[:space:]]*"-c"' '*.go'
rule RENDAH "text/template (pakai html/template untuk HTML)" - '"text/template"' '*.go'
rule RENDAH "http.ListenAndServe tanpa timeout (pakai http.Server + ReadHeaderTimeout)" - 'http\.ListenAndServe(TLS)?\(' '*.go'

# ---------- Infra ----------
rule TINGGI "Port database/cache di-publish ke semua interface (Docker melewati UFW)" - \
  '^[[:space:]]*-[[:space:]]*["'"'"']?(0\.0\.0\.0:)?[0-9]+:(5432|3306|6379|27017|9200|11211)["'"'"']?[[:space:]]*(#.*)?$' \
  'docker-compose*.yml' 'docker-compose*.yaml' 'compose*.yml' 'compose*.yaml'
rule SEDANG "Nginx autoindex on (directory listing)" - 'autoindex[[:space:]]+on' '*.conf' 'nginx*'
DOCKERFILES="$(find "$ROOT" -maxdepth 4 \( -name node_modules -o -name vendor -o -name .git \) -prune -o -type f -name 'Dockerfile*' -print 2>/dev/null)"
NOUSER=""
for f in $DOCKERFILES; do grep -qE '^[[:space:]]*USER[[:space:]]+' "$f" || NOUSER="$NOUSER$f: tidak ada instruksi USER
"; done
report RENDAH "Container berjalan sebagai root" "$(printf '%s' "$NOUSER" | sed '/^$/d')"

echo
echo "Ringkasan: $TOTAL kandidat · Kritis $N_KRITIS · Tinggi $N_TINGGI · Sedang $N_SEDANG · Rendah $N_RENDAH"
echo "Hasil scan ini kandidat. Baca konteks setiap temuan sebelum menyebutnya celah."
echo "Lanjutkan dengan audit dependency (composer audit / npm audit --omit=dev / govulncheck ./...)."
