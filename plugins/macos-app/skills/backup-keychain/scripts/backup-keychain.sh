#!/usr/bin/env bash
# macos-app · backup-keychain.sh
# Cadangkan Keychain macOS (terutama sertifikat penanda tangan aplikasi) ke iCloud Drive, terenkripsi.
#
#   backup-keychain.sh siapkan              buat kata sandi cadangan (sekali; dijalankan USER di Terminal)
#   backup-keychain.sh cadangkan            cadangkan login keychain utuh (tanpa dialog)
#   backup-keychain.sh cadangkan --p12      + ekspor semua sertifikat sebagai .p12 (macOS meminta izin per kunci)
#                                           wajib sekali untuk sertifikat yang sudah ada
#   backup-keychain.sh cek [nama ...]       apakah setiap sertifikat sudah dicadangkan? (exit 1 kalau belum)
#   backup-keychain.sh uji [berkas]         buka cadangan terbaru dan cocokkan checksum-nya
#   backup-keychain.sh pulihkan <berkas> [folder]   buka cadangan ke folder (dijalankan USER di Terminal)
#
# Lokasi: iCloud Drive/Backup Keychain. Ubah dengan PACE_KEYCHAIN_BACKUP_DIR.
# Jumlah cadangan keychain yang disimpan: 10 terbaru (PACE_KEYCHAIN_BACKUP_KEEP). Cadangan sertifikat tidak pernah dihapus.
# Enkripsi: AES-256, kunci dari kata sandi lewat PBKDF2-SHA256 600.000 putaran. Isi rahasia tidak pernah dicetak ke layar.
set -euo pipefail
umask 077

ICLOUD="$HOME/Library/Mobile Documents/com~apple~CloudDocs"
TUJUAN="${PACE_KEYCHAIN_BACKUP_DIR:-$ICLOUD/Backup Keychain}"
KEYCHAIN="${PACE_KEYCHAIN:-$HOME/Library/Keychains/login.keychain-db}"
SIMPAN="${PACE_KEYCHAIN_BACKUP_KEEP:-10}"
LAYANAN="${PACE_KEYCHAIN_SERVICE:-pace-keychain-backup}"   # diganti hanya oleh tests/
AKUN="${USER:-$(id -un)}"
OPENSSL=/usr/bin/openssl
ENKRIP=(-aes-256-cbc -pbkdf2 -iter 600000 -md sha256)
SENDIRI="${BASH_SOURCE[0]}"

gagal() { echo "GAGAL: $*" >&2; exit 1; }
sha() { shasum -a 256 "$1" | cut -d' ' -f1; }

command -v security >/dev/null 2>&1 || gagal "skrip ini hanya untuk macOS"

TMP=""
bersih() { [ -z "$TMP" ] || rm -rf "${TMP:?}"; }
trap bersih EXIT
folder_sementara() { TMP="$(mktemp -d "${TMPDIR:-/tmp}/backup-keychain.XXXXXX")"; mkdir "$TMP/isi"; }

sandi() { security find-generic-password -a "$AKUN" -s "$LAYANAN" -w 2>/dev/null || true; }
wajib_sandi() {
  SANDI="$(sandi)"
  [ -n "$SANDI" ] || {
    echo "Kata sandi cadangan belum dibuat. Minta user menjalankan ini di Terminal (jangan lewat chat):" >&2
    echo "  bash \"$SENDIRI\" siapkan" >&2
    exit 2
  }
}
wajib_tujuan() {
  if [ -z "${PACE_KEYCHAIN_BACKUP_DIR:-}" ] && [ ! -d "$ICLOUD" ]; then
    gagal "iCloud Drive belum aktif di Mac ini. Nyalakan di System Settings > Apple Account > iCloud > Drive."
  fi
  mkdir -p "$TUJUAN" || gagal "tidak bisa menulis ke $TUJUAN (izinkan akses iCloud Drive untuk Terminal/Claude di Privacy & Security > Files & Folders)"
}

# Sertifikat penanda tangan yang punya kunci privat: "SHA1<TAB>nama", tanpa duplikat.
sertifikat() {
  security find-identity -p codesigning "$KEYCHAIN" 2>/dev/null \
    | sed -n 's/^ *[0-9]*) \([0-9A-F]\{40\}\) "\(.*\)".*$/\1	\2/p' | sort -u
}

# kunci <folder-isi> <berkas-tujuan>: arsipkan, enkripsi, buka lagi untuk memastikan utuh, baru beri nama akhir.
kunci() {
  local isi="$1" tujuan="$2" sebagian
  sebagian="$(dirname "$tujuan")/.sebagian-$$-$(basename "$tujuan")"
  (cd "$isi" && find . -type f ! -name CHECKSUM -exec shasum -a 256 {} + > CHECKSUM)
  tar -C "$isi" -cf - . | PACE_KC="$SANDI" "$OPENSSL" enc "${ENKRIP[@]}" -salt -pass env:PACE_KC -out "$sebagian" \
    || { rm -f "$sebagian"; gagal "enkripsi gagal"; }
  buka "$sebagian" "$TMP/periksa" || { rm -f "$sebagian"; gagal "cadangan tidak bisa dibuka lagi, jadi tidak disimpan"; }
  rm -rf "$TMP/periksa"
  mv "$sebagian" "$tujuan"
}
# buka <berkas> <folder>: dekripsi, ekstrak, cocokkan checksum.
buka() {
  mkdir -p "$2"
  PACE_KC="$SANDI" "$OPENSSL" enc -d "${ENKRIP[@]}" -pass env:PACE_KC -in "$1" 2>/dev/null | tar -C "$2" -xf - 2>/dev/null || return 1
  (cd "$2" && shasum -a 256 -c CHECKSUM >/dev/null 2>&1)
}

# Keterangan di sebelah cadangan. Tidak rahasia: nama sertifikat, sidik jari, dan cara memulihkan.
keterangan() { # berkas daftar-sertifikat
  {
    echo "Cadangan : $(basename "$1")"
    echo "Dibuat   : $(date '+%Y-%m-%d %H:%M:%S %z')"
    echo "Mac      : $(scutil --get ComputerName 2>/dev/null || hostname)"
    echo "SHA-256  : $(sha "$1")"
    echo
    echo "Sertifikat di dalamnya:"
    if [ -s "$2" ]; then sed 's/^/  /' "$2"; else echo "  (tidak ada)"; fi
    echo
    echo "Memulihkan (butuh kata sandi cadangan, simpan di aplikasi Passwords atau password manager):"
    echo "  bash backup-keychain.sh pulihkan \"$(basename "$1")\""
    echo "Tanpa skrip, di Mac atau Linux mana pun:"
    echo "  openssl enc -d ${ENKRIP[*]} -in \"$(basename "$1")\" | tar -xf -"
  } > "$1.txt"
}

petunjuk_isi() {
  cat > "$1/BACA-SAYA.txt" <<'EOF'
Folder ini berisi salah satu dari:
  sertifikat.p12     sertifikat penanda tangan aplikasi, sandinya ada di sandi-p12.txt
  login.keychain-db  salinan login keychain, terbuka dengan password login Mac lama

Memasang sertifikat di Mac baru:
  security import sertifikat.p12 -k ~/Library/Keychains/login.keychain-db -P "$(cat sandi-p12.txt)" -T /usr/bin/codesign

Membuka keychain lama: salin login.keychain-db dengan nama lain (misalnya lama.keychain-db),
klik dua kali supaya muncul di Keychain Access, lalu buka dengan password login Mac lama.
Jangan menimpa login.keychain-db milik Mac baru.

Hapus folder ini setelah selesai: isinya tidak terenkripsi.
EOF
}

case "${1:-}" in
  siapkan)
    [ -t 0 ] || gagal "jalankan langsung di Terminal, supaya kata sandinya tidak lewat chat atau riwayat perintah"
    if [ -n "$(sandi)" ]; then
      echo "Kata sandi cadangan sudah ada. Kalau diganti, cadangan lama tetap memakai kata sandi lama."
      printf 'Ganti? [y/N] '; read -r j; case "$j" in y|Y) ;; *) exit 0 ;; esac
    fi
    echo "Buat kata sandi cadangan, minimal 14 karakter dan bukan password login Mac."
    echo "PENTING: simpan juga di aplikasi Passwords atau password manager. Kalau Mac ini rusak dan"
    echo "kata sandinya hilang, cadangan tidak bisa dibuka oleh siapa pun."
    # -w tanpa nilai: macOS sendiri yang menanyakannya, jadi tidak tampil di daftar proses.
    security add-generic-password -U -a "$AKUN" -s "$LAYANAN" -l "Kata sandi Backup Keychain" -w
    SANDI="$(sandi)"
    if [ "${#SANDI}" -lt 14 ]; then
      security delete-generic-password -a "$AKUN" -s "$LAYANAN" >/dev/null 2>&1 || true
      gagal "kata sandi kurang dari 14 karakter, tidak disimpan. Ulangi."
    fi
    echo "Tersimpan. Lanjutkan dengan: bash \"$SENDIRI\" cadangkan --p12" ;;

  cadangkan)
    P12=""; [ "${2:-}" = "--p12" ] && P12=1
    wajib_sandi; wajib_tujuan; folder_sementara
    [ -f "$KEYCHAIN" ] || gagal "keychain tidak ditemukan: $KEYCHAIN"
    sertifikat > "$TMP/daftar"
    # Keychain bisa berubah saat disalin: ulangi sampai salinannya sama dengan aslinya.
    for i in 1 2 3; do
      cp "$KEYCHAIN" "$TMP/isi/login.keychain-db"
      [ "$(sha "$KEYCHAIN")" = "$(sha "$TMP/isi/login.keychain-db")" ] && break
      [ "$i" -lt 3 ] || gagal "keychain terus berubah saat disalin, coba lagi"
      sleep 1
    done
    petunjuk_isi "$TMP/isi"
    CAP="$(date +%Y%m%d-%H%M%S)"
    kunci "$TMP/isi" "$TUJUAN/keychain-$CAP.tar.enc"
    keterangan "$TUJUAN/keychain-$CAP.tar.enc" "$TMP/daftar"
    # Hanya cadangan keychain buatan skrip ini yang dirapikan.
    find "$TUJUAN" -maxdepth 1 -type f -name 'keychain-[0-9]*.tar.enc' | sort -r | tail -n "+$((SIMPAN + 1))" \
      | while IFS= read -r f; do rm -f "$f" "$f.txt"; done
    echo "Tersimpan dan sudah diuji buka: $TUJUAN/keychain-$CAP.tar.enc"
    if [ -n "$P12" ]; then
      rm -rf "$TMP/isi"; mkdir "$TMP/isi"
      echo "macOS akan meminta izin untuk setiap kunci. Isi password login, lalu pilih Allow (bukan Always Allow)."
      "$OPENSSL" rand -hex 24 > "$TMP/isi/sandi-p12.txt"
      if ! security export -k "$KEYCHAIN" -t identities -f pkcs12 -P "$(cat "$TMP/isi/sandi-p12.txt")" -o "$TMP/isi/sertifikat.p12" >/dev/null 2>&1 \
         || [ ! -s "$TMP/isi/sertifikat.p12" ]; then
        gagal "ekspor sertifikat ditolak atau dibatalkan. Salinan keychain di atas tetap tersimpan, tetapi sertifikatnya belum punya cadangan .p12."
      fi
      petunjuk_isi "$TMP/isi"
      kunci "$TMP/isi" "$TUJUAN/sertifikat-semua-$CAP.tar.enc"
      keterangan "$TUJUAN/sertifikat-semua-$CAP.tar.enc" "$TMP/daftar"
      echo "$(grep -c . "$TMP/daftar" || true) sertifikat tersimpan: $TUJUAN/sertifikat-semua-$CAP.tar.enc"
    fi ;;

  simpan-p12) # internal, dipakai buat-sertifikat.sh: simpan-p12 <berkas.p12> <berkas-sandi> <nama> <sha1>
    [ $# -eq 5 ] || exit 2
    wajib_sandi; wajib_tujuan; folder_sementara
    cp "$2" "$TMP/isi/sertifikat.p12"; cp "$3" "$TMP/isi/sandi-p12.txt"
    petunjuk_isi "$TMP/isi"
    printf '%s\t%s\n' "$5" "$4" > "$TMP/daftar"
    NAMA="sertifikat-$(printf '%s' "$4" | tr -cs 'A-Za-z0-9' '-' | sed 's/-$//')-$(printf '%s' "$5" | cut -c1-8).tar.enc"
    kunci "$TMP/isi" "$TUJUAN/$NAMA"
    keterangan "$TUJUAN/$NAMA" "$TMP/daftar"
    echo "Cadangan sertifikat: $TUJUAN/$NAMA" ;;

  siap) wajib_sandi; wajib_tujuan ;; # internal: gagal kalau cadangan belum bisa dibuat

  cek)
    shift; folder_sementara; sertifikat > "$TMP/daftar"
    BELUM=0; ADA=0
    while IFS="$(printf '\t')" read -r h n; do
      [ -n "$h" ] || continue
      if [ $# -gt 0 ]; then cocok=""; for c in "$@"; do [ "$c" = "$n" ] && cocok=1; done; [ -n "$cocok" ] || continue; fi
      ADA=$((ADA + 1)); di=""
      # Hanya .p12 yang dihitung: salinan keychain masih bergantung pada password login Mac lama.
      for t in "$TUJUAN"/sertifikat-*.tar.enc.txt; do
        [ -f "$t" ] && [ -e "${t%.txt}" ] && grep -qF "$h" "$t" && di="$(basename "${t%.txt}")"
      done
      if [ -n "$di" ]; then echo "SUDAH  $n  ($di)"; else echo "BELUM  $n  ($h)"; BELUM=$((BELUM + 1)); fi
    done < "$TMP/daftar"
    if [ "$ADA" -eq 0 ]; then echo "Tidak ada sertifikat penanda tangan${1:+ bernama \"$*\"} di keychain ini."; [ $# -eq 0 ]; exit; fi
    if [ "$BELUM" -gt 0 ]; then
      echo; echo "$BELUM sertifikat belum dicadangkan. Kalau hilang, pengguna tidak bisa menerima update otomatis lagi."
      echo "Jalankan: bash \"$SENDIRI\" cadangkan --p12"
      exit 1
    fi
    if [ -z "$(find "$TUJUAN" -maxdepth 1 -name 'keychain-[0-9]*.tar.enc' -mtime -30 2>/dev/null | head -1)" ]; then
      echo; echo "Catatan: cadangan keychain utuh belum ada atau sudah lebih dari 30 hari. Jalankan: cadangkan"
    fi ;;

  uji)
    wajib_sandi; folder_sementara
    B="${2:-}"
    if [ -z "$B" ]; then
      for f in "$TUJUAN"/*.tar.enc; do [ -f "$f" ] && { [ -z "$B" ] || [ "$f" -nt "$B" ]; } && B="$f"; done
    fi
    [ -f "$B" ] || gagal "belum ada cadangan di $TUJUAN"
    buka "$B" "$TMP/periksa" || gagal "tidak bisa dibuka atau isinya rusak: $B"
    echo "Utuh: $(basename "$B")"; (cd "$TMP/periksa" && for f in *; do case "$f" in CHECKSUM|sandi*) ;; *) echo "  $f" ;; esac; done) ;;

  pulihkan)
    B="${2:-}"; [ -f "$B" ] || B="$TUJUAN/${2:-}"
    [ -f "$B" ] || gagal "berkas cadangan tidak ditemukan: ${2:-(kosong)}"
    SANDI="$(sandi)"
    if [ -z "$SANDI" ]; then
      [ -t 0 ] || gagal "jalankan di Terminal supaya kata sandi bisa diketik"
      printf 'Kata sandi cadangan: '; read -rs SANDI; echo
    fi
    KE="${3:-$HOME/Desktop/Pemulihan Keychain $(date +%Y%m%d-%H%M%S)}"
    [ ! -e "$KE" ] || gagal "folder sudah ada: $KE"
    folder_sementara
    buka "$B" "$TMP/periksa" || gagal "kata sandi salah atau berkas rusak"
    mkdir -p "$KE" && cp -R "$TMP/periksa/." "$KE/"
    echo "Terbuka di: $KE"
    echo "Ikuti BACA-SAYA.txt di dalamnya. HAPUS folder itu setelah selesai: isinya tidak terenkripsi." ;;

  *) sed -n '2,15p' "$SENDIRI" | sed 's/^# \{0,1\}//'; [ -z "${1:-}" ] || [ "$1" = "-h" ] || [ "$1" = "--help" ] || exit 2 ;;
esac
