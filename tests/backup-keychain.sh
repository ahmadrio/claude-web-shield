#!/usr/bin/env bash
# Uji backup-keychain.sh dan buat-sertifikat.sh.
# Linux: memakai tiruan `security`. macOS: memakai `security` asli dengan keychain sementara (hanya di CI,
# karena keychain default diganti selama uji).
set -u
REPO="$(cd "$(dirname "$0")/.." && pwd)"
B="$REPO/plugins/macos-app/skills/backup-keychain/scripts/backup-keychain.sh"
C="$REPO/plugins/macos-app/skills/backup-keychain/scripts/buat-sertifikat.sh"
T="$(mktemp -d "${TMPDIR:-/tmp}/uji-keychain.XXXXXX")"
trap 'rm -rf "${T:?}"' EXIT
LULUS=0; GAGAL=0
cek() { if [ "$2" = "$3" ]; then LULUS=$((LULUS + 1)); echo "ok    $1"; else GAGAL=$((GAGAL + 1)); echo "GAGAL $1 (harap: $2, dapat: $3)"; fi; }
ada() { [ -e "$1" ] && echo ya || echo tidak; }

export PACE_KEYCHAIN_BACKUP_DIR="$T/iCloud Drive/Backup Keychain"
RAHASIA="kata-sandi-uji-yang-panjang"
if [ "$(uname -s)" = Darwin ]; then
  [ "${CI:-}" = true ] || { echo "Di macOS uji ini hanya dijalankan di CI."; exit 0; }
  export PACE_KEYCHAIN="$T/uji.keychain-db"
  security create-keychain -p uji "$PACE_KEYCHAIN"
  security set-keychain-settings "$PACE_KEYCHAIN"
  security unlock-keychain -p uji "$PACE_KEYCHAIN"
  security list-keychains -d user -s "$PACE_KEYCHAIN"
  security default-keychain -d user -s "$PACE_KEYCHAIN"
else
  export STUB_DIR="$T/stub" PATH="$REPO/tests/stub:$PATH" PACE_KEYCHAIN="$T/login.keychain-db"
  head -c 60000 /dev/urandom > "$PACE_KEYCHAIN"
fi

bash "$C" "Uji Signing" >/dev/null 2>&1; cek "sertifikat ditolak kalau cadangan belum siap" 2 "$?"
bash "$B" cadangkan >/dev/null 2>&1; cek "cadangkan tanpa kata sandi ditolak" 2 "$?"
bash "$B" siapkan </dev/null >/dev/null 2>&1; cek "siapkan menolak dijalankan tanpa terminal" 1 "$?"
security add-generic-password -a "${USER:-$(id -un)}" -s pace-keychain-backup -w "$RAHASIA"

bash "$C" 'jahat"; rm -rf /' >/dev/null 2>&1; cek "nama sertifikat aneh ditolak" 2 "$?"
KELUAR="$(bash "$C" "Uji Signing" 2>&1)"; KODE=$?
echo "$KELUAR" | sed 's/^/      /'
cek "sertifikat dibuat" 0 "$KODE"
F="$(find "$PACE_KEYCHAIN_BACKUP_DIR" -name 'sertifikat-Uji-Signing-*.tar.enc')"
cek "cadangan sertifikat ada di folder tujuan" ya "$(ada "$F")"
cek "sertifikat ganda ditolak" 1 "$(bash "$C" "Uji Signing" >/dev/null 2>&1; echo $?)"
bash "$B" cek "Uji Signing" >/dev/null; cek "cek: sudah dicadangkan" 0 "$?"

KELUAR="$(bash "$B" cadangkan 2>&1)"; KODE=$?
echo "$KELUAR" | sed 's/^/      /'
cek "keychain utuh dicadangkan" 0 "$KODE"
bash "$B" uji >/dev/null; cek "cadangan bisa dibuka" 0 "$?"
K="$(find "$PACE_KEYCHAIN_BACKUP_DIR" -name 'keychain-*.tar.enc')"
cek "nama sertifikat terdaftar di keterangan" ya "$(grep -q 'Uji Signing' "$K.txt" && echo ya || echo tidak)"
cek "kata sandi tidak bocor ke berkas atau layar" tidak "$( { cat "$PACE_KEYCHAIN_BACKUP_DIR"/*.txt; echo "$KELUAR"; } | grep -q "$RAHASIA" && echo ya || echo tidak)"
cek "isi cadangan tidak terbaca" tidak "$(LC_ALL=C grep -qaE 'PRIVATE KEY|BACA-SAYA|login.keychain-db' "$F" "$K" && echo ya || echo tidak)"
cek "izin berkas hanya untuk pemilik" "-rw-------" "$(ls -l "$K" | cut -c1-10)"

# Memulihkan dengan perintah openssl yang tertulis di keterangan, tanpa skrip.
mkdir "$T/manual"
PERINTAH="$(sed -n 's/^  \(openssl enc .*\) -in .*/\1/p' "$F.txt")"
(cd "$T/manual" && $PERINTAH -pass "pass:$RAHASIA" -in "$F" | tar -xf -)
openssl pkcs12 -in "$T/manual/sertifikat.p12" -passin "file:$T/manual/sandi-p12.txt" -nodes 2>/dev/null > "$T/kunci.pem" \
  || openssl pkcs12 -legacy -in "$T/manual/sertifikat.p12" -passin "file:$T/manual/sandi-p12.txt" -nodes 2>/dev/null > "$T/kunci.pem"
cek "kunci privat kembali utuh tanpa skrip" ya "$(grep -q 'PRIVATE KEY' "$T/kunci.pem" && echo ya || echo tidak)"
bash "$B" pulihkan "$(basename "$K")" "$T/pulih dari cadangan" >/dev/null; cek "pulihkan" 0 "$?"
cek "salinan keychain sama dengan aslinya" ya "$(cmp -s "$T/pulih dari cadangan/login.keychain-db" "$PACE_KEYCHAIN" && echo ya || echo tidak)"

# Berkas rusak harus ketahuan.
cp "$K" "$T/rusak.tar.enc"; printf 'xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx' | dd of="$T/rusak.tar.enc" bs=1 seek=5000 conv=notrunc 2>/dev/null
bash "$B" uji "$T/rusak.tar.enc" >/dev/null 2>&1; cek "berkas rusak terdeteksi" 1 "$?"

# Hanya cadangan keychain lama yang dirapikan.
for i in 1 2 3 4; do echo x > "$PACE_KEYCHAIN_BACKUP_DIR/keychain-2020010$i-000000.tar.enc"; done
echo milik-user > "$PACE_KEYCHAIN_BACKUP_DIR/catatan.txt"
sleep 1; PACE_KEYCHAIN_BACKUP_KEEP=2 bash "$B" cadangkan >/dev/null 2>&1
cek "menyimpan sejumlah cadangan terbaru" 2 "$(find "$PACE_KEYCHAIN_BACKUP_DIR" -name 'keychain-*.tar.enc' | grep -c .)"
cek "cadangan sertifikat dan berkas user tetap ada" "ya ya" "$(ada "$F") $(ada "$PACE_KEYCHAIN_BACKUP_DIR/catatan.txt")"

if [ "$(uname -s)" != Darwin ]; then
  echo "AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA|Lama Signing" >> "$STUB_DIR/identitas"
  bash "$B" cek >/dev/null; cek "cek: sertifikat lama belum dicadangkan" 1 "$?"
  bash "$B" cadangkan >/dev/null; bash "$B" cek >/dev/null; cek "cek: salinan keychain saja belum cukup" 1 "$?"
  STUB_TOLAK=1 bash "$B" cadangkan --p12 >/dev/null 2>&1; cek "ekspor .p12 ditolak: dilaporkan gagal" 1 "$?"
  sleep 1; bash "$B" cadangkan --p12 >/dev/null; cek "cadangkan --p12" 0 "$?"
  bash "$B" cek >/dev/null; cek "cek: semua sudah dicadangkan" 0 "$?"
fi

echo; echo "backup-keychain: $LULUS lulus, $GAGAL gagal"
[ "$GAGAL" -eq 0 ]
