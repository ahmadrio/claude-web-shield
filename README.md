# claude-web-shield

Plugin Claude Code untuk menjadikan keamanan website sebagai standar default di semua proyek: secure coding + audit, dan proteksi anti-clone (blokir bot AI, anti scraping, deteksi kloning).

| Komponen | Fungsi |
| :- | :- |
| `web-shield:secure-web` | Standar keamanan saat menulis kode, plus mode audit (Laravel, React/Vite, Next.js, Node, Go, Docker, Nginx) |
| `web-shield:anti-clone` | Blokir crawler dan agen AI, anti scraping, deteksi kloning, bukti hukum |
| `rules/web-shield.md` | Aturan global di `~/.claude/rules/` agar Claude Code memakai dua skill di atas di setiap proyek tanpa diminta |

## Pasang

**macOS / Linux / WSL**

```bash
curl -fsSL https://raw.githubusercontent.com/ahmadrio/claude-web-shield/main/install.sh | bash
```

Kalau repo ini private, clone dulu lalu jalankan installer dari folder clone:

```bash
git clone git@github.com:ahmadrio/claude-web-shield.git
cd claude-web-shield && ./install.sh
```

**Windows / manual** (ketik di dalam Claude Code):

```text
/plugin marketplace add ahmadrio/claude-web-shield
/plugin install web-shield@pace-tools
```

Lalu salin `rules/web-shield.md` ke `~/.claude/rules/` (Windows: `%USERPROFILE%\.claude\rules\`).

Setelah itu buka sesi Claude Code baru, atau jalankan `/reload-plugins`.

## Pakai

Otomatis: setiap kali Claude Code menulis atau me-review kode web, standar `secure-web` dipakai. Saat menyiapkan website publik atau membahas scraping/bot AI, `anti-clone` dipakai.

Manual:

| Perintah | Hasil |
| :- | :- |
| `/web-shield:secure-web audit` | Audit proyek: scan pola rawan, audit dependency, checklist OWASP Top 10:2025, laporan + tawaran perbaikan |
| `/web-shield:secure-web audit https://domain.com` | Sama, ditambah cek security header dan file sensitif di domain tersebut |
| `/web-shield:anti-clone clone` | Pasang proteksi anti-clone level `clone` |
| `/web-shield:anti-clone training` | Hanya blokir crawler pelatihan AI |

Level anti-clone:

| Level | Diblokir | Dampak |
| :- | :- | :- |
| `training` | Crawler pelatihan model (GPTBot, ClaudeBot, CCBot, Google-Extended, Bytespider, …) | Situs tetap bisa dikutip AI search |
| `clone` | `training` + agen AI dan scraper yang membuka halaman atas perintah orang (ChatGPT-User, Claude-User, Firecrawl, Crawl4AI, Scrapy, Cursor, …) | Indexer AI search masih boleh |
| `strict` | Semua bot di daftar [ai.robots.txt](https://github.com/ai-robots-txt/ai.robots.txt) | Situs tidak muncul di AI search |

Googlebot, Bingbot, Applebot, dan facebookexternalhit tidak pernah diblokir.

Script juga bisa dijalankan langsung tanpa Claude:

```bash
S=plugins/web-shield/skills
bash $S/secure-web/scripts/scan.sh /path/ke/proyek
bash $S/secure-web/scripts/check-headers.sh https://domainanda.com
bash $S/anti-clone/scripts/ai-bots.sh clone robots        # robots | nginx | php | ts | regex | list
bash $S/anti-clone/scripts/check-ai-block.sh https://domainanda.com
```

## Update

Jalankan ulang `install.sh`, atau aktifkan auto-update: `/plugin` → Marketplaces → `pace-tools` → Enable auto-update.

Memperbarui snapshot daftar bot AI di repo ini:

```bash
F=plugins/web-shield/skills/anti-clone/data/ai-bots-all.txt
{ echo "# Snapshot dari https://github.com/ai-robots-txt/ai.robots.txt ($(date +%F))"
  curl -fsSL https://raw.githubusercontent.com/ai-robots-txt/ai.robots.txt/main/robots.txt \
    | tr -d '\r' | grep -i '^user-agent:' | sed 's/^[^:]*:[[:space:]]*//' | grep -v '^__'; } > "$F.new" && mv "$F.new" "$F"
```

## Batasan

- Tidak ada cara mencegah orang men-screenshot halaman lalu menyuruh AI membuat ulang tampilannya. Plugin ini mempersulit penyalinan otomatis, melindungi aset bernilai, dan menyiapkan bukti untuk takedown.
- Blokir berbasis User-Agent tidak menangkap bot yang menyamar sebagai browser. Untuk itu pakai Cloudflare atau Vercel Firewall.
- Hasil `scan.sh` adalah kandidat, bukan vonis. Audit ini bukan pengganti pentest profesional.
- Pengujian aktif (`check-headers.sh`, `check-ai-block.sh`) hanya untuk situs milik sendiri.

## Struktur

```text
.claude-plugin/marketplace.json        marketplace "pace-tools"
plugins/web-shield/
  .claude-plugin/plugin.json
  skills/secure-web/                   SKILL.md, references/, scripts/scan.sh, scripts/check-headers.sh
  skills/anti-clone/                   SKILL.md, references/, scripts/ai-bots.sh, scripts/check-ai-block.sh, data/
rules/web-shield.md                    aturan global → ~/.claude/rules/
install.sh
```

## Lisensi

MIT
