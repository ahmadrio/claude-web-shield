# Server: VPS, Docker, Nginx

## SSH dan OS (Ubuntu)

- `/etc/ssh/sshd_config`: `PasswordAuthentication no`, `PermitRootLogin no` (atau `prohibit-password`), login hanya dengan SSH key. Terapkan: `sudo systemctl restart ssh`. Pastikan login dengan key sudah berhasil di sesi lain sebelum menutup sesi lama.
- Firewall: `sudo ufw default deny incoming && sudo ufw allow OpenSSH && sudo ufw allow 80,443/tcp && sudo ufw enable`.
- Pasang `fail2ban` untuk SSH dan `unattended-upgrades` untuk patch keamanan otomatis.
- Pakai user deploy terpisah. Aplikasi tidak dijalankan sebagai root.

## Docker

- **Port yang di-publish Docker melewati UFW.** `ports: ["5432:5432"]` membuka Postgres ke internet walau UFW menolak port itu.
  - Database/Redis: jangan di-publish. Aplikasi mengakses lewat network internal compose (`DB_HOST=postgres`).
  - Kalau host perlu akses: `"127.0.0.1:5432:5432"`.
  - App di belakang Nginx host: `"127.0.0.1:3000:3000"`.
- Image dengan tag versi spesifik (bukan `latest`), base image slim/alpine, dan `USER` non-root di Dockerfile.
- Secret lewat `env_file: .env` yang tidak di-commit, bukan hardcode di compose atau Dockerfile. Wajib ada `.dockerignore` (minimal `.env`, `.git`, `node_modules`).
- Satu Postgres untuk beberapa aplikasi: satu database dan satu user per aplikasi, user aplikasi bukan superuser:

```sql
CREATE USER app_toko WITH PASSWORD 'ganti-dengan-password-acak';
CREATE DATABASE toko OWNER app_toko;
REVOKE CONNECT ON DATABASE toko FROM PUBLIC;
```

## Nginx

```nginx
# di http {} (mis. /etc/nginx/conf.d/security.conf)
server_tokens off;
client_max_body_size 10m;
limit_req_zone $binary_remote_addr zone=perip:10m rate=10r/s;

server {
    listen 443 ssl http2;          # nginx >= 1.25.1: "listen 443 ssl;" + "http2 on;"
    server_name domainanda.com;

    add_header Strict-Transport-Security "max-age=31536000; includeSubDomains" always;
    add_header X-Content-Type-Options "nosniff" always;
    add_header X-Frame-Options "SAMEORIGIN" always;
    add_header Referrer-Policy "strict-origin-when-cross-origin" always;
    add_header Permissions-Policy "camera=(), microphone=(), geolocation=()" always;

    # blok file tersembunyi (.env, .git), kecuali .well-known untuk certbot
    location ~ /\.(?!well-known) { deny all; }

    location / {
        limit_req zone=perip burst=20 nodelay;
        proxy_pass http://127.0.0.1:3000;
        proxy_set_header Host $host;
        proxy_set_header X-Real-IP $remote_addr;
        proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
        proxy_set_header X-Forwarded-Proto $scheme;
    }
}
```

- `add_header` di dalam `location` menimpa semua `add_header` dari level `server`. Kalau sebuah location punya `add_header` sendiri, ulangi header keamanannya di sana.
- Laravel/PHP-FPM: `root /var/www/app/public;` dan hanya `index.php` yang boleh dieksekusi PHP. File `.php` lain di-`return 404`.
- Di belakang Cloudflare: `set_real_ip_from <rentang IP Cloudflare>;` dan `real_ip_header CF-Connecting-IP;` (daftar IP di cloudflare.com/ips) agar rate limit per IP benar. Opsional: firewall origin hanya menerima IP Cloudflare.
- TLS lewat certbot (`sudo certbot --nginx`). Cek perpanjangan otomatis: `systemctl list-timers | grep certbot`.
- Setiap perubahan: `sudo nginx -t && sudo systemctl reload nginx`.

## Backup

- Backup database terjadwal (`pg_dump`/`mysqldump`) ke lokasi lain (bukan VPS yang sama), terenkripsi, dan uji restore secara berkala.

## Cek cepat setelah deploy

- `bash scripts/check-headers.sh https://domainanda.com` (relatif terhadap folder skill secure-web)
- `sudo ss -tulpn`: hanya 22/80/443 yang listen di `0.0.0.0`/`[::]`. Port container lain di `127.0.0.1`.
- Dari luar (hanya untuk server milik sendiri): `nmap -Pn domainanda.com`.
