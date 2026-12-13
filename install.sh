#!/usr/bin/env bash
# Pasang web-shield untuk Claude Code secara global (macOS / Linux / WSL).
#
#   curl -fsSL https://raw.githubusercontent.com/ahmadrio/claude-web-shield/main/install.sh | bash
#   atau dari folder hasil clone:  ./install.sh
#
# Yang dilakukan:
#   1. menambahkan marketplace "pace-tools" dari GitHub (atau memperbaruinya)
#   2. memasang / memperbarui plugin web-shield, bahasa-id, dan e2e-ego (scope user = semua proyek)
#   3. memasang plugin resmi Anthropic security-guidance (review keamanan otomatis tiap edit,
#      tiap akhir giliran, dan tiap commit Claude), lalu mengisinya dengan standar web-shield:
#        ~/.claude/claude-security-guidance.md   panduan untuk reviewer model
#        ~/.claude/security-patterns.json        pola cek cepat per edit (tanpa biaya model)
#   4. menyalin aturan global ke ~/.claude/rules/ (web-shield.md, bahasa-id.md, e2e-ego.md)
#
# Opsi (environment variable):
#   WEB_SHIELD_SKIP_GUIDANCE=1   lewati langkah 3 (tidak memasang security-guidance)
#   WEB_SHIELD_SKIP_BAHASA=1     jangan pasang plugin bahasa-id
#   WEB_SHIELD_SKIP_E2E=1        jangan pasang plugin e2e-ego
#   WEB_SHIELD_SOURCE=...        sumber marketplace selain ahmadrio/claude-web-shield
set -euo pipefail

REPO="ahmadrio/claude-web-shield"
SOURCE="${WEB_SHIELD_SOURCE:-$REPO}"
MARKETPLACE="pace-tools"
PLUGIN="web-shield"
OFFICIAL_MP="claude-plugins-official"
OFFICIAL_MP_SRC="anthropics/claude-plugins-official"
SG_PLUGIN="security-guidance@$OFFICIAL_MP"
CLAUDE_DIR="${CLAUDE_CONFIG_DIR:-$HOME/.claude}"
RAW="https://raw.githubusercontent.com/$REPO/main"

say() { printf '\n==> %s\n' "$1"; }
note() { printf '    %s\n' "$1"; }

if ! command -v claude >/dev/null 2>&1; then
  echo "Claude Code belum terpasang. Pasang dulu: https://code.claude.com/docs/en/quickstart" >&2
  exit 1
fi

SCRIPT_DIR=""
if [ -n "${BASH_SOURCE[0]:-}" ] && [ -f "${BASH_SOURCE[0]}" ]; then
  SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
fi

# fetch <path-relatif-di-repo> <tujuan>: ambil dari folder clone kalau ada, kalau tidak dari GitHub.
fetch() {
  if [ -n "$SCRIPT_DIR" ] && [ -f "$SCRIPT_DIR/$1" ]; then
    cp "$SCRIPT_DIR/$1" "$2"
  else
    curl -fsSL "$RAW/$1" -o "$2"
  fi
}

# install_file <path-relatif-di-repo> <tujuan>: file milik user yang berbeda di-backup dulu, tidak ditimpa diam-diam.
install_file() {
  local tmp
  tmp="$(mktemp)"
  fetch "$1" "$tmp"
  mkdir -p "$(dirname "$2")"
  if [ -f "$2" ] && ! cmp -s "$tmp" "$2"; then
    if ! grep -Eq 'web[-_]shield' "$2" 2>/dev/null; then
      cp "$2" "$2.bak.$(date +%Y%m%d%H%M%S)"
      note "File lama $2 bukan milik web-shield, disalin ke $2.bak.* sebelum diganti."
    fi
  fi
  mv "$tmp" "$2"
  note "-> $2"
}

say "Marketplace $MARKETPLACE"
if claude plugin marketplace list 2>/dev/null | grep -q "$MARKETPLACE"; then
  claude plugin marketplace update "$MARKETPLACE"
else
  claude plugin marketplace add "$SOURCE"
fi

PLUGINS="$PLUGIN"
[ -z "${WEB_SHIELD_SKIP_BAHASA:-}" ] && PLUGINS="$PLUGINS bahasa-id"
[ -z "${WEB_SHIELD_SKIP_E2E:-}" ] && PLUGINS="$PLUGINS e2e-ego"
for P in $PLUGINS; do
  say "Plugin $P"
  if claude plugin list 2>/dev/null | grep -q "$P@$MARKETPLACE"; then
    claude plugin update "$P@$MARKETPLACE"
  else
    claude plugin install "$P@$MARKETPLACE"
  fi
done

SG_OK=0
if [ -z "${WEB_SHIELD_SKIP_GUIDANCE:-}" ]; then
  say "Plugin resmi Anthropic: $SG_PLUGIN"
  if ! claude plugin marketplace list 2>/dev/null | grep -q "$OFFICIAL_MP"; then
    claude plugin marketplace add "$OFFICIAL_MP_SRC" || true
  else
    claude plugin marketplace update "$OFFICIAL_MP" || true
  fi
  if claude plugin list 2>/dev/null | grep -q "$SG_PLUGIN"; then
    claude plugin update "$SG_PLUGIN" && SG_OK=1 || true
  else
    claude plugin install "$SG_PLUGIN" && SG_OK=1 || true
  fi
  if [ "$SG_OK" -eq 0 ]; then
    note "Gagal memasang $SG_PLUGIN otomatis. Pasang manual di Claude Code: /plugin install $SG_PLUGIN"
  fi
  command -v python3 >/dev/null 2>&1 || note "PERHATIAN: security-guidance butuh Python 3.10+ di PATH untuk review berbasis model."

  say "Standar web-shield untuk security-guidance"
  # Format JSON dipakai karena tidak butuh PyYAML.
  install_file guidance/claude-security-guidance.md "$CLAUDE_DIR/claude-security-guidance.md"
  install_file guidance/security-patterns.json "$CLAUDE_DIR/security-patterns.json"
fi

say "Aturan global"
install_file rules/web-shield.md "$CLAUDE_DIR/rules/web-shield.md"
[ -z "${WEB_SHIELD_SKIP_BAHASA:-}" ] && install_file rules/bahasa-id.md "$CLAUDE_DIR/rules/bahasa-id.md"
[ -z "${WEB_SHIELD_SKIP_E2E:-}" ] && install_file rules/e2e-ego.md "$CLAUDE_DIR/rules/e2e-ego.md"

cat <<EOF

Selesai. Buka sesi Claude Code baru (atau jalankan /reload-plugins), lalu coba:
  /web-shield:secure-web audit          audit keamanan proyek saat ini
  /web-shield:api-security audit        audit khusus API (OWASP API Top 10)
  /web-shield:safe-fix                  terapkan perbaikan tanpa merusak fitur
  /web-shield:pr-review [url-pr/mr]     review pull request / merge request
  /bahasa-id:bahasa-jelas [file]        rapikan tulisan bahasa Indonesia agar jelas dan baku
  /e2e-ego:e2e-ego init | run           uji E2E dengan ego lite (bukan Playwright)
  /web-shield:anti-clone clone          pasang proteksi anti-clone
  /security-review                      review keamanan branch saat ini (bawaan Claude Code)
security-guidance berjalan otomatis di setiap proyek git. Review berbasis model memakai kuota Claude;
matikan sementara dengan SECURITY_GUIDANCE_DISABLE=1.
Update berikutnya: jalankan ulang install.sh.
EOF
