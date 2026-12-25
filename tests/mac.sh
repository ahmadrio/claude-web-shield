# shellcheck shell=bash
# Keychain sementara untuk uji di Mac. Keychain default tidak diganti; daftar pencarian ditambah satu
# selama uji, lalu dikembalikan persis seperti semula.
KC_LAMA=(); KC_UJI=""
keychain_uji() { # path keychain sementara
  local l
  while IFS= read -r l; do
    l="${l#*\"}"; l="${l%\"*}"
    [ -f "$l" ] && KC_LAMA[${#KC_LAMA[@]}]="$l"
  done < <(security list-keychains -d user)
  [ "${#KC_LAMA[@]}" -gt 0 ] || { echo "Daftar keychain tidak terbaca, uji dibatalkan." >&2; return 1; }
  KC_UJI="$1"
  security create-keychain -p uji "$KC_UJI"
  security set-keychain-settings "$KC_UJI"
  security unlock-keychain -p uji "$KC_UJI"
  security list-keychains -d user -s "${KC_LAMA[@]}" "$KC_UJI"
  export PACE_KEYCHAIN="$KC_UJI"
}
keychain_kembali() {
  [ -n "$KC_UJI" ] || return 0
  security list-keychains -d user -s "${KC_LAMA[@]}"
  security delete-keychain "$KC_UJI" 2>/dev/null || true
  KC_UJI=""
}
