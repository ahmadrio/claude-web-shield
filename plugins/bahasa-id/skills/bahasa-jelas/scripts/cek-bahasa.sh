#!/usr/bin/env bash
# bahasa-id · cek-bahasa.sh
# Periksa tulisan bahasa Indonesia (Markdown/teks): kata tidak baku, ejaan di/ke, kata mubazir,
# bahasa informal, dan kalimat terlalu panjang. Hasilnya SARAN untuk dibaca ulang, bukan vonis.
#
#   cek-bahasa.sh file.md [file2.txt ...]
#   cat draf.txt | cek-bahasa.sh -
#   BAHASA_MAX_KATA=30 cek-bahasa.sh README.md    batas kata per kalimat (default 25)
#   BAHASA_INFORMAL=0 cek-bahasa.sh chat.txt      jangan tandai kata informal (gak, udah, aja)
#
# Frontmatter YAML, blok kode (```), kode inline (`...`), dan URL dilewati. Heading dan tabel tidak dicek panjang kalimatnya.
# kamus.tsv: pola<TAB>saran<TAB>jenis[<TAB>kecuali] — kolom "kecuali" (regex) membatalkan catatan kalau baris cocok.

DIR="$(cd "$(dirname "$0")" && pwd)"
KAMUS="$DIR/kamus.tsv"
MAX="${BAHASA_MAX_KATA:-25}"
INFORMAL="${BAHASA_INFORMAL:-1}"
[ -f "$KAMUS" ] || { echo "kamus.tsv tidak ditemukan di $DIR" >&2; exit 2; }
[ $# -gt 0 ] || { sed -n '2,11p' "$0" | sed 's/^# \{0,1\}//'; exit 2; }

TOTAL=0
for SRC in "$@"; do
  if [ "$SRC" = "-" ]; then NAME="(stdin)"; TMP="$(mktemp)"; cat > "$TMP"; FILE="$TMP"
  else NAME="$SRC"; FILE="$SRC"; [ -f "$FILE" ] || { echo "Tidak ada file: $SRC" >&2; continue; }; fi

  OUT="$(awk -F'\t' -v max="$MAX" -v informal="$INFORMAL" '
    # baca kamus
    FNR == NR {
      if ($0 ~ /^#/ || NF < 3) next
      if ($3 == "informal" && informal == "0") next
      n++; pola[n] = $1; saran[n] = $2; jenis[n] = $3; kecuali[n] = (NF >= 4 ? $4 : "")
      next
    }
    # file yang diperiksa
    {
      line = $0
      if (FNR == 1 && line ~ /^---[ \t]*$/) { infm = 1; next }   # frontmatter YAML
      if (infm) { if (line ~ /^---[ \t]*$/) infm = 0; next }
      if (line ~ /^[ \t]*```/) { incode = !incode; next }
      if (incode) next
      gsub(/`[^`]*`/, " ", line)                 # kode inline
      gsub(/https?:\/\/[^ )>\]]+/, " ", line)    # URL
      gsub(/\[[^\]]*\]\([^)]*\)/, " ", line)     # tautan markdown: buang target, sisakan sedikit
      low = tolower(line)

      for (i = 1; i <= n; i++) {
        re = "(^|[^a-z-])(" pola[i] ")([^a-z-]|$)"
        if (match(low, re) && !(kecuali[i] != "" && low ~ kecuali[i])) {
          hit = substr(line, RSTART, RLENGTH)
          gsub(/^[^A-Za-z]+|[^A-Za-z]+$/, "", hit)
          printf "%d\t%s\t%s\t%s\n", FNR, jenis[i], hit, saran[i]
          cnt++
        }
      }

      # kumpulkan paragraf untuk cek panjang kalimat (lewati heading, tabel, daftar kosong)
      if (line ~ /^[ \t]*$/ || line ~ /^[ \t]*#/ || line ~ /^[ \t]*\|/) { flush(); next }
      if (para == "") start = FNR
      para = para " " line
    }
    function flush(   k, m, s, w, parts, words, first) {
      if (para == "") return
      m = split(para, parts, /[.!?]+([ \t")]+|$)/)
      for (k = 1; k <= m; k++) {
        s = parts[k]; gsub(/^[ \t>*-]+|[ \t]+$/, "", s)
        w = split(s, words, /[ \t]+/)
        if (w > max) {
          first = s; if (length(first) > 90) first = substr(first, 1, 90) "…"
          printf "%d\tpanjang\t%d kata\t%s\n", start, w, first
          cnt++
        }
      }
      para = ""
    }
    END { flush() }
  ' "$KAMUS" "$FILE")"

  [ "$SRC" = "-" ] && rm -f "$TMP"
  echo "== $NAME =="
  if [ -z "$OUT" ]; then echo "  Tidak ada catatan."; continue; fi
  N="$(printf '%s\n' "$OUT" | grep -c .)"; TOTAL=$((TOTAL + N))
  for J in baku ejaan mubazir gaya informal asing panjang; do
    BAG="$(printf '%s\n' "$OUT" | awk -F'\t' -v j="$J" '$2 == j')"
    [ -z "$BAG" ] && continue
    case "$J" in
      baku) T="Kata tidak baku" ;; ejaan) T="Ejaan di/ke dan awalan di-" ;; mubazir) T="Kata mubazir" ;;
      gaya) T="Gaya (pertimbangkan)" ;; informal) T="Bahasa informal (hindari di tulisan resmi)" ;;
      asing) T="Campuran istilah asing" ;; panjang) T="Kalimat lebih dari $MAX kata (pecah jadi dua)" ;;
    esac
    printf '\n[%s]\n' "$T"
    printf '%s\n' "$BAG" | awk -F'\t' '{ if ($2 == "panjang") printf "  baris %s: %s · \"%s\"\n", $1, $3, $4; else printf "  baris %s: \"%s\" → %s\n", $1, $3, $4 }' | head -40
  done
  echo
done
echo "Total catatan: $TOTAL. Baca ulang konteksnya; tidak semua catatan harus diubah."
