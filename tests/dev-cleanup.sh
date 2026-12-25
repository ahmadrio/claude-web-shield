#!/usr/bin/env bash
# Uji plugins/dev-cleanup/scripts/matikan-uji.sh dengan proses sungguhan (Linux dan macOS).
set -u
REPO="$(cd "$(dirname "$0")/.." && pwd)"
S="$REPO/plugins/dev-cleanup/scripts/matikan-uji.sh"
T="$(cd "$(mktemp -d "${TMPDIR:-/tmp}/uji-cleanup.XXXXXX")" && pwd -P)"
export DEV_CLEANUP_STATE="$T/state" CLAUDE_CODE_SESSION_ID="" CLAUDE_PROJECT_DIR=""
P="$T/proyek mcp saya"   # spasi dan kata "mcp" di nama folder
LUAR="$T/luar"
mkdir -p "$P/build/Uji.app/Contents/MacOS" "$P/api" "$LUAR"
LULUS=0; GAGAL=0
SEMUA=""
beres() { for p in $SEMUA; do kill -KILL "$p" 2>/dev/null; done; rm -rf "${T:?}"; }
trap beres EXIT

cek() { if [ "$2" = "$3" ]; then LULUS=$((LULUS + 1)); echo "ok    $1"; else GAGAL=$((GAGAL + 1)); echo "GAGAL $1 (harap: $2, dapat: $3)"; fi; }
hidup() { kill -0 "$1" 2>/dev/null && [ "$(ps -o stat= -p "$1" | cut -c1)" != Z ] && echo ya || echo tidak; }
# Seperti Bash tool Claude: sesi baru tanpa terminal. PID ditulis ke variabel PID.
lepas() { # folder perintah...
  local d="$1"; shift
  PID="$(python3 - "$d" "$@" <<'PY'
import subprocess, sys
p = subprocess.Popen(sys.argv[2:], cwd=sys.argv[1], start_new_session=True,
                     stdin=subprocess.DEVNULL, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
print(p.pid)
PY
)"; SEMUA="$SEMUA $PID"
}
hook() { printf '%s' "$2" | CLAUDE_PROJECT_DIR="${3:-$P}" bash "$S" "$1"; }
port() { python3 -c 'import socket; s=socket.socket(); s.bind(("127.0.0.1",0)); print(s.getsockname()[1])'; }

# ---------- sebelum sesi ----------
lepas "$P" python3 -m http.server "$(port)" --bind 127.0.0.1; LAMA=$PID
sleep 1
hook hook-mulai '{"session_id":"sesi1","source":"startup","hook_event_name":"SessionStart"}'
cek "catatan awal dibuat" ya "$([ -s "$T/state/sesi1/awal.tsv" ] && echo ya || echo tidak)"
cek "tanpa proses uji, hook diam" "" "$(hook hook-stop '{"session_id":"sesi1","stop_hook_active":false}')"

# ---------- selama sesi ----------
PORTA="$(port)"
lepas "$P/api" python3 -m http.server "$PORTA" --bind 127.0.0.1; WEB=$PID
lepas "$LUAR" python3 -m http.server "$(port)" --bind 127.0.0.1; ASING=$PID
cat > "$P/dev.sh" <<'EOF'
#!/bin/bash
sleep 300 & echo $! > anak.pid
wait
EOF
chmod +x "$P/dev.sh"; lepas "$P" "$P/dev.sh"; INDUK=$PID
printf '#include <unistd.h>\nint main(void){ for(;;) pause(); }\n' > "$T/a.c"
cc -o "$P/build/Uji.app/Contents/MacOS/Uji" "$T/a.c"
lepas / "$P/build/Uji.app/Contents/MacOS/Uji"; APP=$PID
cp "$P/build/Uji.app/Contents/MacOS/Uji" "$T/contoh-mcp-server"
lepas "$P" "$T/contoh-mcp-server"; MCP=$PID
# Server yang dijalankan user di terminal lain: punya terminal (pty) sendiri.
PORTU="$(port)"; export PORTU
lepas "$P" python3 -c 'import os, pty; pty.spawn(["python3", "-m", "http.server", os.environ["PORTU"], "--bind", "127.0.0.1"])'
sleep 2
USERPID="$(pgrep -f "http.server $PORTU" | head -1)"; SEMUA="$SEMUA $USERPID"
ANAK="$(cat "$P/anak.pid" 2>/dev/null)"; SEMUA="$SEMUA $ANAK"

KELUAR="$(hook hook-stop '{"session_id":"sesi1","stop_hook_active":false,"last_assistant_message":"contoh \"session_id\": \"palsu\" dan \"stop_hook_active\": true"}')"
cek "hook meminta mematikan" block "$(printf '%s' "$KELUAR" | python3 -c 'import json,sys; print(json.load(sys.stdin)["decision"])' 2>&1)"
cek "pesan hook menyebut port" ya "$(printf '%s' "$KELUAR" | grep -q "port $PORTA" && echo ya || echo tidak)"
cek "hook tidak berulang" "" "$(hook hook-stop '{"session_id":"sesi1","stop_hook_active":true}')"
hook hook-mulai '{"session_id":"sesi1","source":"compact"}'
DAFTAR="$(bash "$S" daftar --root "$P" --sesi sesi1)"; KODE=$?
cek "catatan awal bertahan setelah compact" 1 "$KODE"
cek "server user hanya dilaporkan" ya "$(printf '%s' "$DAFTAR" | sed -n '/user di terminal lain/,$p' | grep -q "PID $USERPID" && echo ya || echo tidak)"

bash "$S" biarkan --root "$P" --sesi sesi1 >/dev/null
cek "biarkan: hook diam" "" "$(hook hook-stop '{"session_id":"sesi1","stop_hook_active":false}')"
hook hook-akhir '{"session_id":"sesi1","reason":"other"}'; sleep 1
cek "biarkan: tetap hidup saat sesi berakhir" ya "$(hidup "$WEB")"
rm -f "$T/state/sesi1/biarkan"

bash "$S" stop --root "$P" --sesi sesi1; KODE=$?
cek "stop berhasil" 0 "$KODE"
cek "web uji mati" tidak "$(hidup "$WEB")"
cek "skrip dev mati" tidak "$(hidup "$INDUK")"
cek "proses turunannya mati" tidak "$(hidup "$ANAK")"
cek "aplikasi .app dari folder build mati" tidak "$(hidup "$APP")"
cek "server sebelum sesi selamat" ya "$(hidup "$LAMA")"
cek "server di luar proyek selamat" ya "$(hidup "$ASING")"
cek "server MCP selamat" ya "$(hidup "$MCP")"
cek "server user di terminal lain selamat" ya "$(hidup "$USERPID")"
cek "daftar bersih" 0 "$(bash "$S" daftar --root "$P" --sesi sesi1 >/dev/null; echo $?)"

# ---------- sesi berakhir ----------
lepas "$P" python3 -m http.server "$(port)" --bind 127.0.0.1; WEB2=$PID; sleep 1
hook hook-akhir '{"session_id":"sesi1","reason":"prompt_input_exit"}'
for _ in 1 2 3 4 5 6 7 8 9 10 11 12 13 14 15; do [ "$(hidup "$WEB2")" = tidak ] && break; sleep 1; done
cek "mati otomatis saat sesi berakhir" tidak "$(hidup "$WEB2")"

# ---------- docker compose (perintah docker tiruan) ----------
mkdir -p "$T/bin"; : > "$T/kontainer"; echo 'services: {}' > "$P/compose.yml"
cat > "$T/bin/docker" <<EOF
#!/bin/bash
case "\$1" in
  ps) cat "$T/kontainer" ;;
  stop) shift; for i in "\$@"; do grep -v "^\$i" "$T/kontainer" > "$T/k2"; mv "$T/k2" "$T/kontainer"; echo "\$i" >> "$T/dihentikan"; done ;;
esac
EOF
chmod +x "$T/bin/docker"
PATH="$T/bin:$PATH" hook hook-mulai '{"session_id":"dok","source":"startup"}'
printf 'aaa111\tproyek-db\t%s\nbbb222\tlain-db\t%s\n' "$P" "$LUAR" > "$T/kontainer"
cek "container baru terdeteksi walau awalnya kosong" ya "$(PATH="$T/bin:$PATH" bash "$S" daftar --root "$P" --sesi dok | grep -q 'proyek-db' && echo ya || echo tidak)"
PATH="$T/bin:$PATH" bash "$S" stop --root "$P" --sesi dok >/dev/null
cek "hanya container proyek yang dihentikan" aaa111 "$(cat "$T/dihentikan" 2>/dev/null)"
rm -f "$P/compose.yml"

# ---------- pengaman ----------
lepas "$P" python3 -m http.server "$(port)" --bind 127.0.0.1; WEB3=$PID; sleep 1
rm -rf "$T/state"
bash "$S" stop --root "$P" --sesi lain >/dev/null; KODE=$?
cek "tanpa catatan awal: tidak menebak" "1 ya" "$KODE $(hidup "$WEB3")"
cek "tanpa catatan awal: hook diam" "" "$(hook hook-stop '{"session_id":"lain"}')"
bash "$S" stop --root "$P" --pid "$WEB3,$ASING" >/dev/null 2>&1
cek "stop --pid mematikan milik proyek" tidak "$(hidup "$WEB3")"
cek "stop --pid menolak proses luar proyek" ya "$(hidup "$ASING")"
bash "$S" stop --root "$HOME" >/dev/null 2>&1; cek "menolak folder home" 2 "$?"
hook hook-mulai '{"session_id":"rumah"}' "$HOME"; cek "hook di folder home diam" "0 tidak" "$? $([ -d "$T/state/rumah" ] && echo ya || echo tidak)"

echo; echo "dev-cleanup: $LULUS lulus, $GAGAL gagal"
[ "$GAGAL" -eq 0 ]
