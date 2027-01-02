#!/usr/bin/env bash
# Uji plugin mobile-app: cek-desain.sh dengan proyek contoh, tautan antarberkas, dan pendaftarannya di marketplace dan installer.
set -u
REPO="$(cd "$(dirname "$0")/.." && pwd)"
CEK="$REPO/plugins/mobile-app/skills/audit-desain-mobile/scripts/cek-desain.sh"
T="$(mktemp -d "${TMPDIR:-/tmp}/uji-mobile.XXXXXX")" || exit 1
trap 'rm -rf "${T:?}"' EXIT
LULUS=0; GAGAL=0
cek() { if [ "$2" = "$3" ]; then LULUS=$((LULUS + 1)); echo "ok    $1"; else GAGAL=$((GAGAL + 1)); echo "GAGAL $1 (harap: $2, dapat: $3)"; fi; }
memuat() { grep -qF -- "$2" <<<"$1" && echo ya || echo tidak; }

# ---------- Android yang benar ----------
B="$T/android baik"; S="$B/app/src/main"; mkdir -p "$S/java/ui/theme" "$S/res/mipmap-anydpi-v26"
printf 'plugins { id("com.android.application") }\nandroid {\n  defaultConfig { minSdk = 26\n    targetSdk = 36 }\n}\n' > "$B/app/build.gradle.kts"
echo '<manifest><application><activity><intent-filter><category android:name="android.intent.category.LAUNCHER"/></intent-filter></activity></application></manifest>' > "$S/AndroidManifest.xml"
echo '<adaptive-icon><monochrome android:drawable="@drawable/m"/></adaptive-icon>' > "$S/res/mipmap-anydpi-v26/ic_launcher.xml"
printf 'import androidx.compose.material3.darkColorScheme\nval Hijau = Color(0xFF00AA55)\nval skema = darkColorScheme()\nval judul = TextStyle(fontSize = 22.sp)\n' > "$S/java/ui/theme/Tema.kt"
cat > "$S/java/ui/Layar.kt" <<'K'
import androidx.compose.material3.NavigationSuiteScaffold
// Color(0xFF000000) di komentar tidak dihitung
fun Sambutan() {
    enableEdgeToEdge()
    IconButton(onClick = hapus) {
        Icon(painterResource(R.drawable.hapus), contentDescription = "Hapus")
    }
    OutlinedTextField(state = nama, modifier = Modifier.imePadding())
    FlexibleBottomAppBar { }
    Icon(ikon, contentDescription = null, modifier = Modifier.size(24.dp))
}
K
K="$(bash "$CEK" "$B")"; cek "android baik lolos" 0 "$?"
cek "android baik tanpa catatan" ya "$(memuat "$K" "0 gagal, 0 perlu")"

# ---------- Android yang kurang ----------
J="$T/android-jelek"; mkdir -p "$J/app/src/main/java"
printf 'apply plugin: "com.android.application"\nandroid { defaultConfig { targetSdkVersion 34 } }\n' > "$J/app/build.gradle"
echo '<manifest><activity android:screenOrientation="portrait"/></manifest>' > "$J/app/src/main/AndroidManifest.xml"
cat > "$J/app/src/main/java/Utama.kt" <<'K'
import androidx.compose.material.Button
class Utama { override fun onBackPressed() { } }
fun Isi() {
    ModalNavigationDrawer { }
    BottomAppBar(actions = { })
    Text("Halo", color = Color(0xFF112233), fontSize = 13.sp)
    TextField(value = a, onValueChange = { a = it })
    IconButton(
        onClick = hapus,
    ) {
        Icon(Icons.Default.Delete, contentDescription = null)
    }
    Box(Modifier.size(24.dp).clickable { })
}
K
K="$(bash "$CEK" "$J")"; cek "android kurang ditolak" 1 "$?"
while IFS='|' read -r nama teks; do cek "android: $nama" ya "$(memuat "$K" "$teks")"; done <<'D'
targetSdk lama|targetSdk 34 di bawah 36
Material 3 tidak ada|GAGAL    Material 3 tidak ditemukan
Material 2|GAGAL    Material 2 masih dipakai (1 tempat
cara kembali lama|GAGAL    gestur kembali memakai cara lama
mode gelap tidak ada|GAGAL    mode gelap tidak ditemukan
komponen lama|bottom app bar) (2 tempat
orientasi dikunci|orientasi atau ukuran jendela dikunci
warna langsung|warna ditulis langsung di luar tema (1 tempat
huruf langsung|ukuran huruf ditulis langsung di luar tema (1 tempat
ikon tanpa nama|tombol ikon tanpa nama untuk TalkBack (1 tempat, contoh: ./app/src/main/java/Utama.kt:8)
area ketuk kecil|area ketuk di bawah 48 dp (1 tempat
papan ketik|kolom isian tanpa imePadding
sambutan tidak ada|belum ada sambutan
D
mkdir -p "$T/konvensi/build-logic"; echo 'defaultConfig.targetSdk = 36 // id com.android.application' > "$T/konvensi/build-logic/AplikasiPlugin.kt"; echo '<manifest/>' > "$T/konvensi/AndroidManifest.xml"
cek "targetSdk di convention plugin terbaca" ya "$(memuat "$(bash "$CEK" "$T/konvensi")" "LULUS    targetSdk 36")"

# ---------- iPhone yang benar ----------
B="$T/iphone-baik"; mkdir -p "$B/App.xcodeproj" "$B/App/AppIcon.icon"
echo 'IPHONEOS_DEPLOYMENT_TARGET = 26.0;' > "$B/App.xcodeproj/project.pbxproj"
echo '<dict><key>NSCameraUsageDescription</key><string>Kamera dipakai untuk memindai kuitansi.</string></dict>' > "$B/App/Info.plist"
cat > "$B/App/Isi.swift" <<'K'
import TipKit
struct Isi: View {
    @Environment(\.accessibilityReduceMotion) var tenang
    var body: some View {
        TabView { }
            .toolbar { Button { } label: { Label("Bagikan", systemImage: "square.and.arrow.up") } }
        Button { hapus() } label: { Image(systemName: "trash") }
            .accessibilityLabel("Hapus")
        Text("Halo").foregroundStyle(.primary)
    }
}
K
K="$(bash "$CEK" "$B")"; cek "iphone baik lolos" 0 "$?"
cek "iphone baik tanpa catatan" ya "$(memuat "$K" "0 gagal, 0 perlu")"

# ---------- iPhone yang kurang ----------
J="$T/iphone-jelek"; mkdir -p "$J/App.xcodeproj" "$J/App/Aset.xcassets/AppIcon.appiconset"
echo 'IPHONEOS_DEPLOYMENT_TARGET = 14.0;' > "$J/App.xcodeproj/project.pbxproj"
cat > "$J/App/Info.plist" <<'K'
<dict><key>UIDesignRequiresCompatibility</key>
<true/><key>UIUserInterfaceStyle</key><string>Light</string>
<key>NSCameraUsageDescription</key><string>Butuh kamera</string></dict>
K
cat > "$J/App/Isi.swift" <<'K'
struct Isi: View {
    var body: some View {
        VStack { }.frame(width: 390).preferredColorScheme(.light)
        Text("Halo").font(.system(size: 13)).foregroundColor(.black)
        Button(action: tutup) {
            Image(systemName: "xmark")
        }
        Kartu().glassEffect(.clear).onTapGesture { buka() }
        Bar().toolbarBackground(Color.white, for: .tabBar)
        if UIDevice.current.userInterfaceIdiom == .phone { withAnimation { } }
    }
}
K
K="$(bash "$CEK" "$J")"; cek "iphone kurang ditolak" 1 "$?"
while IFS='|' read -r nama teks; do cek "iphone: $nama" ya "$(memuat "$K" "$teks")"; done <<'D'
minimum iOS lama|GAGAL    minimum iOS 14
tampilan lama|GAGAL    UIDesignRequiresCompatibility aktif
mode gelap dimatikan|GAGAL    mode gelap dimatikan
alasan izin pendek|alasan izin terlalu pendek: "Butuh kamera"
ikon gambar|ikon masih berupa gambar
bar buatan sendiri|latar bar buatan sendiri; bisa menutup Liquid Glass (1 tempat
glass clear|glass .clear; hanya untuk kontrol di atas foto atau video (1 tempat
reduce transparency|tanpa penyesuaian Reduce Transparency
lebar dikunci|ukuran layar dikunci; bermasalah di iPhone Duo dan iPad (1 tempat
jenis perangkat|tata letak dipilih dari jenis perangkat
tema dikunci|tema dikunci atau diatur sendiri (1 tempat
huruf langsung|tidak ikut Dynamic Type (1 tempat
warna langsung|warna ditulis langsung di luar tema (1 tempat
ikon tanpa nama|tombol ikon tanpa nama untuk VoiceOver (1 tempat, contoh: ./App/Isi.swift:5)
tap gesture|onTapGesture dipakai
reduce motion|tanpa penyesuaian Reduce Motion
D

# ---------- Flutter, React Native ----------
F="$T/flutter"; mkdir -p "$F/lib" "$F/android/app" "$F/ios/Runner.xcodeproj"
printf 'dependencies:\n  flutter:\n    sdk: flutter\n' > "$F/pubspec.yaml"
echo 'apply plugin: "com.android.application"; android { defaultConfig { targetSdk = flutter.targetSdkVersion } }' > "$F/android/app/build.gradle"
echo 'IPHONEOS_DEPLOYMENT_TARGET = 15.0;' > "$F/ios/Runner.xcodeproj/project.pbxproj"
printf 'import "package:flutter/material.dart";\nfinal t = ThemeData(useMaterial3: false);\nfinal x = Text("a", textScaler: TextScaler.noScaling, style: TextStyle(color: Colors.red, fontSize: 12));\nfinal b = IconButton(icon: Icon(Icons.add), onPressed: f);\n' > "$F/lib/main.dart"
K="$(bash "$CEK" "$F")"; cek "flutter kurang ditolak" 1 "$?"
cek "flutter: Material 3 dimatikan" ya "$(memuat "$K" "GAGAL    Material 3 dimatikan")"
cek "flutter: teks dikunci" ya "$(memuat "$K" "GAGAL    ukuran teks pengguna diabaikan")"
cek "flutter: pustaka usang" ya "$(memuat "$K" "sudah usang mulai Flutter 3.50")"
cek "flutter: ikon tanpa nama" ya "$(memuat "$K" "tombol ikon tanpa nama (tooltip) (1 tempat")"
cek "flutter: aturan Compose dan SwiftUI tidak ikut" "tidak tidak" "$(memuat "$K" "Material 3 tidak ditemukan") $(memuat "$K" "navigasi sistem")"
R="$T/rn"; mkdir -p "$R/src"; echo '{"dependencies":{"react-native": "0.86.0"}}' > "$R/package.json"
printf 'const { width } = Dimensions.get("window");\nexport const A = () => <Pressable><Text allowFontScaling={false} style={{ color: "#333333" }}>A</Text></Pressable>;\n' > "$R/src/App.tsx"
K="$(bash "$CEK" "$R")"; cek "react native kurang ditolak" 1 "$?"
cek "react native: semua ketahuan" "ya ya ya ya ya" "$(memuat "$K" "mode gelap tidak ditemukan") $(memuat "$K" "ukuran teks pengguna diabaikan") $(memuat "$K" "useWindowDimensions") $(memuat "$K" "warna ditulis langsung") $(memuat "$K" "tanpa accessibilityLabel")"
mkdir "$T/web"; echo '{}' > "$T/web/package.json"; bash "$CEK" "$T/web" >/dev/null; cek "bukan proyek mobile" 2 "$?"

# ---------- isi plugin ----------
cek "tautan antarberkas dan kepala skill benar" "" "$(python3 - "$REPO/plugins/mobile-app" <<'P'
import pathlib, re, sys
akar = pathlib.Path(sys.argv[1])
for md in sorted(akar.rglob("*.md")):
    isi = md.read_text(encoding="utf-8")
    for t in re.findall(r"\]\(([^)#\s]+)", isi):
        if not t.startswith("http") and not (md.parent / t).exists(): print(md.relative_to(akar), "->", t)
    if md.name == "SKILL.md":
        kepala = isi.split("---")[1]
        if f"name: {md.parent.name}\n" not in kepala: print("nama skill beda dengan foldernya:", md.parent.name)
        d = re.search(r"^description: (.+)$", kepala, re.M).group(1)
        if len(d) > 1024: print("deskripsi terlalu panjang:", md.parent.name, len(d))
        if ": " in d: print("titik dua merusak YAML:", md.parent.name)
P
)"
for s in "$REPO"/plugins/mobile-app/skills/*/; do
  s="$(basename "$s")"
  cek "$s disebut di README dan installer" "ya ya" "$(memuat "$(cat "$REPO/README.md")" "mobile-app:$s") $(memuat "$(cat "$REPO/install.sh")" "/mobile-app:$s")"
done
cek "terdaftar di marketplace" ya "$(memuat "$(cat "$REPO/.claude-plugin/marketplace.json")" '"source": "./plugins/mobile-app"')"

echo; echo "mobile-app: $LULUS lulus, $GAGAL gagal"
[ "$GAGAL" -eq 0 ]
