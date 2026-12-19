#!/usr/bin/env bash
# Pasang web-shield untuk Claude Code secara global (macOS / Linux / WSL).
#
#   curl -fsSL https://raw.githubusercontent.com/ahmadrio/claude-web-shield/main/install.sh | bash
#   atau dari folder hasil clone:  ./install.sh
#
# Yang dilakukan:
#   1. menambahkan marketplace "pace-tools" dari GitHub (atau memperbaruinya)
#   2. memasang / memperbarui plugin web-shield, bahasa-id, e2e-ego, dan dot-tools (scope user = semua proyek)
#   3. memasang plugin resmi Anthropic security-guidance (review keamanan otomatis tiap edit,
#      tiap akhir giliran, dan tiap commit Claude), lalu mengisinya dengan standar web-shield:
#        ~/.claude/claude-security-guidance.md   panduan untuk reviewer model
#        ~/.claude/security-patterns.json        pola cek cepat per edit (tanpa biaya model)
#   4. untuk e2e-ego: memasang plugin resmi ego (skill ego-browser) dari citrolabs/ego-lite, dan di macOS
#      menjalankan installer resmi aplikasi ego lite kalau belum terpasang
#   5. menyalin aturan global ke ~/.claude/rules/ (web-shield.md, bahasa-id.md, e2e-ego.md)
#
# Opsi (environment variable):
#   WEB_SHIELD_SKIP_GUIDANCE=1   lewati langkah 3 (tidak memasang security-guidance)
#   WEB_SHIELD_SKIP_BAHASA=1     jangan pasang plugin bahasa-id
#   WEB_SHIELD_SKIP_E2E=1        jangan pasang plugin e2e-ego maupun ego lite
#   WEB_SHIELD_SKIP_DOT=1        jangan pasang plugin dot-tools (standar/template per jabatan DOT)
#   WEB_SHIELD_SKIP_EGO_APP=1    pasang skill ego-browser saja, tanpa mengunduh aplikasi ego lite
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
[ -z "${WEB_SHIELD_SKIP_DOT:-}" ] && PLUGINS="$PLUGINS dot-tools"
for P in $PLUGINS; do
  say "Plugin $P"
  if claude plugin list 2>/dev/null | grep -q "$P@$MARKETPLACE"; then
    claude plugin update "$P@$MARKETPLACE"
  else
    claude plugin install "$P@$MARKETPLACE"
  fi
done

install_ego_lite() {
  local EGO_MP="ego-agent-skills" EGO_MP_SRC="citrolabs/ego-lite" EGO_PLUGIN="ego@ego-agent-skills" os script
  say "ego lite (browser untuk e2e-ego)"
  if claude plugin marketplace list 2>/dev/null | grep -q "$EGO_MP"; then
    claude plugin marketplace update "$EGO_MP" || true
  else
    claude plugin marketplace add "$EGO_MP_SRC" || true
  fi
  if claude plugin list 2>/dev/null | grep -q "$EGO_PLUGIN"; then
    claude plugin update "$EGO_PLUGIN" || true
  else
    claude plugin install "$EGO_PLUGIN" || note "Gagal memasang $EGO_PLUGIN. Manual: /plugin marketplace add $EGO_MP_SRC lalu /plugin install $EGO_PLUGIN"
  fi

  [ -n "${WEB_SHIELD_SKIP_EGO_APP:-}" ] && { note "Lewati aplikasi ego lite (WEB_SHIELD_SKIP_EGO_APP=1)."; return 0; }
  os="$(uname -s 2>/dev/null)"
  case "$os" in
    Darwin)
      if [ -d "/Applications/ego lite.app" ] || [ -d "$HOME/Applications/ego lite.app" ]; then
        note "Aplikasi ego lite sudah terpasang."
      else
        # Pakai installer resmi dari plugin ego yang baru dipasang; kalau tidak ketemu, ambil dari GitHub.
        script="$(find "$CLAUDE_DIR/plugins" -path '*ego-browser/scripts/install.sh' 2>/dev/null | head -1)"
        if [ -z "$script" ]; then
          script="$(mktemp)"
          curl -fsSL "https://raw.githubusercontent.com/citrolabs/ego-lite/main/skills/ego-browser/scripts/install.sh" -o "$script" \
            || { note "Gagal mengunduh installer ego lite. Unduh manual dari https://lite.ego.app/"; return 0; }
        fi
        note "Memasang aplikasi ego lite (installer resmi citrolabs; mungkin minta password admin)..."
        sh "$script" || note "Installer ego lite gagal. Unduh manual dari https://lite.ego.app/"
      fi
      ;;
    MINGW*|MSYS*|CYGWIN*)
      note "Windows: pasang aplikasi ego lite dari https://lite.ego.app/ (atau jalankan skrip install.ps1 dari plugin ego)." ;;
    *)
      note "ego lite belum tersedia untuk $os (hanya macOS dan Windows). Skill e2e-ego tetap terpasang." ;;
  esac
  if command -v ego-browser >/dev/null 2>&1 || [ -x "$HOME/.local/bin/ego-browser" ]; then
    note "Perintah ego-browser siap."
  else
    note "Selesaikan onboarding di aplikasi ego lite agar perintah ego-browser terdaftar (biasanya di ~/.local/bin)."
  fi
}

[ -z "${WEB_SHIELD_SKIP_E2E:-}" ] && install_ego_lite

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
[ -z "${WEB_SHIELD_SKIP_DOT:-}" ] && install_file rules/dot-tools.md "$CLAUDE_DIR/rules/dot-tools.md"

cat <<EOF

Selesai. Buka sesi Claude Code baru (atau jalankan /reload-plugins), lalu coba:
  /web-shield:secure-web audit          audit keamanan proyek saat ini
  /web-shield:api-security audit        audit khusus API (OWASP API Top 10)
  /web-shield:safe-fix                  terapkan perbaikan tanpa merusak fitur
  /web-shield:pr-review [url-pr/mr]     review pull request / merge request
  /bahasa-id:bahasa-jelas [file]        rapikan tulisan bahasa Indonesia agar jelas dan baku
  /e2e-ego:e2e-ego init | run           uji E2E dengan ego lite (bukan Playwright)
  /dot-tools:dot-project proposal       template & standar kerja per jabatan DOT (project, sales, hr, finance, dll.)
  /web-shield:anti-clone clone          pasang proteksi anti-clone
  /security-review                      review keamanan branch saat ini (bawaan Claude Code)
security-guidance berjalan otomatis di setiap proyek git. Review berbasis model memakai kuota Claude;
matikan sementara dengan SECURITY_GUIDANCE_DISABLE=1.
Update berikutnya: jalankan ulang install.sh.
EOF
