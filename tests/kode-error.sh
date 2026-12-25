#!/usr/bin/env bash
# Uji plugins/kode-error/skills/katalog-error/scripts/kode_error.py. Berkas hasil ikut diperiksa dengan
# php/go/node/swiftc kalau tersedia di mesin ini.
set -u
REPO="$(cd "$(dirname "$0")/.." && pwd)"
INDUK="$(mktemp -d "${TMPDIR:-/tmp}/uji-kode.XXXXXX")" || exit 1
trap 'rm -rf "${INDUK:?}"' EXIT
proyek() { T="$INDUK/$1"; mkdir -p "$T"; }   # setiap skenario memakai folder sendiri
K() { python3 "$REPO/plugins/kode-error/skills/katalog-error/scripts/kode_error.py" --root "$T" "$@"; }
LULUS=0; GAGAL=0
cek() { if [ "$2" = "$3" ]; then LULUS=$((LULUS + 1)); echo "ok    $1"; else GAGAL=$((GAGAL + 1)); echo "GAGAL $1 (harap: $2, dapat: $3)"; fi; }
isi() { grep -qF "$2" "$T/$1" && echo ya || echo tidak; }

proyek web
K cek >/dev/null 2>&1; cek "tanpa katalog: diberi tahu" 2 "$?"
K init --awalan kos >/dev/null 2>&1; cek "awalan salah ditolak" 2 "$?"
K init --awalan KOS --nama "Kost Malang" >/dev/null; cek "init" 0 "$?"
cek "dokumentasi dibuat" ya "$(isi docs/KODE-ERROR.md '**KOS-2001**')"
K cek >/dev/null; cek "katalog baru lolos cek" 0 "$?"
K init --awalan KOS >/dev/null 2>&1; cek "init kedua tidak menimpa" 2 "$?"

cek "nomor berikutnya dipilih otomatis" "KOS-3003 KAMAR_PENUH" "$(K tambah KAMAR_PENUH --jenis 3 --http 409 --pesan "Kamar sudah penuh." --penyebab "Kuota habis" --solusi "Pilih kamar lain" | sed -n 1p)"
K tambah KAMAR_PENUH --jenis 3 --pesan a --penyebab b --solusi c >/dev/null 2>&1; cek "kunci ganda ditolak" 2 "$?"
K pensiunkan KOS-3003 --alasan "digabung" >/dev/null
cek "nomor pensiun tidak dipakai ulang" "KOS-3004 KAMAR_HABIS" "$(K tambah KAMAR_HABIS --jenis 3 --http 409 --pesan "Kamar \"A|1\" habis, bayar \$5." --penyebab "Kuota habis" --solusi "Pilih kamar lain's" | sed -n 1p)"
cek "cari menjelaskan kode pensiun" ya "$(K cari 3003 | grep -q 'sudah tidak dipakai' && echo ya || echo tidak)"

for x in "ts src/lib/kode-error.ts" "php app/Enums/KodeError.php" "go internal/galat/kode.go" "swift Sources/KodeError.swift"; do
  # shellcheck disable=SC2086
  K buat $x >/dev/null; cek "buat ${x%% *}" 0 "$?"
done
K cek >/dev/null; cek "setelah buat tetap lolos" 0 "$?"
cek "penyebab teknis tidak ikut ke klien" tidak "$(isi src/lib/kode-error.ts 'rate limit')"
cek "namespace PHP dari folder" ya "$(isi app/Enums/KodeError.php 'namespace App\Enums;')"
if command -v php >/dev/null; then
  cek "PHP dijalankan" 'KOS-3004|409|Kamar "A|1" habis, bayar $5.' "$(php -r 'require $argv[1]; $k=App\Enums\KodeError::KamarHabis; echo $k->value,"|",$k->http(),"|",$k->pesan();' "$T/app/Enums/KodeError.php")"
fi
if command -v go >/dev/null; then
  cek "Go rapi menurut gofmt" "" "$(gofmt -l "$T/internal/galat")"
  printf 'module galat\ngo 1.21\n' > "$T/internal/galat/go.mod"
  (cd "$T/internal/galat" && go vet ./...); cek "Go sah" 0 "$?"
fi
if node --experimental-strip-types -e 0 2>/dev/null; then
  cek "TypeScript dijalankan" 'KOS-3004 Kamar "A|1" habis, bayar $5.' "$(node --experimental-strip-types --no-warnings --input-type=module -e 'const {KODE_ERROR:k}=await import(process.argv[1]); console.log(k.KAMAR_HABIS.kode,k.KAMAR_HABIS.pesan)' "$T/src/lib/kode-error.ts")"
fi
if command -v swiftc >/dev/null; then
  mkdir "$INDUK/swift"; printf 'print(KodeError.kamarHabis.localizedDescription)\n' > "$INDUK/swift/main.swift"
  swiftc -module-cache-path "$INDUK/modul" -swift-version 6 -o "$INDUK/swift/uji" "$T/Sources/KodeError.swift" "$INDUK/swift/main.swift"
  cek "Swift dijalankan" 'Kamar "A|1" habis, bayar $5. (KOS-3004)' "$("$INDUK/swift/uji")"
fi

echo 'throw new Error("KOS-3999"); throw KODE_ERROR.LOGIN_SALAH; // KOS-3003' > "$T/src/a.ts"
KELUAR="$(K cek)"; cek "kode tak terdaftar di sumber ketahuan" 1 "$?"
cek "lokasi file disebut" ya "$(grep -q 'src/a.ts:1: KOS-3999 tidak ada' <<<"$KELUAR" && echo ya || echo tidak)"
cek "kode pensiun di sumber ketahuan" ya "$(grep -q 'KOS-3003 sudah pensiun' <<<"$KELUAR" && echo ya || echo tidak)"
echo 'throw KODE_ERROR.LOGIN_SALAH;' > "$T/src/a.ts"
KELUAR="$(K cek)"; cek "sumber yang benar lolos" 0 "$?"
cek "kunci yang dipakai tidak dianggap menganggur" tidak "$(grep -q 'Belum dipakai.*KOS-2001' <<<"$KELUAR" && echo ya || echo tidak)"
echo "diedit manual" >> "$T/docs/KODE-ERROR.md"
K cek >/dev/null; cek "dokumentasi basi ketahuan" 1 "$?"
K sinkron >/dev/null; K cek >/dev/null; cek "sinkron memperbaikinya" 0 "$?"
python3 - "$T/errors.json" <<'P'
import sys
p = sys.argv[1]
s = open(p, encoding="utf-8").read()
open(p, "w", encoding="utf-8").write(s.replace('"3001": {', '"3002": {', 1))
P
K cek >/dev/null 2>&1; cek "nomor ganda di JSON ketahuan" 2 "$?"

proyek macos
K init --awalan NDL --preset macos >/dev/null && K cek >/dev/null; cek "preset macos" 0 "$?"
KODE="$(grep -oE 'Masalah\([0-9]{4}|Kode [0-9]{4}\)' "$REPO/plugins/macos-app/skills/macos-standar/templates/PembaruOtomatis.swift" | grep -oE '[0-9]{4}' | sort -u)"
cek "semua kode PembaruOtomatis ada di preset" "" "$(for n in $KODE; do grep -q "\"$n\"" "$T/errors.json" || echo "$n"; done)"
proyek mobile
K init --awalan APP --preset mobile >/dev/null && K cek >/dev/null; cek "preset mobile" 0 "$?"

echo; echo "kode-error: $LULUS lulus, $GAGAL gagal"
[ "$GAGAL" -eq 0 ]
