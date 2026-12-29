#!/usr/bin/env bash
# Uji cek-standar.sh, scan-desktop.sh, run-checks.sh, dan pola guidance dengan proyek contoh.
set -u
REPO="$(cd "$(dirname "$0")/.." && pwd)"
STD="$REPO/plugins/macos-app/skills/macos-standar/scripts/cek-standar.sh"
SCAN="$REPO/plugins/web-shield/skills/secure-desktop/scripts/scan-desktop.sh"
RUN="$REPO/plugins/web-shield/skills/safe-fix/scripts/run-checks.sh"
T="$(mktemp -d "${TMPDIR:-/tmp}/uji-pemindai.XXXXXX")" || exit 1
trap 'rm -rf "${T:?}"' EXIT
LULUS=0; GAGAL=0
cek() { if [ "$2" = "$3" ]; then LULUS=$((LULUS + 1)); echo "ok    $1"; else GAGAL=$((GAGAL + 1)); echo "GAGAL $1 (harap: $2, dapat: $3)"; fi; }
memuat() { grep -qF -- "$2" <<<"$1" && echo ya || echo tidak; }

# ---------- proyek yang benar ----------
B="$T/baik"; mkdir -p "$B/Sources/App" "$B/Tests/AppTests" "$B/scripts" "$B/Resources"
cat > "$B/Package.swift" <<'S'
// swift-tools-version: 6.2
import PackageDescription
let package = Package(name: "App", platforms: [.macOS(.v26)], targets: [.executableTarget(name: "App")])
S
cp "$REPO/plugins/macos-app/skills/macos-standar/templates/PembaruOtomatis.swift" "$B/Sources/App/"
cat > "$B/Sources/App/App.swift" <<'S'
import SwiftUI
let pembaru = PembaruOtomatis(.init(repo: "a/b", awalanBerkas: "App"))
func siap() { pembaru.alasanMenunggu = { nil }; pembaru.mulai() }
struct Isi: View { var body: some View { Button("Simpan") {}.buttonStyle(.glassProminent) } }
S
cat > "$B/Sources/App/Sambutan.swift" <<'S'
import TipKit
struct HalamanSambutan: View { var body: some View { Text("Selamat datang") } }
S
cat > "$B/Resources/Info.plist" <<'S'
<plist version="1.0"><dict><key>LSMinimumSystemVersion</key>
<string>26.0</string></dict></plist>
S
printf 'SIGN_ID="App Signing"\ncodesign --sign "$SIGN_ID" App.app\n' > "$B/scripts/build.sh"
K="$(bash "$STD" "$B")"; cek "proyek sesuai standar lolos" 0 "$?"
cek "tidak ada yang perlu diperiksa" ya "$(memuat "$K" "0 gagal, 0 perlu")"
cek "template pembaru tidak dianggap celah" ya "$(memuat "$(bash "$SCAN" "$B")" "Selesai: 0 kandidat")"

# ---------- proyek yang salah ----------
J="$T/jelek"; mkdir -p "$J/Sources/App"
sed 's/\.v26/.v13/' "$B/Package.swift" > "$J/Package.swift"
cat > "$J/Sources/App/Hapus.swift" <<'S'
import AppKit
let p = Process()
p.executableURL = URL(fileURLWithPath: "/bin/sh")
p.arguments = ["-c", "rm -rf \"\(path)\""]
let q = Process()
q.launchPath = "/bin/bash"
q.arguments = ["-c", perintah]
let s = NSAppleScript(source: "tell app \"Finder\" to delete \(nama)")
UserDefaults.standard.set(nilai, forKey: "apiToken")
let u = "https://github.com/a/b/releases/latest/download/App.zip"
S
echo x > "$J/kunci.p12"
K="$(bash "$STD" "$J")"; cek "proyek di bawah standar gagal" 1 "$?"
cek "macOS 13 ditolak" ya "$(memuat "$K" "macOS 13 ./Package.swift masih di bawah")"
cek "pembaru tanpa tanda tangan ditolak" ya "$(memuat "$K" "tanpa pemeriksaan tanda tangan")"
cek "tanpa sambutan ditolak" ya "$(memuat "$K" "belum ada halaman sambutan")"
cek "tanpa tour ditolak" ya "$(memuat "$K" "belum ada tour")"
cek "contour dan detour bukan tour" ya "$(echo 'let contour = detour' > "$J/Sources/App/Garis.swift"; memuat "$(bash "$STD" "$J")" "belum ada tour")"
cek "tautan izin lama diperingatkan" ya "$(echo 'let t = "x-apple.systempreferences:com.apple.preference.security?Privacy_AllFiles"' > "$J/Sources/App/Izin.swift"; memuat "$(bash "$STD" "$J")" "Privacy_AllFiles tidak didukung")"
cek "berkas kunci ketahuan" ya "$(memuat "$K" "kunci.p12")"
for rg in 0 1; do
  if [ "$rg" -eq 1 ]; then export WEB_SHIELD_NO_RG=1; m="grep"; else unset WEB_SHIELD_NO_RG; m=bawaan; fi
  K="$(bash "$SCAN" "$J")"
  cek "scan ($m): skrip shell dari variabel" ya "$(memuat "$K" "Skrip shell dirakit dari variabel (kirim nilainya sebagai argumen terpisah) (2)")"
  cek "scan ($m): AppleScript" ya "$(memuat "$K" "AppleScript dirakit")"
  cek "scan ($m): token di UserDefaults" ya "$(memuat "$K" "UserDefaults")"
  cek "scan ($m): update tanpa verifikasi" ya "$(memuat "$K" "tanpa memeriksa tanda tangan")"
  cek "scan ($m): berkas kunci" ya "$(memuat "$K" "Berkas kunci penanda tangan")"
done
unset WEB_SHIELD_NO_RG

# ---------- Sparkle, Electron ----------
P="$T/sparkle"; mkdir -p "$P/App.xcodeproj" "$P/App"
printf 'MACOSX_DEPLOYMENT_TARGET = 26.0;\nCODE_SIGN_IDENTITY = "Developer ID Application";\n' > "$P/App.xcodeproj/project.pbxproj"
echo 'import SwiftUI
import Sparkle' > "$P/App/A.swift"
echo '<dict><key>SUFeedURL</key><string>http://x.id/appcast.xml</string><key>SUEnableAutomaticChecks</key><true/></dict>' > "$P/App/Info.plist"
K="$(bash "$STD" "$P")"
cek "Sparkle: feed HTTP ditolak" ya "$(memuat "$K" "SUFeedURL bukan HTTPS")"
cek "Sparkle: kunci publik wajib" ya "$(memuat "$K" "SUPublicEDKey kosong")"
cek "Sparkle: pasang otomatis wajib" ya "$(memuat "$K" "SUAutomaticallyUpdate belum YES")"
cek "Sparkle: cek otomatis dikenali" ya "$(memuat "$K" "SUEnableAutomaticChecks = YES")"
printf 'plutil -replace SUPublicEDKey -string "$K" x\nIDENTITAS="${ID:-App Signing}"\ncodesign --sign "$IDENTITAS" x\n' > "$P/bungkus.sh"
cek "Sparkle: kunci publik dari skrip build diterima" ya "$(memuat "$(bash "$STD" "$P")" "SUPublicEDKey diisi skrip build")"
printf 'for name in "A Signing" "B Dev"; do security find-identity | grep "$name" && IDENTITY="$name"; done\ncodesign --sign "$IDENTITY" x\n' > "$B/scripts/build.sh"
cek "sertifikat cadangan di skrip build diperingatkan" ya "$(memuat "$(bash "$STD" "$B")" "beberapa sertifikat cadangan")"
cek "bukan proyek macOS" 2 "$(mkdir "$T/web"; echo '{}' > "$T/web/package.json"; bash "$STD" "$T/web" >/dev/null; echo $?)"

# ---------- run-checks untuk Swift ----------
mkdir "$T/bin"; printf '#!/bin/sh\nexit 0\n' > "$T/bin/swift"; chmod +x "$T/bin/swift"
K="$(PATH="$T/bin:$PATH" bash "$RUN" list "$B")"
cek "run-checks mengenali SwiftPM" "ya ya" "$(memuat "$K" "swift build --package-path '.'") $(memuat "$K" "swift test")"
mkdir -p "$T/dalam"; cp -R "$B" "$T/dalam/app saya"
cek "run-checks: paket di subfolder berspasi" ya "$(memuat "$(PATH="$T/bin:$PATH" bash "$RUN" list "$T/dalam")" "--package-path 'app saya'")"
PATH="$T/bin:$PATH" bash "$RUN" baseline "$T/dalam" >/dev/null; cek "run-checks berjalan" 0 "$?"

# ---------- pola guidance ----------
cek "pola guidance menangkap dan tidak salah tangkap" "" "$(python3 - "$REPO/guidance/security-patterns.json" "$J/Sources/App/Hapus.swift" "$B/Sources/App/PembaruOtomatis.swift" <<'P'
import json, re, sys
pola = {p["rule_name"]: p for p in json.load(open(sys.argv[1], encoding="utf-8"))["patterns"]}
jelek, baik = (open(f, encoding="utf-8").read() for f in sys.argv[2:4])
for n in ("web_shield_swift_shell_interpolation", "web_shield_swift_applescript_interpolation", "web_shield_swift_secret_userdefaults"):
    if not re.search(pola[n]["regex"], jelek): print("lolos:", n)
    if re.search(pola[n]["regex"], baik): print("salah tangkap:", n)
P
)"

echo; echo "pemindai: $LULUS lulus, $GAGAL gagal"
[ "$GAGAL" -eq 0 ]
