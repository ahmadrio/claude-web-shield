#!/usr/bin/env bash
# macos-app · buat-sertifikat.sh
# Buat sertifikat penanda tangan self-signed untuk satu aplikasi macOS, lalu langsung
# cadangkan (terenkripsi) ke iCloud Drive. Sekali per aplikasi, dipakai di semua versi.
#
#   buat-sertifikat.sh "Nama App Signing"
#
# Sertifikat yang sama di setiap versi membuat auto-update diterima dan izin privasi
# (Accessibility, Screen Recording, dll.) tidak perlu diberikan ulang.
set -euo pipefail
umask 077

NAMA="${1:-}"
case "$NAMA" in ""|-*|*[!A-Za-z0-9\ ._-]*) echo 'Pakai: buat-sertifikat.sh "Nama App Signing" (huruf, angka, spasi, titik, strip)' >&2; exit 2 ;; esac
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
KEYCHAIN="${PACE_KEYCHAIN:-$HOME/Library/Keychains/login.keychain-db}"
OPENSSL=/usr/bin/openssl   # LibreSSL bawaan macOS menulis .p12 yang bisa dibaca `security import`

command -v security >/dev/null 2>&1 || { echo "Hanya untuk macOS." >&2; exit 1; }
# Semua keychain diperiksa, supaya tidak ada dua sertifikat bernama sama.
if grep -qF "\"$NAMA\"" <<<"$(security find-identity -p codesigning; security find-identity -p codesigning "$KEYCHAIN")"; then
  echo "\"$NAMA\" sudah ada. Membuat yang baru akan memutus auto-update pengguna lama." >&2
  exit 1
fi
# Cadangan harus bisa dibuat SEBELUM kuncinya ada.
bash "$HERE/backup-keychain.sh" siap

# Kunci privat hanya ada di folder ini, dan folder ini dihapus saat skrip selesai.
W="$(mktemp -d "${TMPDIR:-/tmp}/buat-sertifikat.XXXXXX")"
trap 'rm -rf "${W:?}"' EXIT
cat > "$W/cert.cnf" <<EOF
[req]
distinguished_name = dn
prompt = no
x509_extensions = ext
[dn]
CN = $NAMA
[ext]
basicConstraints = critical, CA:false
keyUsage = critical, digitalSignature
extendedKeyUsage = critical, codeSigning
subjectKeyIdentifier = hash
EOF
"$OPENSSL" req -x509 -newkey rsa:3072 -nodes -sha256 -days 7300 \
  -config "$W/cert.cnf" -keyout "$W/key.pem" -out "$W/cert.pem" 2>/dev/null
"$OPENSSL" rand -hex 24 > "$W/sandi"
"$OPENSSL" pkcs12 -export -inkey "$W/key.pem" -in "$W/cert.pem" -name "$NAMA" -passout "file:$W/sandi" -out "$W/id.p12"
SHA1="$("$OPENSSL" x509 -in "$W/cert.pem" -noout -fingerprint -sha1 | sed 's/.*=//; s/://g')"

# Dicadangkan dulu, baru dipasang: tidak pernah ada sertifikat aktif tanpa cadangan.
bash "$HERE/backup-keychain.sh" simpan-p12 "$W/id.p12" "$W/sandi" "$NAMA" "$SHA1"
security import "$W/id.p12" -k "$KEYCHAIN" -f pkcs12 -P "$(cat "$W/sandi")" -T /usr/bin/codesign >/dev/null

echo "Sertifikat dibuat: $NAMA"
echo "SHA-1: $SHA1   (berlaku 20 tahun; tulis di skrip build sebagai identitas rilis)"
echo "Saat pertama dipakai, macOS meminta izin untuk codesign: isi password login, pilih Always Allow."
