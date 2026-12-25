#!/usr/bin/env bash
# Uji templates/PembaruOtomatis.swift dengan aplikasi sungguhan: v1.0.0 harus memperbarui dirinya ke v1.1.0,
# lalu menolak v1.2.0 yang ditandatangani sertifikat lain. Hanya di CI macOS (memakai keychain sementara).
set -euo pipefail
[ "$(uname -s)" = Darwin ] && [ "${CI:-}" = true ] || { echo "Uji ini hanya untuk CI macOS."; exit 0; }
REPO="$(cd "$(dirname "$0")/.." && pwd)"
SWIFT="$REPO/plugins/macos-app/skills/macos-standar/templates/PembaruOtomatis.swift"
T="$(cd "$(mktemp -d "${TMPDIR:-/tmp}/uji-pembaru.XXXXXX")" && pwd -P)"
KC="$T/uji.keychain-db"; LOG="$T/log"; : > "$LOG"
SERVER=""
beres() { [ -z "$SERVER" ] || kill "$SERVER" 2>/dev/null || true; pkill -f "$T/Applications" 2>/dev/null || true; rm -rf "${T:?}"; }
trap beres EXIT
gagal() { echo "GAGAL $*"; echo "--- log app"; cat "$LOG"; /usr/bin/log show --last 5m --style compact --predicate 'subsystem == "id.uji.pembaru"' 2>/dev/null | tail -20; exit 1; }

swift --version 2>&1 | head -1; sw_vers -productVersion
for mode in 5 6; do
  swiftc -typecheck -swift-version $mode -target arm64-apple-macos26.0 "$SWIFT" -warnings-as-errors || gagal "typecheck mode Swift $mode"
  echo "ok    typecheck mode Swift $mode"
done
swiftc -typecheck -swift-version 6 -default-isolation MainActor -target arm64-apple-macos26.0 "$SWIFT" || gagal "typecheck isolasi MainActor"
echo "ok    typecheck dengan default isolation MainActor"

security create-keychain -p uji "$KC"; security set-keychain-settings "$KC"; security unlock-keychain -p uji "$KC"
security list-keychains -d user -s "$KC"; security default-keychain -d user -s "$KC"
export PACE_KEYCHAIN="$KC" PACE_KEYCHAIN_BACKUP_DIR="$T/backup"
security add-generic-password -a "$USER" -s pace-keychain-backup -w "kata-sandi-uji-panjang"
for n in "Uji Signing" "Penyerang Signing"; do
  bash "$REPO/plugins/macos-app/skills/backup-keychain/scripts/buat-sertifikat.sh" "$n" >/dev/null
done
security set-key-partition-list -S apple-tool:,apple:,codesign: -s -k uji "$KC" >/dev/null

PORT="$(python3 -c 'import socket; s=socket.socket(); s.bind(("127.0.0.1",0)); print(s.getsockname()[1])')"
cat > "$T/main.swift" <<EOF
import AppKit
@MainActor final class Delegasi: NSObject, NSApplicationDelegate {
    let pembaru = PembaruOtomatis(.init(repo: "uji/app", awalanBerkas: "Uji-App", jarakCek: 0, jedaAwal: .seconds(1),
                                        api: URL(string: "http://127.0.0.1:$PORT")!, unduhan: URL(string: "http://127.0.0.1:$PORT")!))
    func catat(_ teks: String) {
        let berkas = FileHandle(forWritingAtPath: "$LOG")!
        berkas.seekToEndOfFile(); berkas.write(Data((teks + "\n").utf8)); try? berkas.close()
    }
    func applicationDidFinishLaunching(_ n: Notification) {
        catat("buka \(PembaruOtomatis.versiIni?.description ?? "?") diperbarui=\(pembaru.baruDiperbaruiKe ?? "-")")
        pembaru.mulai()
        var lama = ""
        Timer.scheduledTimer(withTimeInterval: 0.2, repeats: true) { _ in
            MainActor.assumeIsolated {
                let kini = "status \(self.pembaru.status)"
                if kini != lama { lama = kini; self.catat(kini) }
            }
        }
    }
}
let delegasi = Delegasi()
NSApplication.shared.delegate = delegasi
NSApplication.shared.setActivationPolicy(.accessory)
NSApplication.shared.run()
EOF
swiftc -O -swift-version 5 -target arm64-apple-macos26.0 -o "$T/bin" "$SWIFT" "$T/main.swift"

bangun() { # versi sertifikat folder
  local app="$3/Uji App.app"
  mkdir -p "$app/Contents/MacOS"; cp "$T/bin" "$app/Contents/MacOS/Uji"
  cat > "$app/Contents/Info.plist" <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
<key>CFBundleIdentifier</key><string>id.uji.pembaru</string><key>CFBundleExecutable</key><string>Uji</string>
<key>CFBundlePackageType</key><string>APPL</string><key>CFBundleShortVersionString</key><string>$1</string>
<key>CFBundleVersion</key><string>1</string><key>LSMinimumSystemVersion</key><string>26.0</string><key>LSUIElement</key><true/>
<key>NSAppTransportSecurity</key><dict><key>NSAllowsLocalNetworking</key><true/></dict>
</dict></plist>
EOF
  codesign --force --options runtime --keychain "$KC" --sign "$2" "$app"
}
rilis() { # versi sertifikat
  local d="$T/www/uji/app/releases/download/v$1"
  bangun "$1" "$2" "$T/rilis-$1"; mkdir -p "$d" "$T/www/repos/uji/app/releases"
  ditto -c -k --keepParent "$T/rilis-$1/Uji App.app" "$d/Uji-App-$1.zip"
  echo "{\"tag_name\":\"v$1\"}" > "$T/www/repos/uji/app/releases/latest"
}
tunggu() { local i=0; while [ $i -lt 60 ]; do grep -qF "$1" "$LOG" && return 0; sleep 1; i=$((i + 1)); done; return 1; }

bangun 1.0.0 "Uji Signing" "$T/Applications"
APP="$T/Applications/Uji App.app"
rilis 1.1.0 "Uji Signing"
python3 -m http.server "$PORT" --bind 127.0.0.1 --directory "$T/www" >/dev/null 2>&1 & SERVER=$!
sleep 1; open -g "$APP"
tunggu "buka 1.0.0" || gagal "app tidak terbuka"
tunggu "buka 1.1.0 diperbarui=1.1.0" || gagal "app tidak memperbarui dan membuka dirinya"
[ "$(plutil -extract CFBundleShortVersionString raw "$APP/Contents/Info.plist")" = 1.1.0 ] || gagal "berkas app belum berganti"
codesign --verify --strict "$APP" || gagal "tanda tangan app rusak"
echo "ok    1.0.0 memperbarui dirinya ke 1.1.0 dan terbuka lagi tanpa klik"

pkill -f "$T/Applications" || true; sleep 1; : > "$LOG"
rilis 1.2.0 "Penyerang Signing"
open -g "$APP"
tunggu "status gagal" || gagal "pembaruan palsu tidak ditolak"
grep -q "tidak ditandatangani" "$LOG" || gagal "alasan penolakan salah"
[ "$(plutil -extract CFBundleShortVersionString raw "$APP/Contents/Info.plist")" = 1.1.0 ] || gagal "app palsu terpasang"
echo "ok    pembaruan dengan sertifikat lain ditolak, app lama tetap utuh"

pkill -f "$T/Applications" || true; sleep 1; : > "$LOG"
rilis 1.0.5 "Uji Signing"
echo '{"tag_name":"v1.3.0"}' > "$T/www/repos/uji/app/releases/latest"
mkdir -p "$T/www/uji/app/releases/download/v1.3.0"
cp "$T/www/uji/app/releases/download/v1.0.5/Uji-App-1.0.5.zip" "$T/www/uji/app/releases/download/v1.3.0/Uji-App-1.3.0.zip"
open -g "$APP"
tunggu "bukan versi 1.3.0" || gagal "penurunan versi tidak ditolak"
echo "ok    versi lama yang disamarkan sebagai versi baru ditolak"
