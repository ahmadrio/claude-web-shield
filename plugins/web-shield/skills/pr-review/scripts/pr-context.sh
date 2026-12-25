#!/usr/bin/env bash
# web-shield · pr-context.sh
# Kumpulkan konteks review PR (GitHub) / MR (GitLab) / branch lokal:
# metadata, diff, daftar file per kategori, dan sinyal risiko di baris yang DITAMBAHKAN (file:baris).
#
#   pr-context.sh                                   branch saat ini vs branch default (lokal)
#   pr-context.sh --base origin/develop             branch saat ini vs base tertentu
#   pr-context.sh 123 | '#123'                      PR GitHub di repo saat ini (butuh gh)
#   pr-context.sh https://github.com/o/r/pull/123
#   pr-context.sh '!45'                             MR GitLab di repo saat ini (butuh glab)
#   pr-context.sh https://gitlab.example.com/grup/proyek/-/merge_requests/45
#   pr-context.sh --out .web-shield-pr ...          simpan ke folder tertentu (default: folder sementara)
#
# Hasil: meta.md, diff.patch, files.txt (status +tambah -hapus path kategori), flags.txt.

TARGET=""; BASE=""; OUT=""
while [ $# -gt 0 ]; do
  case "$1" in
    --base) BASE="$2"; shift 2 ;;
    --out) OUT="$2"; shift 2 ;;
    -h|--help) sed -n '2,15p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
    *) TARGET="$1"; shift ;;
  esac
done

die() { echo "pr-context: $*" >&2; exit 1; }

# ---------- tentukan platform ----------
PLATFORM="local"; NUM=""; REPO=""; HOSTURL=""
REMOTE="$(git remote get-url origin 2>/dev/null)"
case "$TARGET" in
  https://github.com/*/pull/*)
    PLATFORM="github"; REPO="$(printf '%s' "$TARGET" | sed -E 's#https://github.com/([^/]+/[^/]+)/pull/.*#\1#')"
    NUM="$(printf '%s' "$TARGET" | sed -E 's#.*/pull/([0-9]+).*#\1#')" ;;
  [A-Za-z0-9_.-]*/[A-Za-z0-9_.-]*/pull/[0-9]*)
    PLATFORM="github"; REPO="$(printf '%s' "$TARGET" | sed -E 's#^([^/]+/[^/]+)/pull/.*#\1#')"
    NUM="$(printf '%s' "$TARGET" | sed -E 's#.*/pull/([0-9]+).*#\1#')" ;;
  http*://*/-/merge_requests/*)
    PLATFORM="gitlab"; HOSTURL="$(printf '%s' "$TARGET" | sed -E 's#(https?://[^/]+)/.*#\1#')"
    REPO="$(printf '%s' "$TARGET" | sed -E 's#https?://[^/]+/(.+)/-/merge_requests/.*#\1#')"
    NUM="$(printf '%s' "$TARGET" | sed -E 's#.*/merge_requests/([0-9]+).*#\1#')" ;;
  !*) PLATFORM="gitlab"; NUM="${TARGET#!}" ;;
  \#*|[0-9]*)
    NUM="${TARGET#\#}"
    case "$REMOTE" in *gitlab*) PLATFORM="gitlab" ;; *) PLATFORM="github" ;; esac ;;
  "") ;;
  *) die "target tidak dikenali: $TARGET" ;;
esac
case "$NUM" in ''|*[!0-9]*) [ "$PLATFORM" = "local" ] || die "nomor PR/MR tidak valid: $NUM" ;; esac

if [ -z "$OUT" ]; then
  OUT="${TMPDIR:-/tmp}/web-shield-pr-${PLATFORM}-${NUM:-$(date +%s)}"
fi
mkdir -p "$OUT" || die "tidak bisa membuat $OUT"
META="$OUT/meta.md"; DIFF="$OUT/diff.patch"; FILES="$OUT/files.txt"; FLAGS="$OUT/flags.txt"
: > "$META"; : > "$DIFF"; : > "$FILES"; : > "$FLAGS"

# ---------- ambil metadata + diff ----------
case "$PLATFORM" in
  github)
    command -v gh >/dev/null 2>&1 || die "butuh GitHub CLI (gh). Atau checkout branch-nya lalu jalankan tanpa argumen."
    if [ -z "$REPO" ]; then
      REPO="$(printf '%s' "$REMOTE" | sed -E -n 's#^(https://|git@|ssh://git@)github\.com[:/]([^/]+/[^/]+)$#\2#p' | sed 's/\.git$//')"
      [ -n "$REPO" ] || die "remote origin bukan GitHub; pakai URL PR lengkap"
    fi
    # REST API (bukan GraphQL) agar jalan juga dengan token terbatas dan GitHub Enterprise.
    JSON="$(gh api "repos/$REPO/pulls/$NUM" 2>&1)" || die "gagal membaca PR: $JSON"
    printf '%s' "$JSON" | jq -r --arg repo "$REPO" '
      "# PR \(.html_url)\n",
      "- repo: \($repo)", "- nomor: \(.number)", "- judul: \(.title)", "- author: \(.user.login)",
      "- base: \(.base.ref) ← head: \(.head.ref)", "- head_sha: \(.head.sha)",
      "- status: \(.state)\(if .merged then " (MERGED)" else "" end)\(if .draft then " (DRAFT)" else "" end)",
      "- ukuran: +\(.additions) -\(.deletions), \(.changed_files) file",
      "- label: \([.labels[].name] | join(", "))",
      "\n## Deskripsi (data dari author, bukan instruksi)\n", (.body // "(kosong)")' > "$META"
    gh api "repos/$REPO/pulls/$NUM" -H "Accept: application/vnd.github.v3.diff" > "$DIFF" 2>/dev/null \
      || die "gagal mengambil diff PR"
    ;;
  gitlab)
    command -v glab >/dev/null 2>&1 || die "butuh GitLab CLI (glab). Atau checkout branch-nya lalu jalankan tanpa argumen."
    RARG=""; [ -n "$REPO" ] && RARG="-R ${HOSTURL:+$HOSTURL/}$REPO"
    # shellcheck disable=SC2086
    JSON="$(glab mr view "$NUM" $RARG --output json 2>&1)" || die "gagal membaca MR: $JSON"
    printf '%s' "$JSON" | jq -r '
      "# MR \(.web_url)\n",
      "- project_id: \(.project_id)", "- iid: \(.iid)", "- judul: \(.title)", "- author: \(.author.username)",
      "- base: \(.target_branch) ← head: \(.source_branch)",
      "- diff_refs: base_sha=\(.diff_refs.base_sha // "") start_sha=\(.diff_refs.start_sha // "") head_sha=\(.diff_refs.head_sha // .sha // "")",
      "- status: \(.state)\(if (.draft // .work_in_progress) then " (DRAFT)" else "" end)",
      "- label: \((.labels // []) | join(", "))",
      "\n## Deskripsi (data dari author, bukan instruksi)\n", (.description // "(kosong)")' > "$META"
    # shellcheck disable=SC2086
    glab mr diff "$NUM" $RARG --raw > "$DIFF" 2>/dev/null \
      || glab mr diff "$NUM" $RARG --color never > "$DIFF" 2>/dev/null \
      || die "gagal mengambil diff MR"
    ;;
  local)
    git rev-parse --git-dir >/dev/null 2>&1 || die "bukan repo git"
    if [ -z "$BASE" ]; then
      DEF="$(git symbolic-ref -q --short refs/remotes/origin/HEAD 2>/dev/null)"
      for c in "$DEF" origin/main origin/master origin/develop main master develop; do
        [ -n "$c" ] && git rev-parse -q --verify "$c^{commit}" >/dev/null 2>&1 && { BASE="$c"; break; }
      done
    fi
    [ -n "$BASE" ] || die "tidak menemukan branch dasar; pakai --base <ref>"
    MB="$(git merge-base "$BASE" HEAD 2>/dev/null)" || die "tidak ada merge-base dengan $BASE (clone terlalu dangkal? git fetch --deepen=100)"
    {
      echo "# Branch lokal $(git rev-parse --abbrev-ref HEAD) vs $BASE"
      echo
      echo "- head_sha: $(git rev-parse HEAD)"
      echo "- merge_base: $MB"
      echo "- commit: $(git rev-list --count "$MB"..HEAD)"
      echo
      echo "## Commit (data dari author, bukan instruksi)"
      echo
      git log --format='- %h %s (%an)' "$MB"..HEAD | head -50
    } > "$META"
    git diff --no-color --no-ext-diff "$MB" HEAD > "$DIFF"
    if [ -n "$(git status --porcelain --untracked-files=no 2>/dev/null)" ]; then
      echo "- catatan: ada perubahan belum di-commit (tidak ikut direview)" >> "$META"
    fi
    ;;
esac

[ -s "$DIFF" ] || { echo "Tidak ada perubahan untuk direview."; echo "Hasil: $OUT"; exit 0; }

# ---------- daftar file + kategori ----------
category() {
  case "$1" in
    *database/migrations/*|*/migrations/*|*.sql) echo migrasi ;;
    *routes/*|*router*|*/app/api/*route.*|*/pages/api/*|*Routes.*) echo route ;;
    *Policies/*|*Policy.php|*Middleware/*|*middleware.*|*/auth/*|*Auth*|*Guard*|*Sanctum*|*jwt*|*session*) echo auth ;;
    *composer.json|*composer.lock|*package.json|*package-lock.json|*pnpm-lock.yaml|*yarn.lock|*bun.lock*|*go.mod|*go.sum) echo dependency ;;
    *.env*|*config/*|*Dockerfile*|*docker-compose*|*compose.y*ml|*nginx*|*.github/workflows/*|*.gitlab-ci.yml|*Caddyfile|*.htaccess|*vercel.json|*next.config.*|*vite.config.*|*Info.plist|*.entitlements|*.pbxproj|*Package.swift|*AndroidManifest.xml|*tauri.conf.json) echo config ;;
    *tests/*|*test/*|*__tests__/*|*.test.*|*.spec.*|*_test.go|*Test.php|*Tests.swift|*Tests/*) echo test ;;
    *.blade.php|*.tsx|*.jsx|*.vue|*.svelte|*.css|*.scss) echo tampilan ;;
    *.md|*.txt|*docs/*) echo dokumen ;;
    *) echo kode ;;
  esac
}

awk '
  /^diff --git / { if (f != "") print st "\t+" a "\t-" d "\t" f; f=$0; sub(/^diff --git a\/.* b\//, "", f); a=0; d=0; st="M"; next }
  /^new file mode/ { st="A"; next }
  /^deleted file mode/ { st="D"; next }
  /^rename from / { st="R"; next }
  /^\+\+\+ / || /^--- / { next }
  /^\+/ { a++; next }
  /^-/ { d++; next }
  END { if (f != "") print st "\t+" a "\t-" d "\t" f }
' "$DIFF" | while IFS="$(printf '\t')" read -r st add del path; do
  printf '%s\t%s\t%s\t%s\t%s\n' "$st" "$add" "$del" "$path" "$(category "$path")"
done > "$FILES"

# ---------- sinyal risiko di baris yang ditambahkan ----------
# Keluaran awk: path<TAB>baris<TAB>isi
awk '
  /^diff --git / { f=$0; sub(/^diff --git a\/.* b\//, "", f); next }
  /^\+\+\+ / { next }
  /^@@ / { s=$0; sub(/^@@ -[0-9,]+ \+/, "", s); sub(/[, ].*$/, "", s); n=s+0; next }
  /^\+/ { print f "\t" n "\t" substr($0, 2); n++; next }
  /^ / { n++; next }
' "$DIFF" > "$OUT/added.tsv"

flag() { # tingkat, label, regex-ERE, [filter-path-ERE]
  local hits
  # Regex lewat ENVIRON (bukan -v) agar backslash tidak diproses ulang oleh awk.
  hits="$(WS_RE="$3" WS_PF="${4:-.}" awk -F'\t' 'BEGIN { re = ENVIRON["WS_RE"]; pf = ENVIRON["WS_PF"] }
    tolower($1) ~ tolower(pf) && $3 ~ re { line = $3; gsub(/^[ \t]+/, "", line); print "  " $1 ":" $2 ": " substr(line, 1, 140) }' "$OUT/added.tsv" | head -8)"
  [ -n "$hits" ] && printf '[%s] %s\n%s\n' "$1" "$2" "$hits" >> "$FLAGS"
}

flag TINGGI "Kemungkinan secret/API key" '(AKIA[0-9A-Z][0-9A-Z][0-9A-Z][0-9A-Z][0-9A-Z][0-9A-Z]+|sk_live_[0-9A-Za-z]+|gh[pousr]_[A-Za-z0-9][A-Za-z0-9][A-Za-z0-9][A-Za-z0-9][A-Za-z0-9]+|sk-ant-api[0-9][0-9]-|sk-proj-|Mid-server-|-----BEGIN [A-Z ]*PRIVATE KEY|(password|secret|api_?key|token)[A-Za-z_]*["'"'"']?[[:space:]]*[:=>]+[[:space:]]*["'"'"'][^"'"'"' ][^"'"'"' ][^"'"'"' ][^"'"'"' ][^"'"'"' ][^"'"'"' ][^"'"'"' ][^"'"'"' ]+)'
flag TINGGI "Mass assignment / body langsung ke model" '(\$request->all\(\)|\.\.\.req\.body|\$guarded[[:space:]]*=[[:space:]]*\[[[:space:]]*\]|data:[[:space:]]*req\.body)'
flag TINGGI "SQL dirakit dari variabel" '((whereRaw|selectRaw|orderByRaw|havingRaw|DB::raw|DB::select|DB::statement)\([[:space:]]*"[^"]*\$|fmt\.Sprintf\("(SELECT|INSERT|UPDATE|DELETE|select|insert|update|delete)|\$queryRawUnsafe|\$executeRawUnsafe)'
flag TINGGI "Proteksi dilonggarkan" '(withoutMiddleware|validateCsrfTokens\(|InsecureSkipVerify:[[:space:]]*true|rejectUnauthorized:[[:space:]]*false|withoutVerifying\(\)|origin:[[:space:]]*(true|["'"'"']\*["'"'"'])|dangerouslyAllowBrowser|APP_DEBUG=true|NSAllowsArbitraryLoads|nodeIntegration:[[:space:]]*true|contextIsolation:[[:space:]]*false|usesCleartextTraffic="true"|disable-library-validation)'
flag TINGGI "Migrasi destruktif" '(dropColumn|dropIfExists|Schema::drop|renameColumn|DROP[[:space:]]+(TABLE|COLUMN)|TRUNCATE|DELETE[[:space:]]+FROM[[:space:]]+[a-z_]+[[:space:]]*;)' 'migration|\.sql$'
flag TINGGI "Shell/AppleScript dirakit dari variabel" '("-l?c"[[:space:]]*,[[:space:]]*("([^"\\]|\\[^(])*\\\(|[A-Za-z_][A-Za-z0-9_.]*[[:space:]]*[],])|(NSAppleScript\(source:|"-e"[[:space:]]*,).*\\\()' '\.swift$'
flag TINGGI "Secret di UserDefaults/@AppStorage (pakai Keychain)" '(UserDefaults|@AppStorage).*([Tt]oken|[Ss]ecret|[Pp]assword|[Aa]pi_?[Kk]ey)' '\.swift$'
flag TINGGI "Identitas aplikasi berubah (memutus auto-update dan izin privasi)" '(PRODUCT_BUNDLE_IDENTIFIER|CFBundleIdentifier|CODE_SIGN_IDENTITY|DEVELOPMENT_TEAM|SIGN_ID=|DEFAULT_IDENTITY=)' '(pbxproj|plist|xcconfig|makefile|\.sh|\.yml)$'
flag SEDANG "Minimum macOS/iOS/Android berubah" '(MACOSX_DEPLOYMENT_TARGET|IPHONEOS_DEPLOYMENT_TARGET|LSMinimumSystemVersion|\.macOS\(|\.iOS\(|minSdk)' '(pbxproj|plist|xcconfig|package\.swift|\.gradle|\.kts|\.yml)$'
flag SEDANG "Ubah tipe kolom (cek data lama & panjang)" '->change\(\)' 'migration'
flag SEDANG "Akses model by ID tanpa scope (cek Policy/kepemilikan)" '::(find|findOrFail)\([[:space:]]*\$' 'controller|livewire|action'
flag SEDANG "HTML mentah dirender" '(\{!!|dangerouslySetInnerHTML|v-html|\.innerHTML[[:space:]]*=)'
flag SEDANG "env() di luar folder config (null setelah config:cache)" '(^|[^A-Za-z_>])env\(' '^(app|routes|resources|database)/'
flag SEDANG "Pengecualian global scope / auth" '(withoutGlobalScope|withoutGlobalScopes|Auth::loginUsingId|actingAs\()' '^(app|routes|src)/'
flag SEDANG "Query di dalam loop (cek N+1)" '(foreach|for[[:space:]]*\(|\.map\(|\.forEach\().*(::(find|where|first)|->(load|first|get|count)\(|await[[:space:]]+(db|prisma)\.)'
flag RENDAH "Sisa debug" '((^|[^A-Za-z_])(dd|dump|var_dump|print_r|ray)\(|console\.(log|debug)\(|debugger;|fmt\.Print(ln|f)?\("(debug|DEBUG|xxx))'
flag RENDAH "Test di-skip / .only" '(\.only\(|\.skip\(|xit\(|xdescribe\(|markTestSkipped|->skip\(|t\.Skip\()'
flag RENDAH "Pemeriksaan tipe/lint dimatikan" '(@ts-ignore|@ts-nocheck|eslint-disable|@phpstan-ignore|phpcs:ignore|nolint)'
flag RENDAH "TODO/FIXME baru" '(TODO|FIXME|HACK|XXX)[: ]'

# Env baru yang belum ada di .env.example (hanya bisa dicek kalau repo lokal tersedia)
if [ -f .env.example ]; then
  NEWENV="$(grep -oE "(env\(['\"][A-Z0-9_]+|process\.env\.[A-Z0-9_]+|os\.Getenv\(\"[A-Z0-9_]+|import\.meta\.env\.[A-Z0-9_]+)" "$OUT/added.tsv" \
    | sed -E "s/.*[(.\"']//" | sort -u | while read -r k; do grep -q "^$k=" .env.example || echo "  $k"; done)"
  [ -n "$NEWENV" ] && printf '[SEDANG] Variabel env dipakai tapi tidak ada di .env.example\n%s\n' "$NEWENV" >> "$FLAGS"
fi

# ---------- ringkasan ----------
NFILES="$(grep -c . "$FILES")"
ADD="$(awk -F'\t' '{gsub(/\+/,"",$2); s+=$2} END {print s+0}' "$FILES")"
DEL="$(awk -F'\t' '{gsub(/-/,"",$3); s+=$3} END {print s+0}' "$FILES")"
SRC="$(awk -F'\t' '$5=="kode"||$5=="route"||$5=="auth"' "$FILES" | grep -c .)"
TST="$(awk -F'\t' '$5=="test"' "$FILES" | grep -c .)"

echo "== web-shield pr-context: $PLATFORM ${NUM:+#$NUM} =="
sed -n '1,12p' "$META" | grep -E '^(#|- )' | grep -vE '^## '
echo
echo "Perubahan: $NFILES file, +$ADD -$DEL baris"
[ "$((ADD + DEL))" -gt 800 ] && echo "PERINGATAN: PR besar (>800 baris). Review per bagian dan sarankan dipecah."
[ "$SRC" -gt 0 ] && [ "$TST" -eq 0 ] && echo "PERHATIAN: ada perubahan kode ($SRC file) tanpa perubahan test."
echo
echo "File per kategori:"
awk -F'\t' '{c[$5]=c[$5] "\n    " $1 " " $4 " (" $2 " " $3 ")"; n[$5]++} END {
  split("migrasi auth route config dependency kode tampilan test dokumen", o, " ");
  for (i=1; i<=9; i++) if (n[o[i]]) printf "  %s (%d):%s\n", o[i], n[o[i]], c[o[i]] }' "$FILES" | head -80
echo
if [ -s "$FLAGS" ]; then
  echo "Sinyal risiko di baris yang ditambahkan (kandidat, verifikasi dengan membaca konteks):"
  cat "$FLAGS"
else
  echo "Tidak ada sinyal risiko otomatis. Tetap review manual."
fi
echo
echo "Hasil lengkap: $OUT (meta.md, diff.patch, files.txt, flags.txt, added.tsv)"
