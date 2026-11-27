#!/usr/bin/env bash
# Pasang web-shield untuk Claude Code secara global (macOS / Linux / WSL).
#
#   curl -fsSL https://raw.githubusercontent.com/ahmadrio/claude-web-shield/main/install.sh | bash
#   atau dari folder hasil clone:  ./install.sh
#
# Yang dilakukan:
#   1. menambahkan marketplace "pace-tools" dari GitHub (atau memperbaruinya)
#   2. memasang / memperbarui plugin web-shield (scope user = semua proyek)
#   3. menyalin aturan global ke ~/.claude/rules/web-shield.md
set -euo pipefail

REPO="ahmadrio/claude-web-shield"
SOURCE="${WEB_SHIELD_SOURCE:-$REPO}"
MARKETPLACE="pace-tools"
PLUGIN="web-shield"
CLAUDE_DIR="${CLAUDE_CONFIG_DIR:-$HOME/.claude}"
RULE_DEST="$CLAUDE_DIR/rules/web-shield.md"

say() { printf '\n==> %s\n' "$1"; }

if ! command -v claude >/dev/null 2>&1; then
  echo "Claude Code belum terpasang. Pasang dulu: https://code.claude.com/docs/en/quickstart" >&2
  exit 1
fi

say "Marketplace $MARKETPLACE"
if claude plugin marketplace list 2>/dev/null | grep -q "$MARKETPLACE"; then
  claude plugin marketplace update "$MARKETPLACE"
else
  claude plugin marketplace add "$SOURCE"
fi

say "Plugin $PLUGIN"
if claude plugin list 2>/dev/null | grep -q "$PLUGIN@$MARKETPLACE"; then
  claude plugin update "$PLUGIN@$MARKETPLACE"
else
  claude plugin install "$PLUGIN@$MARKETPLACE"
fi

say "Aturan global -> $RULE_DEST"
mkdir -p "$(dirname "$RULE_DEST")"
SCRIPT_DIR=""
if [ -n "${BASH_SOURCE[0]:-}" ] && [ -f "${BASH_SOURCE[0]}" ]; then
  SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
fi
if [ -n "$SCRIPT_DIR" ] && [ -f "$SCRIPT_DIR/rules/web-shield.md" ]; then
  cp "$SCRIPT_DIR/rules/web-shield.md" "$RULE_DEST"
else
  curl -fsSL "https://raw.githubusercontent.com/$REPO/main/rules/web-shield.md" -o "$RULE_DEST"
fi

cat <<EOF

Selesai. Buka sesi Claude Code baru (atau jalankan /reload-plugins), lalu cek:
  /web-shield:secure-web audit     audit keamanan proyek saat ini
  /web-shield:anti-clone clone     pasang proteksi anti-clone
Aturan global aktif di semua proyek: $RULE_DEST
Update berikutnya: jalankan ulang install.sh, atau aktifkan auto-update di /plugin > Marketplaces > $MARKETPLACE.
EOF
