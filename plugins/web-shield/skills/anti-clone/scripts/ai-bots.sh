#!/usr/bin/env bash
# web-shield · ai-bots.sh
# Hasilkan daftar blokir bot AI dalam berbagai format.
#
#   ai-bots.sh <level> <format> [--update]
#   level  : training | clone | strict              (default: clone)
#   format : robots | nginx | php | ts | regex | list (default: robots)
#   --update : pakai daftar terbaru dari github.com/ai-robots-txt/ai.robots.txt
#
# Contoh:
#   ai-bots.sh clone robots >> public/robots.txt
#   ai-bots.sh clone nginx | sudo tee /etc/nginx/conf.d/ai-bots.conf
#   ai-bots.sh clone php > config/ai-bots.php
#   ai-bots.sh clone ts  > src/lib/ai-bots.ts

set -o pipefail
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
DATA="$SCRIPT_DIR/../data"
LEVEL="clone"
FORMAT="robots"
UPDATE=0
pos=0
for a in "$@"; do
  case "$a" in
    --update) UPDATE=1 ;;
    -h|--help) sed -n '2,15p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
    *) pos=$((pos + 1))
       if [ "$pos" -eq 1 ]; then LEVEL="$a"; elif [ "$pos" -eq 2 ]; then FORMAT="$a"; fi ;;
  esac
done

case "$LEVEL" in training|clone|strict) ;; *) echo "Level tidak dikenal: $LEVEL (pakai training | clone | strict)" >&2; exit 2 ;; esac
case "$FORMAT" in robots|nginx|php|ts|regex|list) ;; *) echo "Format tidak dikenal: $FORMAT (pakai robots | nginx | php | ts | regex | list)" >&2; exit 2 ;; esac

ALL="$DATA/ai-bots-all.txt"
if [ "$UPDATE" -eq 1 ]; then
  TMP="$(mktemp)"
  trap 'rm -f "$TMP"' EXIT
  if curl -fsSL --max-time 20 https://raw.githubusercontent.com/ai-robots-txt/ai.robots.txt/main/robots.txt 2>/dev/null \
      | tr -d '\r' | grep -i '^user-agent:' | sed 's/^[^:]*:[[:space:]]*//' > "$TMP" && [ -s "$TMP" ]; then
    ALL="$TMP"
    echo "# memakai daftar terbaru dari ai.robots.txt" >&2
  else
    echo "# gagal mengambil daftar terbaru, memakai snapshot bawaan" >&2
  fi
fi

collect() {
  case "$LEVEL" in
    training) cat "$DATA/ai-bots-training.txt" ;;
    clone)    cat "$DATA/ai-bots-training.txt" "$DATA/ai-bots-agents.txt" ;;
    strict)   cat "$DATA/ai-bots-training.txt" "$DATA/ai-bots-agents.txt" "$ALL" ;;
  esac
}

# Bersihkan komentar/baris kosong, buang yang ada di never-block, hapus duplikat (tanpa peka huruf besar/kecil).
NAMES="$(collect | tr -d '\r' | grep -v '^[[:space:]]*#' | sed 's/[[:space:]]*$//' | grep -v '^$' | grep -v '^__' \
  | awk -v nb="$DATA/never-block.txt" '
      BEGIN {
        while ((getline l < nb) > 0) {
          sub(/[[:space:]]+$/, "", l)
          if (l != "" && l !~ /^[[:space:]]*#/) skip[tolower(l)] = 1
        }
      }
      { k = tolower($0); if (!(k in skip) && !(k in seen)) { seen[k] = 1; print } }')"

COUNT="$(printf '%s\n' "$NAMES" | grep -c .)"
TODAY="$(date +%Y-%m-%d)"
esc_re() { sed 's/[][\.^$*+?(){}|/]/\\&/g'; }
REGEX="\\b($(printf '%s\n' "$NAMES" | esc_re | paste -s -d '|' -))\\b"

case "$FORMAT" in
  list)
    printf '%s\n' "$NAMES"
    ;;
  regex)
    printf '%s\n' "$REGEX"
    ;;
  robots)
    printf '# --- web-shield: blokir bot AI (level %s, %s bot, %s) ---\n' "$LEVEL" "$COUNT" "$TODAY"
    printf '%s\n' "$NAMES" | sed 's/^/User-agent: /'
    printf 'Disallow: /\n# --- akhir web-shield ---\n'
    ;;
  nginx)
    cat <<EOF
# web-shield: blokir bot AI (level $LEVEL, $COUNT bot, $TODAY)
# Taruh di konteks http {} (mis. /etc/nginx/conf.d/ai-bots.conf), lalu di setiap server {}:
#   set \$block_ai \$is_ai_bot;
#   if (\$uri = /robots.txt) { set \$block_ai 0; }
#   if (\$block_ai) { return 403; }
map \$http_user_agent \$is_ai_bot {
    default 0;
    "~*$REGEX" 1;
}
EOF
    ;;
  php)
    printf "<?php\n\n// Dibuat oleh web-shield ai-bots.sh (level %s, %s bot, %s).\n// Dipakai oleh App\\\\Http\\\\Middleware\\\\BlockAiBots.\nreturn [\n    'block' => [\n" "$LEVEL" "$COUNT" "$TODAY"
    printf '%s\n' "$NAMES" | sed "s/'/\\\\'/g; s/^/        '/; s/\$/',/"
    printf '    ],\n];\n'
    ;;
  ts)
    printf '// Dibuat oleh web-shield ai-bots.sh (level %s, %s bot, %s).\nexport const AI_BOTS: string[] = [\n' "$LEVEL" "$COUNT" "$TODAY"
    printf '%s\n' "$NAMES" | sed "s/'/\\\\'/g; s/^/  '/; s/\$/',/"
    printf ']\n'
    ;;
esac
