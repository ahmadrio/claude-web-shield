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
| `web-shield:pr-review` | Review pull request (GitHub) / merge request (GitLab): keamanan, kebenaran logika, dampak ke fitur, migrasi, performa, test. Temuan diverifikasi dengan file:baris dan skenario gagal; bisa dikirim sebagai komentar |
| `web-shield:anti-clone` | Blokir crawler dan agen AI, anti scraping, deteksi kloning, bukti hukum |
| `security-guidance` (plugin resmi Anthropic) | Dipasang oleh `install.sh`. Me-review otomatis setiap edit, setiap akhir giliran, dan setiap commit Claude, memakai standar web-shield di `guidance/` |
| `rules/web-shield.md` | Aturan global di `~/.claude/rules/` agar Claude Code memakai skill di atas di setiap proyek tanpa diminta |

### Plugin pendamping: `macos-app`

Standar untuk setiap aplikasi desktop macOS (ikut terpasang lewat `install.sh`):

| Komponen | Fungsi |
| :- | :- |
| `macos-app:macos-standar` | Minimum macOS 26, tampilan Liquid Glass terbaru lewat komponen sistem, auto-update yang memasang dan membuka ulang aplikasi tanpa klik, halaman sambutan dan izin, tour tombol dan pintasan, alur rilis |
| `macos-app:tata-ulang-ui-mac` | Improvisasi UI/UX: menu, tombol, jarak dan padding, alur, form, dialog, teks, serta kondisi kosong dan error yang kurang pas langsung diperbaiki dan dijelaskan. Memastikan minimum macOS 26 sampai ke hasil build. Bertanya dulu sebelum menghapus fitur atau mengubah pengaman |
| `macos-app:desain-mac-liquid-glass` | Gaya tampilan yang sama untuk semua aplikasi: Liquid Glass agak solid, susunan layar baku, aturan warna dan sudut |
| `templates/PembaruOtomatis.swift` | Pembaru siap pakai tanpa pustaka luar: cek GitHub Releases, unduh, periksa sertifikat dan versi, tunggu saat aman, tukar, buka lagi |
| `cek-standar.sh` | Pemeriksa proyek: LULUS / GAGAL / PERIKSA |
| `macos-app:backup-keychain` | Cadangan Keychain dan sertifikat penanda tangan ke iCloud Drive, terenkripsi AES-256 |
| `buat-sertifikat.sh` | Membuat sertifikat aplikasi baru yang langsung dicadangkan |

Langkah pertama di Mac Anda, sekali saja, langsung di Terminal (kata sandinya jangan lewat chat):

```bash
B="$(find ~/.claude/plugins -path '*macos-app*' -name backup-keychain.sh | tail -1)"
bash "$B" siapkan            # buat kata sandi cadangan, simpan juga di aplikasi Passwords
bash "$B" cadangkan --p12    # cadangkan semua sertifikat yang sudah ada; macOS meminta izin per kunci
bash "$B" cek                # semua harus SUDAH
```

Hasilnya di **iCloud Drive › Backup Keychain**. Lewati plugin ini dengan `WEB_SHIELD_SKIP_MACOS=1`.

### Plugin pendamping: `mobile-app`

Standar desain untuk aplikasi Android dan iPhone, dan cara menilai desain yang sudah jadi (ikut terpasang lewat `install.sh`):

| Komponen | Fungsi |
| :- | :- |
| `mobile-app:tata-letak-mobile` | Letak dan alur yang mudah digunakan: zona jempol, menu, form, jarak, dan pola layar siap pakai (beranda, daftar, detail, form, pencarian, pengaturan). Yang kurang pas langsung dibenahi dan dijelaskan |
| `mobile-app:desain-android` | Tampilan Material 3 Expressive: komponen terbaru dan penggantinya, warna dinamis, mode gelap, layar penuh sampai tepi, gestur kembali, layar lipat dan tablet |
| `mobile-app:desain-iphone` | Tampilan Liquid Glass iOS 26 dan 27, satu keluarga dengan aplikasi Mac: tab bar, toolbar, sheet, Dynamic Type, haptic, ikon berlapis, iPhone Duo |
| `mobile-app:audit-desain-mobile` | Menilai desain yang sudah dikerjakan tanpa mengubah kode: skor 10 bagian, kekurangan menurut tingkat keparahan lengkap dengan buktinya, dan apa yang dibenahi dulu |
| `cek-desain.sh` | Pemeriksa kode: LULUS / GAGAL / PERIKSA untuk Compose, SwiftUI, Flutter, dan React Native |

Urutan kerjanya: **audit → benahi letak → benahi tampilan → audit lagi.** Lewati plugin ini dengan `WEB_SHIELD_SKIP_MOBILE=1`.

### Plugin pendamping: `review-dulu`

Alurnya: **selesai dikerjakan → screenshot hasil → Anda setuju → commit.** Kalau belum setuju, Claude mengerjakan revisi, lalu mengirim screenshot baru.

| Komponen | Fungsi |
| :- | :- |
| `review-dulu:minta-review` | Cara mengambil screenshot web, aplikasi macOS, mobile, atau hasil perintah, dan cara meminta persetujuan |
| `review.sh minta` | Membuat halaman review (gambar, hasil test, daftar berkas) dan membukanya di Mac |
| Hook `git commit` | Commit ditahan sampai hasilnya ditunjukkan dan Anda menjawab; ditahan lagi kalau isinya berubah setelah Anda lihat |

Ingin langsung commit tanpa review? Katakan saja. Lewati plugin ini dengan `WEB_SHIELD_SKIP_REVIEW=1`, atau matikan penahan di satu lingkungan dengan `REVIEW_DULU_SKIP=1`.

### Plugin pendamping: `dev-cleanup`

Dev server, aplikasi hasil build, watcher, dan container uji dimatikan setiap kali pekerjaan selesai atau dijeda.

| Hook | Yang dilakukan |
| :- | :- |
| Sesi dimulai | Mencatat proses yang sudah berjalan, supaya tidak ikut dimatikan |
| Claude selesai menjawab | Kalau masih ada proses uji, meminta Claude mematikannya |
| Sesi berakhir | Mematikan sisanya otomatis |

Hasil uji (laporan, log, screenshot, aplikasi percobaan, folder sementara) juga dihapus setelah uji berhasil, supaya tidak memakan disk.

Yang tidak disentuh: proses di terminal lain, service yang sudah berjalan sebelum sesi, PM2, server MCP, aplikasi di `/Applications`, dan proyek lain. Mau aplikasinya tetap menyala? Katakan "biarkan menyala". Lewati plugin ini dengan `WEB_SHIELD_SKIP_CLEANUP=1`.

### Plugin pendamping: `kode-error`

Setiap error yang terlihat pengguna punya nomor tetap, misalnya `KOS-2003`, lengkap dengan penyebab dan cara mengatasinya.

| Komponen | Fungsi |
| :- | :- |
| `kode-error:katalog-error` | Aturan penomoran, isi pesan, keamanan, dan pola untuk Laravel, React/Next.js, Go, dan Swift |
| `kode_error.py` | `init` · `tambah` · `cari` · `pensiunkan` · `buat ts\|php\|go\|swift` · `sinkron` · `cek` |

Sumbernya satu berkas `errors.json`; `docs/KODE-ERROR.md` dan konstanta di kode dibuat otomatis darinya. Lewati plugin ini dengan `WEB_SHIELD_SKIP_KODE=1`.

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
/plugin install kode-error@pace-tools
```

Plugin lain di marketplace yang sama: `macos-app`, `mobile-app`, `review-dulu`, `dev-cleanup`, `bahasa-id`, `e2e-ego`, `dot-tools`. Lalu salin berkas `rules/<nama-plugin>.md` yang dipasang ke `~/.claude/rules/` (Windows: `%USERPROFILE%\.claude\rules\`).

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
bash plugins/macos-app/skills/macos-standar/scripts/cek-standar.sh /path/ke/proyek   # standar app macOS
bash plugins/mobile-app/skills/audit-desain-mobile/scripts/cek-desain.sh /path/ke/proyek   # desain app Android/iPhone/Flutter/RN
bash plugins/dev-cleanup/scripts/matikan-uji.sh daftar            # proses uji yang masih menyala
python3 plugins/kode-error/skills/katalog-error/scripts/kode_error.py --root /path/ke/proyek cek
bash $S/secure-mobile/scripts/scan-mobile.sh /path/ke/proyek      # app Android/iOS/Flutter/RN
bash $S/safe-fix/scripts/run-checks.sh baseline /path/ke/proyek   # sebelum perbaikan
bash $S/safe-fix/scripts/run-checks.sh compare  /path/ke/proyek   # sesudah perbaikan
bash $S/pr-review/scripts/pr-context.sh [url-pr/mr | --base origin/develop]   # konteks + sinyal risiko PR/MR
bash $S/anti-clone/scripts/ai-bots.sh clone robots        # robots | nginx | php | ts | regex | list
bash $S/anti-clone/scripts/check-ai-block.sh https://domainanda.com
```

## Review PR/MR

- **GitHub:** jalankan dari laptop, `/web-shield:pr-review <url-pr> --comment`. Plugin ini tidak memakai dan tidak menyarankan GitHub Actions, karena kuota menitnya terbatas.
- **GitLab CI** (`plugins/web-shield/skills/pr-review/templates/gitlab-mr-review.yml`): isi variabel masked `ANTHROPIC_API_KEY` dan `GITLAB_REVIEW_TOKEN` (Project Access Token scope `api`), gabungkan ke `.gitlab-ci.yml`. Setiap MR non-draft mendapat satu komentar ringkasan yang diperbarui tiap push. Detail: `skills/pr-review/references/gitlab-ci.md`.

Review AI melengkapi reviewer manusia, bukan menggantikan aturan approval.

## Update

Jalankan ulang `install.sh`. Auto-update marketplace (`/plugin` → Marketplaces → `pace-tools` → Enable auto-update) hanya memperbarui plugin yang sudah terpasang; plugin baru dan aturan di `~/.claude/rules/` tetap butuh `install.sh`.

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
  skills/pr-review/                    SKILL.md, references/, scripts/pr-context.sh, templates/ (GitLab CI)
  skills/anti-clone/                   SKILL.md, references/, scripts/ai-bots.sh, scripts/check-ai-block.sh, data/
guidance/                              standar web-shield untuk plugin security-guidance → ~/.claude/
plugins/macos-app/
  skills/macos-standar/                SKILL.md, references/ (auto-update, liquid-glass, sambutan-dan-tour), templates/PembaruOtomatis.swift, scripts/cek-standar.sh
  skills/tata-ulang-ui-mac/            SKILL.md, references/jarak.md
  skills/desain-mac-liquid-glass/      SKILL.md
  skills/backup-keychain/              SKILL.md, scripts/backup-keychain.sh, scripts/buat-sertifikat.sh
plugins/mobile-app/
  skills/tata-letak-mobile/            SKILL.md, references/pola-layar.md
  skills/desain-android/               SKILL.md, references/komponen-material3.md
  skills/desain-iphone/                SKILL.md, references/liquid-glass-ios.md
  skills/audit-desain-mobile/          SKILL.md, references/rubrik.md, scripts/cek-desain.sh
  references/                          dipakai bersama: sambutan-izin-tour.md, lintas-platform.md
plugins/review-dulu/
  hooks/hooks.json, scripts/review.sh, skills/minta-review/SKILL.md
plugins/dev-cleanup/
  hooks/hooks.json, scripts/matikan-uji.sh, skills/matikan-uji/SKILL.md
plugins/kode-error/
  skills/katalog-error/                SKILL.md, references/pola-stack.md, scripts/kode_error.py
plugins/e2e-ego/
  skills/e2e-ego/                      SKILL.md, harness/ego-e2e.mjs, scripts/run-e2e.sh, templates/, references/
plugins/bahasa-id/
  skills/bahasa-jelas/                 SKILL.md, references/ (kata baku, istilah teknis), scripts/cek-bahasa.sh + kamus.tsv
plugins/dot-tools/
  skills/dot-project, dot-product, dot-engineering, dot-design, dot-qa,
         dot-devops, dot-sales, dot-marketing, dot-hr, dot-finance   (SKILL.md + template)
rules/<plugin>.md                      aturan global → ~/.claude/rules/
tests/semua.sh                         uji semua skrip di laptop; tambah --mac untuk uji auto-update dan Keychain asli
install.sh
assets/social-preview.png              gambar social preview GitHub + banner README
```

## Lisensi

MIT
