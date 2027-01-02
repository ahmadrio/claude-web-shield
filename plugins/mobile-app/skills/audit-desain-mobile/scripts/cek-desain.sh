#!/usr/bin/env bash
# mobile-app · cek-desain.sh
# Cari kekurangan desain yang terlihat dari kode aplikasi Android (Compose), iPhone (SwiftUI/UIKit), Flutter,
# dan React Native. Hanya membaca berkas, jalan di macOS dan Linux.
#
#   cek-desain.sh [folder-proyek]
#
# LULUS / GAGAL (hampir pasti kekurangan) / PERIKSA (kandidat, baca kodenya dulu).
# Exit: 0 tanpa GAGAL, 1 ada GAGAL, 2 bukan proyek mobile.
set -u
ROOT="${1:-.}"
[ -d "$ROOT" ] || { echo "Folder tidak ditemukan: $ROOT" >&2; exit 2; }
cd "$ROOT" || exit 2
MIN_TARGET=36
G=0; P=0
lulus() { printf '  LULUS    %s\n' "$1"; }
gagal() { printf '  GAGAL    %s\n' "$1"; G=$((G + 1)); }
periksa() { printf '  PERIKSA  %s\n' "$1"; P=$((P + 1)); }

BUANG=(-name .git -o -name node_modules -o -name .build -o -name build -o -name dist -o -name DerivedData -o -name Pods -o -name Carthage -o -name .gradle -o -name .dart_tool -o -name vendor -o -name docs -o -iname '*tests' -o -name test -o -name androidTest)
# Berkas tema boleh berisi kode warna dan ukuran huruf.
TEMA='(^|/)([Tt]hemes?|[Tt]ema|[Tt]okens?)/|(Colors?|ColorSets?|Theme|Type|Typography|Palette|Warna|Tema|Huruf|Tokens?|colors?|theme|typography|palette|warna|tema|huruf|tokens?)\.(kt|swift|dart|tsx?|jsx?):'
berkas() { find . \( -type d \( "${BUANG[@]}" \) \) -prune -o -type f \( "$@" \) -print0 2>/dev/null; }
# cari <regex> <pola nama...>: baris yang cocok, komentar diabaikan
cari() {
  local re="$1" a=() n; shift
  for n in "$@"; do [ "${#a[@]}" -gt 0 ] && a+=(-o); a+=(-name "$n"); done
  berkas "${a[@]}" | xargs -0 grep -HnE -- "$re" /dev/null 2>/dev/null | grep -vE '^[^:]+:[0-9]+:[[:space:]]*(//|#|\*|/\*|<!--)' || true
}
ada() { [ -n "$(cari "$@")" ]; }
luar_tema() { grep -vE "$TEMA" || true; }
# lapor <gagal|periksa> <pesan> <baris temuan>: jumlah dan contoh pertama, diam kalau tidak ada temuan
lapor() {
  [ -n "$3" ] || return 1
  "$1" "$2 ($(printf '%s\n' "$3" | grep -c .) tempat, contoh: $(printf '%s\n' "$3" | head -n 1 | cut -d: -f1,2))"
}
# tombol_tanpa_nama <pola pembuka> <pola ikon> <pola nama> <pola berkas>: ikon di dalam tombol yang tidak punya nama
tombol_tanpa_nama() {
  berkas -name "$4" | xargs -0 awk -v buka="$1" -v ikon="$2" -v nama="$3" '
    function tutup() { if (sisa > 0 && lihat && !punya) print berkasnya ":" mulai ": tombol ikon"; sisa = 0 }
    FNR == 1 { tutup() }
    $0 ~ /^[[:space:]]*\/\// { next }
    $0 ~ buka { tutup(); berkasnya = FILENAME; mulai = FNR; sisa = 9; lihat = 0; punya = 0 }
    sisa > 0 { if ($0 ~ ikon) lihat = 1; if ($0 ~ nama) punya = 1; sisa--; if (sisa == 0) { sisa = 1; tutup() } }
    END { tutup() }' /dev/null 2>/dev/null
}
nilai_plist() { # kunci → semua nilai di berkas .plist (kunci dan nilai bisa beda baris)
  berkas -name '*.plist' | while IFS= read -r -d '' f; do
    tr '\n' ' ' < "$f" 2>/dev/null | grep -oE "<key>$1</key>[[:space:]]*<(string|true|false)[^>]*>[^<]*" | sed -E 's/.*<(true|false)[^>]*>.*/\1/; s/.*>//'
  done
}

# ---------- jenis proyek ----------
FLUTTER=""; RN=""; ANDROID=""; IOS=""
ada '^[[:space:]]+sdk:[[:space:]]*flutter' pubspec.yaml && FLUTTER=1
ada '"react-native"[[:space:]]*:' package.json && RN=1
if ada 'com\.android\.(application|library)|libs\.plugins\.android|compileSdk' '*.gradle' '*.gradle.kts' || [ -n "$(berkas -name AndroidManifest.xml | tr '\0' '\n')" ]; then ANDROID=1; fi
if ada 'IPHONEOS_DEPLOYMENT_TARGET' '*.pbxproj' '*.xcconfig' || ada '\.iOS\(' Package.swift || ada 'platform:[[:space:]]*iOS' project.yml; then IOS=1; fi
[ -n "$FLUTTER$RN$ANDROID$IOS" ] || { echo "Bukan proyek aplikasi Android, iPhone, Flutter, atau React Native."; exit 2; }
JENIS=""
[ -n "$FLUTTER" ] && JENIS="$JENIS Flutter"
[ -n "$RN" ] && JENIS="$JENIS ReactNative"
[ -n "$ANDROID" ] && JENIS="$JENIS Android"
[ -n "$IOS" ] && JENIS="$JENIS iPhone"
echo "== mobile-app cek-desain: $(pwd) (${JENIS# }) =="

# ---------- Android: berlaku juga untuk folder android/ milik Flutter dan React Native ----------
if [ -n "$ANDROID" ]; then
  echo "Android: syarat platform"
  T="$(cari 'target_?-?[Ss]dk(Version)?[^0-9a-zA-Z]{1,6}[0-9]+' '*.gradle' '*.gradle.kts' '*.toml' gradle.properties '*Plugin.kt' | sed -E 's/.*target_?-?[Ss]dk(Version)?[^0-9a-zA-Z]{1,6}([0-9]+).*/\2/' | sort -n | head -n 1)"
  if [ -n "$T" ] && [ "$T" -ge "$MIN_TARGET" ]; then lulus "targetSdk $T"
  elif [ -n "$T" ]; then gagal "targetSdk $T di bawah $MIN_TARGET: Google Play menolak update sejak 31 Agustus 2026"
  elif ! ada 'flutter\.targetSdkVersion' '*.gradle' '*.gradle.kts'; then periksa "targetSdk tidak ditemukan. Pastikan nilainya $MIN_TARGET ke atas"; fi
  lapor gagal "layar penuh sampai tepi dimatikan; tidak berlaku lagi mulai targetSdk 36" "$(cari 'windowOptOutEdgeToEdgeEnforcement' '*.xml' '*.kt' '*.java')"
  lapor gagal "gestur kembali memakai cara lama; tidak dipanggil lagi mulai targetSdk 36" "$(cari 'override fun onBackPressed\(|void onBackPressed\(|enableOnBackInvokedCallback="false"' '*.kt' '*.java' AndroidManifest.xml)"
  lapor periksa "orientasi atau ukuran jendela dikunci; diabaikan di layar 600 dp ke atas" "$(cari 'screenOrientation="[a-zA-Z]*([Pp]ortrait|[Ll]andscape)|resizeableActivity="false"|RESTRICTED_RESIZABILITY' AndroidManifest.xml)"
  IKON="$(find . -path '*/res/mipmap*' -name 'ic_launcher*.xml' -not -path '*/build/*' 2>/dev/null | head -n 1)"
  if [ -z "$IKON" ]; then ada 'android\.intent\.category\.LAUNCHER' AndroidManifest.xml && periksa "ikon adaptif tidak ditemukan"
  elif ada '<monochrome' 'ic_launcher*.xml'; then lulus "ikon adaptif dengan versi bertema"; else periksa "ikon adaptif belum punya lapisan <monochrome> untuk ikon bertema"; fi
fi

# ---------- Android native ----------
if [ -n "$ANDROID" ] && [ -z "$FLUTTER$RN" ]; then
  echo "Android: komponen dan tata letak"
  if ada 'import androidx\.compose\.material3\.' '*.kt'; then lulus "Material 3 dipakai"
  elif ada 'Theme\.Material3|Theme\.MaterialExpressive' '*.xml'; then periksa "memakai XML dengan Material 3. Layar baru sebaiknya memakai Compose"
  else gagal "Material 3 tidak ditemukan"; fi
  lapor gagal "Material 2 masih dipakai" "$(cari 'import androidx\.compose\.material\.[A-Z]' '*.kt')"
  lapor periksa "komponen yang tidak disarankan lagi (segmented button, drawer, bottom app bar)" "$(cari 'SegmentedButton(Row)?[[:space:]]*[({]|[a-z]NavigationDrawer[[:space:]]*[({]|(^|[^[:alnum:]])BottomAppBar[[:space:]]*[({]' '*.kt')"
  if ada 'import androidx\.compose' '*.kt'; then
    if ada 'enableEdgeToEdge\(' '*.kt'; then lulus "enableEdgeToEdge dipanggil"; else periksa "enableEdgeToEdge belum dipanggil: isi bisa tertutup bar sistem"; fi
    if ada 'TextField\(' '*.kt' && ! ada 'imePadding|imeNestedScroll|WindowInsets\.(ime|safeDrawing)' '*.kt'; then periksa "ada kolom isian tanpa imePadding: tombol bisa tertutup papan ketik"; fi
    if ada 'currentWindowAdaptiveInfo|NavigationSuiteScaffold|WindowSizeClass|PaneScaffold|SceneStrategy' '*.kt'; then lulus "tata letak mengikuti ukuran jendela"; else periksa "tidak menemukan tata letak untuk layar lebar, lipat, atau tablet"; fi
  fi
  echo "Android: warna, huruf, dan aksesibilitas"
  if ada 'darkColorScheme|dynamicDarkColorScheme|DayNight|isSystemInDarkTheme' '*.kt' '*.xml' || [ -n "$(find . -type d -name 'values-night*' -not -path '*/build/*' 2>/dev/null | head -n 1)" ]; then lulus "mode gelap tersedia"; else gagal "mode gelap tidak ditemukan"; fi
  lapor periksa "warna ditulis langsung di luar tema" "$(cari 'Color\(0x|Color\.(White|Black|Red|Green|Blue|Gray|LightGray|DarkGray|Yellow)' '*.kt' | luar_tema)"
  lapor periksa "ukuran huruf ditulis langsung di luar tema" "$(cari 'fontSize[[:space:]]*=[[:space:]]*[0-9.]+\.sp' '*.kt' | luar_tema)"
  lapor periksa "tombol ikon tanpa nama untuk TalkBack" "$(tombol_tanpa_nama 'IconButton[(]' 'contentDescription *= *null' 'contentDescription *= *([^n ]|n[^u])' '*.kt')"
  lapor periksa "area ketuk di bawah 48 dp" "$(cari '\.size\(([1-9]|[1-3][0-9]|4[0-7])\.dp\).*\.clickable|\.clickable.*\.size\(([1-9]|[1-3][0-9]|4[0-7])\.dp\)' '*.kt')"
fi

# ---------- iPhone: berlaku juga untuk folder ios/ milik Flutter dan React Native ----------
if [ -n "$IOS" ]; then
  echo "iPhone: syarat platform"
  V="$( { cari 'IPHONEOS_DEPLOYMENT_TARGET[[:space:]]*=' '*.pbxproj' '*.xcconfig' | sed -E 's/.*=[[:space:]]*"?([0-9]+).*/\1/'
          cari '\.iOS\(' Package.swift | sed -E 's/.*\.iOS\((\.v|")([0-9]+).*/\2/'; } | grep -E '^[0-9]+$' | sort -n | head -n 1)"
  if [ -z "$V" ]; then periksa "minimum iOS tidak ditemukan"
  elif [ "$V" -ge 26 ]; then lulus "minimum iOS $V"
  elif [ "$V" -ge 15 ]; then periksa "minimum iOS $V: beri padanan untuk API iOS 26, atau tanyakan apakah mau dinaikkan"
  else gagal "minimum iOS $V: App Store mewajibkan iOS 15 mulai April 2027"; fi
  if [ "$(nilai_plist UIDesignRequiresCompatibility | head -n 1)" = true ] || ada 'UIDesignRequiresCompatibility[^/]*(YES|true)' '*.pbxproj' project.yml; then gagal "UIDesignRequiresCompatibility aktif: aplikasi memakai tampilan lama"; fi
  PENDEK="$(nilai_plist 'NS[A-Za-z]+UsageDescription' | awk 'length($0) < 20')"
  [ -z "$PENDEK" ] || periksa "alasan izin terlalu pendek: \"$(printf '%s\n' "$PENDEK" | head -n 1)\""
  if [ -n "$(find . -name '*.icon' -type d -not -path '*/Pods/*' -not -path '*/build/*' 2>/dev/null | head -n 1)" ]; then lulus "ikon berlapis (Icon Composer)"
  elif [ -n "$(find . -name '*.appiconset' -type d -not -path '*/Pods/*' -not -path '*/build/*' 2>/dev/null | head -n 1)" ]; then periksa "ikon masih berupa gambar. Buat versi berlapis dengan Icon Composer"; fi
fi

# ---------- iPhone native ----------
if [ -n "$IOS" ] && [ -z "$FLUTTER$RN" ]; then
  echo "iPhone: komponen dan tata letak"
  if ada 'TabView|NavigationStack|NavigationSplitView|UITabBarController|UINavigationController' '*.swift'; then lulus "navigasi sistem dipakai"; else periksa "navigasi sistem tidak ditemukan: pastikan bukan bar buatan sendiri"; fi
  lapor periksa "latar bar buatan sendiri; bisa menutup Liquid Glass" "$(cari 'toolbarBackground\((\.[a-zA-Z]*[mM]aterial|Color|\.(white|black))|configureWithOpaqueBackground|\.barTintColor[[:space:]]*=' '*.swift')"
  lapor periksa "blur gaya lama" "$(cari '\.(ultraThin|thin|thick|ultraThick)Material|UIBlurEffect\(' '*.swift')"
  lapor periksa "glass .clear; hanya untuk kontrol di atas foto atau video" "$(cari 'glassEffect\([[:space:]]*\.clear' '*.swift')"
  if ada '\.glassEffect\(|UIGlassEffect' '*.swift' && ! ada 'accessibilityReduceTransparency|isReduceTransparencyEnabled' '*.swift'; then periksa "glass buatan sendiri tanpa penyesuaian Reduce Transparency"; fi
  lapor periksa "ukuran layar dikunci; bermasalah di iPhone Duo dan iPad" "$(cari 'UIScreen\.main\.(bounds|nativeBounds)|width:[[:space:]]*(3[2-9][0-9]|4[0-4][0-9])([^0-9]|$)' '*.swift')"
  lapor periksa "tata letak dipilih dari jenis perangkat; pakai size class" "$(cari 'userInterfaceIdiom[[:space:]]*[=!]=[[:space:]]*\.(phone|pad)' '*.swift')"
  echo "iPhone: warna, huruf, dan aksesibilitas"
  lapor periksa "tema dikunci atau diatur sendiri" "$(cari 'preferredColorScheme\(|overrideUserInterfaceStyle' '*.swift')"
  [ "$(nilai_plist UIUserInterfaceStyle | head -n 1)" = Light ] && gagal "mode gelap dimatikan (UIUserInterfaceStyle = Light)"
  lapor periksa "warna ditulis langsung di luar tema" "$(cari 'Color\((red:|hex|\.sRGB)|UIColor\((red:|hex)|(foregroundColor|foregroundStyle|background|fill)\((Color)?\.(white|black)\)' '*.swift' | luar_tema)"
  lapor periksa "ukuran huruf ditulis langsung; tidak ikut Dynamic Type" "$(cari '\.system\(size:[[:space:]]*[0-9]|systemFont\(ofSize:|fixedSize:[[:space:]]*[0-9]' '*.swift' | luar_tema)"
  lapor periksa "tombol ikon tanpa nama untuk VoiceOver" "$(tombol_tanpa_nama 'Button([(]| *[{])' 'Image[(]systemName:' 'Text[(]|Label[(]|accessibilityLabel|Button[(][^a-zA-Z{]' '*.swift')"
  lapor periksa "onTapGesture dipakai; ganti dengan Button kalau itu sebuah aksi" "$(cari '\.onTapGesture' '*.swift')"
  if ada 'withAnimation|\.animation\(' '*.swift' && ! ada 'accessibilityReduceMotion|isReduceMotionEnabled' '*.swift'; then periksa "ada animasi tanpa penyesuaian Reduce Motion"; fi
fi

# ---------- Flutter ----------
if [ -n "$FLUTTER" ]; then
  echo "Flutter"
  lapor gagal "Material 3 dimatikan" "$(cari 'useMaterial3:[[:space:]]*false' '*.dart')"
  if ada 'darkTheme:|CupertinoThemeData|platformBrightness' '*.dart'; then lulus "mode gelap tersedia"; else gagal "mode gelap tidak ditemukan (darkTheme)"; fi
  lapor gagal "ukuran teks pengguna diabaikan" "$(cari 'TextScaler\.noScaling|textScaleFactor:[[:space:]]*1(\.0)?[^0-9.]|TextScaler\.linear\(1(\.0)?\)' '*.dart')"
  lapor periksa "pustaka desain bawaan SDK sudah usang mulai Flutter 3.50 (pindah ke material_ui dan cupertino_ui)" "$(cari 'package:flutter/(material|cupertino)\.dart' '*.dart')"
  lapor periksa "warna ditulis langsung di luar tema" "$(cari 'Color\(0x|[^.[:alnum:]]Colors\.[a-z]' '*.dart' | luar_tema)"
  lapor periksa "ukuran huruf ditulis langsung di luar tema" "$(cari 'fontSize:[[:space:]]*[0-9]' '*.dart' | luar_tema)"
  lapor periksa "tombol ikon tanpa nama (tooltip)" "$(tombol_tanpa_nama 'IconButton([.][a-zA-Z]+)?[(]' 'Icon[(]' 'tooltip:|semanticLabel:|Semantics[(]' '*.dart')"
  lapor periksa "orientasi dikunci" "$(cari 'setPreferredOrientations' '*.dart')"
fi

# ---------- React Native ----------
if [ -n "$RN" ]; then
  echo "React Native"
  JS=('*.tsx' '*.jsx' '*.ts' '*.js')
  if ada 'useColorScheme|Appearance\.' "${JS[@]}"; then lulus "mode gelap mengikuti sistem"; else gagal "mode gelap tidak ditemukan (useColorScheme)"; fi
  lapor gagal "ukuran teks pengguna diabaikan" "$(cari 'allowFontScaling=\{false\}|allowFontScaling[[:space:]]*=[[:space:]]*false|maxFontSizeMultiplier=\{1\}' "${JS[@]}")"
  lapor periksa "Dimensions.get tidak berubah saat jendela berubah; pakai useWindowDimensions" "$(cari 'Dimensions\.get\(' "${JS[@]}")"
  lapor periksa "warna ditulis langsung di luar tema" "$(cari '[cC]olor[^=:]*[:=][^#[:alnum:]]{1,4}#[0-9a-fA-F]{3,8}' "${JS[@]}" | luar_tema)"
  if ada 'react-native-safe-area-context|SafeAreaView' "${JS[@]}"; then lulus "tepi aman dipakai"; else periksa "tepi aman tidak ditemukan: isi bisa tertutup kamera atau bar sistem"; fi
  if ada '<(TouchableOpacity|Pressable|TouchableHighlight)' "${JS[@]}" && ! ada 'accessibilityLabel|accessibilityRole|aria-label' "${JS[@]}"; then periksa "tombol buatan sendiri tanpa accessibilityLabel"; fi
fi

# ---------- pengalaman pertama ----------
echo "Sambutan dan petunjuk"
if ada '[Oo]nboarding|[Ss]ambutan|[Ww]elcome|[Ss]elamat ?[Dd]atang|TipKit|RichTooltip|Showcase|[Cc]oach[Mm]ark' '*.kt' '*.swift' '*.dart' '*.tsx' '*.jsx' '*.xml'; then lulus "sambutan atau petunjuk ditemukan"
else periksa "belum ada sambutan atau petunjuk. Lihat references/sambutan-izin-tour.md"; fi

echo
echo "== $G gagal, $P perlu diperiksa manual =="
echo "Skrip ini hanya membaca kode. Hierarki, tata letak, dan kesan layar dinilai dari tampilannya."
[ "$G" -eq 0 ]
