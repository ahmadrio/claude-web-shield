# Aturan repo claude-web-shield

Marketplace plugin `pace-tools`. Isi ditulis dalam bahasa Indonesia mengikuti `plugins/bahasa-id`.

- Menambah plugin: `plugins/<nama>/.claude-plugin/plugin.json`, entri di `.claude-plugin/marketplace.json`, `rules/<nama>.md` (singkat, dimuat di setiap sesi), pemasangan + opsi `WEB_SHIELD_SKIP_*` di `install.sh` (termasuk penanda di `install_file`), README, dan uji di `tests/`.
- `version` di `plugin.json` sengaja kosong: setiap commit di `main` menjadi versi baru, jadi update langsung sampai.
- Skrip shell harus jalan di `/bin/bash` 3.2 (macOS) dan Linux: tanpa array asosiatif, `mapfile`, atau opsi khusus GNU.
- `guidance/claude-security-guidance.md` maksimal 8 KB.
- Sebelum push: `for t in tests/*.sh; do bash "$t" || break; done`, `shellcheck -S warning $(git ls-files '*.sh')`, dan `claude plugin validate .`
- `tests/pembaru-macos.sh` dan bagian macOS di `tests/backup-keychain.sh` hanya jalan di CI, karena mengganti keychain default selama uji.
- Tidak ada data rahasia, path pribadi, atau nama klien di repo ini: repo-nya publik.
