# claude-web-shield

![claude-web-shield: standar keamanan default untuk web, auth, API, desktop, dan mobile di Claude Code](assets/social-preview.png)

Plugin Claude Code untuk menjadikan keamanan aplikasi sebagai standar default di semua proyek: secure coding + audit untuk web, API, desktop (macOS/Electron/Tauri), dan mobile (Android/iOS), perbaikan celah tanpa merusak fitur, dan proteksi anti-clone (blokir bot AI, anti scraping, deteksi kloning).

Asumsi dasarnya: penyerang sekarang memakai AI untuk memetakan endpoint, membaca bundle JS, APK, dan binary aplikasi, lalu mencoba ribuan payload dengan cepat. Jadi celah harus ditutup sebelum kode sampai production, dan tidak ada secret yang aman disimpan di sisi client (frontend, APK, atau aplikasi desktop).

| Komponen | Fungsi |
| :- | :- |
| `web-shield:secure-web` | Standar keamanan saat menulis kode, plus mode audit (Laravel, React/Vite, Next.js, Node, Go, Docker, Nginx, fitur AI/LLM) |
| `web-shield:api-security` | Standar dan audit khusus API berbasis OWASP API Security Top 10 (2023): BOLA/IDOR, mass assignment, rate limit, JWT/Sanctum, GraphQL, webhook |
| `web-shield:secure-desktop` | Standar dan audit aplikasi desktop (macOS native/SwiftUI via Xcode, Electron, Tauri): penyimpanan secret di Keychain, auto-update bertanda tangan, perintah sistem/operasi file aman, isolasi WebView/IPC, code signing/entitlement |
| `web-shield:secure-mobile` | Standar dan audit aplikasi mobile (Android Kotlin/Java, iOS, Flutter, React Native): secret tidak di-embed di APK, komponen `exported`, storage terenkripsi, WebView, cleartext/TLS, permission |
| `web-shield:safe-fix` | Alur memperbaiki celah tanpa merusak fitur: baseline test, test regresi, perubahan minimal, rilis bertahap, rollback |
| `web-shield:pr-review` | Review pull request (GitHub) / merge request (GitLab): keamanan, kebenaran logika, dampak ke fitur, migrasi, performa, test. Temuan diverifikasi dengan file:baris dan skenario gagal; bisa dikirim sebagai komentar, atau jalan otomatis di CI |
| `web-shield:anti-clone` | Blokir crawler dan agen AI, anti scraping, deteksi kloning, bukti hukum |
| `security-guidance` (plugin resmi Anthropic) | Dipasang oleh `install.sh`. Me-review otomatis setiap edit, setiap akhir giliran, dan setiap commit Claude, memakai standar web-shield di `guidance/` |
| `rules/web-shield.md` | Aturan global di `~/.claude/rules/` agar Claude Code memakai skill di atas di setiap proyek tanpa diminta |

### Plugin pendamping: `bahasa-id`

Marketplace yang sama juga berisi plugin `bahasa-id` (ikut terpasang lewat `install.sh`):

| Komponen | Fungsi |
| :- | :- |
| `bahasa-id:bahasa-jelas` | Menulis bahasa Indonesia yang baik, jelas, dan mudah dipahami: inti di depan, kalimat pendek, kata baku (KBBI/EYD V), istilah teknis disesuaikan dengan pembaca (developer, klien, awam), plus teks UI yang jelas |
| `cek-bahasa.sh` | Pemeriksa otomatis untuk Markdown/teks: kata tidak baku, ejaan di/ke, kata mubazir, bahasa informal, kalimat terlalu panjang |
| `rules/bahasa-id.md` | Aturan global agar semua tulisan berbahasa Indonesia memakai standar ini |

Pakai: `/bahasa-id:bahasa-jelas README.md`, "rapikan bahasa pesan ini untuk klien", atau langsung `bash plugins/bahasa-id/skills/bahasa-jelas/scripts/cek-bahasa.sh draf.md`. Lewati pemasangannya dengan `WEB_SHIELD_SKIP_BAHASA=1 ./install.sh`.

### Plugin pendamping: `e2e-ego`

Uji end-to-end memakai [ego lite](https://github.com/citrolabs/ego-lite) (`ego-browser`), bukan Playwright. Skenario `*.e2e.mjs` berjalan berurutan sebagai tab di ego lite yang sudah terbuka, jadi tidak meluncurkan browser baru per test.

| Komponen | Fungsi |
| :- | :- |
| `e2e-ego:e2e-ego` | Membuat, menjalankan, dan menganalisis skenario E2E; QA eksploratif; aturan aman (akun uji, profil khusus, tanpa hapus cookie profil) |
| `run-e2e.sh` | `init` membuat `e2e/ego/` (config, contoh, .gitignore); `run` menjalankan semua skenario, menyimpan laporan JSON + screenshot saat gagal, exit 1 kalau ada yang gagal |
| `harness/ego-e2e.mjs` | `step()` + `expect.url/text/visible/hidden/count/value/status`, task space ditutup otomatis |
| `rules/e2e-ego.md` | Aturan global: E2E pakai ego lite, jangan pasang Playwright tanpa diminta |

`install.sh` juga memasang plugin resmi `ego` (skill `ego-browser`) dari [citrolabs/ego-lite](https://github.com/citrolabs/ego-lite), dan di macOS menjalankan installer resmi aplikasi ego lite kalau belum ada (setelah itu selesaikan onboarding di aplikasinya). Windows: unduh dari https://lite.ego.app/. Linux belum didukung. Hanya skill tanpa aplikasi: `WEB_SHIELD_SKIP_EGO_APP=1`. Karena belum ada versi Linux, suite ini untuk dijalankan di laptop, bukan runner CI Linux. Lewati pemasangan dengan `WEB_SHIELD_SKIP_E2E=1`.

### Plugin pendamping: `dot-tools`

Standar dan template kerja per jabatan di PT DOT Indonesia (ikut terpasang lewat `install.sh`). Satu skill per peran, dengan template siap pakai dalam bahasa Indonesia. Skill teknis menunjuk ke plugin yang sudah ada (`web-shield`, `e2e-ego`, `impeccable`) agar tidak ada duplikasi.

| Skill | Untuk | Isi |
| :- | :- | :- |
| `dot-tools:dot-project` | PM / Delivery | Proposal, estimasi, timeline, status report, notulen, risk log |
| `dot-tools:dot-product` | Product / BA | PRD, user story, acceptance criteria, backlog |
| `dot-tools:dot-engineering` | Developer / Tech Lead | Git flow, commit, alur PR, definition of done (keamanan → `web-shield`) |
| `dot-tools:dot-design` | UI/UX Designer | Design brief, handoff (buat/review UI → `impeccable`) |
| `dot-tools:dot-qa` | QA / Tester | Test plan, test case, bug report (otomasi → `e2e-ego`) |
| `dot-tools:dot-devops` | DevOps / SysAdmin | Runbook deploy, checklist rilis, postmortem |
| `dot-tools:dot-sales` | Sales / Account | Quotation, surat penawaran, follow-up klien |
| `dot-tools:dot-marketing` | Marketing / Content | Content brief, copy sosmed, artikel, checklist SEO |
| `dot-tools:dot-hr` | HR / Rekrutmen | Job desc, panduan wawancara, screening, kerangka offer |
| `dot-tools:dot-finance` | Finance / Admin | Invoice, budget proyek, laporan pengeluaran |
| `rules/dot-tools.md` | — | Aturan global agar Claude memilih skill sesuai jenis pekerjaan |

Template-nya standar software house dan dimaksudkan untuk disesuaikan dengan format asli DOT (proposal, invoice, PRD). Lewati pemasangan dengan `WEB_SHIELD_SKIP_DOT=1`.

### Lapisan perlindungan

| Kapan | Alat | Yang ditangkap |
| :- | :- | :- |
| Saat Claude menulis kode | `secure-web` + `api-security` + `secure-desktop`/`secure-mobile` (aturan) dan `security-guidance` (review otomatis) | Celah umum langsung diperbaiki di sesi yang sama |
| Sebelum merge | `/web-shield:pr-review`, `/security-review` (bawaan Claude Code) | Review PR/MR menyeluruh; review keamanan branch saat ini |
| Audit berkala | `/web-shield:secure-web audit`, `/web-shield:api-security audit` | Pola rawan, dependency, secret di riwayat git, OWASP Top 10 web dan API |
| Saat memperbaiki | `/web-shield:safe-fix` | Memastikan fitur tetap jalan setelah patch |
| Setelah deploy | `check-headers.sh`, `api-probe.sh` | Header, CORS, dokumentasi/panel terbuka, introspection, error verbose |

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

Plugin resmi `security-guidance` (manual):

```text
/plugin install security-guidance@claude-plugins-official
```

Lalu salin `guidance/claude-security-guidance.md` dan `guidance/security-patterns.json` ke `~/.claude/`. Plugin ini butuh Python 3.10+ dan proyek berupa repo git. Review berbasis model memakai kuota Claude (default model Opus); atur dengan `SECURITY_REVIEW_MODEL`, atau matikan sementara dengan `SECURITY_GUIDANCE_DISABLE=1`. Lewati pemasangannya di installer dengan `WEB_SHIELD_SKIP_GUIDANCE=1`.

Setelah itu buka sesi Claude Code baru, atau jalankan `/reload-plugins`.

## Pakai

Otomatis: setiap kali Claude Code menulis atau me-review kode web, standar `secure-web` dipakai; untuk endpoint API ditambah `api-security`; untuk aplikasi desktop (macOS/Electron/Tauri) dipakai `secure-desktop`, untuk aplikasi mobile (Android/iOS/Flutter/RN) dipakai `secure-mobile`; saat memperbaiki celah, `safe-fix` dipakai. Saat menyiapkan website publik atau membahas scraping/bot AI, `anti-clone` dipakai. `security-guidance` berjalan di latar belakang di setiap repo git.

Peta cepat ancaman→kontrol untuk kelima permukaan (web, auth, API, desktop, mobile) ada di `plugins/web-shield/skills/secure-web/references/peta-ancaman-kontrol.md`.

Manual:

| Perintah | Hasil |
| :- | :- |
| `/web-shield:secure-web audit` | Audit proyek: scan pola rawan, audit dependency, checklist OWASP Top 10:2025, laporan + tawaran perbaikan |
| `/web-shield:secure-web audit https://domain.com` | Sama, ditambah cek security header dan file sensitif di domain tersebut |
| `/web-shield:api-security audit` | Audit API: inventaris route, kandidat BOLA/mass assignment/JWT/rate limit, checklist OWASP API Top 10 |
| `/web-shield:api-security audit https://api.domain.com` | Sama, ditambah uji live CORS, dokumentasi terbuka, GraphQL introspection, error verbose |
| `/web-shield:secure-desktop audit` | Audit aplikasi desktop: scan pola rawan (secret di UserDefaults/localStorage, auto-update, perintah sistem, WebView/IPC, entitlement) |
| `/web-shield:secure-mobile audit` | Audit aplikasi mobile: scan secret di APK, komponen `exported`, storage plaintext, WebView, cleartext/TLS |
| `/web-shield:safe-fix` | Perbaiki temuan audit dengan baseline test dan laporan dampak |
| `/web-shield:pr-review` | Review branch saat ini terhadap branch default |
| `/web-shield:pr-review https://github.com/org/repo/pull/12` | Review PR GitHub (butuh `gh`); tambah `--comment` untuk mengirim komentar inline + ringkasan |
| `/web-shield:pr-review https://gitlab.com/grup/proyek/-/merge_requests/45` | Review MR GitLab, termasuk self-hosted (butuh `glab`); `--en` untuk review berbahasa Inggris |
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
bash $S/api-security/scripts/api-scan.sh /path/ke/proyek
bash $S/api-security/scripts/api-probe.sh https://api.domainanda.com --protected /api/user,/api/orders --rate 30:/api/login
bash $S/secure-desktop/scripts/scan-desktop.sh /path/ke/proyek    # app macOS/Electron/Tauri
bash $S/secure-mobile/scripts/scan-mobile.sh /path/ke/proyek      # app Android/iOS/Flutter/RN
bash $S/safe-fix/scripts/run-checks.sh baseline /path/ke/proyek   # sebelum perbaikan
bash $S/safe-fix/scripts/run-checks.sh compare  /path/ke/proyek   # sesudah perbaikan
bash $S/pr-review/scripts/pr-context.sh [url-pr/mr | --base origin/develop]   # konteks + sinyal risiko PR/MR
bash $S/anti-clone/scripts/ai-bots.sh clone robots        # robots | nginx | php | ts | regex | list
bash $S/anti-clone/scripts/check-ai-block.sh https://domainanda.com
```

## Review PR/MR otomatis di CI

Template siap pakai ada di `plugins/web-shield/skills/pr-review/templates/`:

- **GitHub Actions** (`github-pr-review.yml`): pasang Claude GitHub App, isi secret `ANTHROPIC_API_KEY` atau `CLAUDE_CODE_OAUTH_TOKEN`, salin ke `.github/workflows/`. Setiap PR non-draft mendapat komentar inline + satu ringkasan.
- **GitLab CI** (`gitlab-mr-review.yml`): isi variabel masked `ANTHROPIC_API_KEY` dan `GITLAB_REVIEW_TOKEN` (Project Access Token scope `api`), gabungkan ke `.gitlab-ci.yml`. Setiap MR non-draft mendapat satu komentar ringkasan yang diperbarui tiap push.

Atau minta Claude: "pasang review PR otomatis di repo ini". Detail dan catatan keamanan: `skills/pr-review/references/ci.md`. Review AI melengkapi reviewer manusia, bukan menggantikan aturan approval.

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
- Hasil `scan.sh` dan `api-scan.sh` adalah kandidat, bukan vonis. Audit ini bukan pengganti pentest profesional.
- BOLA/IDOR (celah API paling sering) tidak bisa dipastikan dengan scan otomatis. Uji dengan dua akun dan simpan sebagai test regresi.
- `security-guidance` tidak memblokir edit atau commit; temuannya diberikan ke Claude untuk diperbaiki, dan reviewer model bisa terlewat.
- Pengujian aktif (`check-headers.sh`, `check-ai-block.sh`, `api-probe.sh`) hanya untuk situs milik sendiri.

## Struktur

```text
.claude-plugin/marketplace.json        marketplace "pace-tools"
plugins/web-shield/
  .claude-plugin/plugin.json
  skills/secure-web/                   SKILL.md, references/ (+ ai-features.md, peta-ancaman-kontrol.md), scripts/scan.sh, scripts/check-headers.sh
  skills/api-security/                 SKILL.md, references/, scripts/api-scan.sh, scripts/api-probe.sh
  skills/secure-desktop/               SKILL.md, references/ (macos-swift, electron-tauri), scripts/scan-desktop.sh
  skills/secure-mobile/                SKILL.md, references/ (android, ios-crossplatform), scripts/scan-mobile.sh
  skills/safe-fix/                     SKILL.md, references/, scripts/run-checks.sh
  skills/pr-review/                    SKILL.md, references/, scripts/pr-context.sh, templates/ (GitHub Actions, GitLab CI)
  skills/anti-clone/                   SKILL.md, references/, scripts/ai-bots.sh, scripts/check-ai-block.sh, data/
guidance/                              standar web-shield untuk plugin security-guidance → ~/.claude/
plugins/e2e-ego/
  skills/e2e-ego/                      SKILL.md, harness/ego-e2e.mjs, scripts/run-e2e.sh, templates/, references/
plugins/bahasa-id/
  skills/bahasa-jelas/                 SKILL.md, references/ (kata baku, istilah teknis), scripts/cek-bahasa.sh + kamus.tsv
plugins/dot-tools/
  skills/dot-project, dot-product, dot-engineering, dot-design, dot-qa,
         dot-devops, dot-sales, dot-marketing, dot-hr, dot-finance   (SKILL.md + template)
rules/*.md (web-shield, bahasa-id, e2e-ego, dot-tools)  aturan global → ~/.claude/rules/
install.sh
assets/social-preview.png              gambar social preview GitHub + banner README
```

## Lisensi

MIT
