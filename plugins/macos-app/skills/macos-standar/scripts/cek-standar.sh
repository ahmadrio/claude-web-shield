#!/usr/bin/env bash
# macos-app · cek-standar.sh
# Periksa apakah proyek aplikasi macOS memenuhi standar: macOS 26+, Liquid Glass, auto-update + auto-install,
# halaman sambutan + tour, sertifikat tetap, dan tidak ada kunci di repo. Hanya membaca berkas, jalan di macOS dan Linux.
#
#   cek-standar.sh [folder-proyek]
#
# LULUS / GAGAL (harus diperbaiki) / PERIKSA (baca kodenya, skrip tidak bisa memastikan).
# Exit: 0 tanpa GAGAL, 1 ada GAGAL, 2 bukan proyek macOS.
set -u
ROOT="${1:-.}"
[ -d "$ROOT" ] || { echo "Folder tidak ditemukan: $ROOT" >&2; exit 2; }
cd "$ROOT" || exit 2
MIN=26
G=0; P=0
lulus() { printf '  LULUS    %s\n' "$1"; }
gagal() { printf '  GAGAL    %s\n' "$1"; G=$((G + 1)); }
periksa() { printf '  PERIKSA  %s\n' "$1"; P=$((P + 1)); }

BUANG=(-name .git -o -name node_modules -o -name .build -o -name build -o -name dist -o -name DerivedData -o -name Pods -o -name target -o -name Carthage -o -name docs -o -name Tests -o -name tests)
berkas() { find . \( -type d \( "${BUANG[@]}" \) \) -prune -o -type f \( "$@" \) -print0 2>/dev/null; }
# cari <regex> <pola nama...>: baris yang cocok, komentar diabaikan
cari() {
  local re="$1" a=() n; shift
  for n in "$@"; do [ "${#a[@]}" -gt 0 ] && a+=(-o); a+=(-name "$n"); done
  berkas "${a[@]}" | xargs -0 grep -HnE -- "$re" /dev/null 2>/dev/null | grep -vE '^[^:]+:[0-9]+:[[:space:]]*(//|#|\*|<!--)' || true
}
ada() { [ -n "$(cari "$@")" ]; }
nilai_plist() { # kunci → semua nilai di berkas .plist (kunci dan nilai bisa beda baris)
  berkas -name '*.plist' | while IFS= read -r -d '' f; do
    tr '\n' ' ' < "$f" 2>/dev/null | grep -oE "<key>$1</key>[[:space:]]*<(string|true|false|integer|real)[^>]*>[^<]*" | sed -E 's/.*<(true|false)[^>]*>.*/\1/; s/.*>//'
  done
}

SWIFT=""; ada '.' 'Package.swift' && ada '\.macOS|import (AppKit|SwiftUI|Cocoa)' '*.swift' && SWIFT=1
[ -n "$(find . -maxdepth 3 -name '*.xcodeproj' -not -path '*/node_modules/*' -print 2>/dev/null | head -1)" ] && SWIFT=1
JENIS=""
if [ -n "$(find . -maxdepth 4 -name 'tauri.conf.json*' -not -path '*/node_modules/*' -print 2>/dev/null | head -1)" ]; then JENIS=tauri
elif ada '"electron"[[:space:]]*:' package.json; then JENIS=electron
elif [ -n "$SWIFT" ]; then JENIS=swift; fi
[ -n "$JENIS" ] || { echo "Bukan proyek aplikasi macOS (tidak ada Package.swift/xcodeproj/Electron/Tauri)."; exit 2; }
echo "== macos-app cek-standar: $(pwd) ($JENIS) =="

# ---------- 1. minimum macOS ----------
echo "Minimum macOS $MIN"
VERSI="$(
  { cari 'MACOSX_DEPLOYMENT_TARGET[[:space:]]*[=:]' '*.pbxproj' '*.xcconfig' '*.yml' '*.yaml'
    cari 'apple-macosx?[0-9]' '*.sh' '*.command' 'Makefile' '*.mk' '*.yml'; } | sed -E 's/^([^:]+):[0-9]+:.*(DEPLOYMENT_TARGET[[:space:]]*[=:][[:space:]]*"?|apple-macosx?)([0-9]+(\.[0-9]+)?).*/\3 \1/'
  cari '\.macOS\(' 'Package.swift' | sed -E 's/^([^:]+):[0-9]+:.*\.macOS\((\.v|")([0-9]+)[_.]?([0-9]*).*/\3 \1/'
  cari '"minimumSystemVersion"[[:space:]]*:' '*.json' '*.json5' | sed -E 's/^([^:]+):[0-9]+:.*:[[:space:]]*"([0-9]+(\.[0-9]+)?).*/\2 \1/'
  nilai_plist LSMinimumSystemVersion | grep -E '^[0-9]' | sed 's/$/ LSMinimumSystemVersion di Info.plist/'
)"
VERSI="$(printf '%s\n' "$VERSI" | grep -E '^[0-9]' | sort -u)"
if [ -z "$VERSI" ]; then gagal "minimum macOS tidak ditemukan. Tetapkan 26.0 di target build dan LSMinimumSystemVersion"
else
  while IFS= read -r v; do
    n="${v%%[. ]*}"
    if [ "$n" -ge "$MIN" ]; then lulus "macOS $v"; else gagal "macOS $v masih di bawah $MIN.0"; fi
  done <<< "$VERSI"
fi

# ---------- 2. auto-update + auto-install ----------
echo "Auto-update dan auto-install"
if [ "$JENIS" = electron ]; then
  if ada 'electron-updater|update-electron-app' package.json; then lulus "electron-updater terpasang"; else gagal "belum ada auto-update (electron-updater)"; fi
  if ada 'quitAndInstall|autoInstallOnAppQuit' '*.js' '*.ts' '*.mjs' '*.cjs'; then lulus "pemasangan otomatis dipanggil"; else periksa "electron-updater memasang saat aplikasi ditutup; panggil quitAndInstall saat aman"; fi
elif [ "$JENIS" = tauri ]; then
  if ada 'tauri-plugin-updater' Cargo.toml || ada 'plugin-updater' package.json; then lulus "updater Tauri terpasang"; else gagal "belum ada auto-update (tauri-plugin-updater)"; fi
  if ada '"pubkey"[[:space:]]*:[[:space:]]*"[^"]+' '*.json' '*.json5'; then lulus "kunci publik updater terisi"; else gagal "pubkey updater kosong: update tidak bisa diverifikasi"; fi
elif [ -n "$(nilai_plist SUFeedURL)" ] || ada 'import Sparkle' '*.swift'; then
  F="$(nilai_plist SUFeedURL | head -1)"
  SKRIP=""; ada 'SUPublicEDKey' '*.sh' Makefile && SKRIP=1
  case "$F" in https://*) lulus "Sparkle, feed HTTPS" ;; "") periksa "SUFeedURL tidak ada di Info.plist; pastikan skrip build mengisinya dengan alamat HTTPS" ;; *) gagal "SUFeedURL bukan HTTPS: $F" ;; esac
  if [ -n "$(nilai_plist SUPublicEDKey)" ]; then lulus "SUPublicEDKey terisi"; elif [ -n "$SKRIP" ]; then lulus "SUPublicEDKey diisi skrip build"; else gagal "SUPublicEDKey kosong: update tidak diverifikasi"; fi
  for k in SUEnableAutomaticChecks SUAutomaticallyUpdate; do
    if [ "$(nilai_plist $k | head -1)" = true ]; then lulus "$k = YES"; else gagal "$k belum YES: update belum otomatis"; fi
  done
  [ "$(nilai_plist SUVerifyUpdateBeforeExtraction | head -1)" = true ] || periksa "SUVerifyUpdateBeforeExtraction disarankan YES"
elif ada 'PembaruOtomatis\(' '*.swift'; then
  lulus "PembaruOtomatis terpasang"
  if ada '\.mulai\(\)' '*.swift'; then lulus "mulai() dipanggil"; else gagal "mulai() belum dipanggil: pembaruan tidak pernah berjalan"; fi
  ada 'alasanMenunggu[[:space:]]*=' '*.swift' || periksa "alasanMenunggu belum diisi: pastikan aplikasi memang aman ditutup kapan saja"
elif ada 'releases/(latest|download)' '*.swift' '*.command' '*.sh'; then
  lulus "pembaru buatan sendiri lewat GitHub Releases"
  if ada 'SecStaticCodeCheckValidity|codesign.*(--verify|-R)' '*.swift' '*.command' '*.sh'; then lulus "tanda tangan update diperiksa"; else gagal "update dipasang tanpa pemeriksaan tanda tangan"; fi
  if ada 'renamex_np|replaceItemAt|ditto ' '*.swift' '*.command' '*.sh'; then
    periksa "pembaru bisa mengganti aplikasi; pastikan berjalan TANPA klik Install"
  else gagal "hanya memberi tahu versi baru, belum memasang sendiri"; fi
else gagal "belum ada auto-update. Pakai templates/PembaruOtomatis.swift"; fi

# ---------- 3. tampilan ----------
echo "Tampilan"
if [ "$(nilai_plist UIDesignRequiresCompatibility | head -1)" = true ] || ada 'UIDesignRequiresCompatibility[^/]*(YES|true)' '*.pbxproj' '*.yml'; then
  gagal "UIDesignRequiresCompatibility aktif: aplikasi memakai tampilan lama"
fi
if [ "$JENIS" = swift ]; then
  if ada '\.glassEffect\(|GlassEffectContainer|\.buttonStyle\(\.glass|NSGlassEffectView|bezelStyle = \.glass' '*.swift'; then lulus "Liquid Glass dipakai"
  elif ada 'NavigationSplitView|\.toolbar[ ({]|NSToolbar' '*.swift'; then lulus "komponen sistem dipakai (glass otomatis)"
  else periksa "tidak menemukan Liquid Glass atau komponen navigasi sistem"; fi
  H="$(cari 'NSVisualEffectView|\.(ultraThin|thin|regular|thick|ultraThick)Material' '*.swift')"
  [ -z "$H" ] || periksa "material gaya lama di $(printf '%s\n' "$H" | grep -c .) baris, contoh: $(printf '%s\n' "$H" | head -1 | cut -d: -f1,2)"
fi

# ---------- 4. sambutan, izin, tour ----------
echo "Sambutan, izin, dan tour"
UI=('*.swift' '*.tsx' '*.jsx' '*.ts' '*.js' '*.vue' '*.svelte' '*.html')
if ada '[Ww]elcome|[Ss]ambutan|[Ss]elamat ?[Dd]atang|[Oo]nboarding' "${UI[@]}"; then lulus "halaman sambutan ditemukan"
else gagal "belum ada halaman sambutan. Lihat references/sambutan-dan-tour.md"; fi
if ada 'TipKit|popoverTip|Tour|(^|[^a-z])tour|[Tt]utorial' "${UI[@]}"; then lulus "tour ditemukan"
else gagal "belum ada tour tombol dan pintasan. Lihat references/sambutan-dan-tour.md"; fi
ada 'Privacy_AllFiles' "${UI[@]}" && periksa "tautan Privacy_AllFiles tidak didukung lagi mulai macOS 27.3: buka Privacy & Security dan tulis langkahnya"
ada 'kAXTrustedCheckOptionPrompt' "${UI[@]}" && periksa "kAXTrustedCheckOptionPrompt dilaporkan tidak memunculkan dialog di macOS 27.3: arahkan ke Pengaturan Sistem"

# ---------- 5. sertifikat ----------
echo "Sertifikat dan rahasia"
KUNCI="$(git ls-files 2>/dev/null | grep -iE '\.(p12|pfx|key|pem|mobileprovision|keychain(-db)?)$')"
[ -n "$KUNCI" ] || [ -d .git ] || KUNCI="$(find . -type f \( -iname '*.p12' -o -iname '*.pfx' -o -iname '*.keychain-db' \) -not -path '*/node_modules/*' 2>/dev/null)"
if [ -n "$KUNCI" ]; then gagal "berkas kunci ada di repo: $(printf '%s' "$KUNCI" | tr '\n' ' ')"; else lulus "tidak ada berkas kunci di repo"; fi
if ada 'gh[pousr]_[A-Za-z0-9]{20,}|github_pat_[A-Za-z0-9_]{20,}' '*.swift' '*.plist' '*.sh' '*.js' '*.ts' '*.json' '*.rs'; then gagal "token GitHub tertanam. Pakai repo rilis publik, lalu cabut token itu"; fi
if [ "$JENIS" = swift ]; then
  if ada 'codesign|CODE_SIGN_IDENTITY|DEVELOPMENT_TEAM' '*.sh' '*.command' 'Makefile' '*.pbxproj' '*.yml'; then
    if ada '(Signing|Developer ID|SIGN_ID|IDENTIT(Y|AS))[^=]*="?[^-" ]' '*.sh' '*.command' 'Makefile' || ada 'CODE_SIGN_IDENTITY = "?[^-"; ]' '*.pbxproj'; then lulus "identitas penanda tangan tetap"
      ada 'for [A-Za-z_]+ in "[^"]+" "' '*.sh' && ada 'find-identity' '*.sh' && periksa "ada beberapa sertifikat cadangan di skrip build: kalau yang utama tidak ada, rilis memakai sertifikat lain dan ditolak pembaru"
    else periksa "build tampaknya ditandatangani ad-hoc: update dan izin privasi tidak akan bertahan antar versi"; fi
  else gagal "tidak ada langkah penandatanganan (codesign)"; fi
fi
[ "$(uname -s)" = Darwin ] && echo "  Lanjutkan dengan: backup-keychain.sh cek \"<Nama App Signing>\""

echo
echo "== $G gagal, $P perlu diperiksa manual =="
[ "$G" -eq 0 ]
