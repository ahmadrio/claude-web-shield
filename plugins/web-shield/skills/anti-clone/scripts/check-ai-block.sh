#!/usr/bin/env bash
# web-shield · check-ai-block.sh
# Cek apakah bot AI diblokir di situs MILIK ANDA: isi robots.txt + respons server per User-Agent.
#
#   check-ai-block.sh https://domainanda.com
#
# Catatan: hasil "DIBLOKIR" untuk Googlebot bisa muncul kalau CDN (Cloudflare/Vercel) memblokir
# Googlebot palsu (request ini bukan dari IP Google). Itu normal.

URL="${1:-}"
[ -n "$URL" ] || { echo "Pakai: check-ai-block.sh https://domainanda.com" >&2; exit 2; }
case "$URL" in http://*|https://*) ;; *) URL="https://$URL" ;; esac
ORIGIN="$(printf '%s' "$URL" | sed -E 's#^(https?://[^/]+).*#\1#')"

echo "== web-shield: cek blokir bot AI · $URL =="
echo
echo "1) robots.txt  ($ORIGIN/robots.txt)"
ROBOTS="$(curl -fsSL --max-time 15 "$ORIGIN/robots.txt" 2>/dev/null | tr -d '\r')"
if [ -z "$ROBOTS" ]; then
  echo "   [!] robots.txt tidak ditemukan atau kosong"
else
  for ua in GPTBot ClaudeBot CCBot Google-Extended Bytespider ChatGPT-User Claude-User Perplexity-User PerplexityBot; do
    if printf '%s\n' "$ROBOTS" | awk -v ua="$ua" '
        BEGIN { ua = tolower(ua); n = 0; prev_rule = 0; hit = 0 }
        {
          line = $0; sub(/#.*/, "", line); gsub(/^[ \t]+|[ \t]+$/, "", line)
          if (line == "" || index(line, ":") == 0) next
          key = tolower(substr(line, 1, index(line, ":") - 1)); gsub(/[ \t]/, "", key)
          val = substr(line, index(line, ":") + 1); gsub(/^[ \t]+|[ \t]+$/, "", val)
          if (key == "user-agent") {
            if (prev_rule) { split("", grp); n = 0; prev_rule = 0 }
            grp[++n] = tolower(val)
          } else if (key == "disallow" || key == "allow") {
            prev_rule = 1
            if (key == "disallow" && val == "/") for (i = 1; i <= n; i++) if (grp[i] == ua) hit = 1
          }
        }
        END { exit hit ? 0 : 1 }'; then
      printf '   [OK] %-16s Disallow: /\n' "$ua"
    else
      printf '   [--] %-16s tidak diblokir di robots.txt\n' "$ua"
    fi
  done
fi

echo
echo "2) Respons server per User-Agent  ($URL)"
code() { curl -s -o /dev/null -w '%{http_code}' --max-time 15 -A "$1" "$URL"; }
BROWSER='Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/131.0.0.0 Safari/537.36'
BASE="$(code "$BROWSER")"
printf '   %-16s %s  (pembanding)\n' "Browser biasa" "$BASE"
case "$BASE" in 2*|3*) ;; *) echo "   [!] Browser biasa pun tidak mendapat 2xx/3xx. Hasil di bawah kurang bisa dipercaya." ;; esac

while IFS='|' read -r name expect ua; do
  [ -z "$name" ] && continue
  c="$(code "$ua")"
  case "$c" in
    401|403|406|429|451|503) st="DIBLOKIR" ;;
    2*|3*) st="LOLOS" ;;
    *) st="?" ;;
  esac
  printf '   %-16s %s  %-8s (level yang memblokir: %s)\n' "$name" "$c" "$st" "$expect"
done <<'EOF'
GPTBot|training+|Mozilla/5.0 AppleWebKit/537.36 (KHTML, like Gecko; compatible; GPTBot/1.3; +https://openai.com/gptbot)
ClaudeBot|training+|Mozilla/5.0 AppleWebKit/537.36 (KHTML, like Gecko; compatible; ClaudeBot/1.0; +claudebot@anthropic.com)
CCBot|training+|CCBot/2.0 (https://commoncrawl.org/faq/)
Bytespider|training+|Mozilla/5.0 (Linux; Android 5.0) AppleWebKit/537.36 (KHTML, like Gecko) Mobile Safari/537.36 (compatible; Bytespider; spider-feedback@bytedance.com)
ChatGPT-User|clone+|Mozilla/5.0 AppleWebKit/537.36 (KHTML, like Gecko); compatible; ChatGPT-User/1.0; +https://openai.com/bot
Claude-User|clone+|Mozilla/5.0 AppleWebKit/537.36 (KHTML, like Gecko; compatible; Claude-User/1.0; +Claude-User@anthropic.com)
FirecrawlAgent|clone+|Mozilla/5.0 (compatible; FirecrawlAgent/1.0; +https://firecrawl.dev)
Scrapy|clone+|Scrapy/2.11.2 (+https://scrapy.org)
PerplexityBot|strict|Mozilla/5.0 AppleWebKit/537.36 (KHTML, like Gecko; compatible; PerplexityBot/1.0; +https://perplexity.ai/perplexitybot)
OAI-SearchBot|strict|Mozilla/5.0 AppleWebKit/537.36 (KHTML, like Gecko); compatible; OAI-SearchBot/1.0; +https://openai.com/searchbot
Googlebot|jangan|Mozilla/5.0 (compatible; Googlebot/2.1; +http://www.google.com/bot.html)
EOF

echo
echo "Catatan: banyak agen AI memakai User-Agent browser biasa, jadi blokir berbasis User-Agent tidak menangkap semuanya."
echo "Untuk bot yang menyamar, aktifkan proteksi bot di Cloudflare atau Vercel Firewall."
