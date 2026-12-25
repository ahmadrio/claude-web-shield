#!/usr/bin/env bash
# dev-cleanup · matikan-uji.sh
# Matikan aplikasi, web server, dan service uji milik proyek ini yang dinyalakan selama sesi Claude.
# Yang sudah berjalan sebelum sesi, dijalankan user di terminal lain, atau berada di luar folder
# proyek (misalnya aplikasi terpasang di /Applications) tidak disentuh.
#
#   matikan-uji.sh daftar             tampilkan proses uji yang masih berjalan (tidak mematikan apa pun)
#   matikan-uji.sh stop               matikan semuanya, lalu periksa ulang
#   matikan-uji.sh stop --pid 12,34   matikan PID tertentu saja (harus milik proyek ini)
#   matikan-uji.sh biarkan            user minta tetap menyala: jangan dimatikan sampai sesi berikutnya
#   matikan-uji.sh catat              catat proses yang sudah ada sebagai "bukan milik sesi ini"
#
# Opsi: --root FOLDER (default: root git / folder saat ini)   --sesi ID (default: sesi Claude saat ini)
# Dipanggil hook plugin: hook-mulai (SessionStart), hook-stop (Stop), hook-akhir (SessionEnd).
# Exit: 0 bersih/berhasil, 1 masih ada yang berjalan, 2 salah pakai.
# Jalan di macOS (bash 3.2) dan Linux. Di Windows tidak melakukan apa-apa.

export LC_ALL=C
umask 077
STATE="${DEV_CLEANUP_STATE:-${CLAUDE_CONFIG_DIR:-$HOME/.claude}/dev-cleanup}"
TAB="$(printf '\t')"

CMD="${1:-daftar}"; [ $# -gt 0 ] && shift
ROOT=""; SESI="${CLAUDE_CODE_SESSION_ID:-}"; PIDS=""; DIAM=""
while [ $# -gt 0 ]; do
  case "$1" in
    --root) ROOT="${2:-}"; shift 2 || exit 2 ;;
    --sesi) SESI="${2:-}"; shift 2 || exit 2 ;;
    --pid) PIDS="${2:-}"; shift 2 || exit 2 ;;
    --diam) DIAM=1; shift ;;
    -h|--help) CMD=bantuan; shift ;;
    *) echo "Opsi tidak dikenal: $1" >&2; exit 2 ;;
  esac
done

case "$CMD" in
  bantuan|-h|--help) sed -n '2,18p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
  daftar|stop|biarkan|catat|hook-mulai|hook-stop|hook-akhir) ;;
  *) echo "Perintah tidak dikenal: $CMD (lihat --help)" >&2; exit 2 ;;
esac

# ---------- input hook ----------
HOOK_JSON=""
case "$CMD" in
  hook-*)
    [ -t 0 ] || HOOK_JSON="$(cat)"
    # Teks di dalam nilai JSON selalu ditulis \"...\", jadi pola ini hanya cocok dengan kunci asli.
    SESI="$(printf '%s' "$HOOK_JSON" | tr '\n' ' ' | sed -n 's/.*"session_id"[[:space:]]*:[[:space:]]*"\([A-Za-z0-9_-]*\)".*/\1/p')"
    ROOT="${CLAUDE_PROJECT_DIR:-$PWD}"
    ;;
esac
hook_punya() { printf '%s' "$HOOK_JSON" | tr '\n' ' ' | grep -Eq "$1"; }

# Bukan macOS/Linux, atau alatnya tidak ada: diam saja, jangan mengganggu sesi.
case "$(uname -s 2>/dev/null)" in Darwin|Linux) ;; *) exit 0 ;; esac
command -v ps >/dev/null 2>&1 || exit 0

# ---------- folder proyek ----------
if [ -z "$ROOT" ]; then ROOT="$(git rev-parse --show-toplevel 2>/dev/null || pwd)"; fi
ROOT="$(cd "$ROOT" 2>/dev/null && pwd -P)" || { [ -n "$HOOK_JSON" ] && exit 0; echo "Folder tidak ditemukan." >&2; exit 2; }
RUMAH="$(cd "$HOME" 2>/dev/null && pwd -P)"
# Folder terlalu luas (/, home, atau induknya) berisi banyak proses yang bukan milik satu proyek.
case "$RUMAH/" in
  "$ROOT"/*|"${ROOT%/}"/*)
    case "$CMD" in hook-*) exit 0 ;; esac
    echo "Folder $ROOT terlalu luas untuk dianggap satu proyek. Jalankan dari folder proyeknya atau pakai --root." >&2
    exit 2 ;;
esac

SESI="$(printf '%s' "$SESI" | tr -cd 'A-Za-z0-9_-')"
if [ -z "$SESI" ] || [ ! -f "$STATE/$SESI/root" ]; then
  # Dipanggil tanpa ID sesi yang dikenal: pakai catatan terbaru untuk folder ini.
  case "$CMD" in
    daftar|stop|biarkan)
      SESI=""
      for d in "$STATE"/*/; do
        [ "$(cat "${d}root" 2>/dev/null)" = "$ROOT" ] || continue
        if [ -z "$SESI" ] || [ "${d}root" -nt "$STATE/$SESI/root" ]; then SESI="$(basename "$d")"; fi
      done ;;
  esac
fi
[ -n "$SESI" ] || SESI="tanpa-sesi"
DIR="$STATE/$SESI"

TMP="$(mktemp -d "${TMPDIR:-/tmp}/dev-cleanup.XXXXXX")" || exit 0
trap 'rm -rf "${TMP:?}"' EXIT

# Alat pihak lain (docker) bisa menggantung kalau daemon-nya bermasalah.
batas() { local s="$1"; shift; if command -v perl >/dev/null 2>&1; then perl -e 'alarm shift; exec @ARGV or exit 127' "$s" "$@"; else "$@"; fi; }

# ---------- potret proses ----------
# procs.tsv: pid, ppid, tty, waktu mulai, perintah
potret() {
  ps -U "$(id -u)" -ww -o pid= -o ppid= -o tty= -o lstart= -o command= 2>/dev/null \
    | awk '{ p=$1; pp=$2; t=$3; s=$4"_"$5"_"$6"_"$7"_"$8; $1=$2=$3=$4=$5=$6=$7=$8=""; sub(/^ +/, ""); gsub(/\t/, " "); print p "\t" pp "\t" t "\t" s "\t" $0 }' > "$TMP/procs.tsv"
  # Port yang sedang dibuka: pid, daftar port
  : > "$TMP/ports.tsv"
  if command -v lsof >/dev/null 2>&1; then
    lsof -nP -a -u "$(id -u)" -iTCP -sTCP:LISTEN -Fpn 2>/dev/null \
      | awk '/^p/ { p=substr($0,2) } /^n/ { n=$0; sub(/.*:/, "", n); if (!((p,n) in x)) { x[p,n]=1; a[p]=a[p] (a[p]==""?"":",") n } } END { for (p in a) print p "\t" a[p] }' > "$TMP/ports.tsv"
  fi
}

# cwd.tsv: pid, folder kerja (untuk daftar pid di stdin)
folder_kerja() {
  local daftar
  daftar="$(tr '\n' ',' | sed 's/,$//')"
  : > "$TMP/cwd.tsv"
  [ -n "$daftar" ] || return 0
  if [ -d /proc/self ]; then
    printf '%s\n' "$daftar" | tr ',' '\n' | while read -r p; do
      d="$(readlink "/proc/$p/cwd" 2>/dev/null)" && printf '%s\t%s\n' "$p" "$d"
    done > "$TMP/cwd.tsv"
  elif command -v lsof >/dev/null 2>&1; then
    lsof -a -d cwd -p "$daftar" -Fpn 2>/dev/null \
      | awk '/^p/ { p=substr($0,2) } /^n/ { print p "\t" substr($0,2) }' > "$TMP/cwd.tsv"
  fi
}

# Leluhur skrip ini (shell, Claude Code, terminal) tidak pernah dimatikan.
leluhur() {
  awk -F'\t' -v me="$$" '{ pp[$1]=$2 } END { p=me; while (p != "" && p > 1 && !(p in seen)) { seen[p]=1; print p; p=pp[p] } }' "$TMP/procs.tsv"
}
# Terminal tempat Claude Code berjalan (kosong kalau dari aplikasi desktop).
tty_claude() {
  leluhur > "$TMP/leluhur"
  awk -F'\t' 'NR==FNR { a[$1]=1; next } ($1 in a) && $3 !~ /^(\?+|-)$/ { print $3; exit }' "$TMP/leluhur" "$TMP/procs.tsv"
}

# Server, watcher, dan runner yang lazim dipakai saat menguji.
POLA_DEV='(^|[ /])(vite|next|nuxt|nuxi|astro|remix|webpack|webpack-dev-server|rspack|rsbuild|parcel|react-scripts|ng|nodemon|ts-node|ts-node-dev|tsx|storybook|json-server|http-server|live-server|browser-sync|serve|wrangler|expo|metro|react-native|electron|vitest|jest|turbo|mockoon-cli|prisma)( |$)'
POLA_DEV="$POLA_DEV"'|(npm|pnpm|yarn|bun|deno)([^ ]*)( run| task)? (dev|start|serve|watch|preview|storybook|tauri)'
POLA_DEV="$POLA_DEV"'|artisan (serve|queue:|horizon|schedule:work|reverb|octane|pail)|php[0-9.]* -S |(^|[ /])(rr|frankenphp|swoole)( |$)'
POLA_DEV="$POLA_DEV"'|(^|[ /])go run |/go-build|(^|[ /])(air|reflex|wgo)( |$)|cargo (run|watch|tauri)|tauri dev|swift run|dotnet (run|watch)|spring-boot:run|bootRun|java .*-jar'
POLA_DEV="$POLA_DEV"'|(^|[ /])(uvicorn|gunicorn|hypercorn|flask|streamlit)( |$)|manage\.py runserver|-m http\.server|rails s|(^|[ /])puma|flutter run'
POLA_DEV="$POLA_DEV"'|(^|[ /])(ngrok|cloudflared|localtunnel|lt)( |$)'
# Skrip shell yang dijalankan dari proyek, misalnya "bash dev.sh".
POLA_DEV="$POLA_DEV"'|^([^ ]*/)?(ba|z|da)?sh [^-]'
# Bagian dari Claude, editor, atau pengelola service lain: jangan disentuh walau folder kerjanya proyek ini.
POLA_LEWATI='(^|[/ @_-])mcp([/ @_.-]|$)|language-?server|tsserver|gopls|sourcekit-lsp|intelephense|phpactor|rust-analyzer|eslint_d|prettierd|copilot'
POLA_LEWATI="$POLA_LEWATI"'|(Code|Cursor|Windsurf|Claude) Helper|/\.(vscode|cursor|windsurf)|(^|/)(claude|codex|opencode)( |$)|claude-code|/\.claude/plugins/|ego.lite|ego-browser|PM2 v|God Daemon|matikan-uji\.sh'

# kandidat.tsv: status(uji|user), pid, port, perintah
cari() {
  potret
  local tty_ini
  tty_ini="$(tty_claude)"
  [ -n "$tty_ini" ] || tty_ini="$(cat "$DIR/tty" 2>/dev/null)"
  [ -f "$DIR/awal.tsv" ] && cp "$DIR/awal.tsv" "$TMP/awal.tsv" || : > "$TMP/awal.tsv"

  # Saringan pertama: murah, tanpa membaca folder kerja semua proses.
  DEV="$POLA_DEV" SKIP="$POLA_LEWATI" R="$ROOT" awk -F'\t' '
    BEGIN { dev=ENVIRON["DEV"]; skip=ENVIRON["SKIP"]; r=ENVIRON["R"] "/" }
    FILENAME==ARGV[1] { anc[$1]=1; next }
    FILENAME==ARGV[2] { old[$1 "\t" $2]=1; next }
    FILENAME==ARGV[3] { port[$1]=$2; next }
    {
      if ($1 in anc || ($1 "\t" $4) in old) next
      c=$5; dalam=(index(c, r)==1 || index(c, "/private" r)==1 || index("/private" c, r)==1)
      # Nama folder proyek dibuang dulu supaya proyek bernama "mcp" atau "claude" tidak ikut terlewati.
      x=c; while ((i=index(x, r)) > 0) x=substr(x, 1, i-1) substr(x, i+length(r))
      if (x ~ skip) next
      if (x ~ /^([^ ]*\/)?-?(ba|z|da|fi)?sh (-[a-z]+ )*-[a-z]*c /) next
      # node/php/python yang menjalankan file di dalam proyek, dari folder mana pun.
      if (!dalam && index(c, " " r) > 0 && c ~ /^([^ ]*\/)?(node|bun|deno|php[0-9.]*|python[0-9.]*|[Pp]ython|ruby|java|perl|(ba|z)?sh)( |$)/) dalam=1
      if (dalam || ($1 in port) || x ~ dev || c ~ /\/DerivedData\/.*\.app\/Contents\/MacOS\//)
        print $1 "\t" $3 "\t" (($1 in port) ? port[$1] : "-") "\t" (dalam ? "ya" : "tidak") "\t" c
    }' "$TMP/leluhur" "$TMP/awal.tsv" "$TMP/ports.tsv" "$TMP/procs.tsv" > "$TMP/saring.tsv"

  cut -f1 "$TMP/saring.tsv" | folder_kerja
  : > "$TMP/kandidat.tsv"
  while IFS="$TAB" read -r pid tty port dalam cmd; do
    [ -n "$pid" ] || continue
    if [ "$dalam" != "ya" ]; then
      case "$cmd" in
        */DerivedData/*.app/Contents/MacOS/*) milik_derived "$cmd" || continue ;;
        *)
          kerja="$(awk -F'\t' -v p="$pid" '$1==p { print $2; exit }' "$TMP/cwd.tsv")"
          case "$kerja/" in "$ROOT"/*) ;; *) continue ;; esac ;;
      esac
    fi
    # Punya terminal sendiri yang bukan terminal Claude: hampir pasti dijalankan user.
    status=uji
    case "$tty" in \?*|-|"$tty_ini") ;; *) status=user ;; esac
    printf '%s\t%s\t%s\t%s\n' "$status" "$pid" "$port" "$cmd" >> "$TMP/kandidat.tsv"
  done < "$TMP/saring.tsv"
  cari_docker
}

# Build Xcode ada di luar folder proyek; info.plist DerivedData mencatat proyek asalnya.
milik_derived() {
  local d asal
  d="${1%%/DerivedData/*}/DerivedData/"; d="$d$(printf '%s' "${1#"$d"}" | cut -d/ -f1)"
  asal="$(plutil -extract WorkspacePath raw "$d/info.plist" 2>/dev/null)" || return 1
  case "$asal" in "$ROOT"/*) return 0 ;; esac
  return 1
}

# docker.tsv: id, nama (hanya container Compose dari folder proyek ini)
cari_docker() {
  : > "$TMP/docker.tsv"
  command -v docker >/dev/null 2>&1 || return 0
  [ -n "$(find "$ROOT" -maxdepth 3 \( -name node_modules -o -name vendor -o -name .git \) -prune -o \( -name 'docker-compose*.y*ml' -o -name 'compose*.y*ml' \) -print 2>/dev/null | head -1)" ] || return 0
  batas 6 docker ps --format '{{.ID}}\t{{.Names}}\t{{.Label "com.docker.compose.project.working_dir"}}' 2>/dev/null \
    | R="$ROOT" awk -F'\t' 'BEGIN { r=ENVIRON["R"] } $3==r || index($3, r "/")==1 { print $1 "\t" $2 }' > "$TMP/docker-semua.tsv"
  touch "$TMP/docker-semua.tsv"
  if [ -f "$DIR/docker-awal" ]; then
    awk 'FILENAME==ARGV[1] { a[$1]=1; next } !($1 in a)' "$DIR/docker-awal" "$TMP/docker-semua.tsv" > "$TMP/docker.tsv"
  else
    cp "$TMP/docker-semua.tsv" "$TMP/docker.tsv"
  fi
}

catat() {
  # Catatan sesi yang sudah lama tidak berguna lagi.
  find "$STATE" -mindepth 1 -maxdepth 1 -type d -mtime +14 -exec rm -rf {} + 2>/dev/null
  mkdir -p "$DIR" || return 0
  rm -f "$DIR/biarkan" "$DIR/awal.tsv" "$DIR/docker-awal"
  potret
  tty_claude > "$DIR/tty"
  cut -f1,4 "$TMP/procs.tsv" > "$DIR/awal.tsv"
  cari_docker
  cut -f1 "$TMP/docker.tsv" > "$DIR/docker-awal"
  printf '%s\n' "$ROOT" > "$DIR/root"
}

jumlah() { grep -c . "$1" 2>/dev/null || true; }
ringkas() { # baris yang mudah dibaca, perintah dipotong
  awk -F'\t' -v s="$1" '$1==s { c=$4; if (length(c) > 110) c=substr(c, 1, 107) "..."; print "  PID " $2 ($3=="-" ? "" : " · port " $3) " · " c }' "$TMP/kandidat.tsv"
  [ "$1" = uji ] && awk -F'\t' '{ print "  Docker " $1 " · " $2 }' "$TMP/docker.tsv"
}
ada_uji() { grep -q "^uji$TAB" "$TMP/kandidat.tsv" || [ -s "$TMP/docker.tsv" ]; }

hidup() { # pid mulai → masih proses yang sama? (PID bisa dipakai ulang)
  [ "$(ps -o lstart= -p "$1" 2>/dev/null | awk '{ print $1"_"$2"_"$3"_"$4"_"$5 }')" = "$2" ]
}

matikan() { # daftar pid di argumen; ikut mematikan semua turunannya
  local tty_ini
  tty_ini="$(tty_claude)"; [ -n "$tty_ini" ] || tty_ini="$(cat "$DIR/tty" 2>/dev/null)"
  printf '%s\n' "$@" > "$TMP/target"
  awk -F'\t' -v saya="$tty_ini" '
    FILENAME==ARGV[1] { t[$1]=1; next }
    FILENAME==ARGV[2] { anc[$1]=1; next }
    { pp[$1]=$2; st[$1]=$4; asing[$1]=($3 !~ /^(\?+|-)$/ && $3 != saya) }
    END {
      do { n=0; for (p in pp) if (!(p in t) && !(p in anc) && !asing[p] && (pp[p] in t)) { t[p]=1; n++ } } while (n)
      for (p in t) if ((p in st) && !(p in anc)) print p "\t" st[p]
    }' "$TMP/target" "$TMP/leluhur" "$TMP/procs.tsv" > "$TMP/semua"
  while IFS="$TAB" read -r p s; do hidup "$p" "$s" && kill -TERM "$p" 2>/dev/null; done < "$TMP/semua"
  local i=0 sisa
  while [ "$i" -lt 25 ]; do
    sisa=0
    while IFS="$TAB" read -r p s; do hidup "$p" "$s" && sisa=1; done < "$TMP/semua"
    [ "$sisa" -eq 0 ] && return 0
    sleep 0.2; i=$((i + 1))
  done
  # Masih bandel setelah 5 detik.
  while IFS="$TAB" read -r p s; do hidup "$p" "$s" && kill -KILL "$p" 2>/dev/null; done < "$TMP/semua"
  sleep 0.3
}

json() { awk 'BEGIN { ORS="" } { gsub(/\\/, "\\\\"); gsub(/"/, "\\\""); gsub(/\t/, " "); gsub(/[\001-\037]/, ""); if (NR > 1) print "\\n"; print }'; }

case "$CMD" in
  catat) catat; echo "Tercatat: $(jumlah "$DIR/awal.tsv") proses yang sudah berjalan tidak akan disentuh." ;;

  hook-mulai)
    # Setelah compact, sesinya masih sama: catatan awal harus dipertahankan.
    if hook_punya '"source"[[:space:]]*:[[:space:]]*"compact"' && [ -f "$DIR/awal.tsv" ]; then exit 0; fi
    catat ;;

  daftar)
    cari
    if ada_uji; then echo "Masih berjalan (dinyalakan selama sesi ini):"; ringkas uji; else echo "Tidak ada aplikasi/web/service uji yang berjalan."; fi
    if grep -q "^user$TAB" "$TMP/kandidat.tsv"; then echo "Dijalankan user di terminal lain (tidak disentuh):"; ringkas user; fi
    [ -f "$DIR/awal.tsv" ] || echo "Catatan awal sesi tidak ada, jadi daftar ini bisa memuat proses milik user."
    if ada_uji; then exit 1; fi ;;

  stop)
    cari
    if [ -n "$PIDS" ]; then
      T=""
      for p in $(printf '%s' "$PIDS" | tr ',' ' '); do
        if awk -F'\t' -v p="$p" '$2==p { f=1 } END { exit !f }' "$TMP/kandidat.tsv"; then T="$T $p"
        else echo "PID $p bukan proses uji dari proyek ini, dilewati." >&2; fi
      done
      # shellcheck disable=SC2086
      [ -n "$T" ] && matikan $T
      echo "Dimatikan:${T:- tidak ada}"
      exit 0
    fi
    if ! ada_uji; then [ -n "$DIAM" ] || echo "Tidak ada aplikasi/web/service uji yang berjalan."; exit 0; fi
    if [ ! -f "$DIR/awal.tsv" ]; then
      echo "Catatan awal sesi tidak ada, jadi tidak bisa dipastikan mana yang dinyalakan Claude dan mana milik user:"
      ringkas uji
      echo "Matikan yang memang Anda nyalakan dengan: stop --pid <pid,pid>"
      exit 1
    fi
    [ -n "$DIAM" ] || { echo "Mematikan:"; ringkas uji; }
    T="$(awk -F'\t' '$1=="uji" { print $2 }' "$TMP/kandidat.tsv")"
    # shellcheck disable=SC2086
    [ -n "$T" ] && matikan $T
    if [ -s "$TMP/docker.tsv" ]; then
      # stop, bukan down: volume dan data database tetap ada.
      # shellcheck disable=SC2046
      batas 40 docker stop $(cut -f1 "$TMP/docker.tsv") >/dev/null 2>&1
    fi
    cari
    if ada_uji; then echo "MASIH ADA yang berjalan:"; ringkas uji; exit 1; fi
    [ -n "$DIAM" ] || echo "Bersih. Tidak ada lagi proses uji dari proyek ini." ;;

  biarkan)
    mkdir -p "$DIR" && printf '%s\n' "$ROOT" > "$DIR/root" && : > "$DIR/biarkan"
    echo "Dibiarkan menyala. Matikan nanti dengan: bash \"$0\" stop --root \"$ROOT\" --sesi $SESI" ;;

  hook-stop)
    # Sudah pernah diingatkan di giliran ini, atau user minta tetap menyala.
    hook_punya '"stop_hook_active"[[:space:]]*:[[:space:]]*true' && exit 0
    [ -f "$DIR/biarkan" ] && exit 0
    # Tanpa catatan awal, jangan menebak.
    [ -f "$DIR/awal.tsv" ] || exit 0
    cari
    ada_uji || exit 0
    PESAN="$(printf 'Masih ada aplikasi/web/service uji yang menyala dari sesi ini:\n%s\n\nKalau pekerjaan sudah selesai atau dijeda, matikan sekarang:\n  bash "%s" stop --root "%s" --sesi %s\nlalu tutup dengan satu kalimat: apa yang dimatikan dan perintah untuk menyalakannya lagi. Jangan mengulang jawaban sebelumnya.\n\nKalau salah satunya masih Anda tunggu hasilnya (test atau build), biarkan itu selesai dulu dan matikan sisanya dengan stop --pid.\nHanya kalau user meminta aplikasinya tetap menyala (misalnya mau dicoba sendiri), jalankan:\n  bash "%s" biarkan --root "%s" --sesi %s' \
      "$(ringkas uji)" "$0" "$ROOT" "$SESI" "$0" "$ROOT" "$SESI" | json)"
    printf '{"decision":"block","reason":"%s"}\n' "$PESAN" ;;

  hook-akhir)
    # Batas waktu SessionEnd hanya 1,5 detik, jadi pembersihan dilepas ke latar belakang.
    if [ ! -f "$DIR/biarkan" ] && [ -f "$DIR/awal.tsv" ]; then
      nohup bash "$0" stop --diam --root "$ROOT" --sesi "$SESI" >/dev/null 2>&1 </dev/null &
    fi ;;
esac
exit 0
