# Kode Pemblokiran dan Deteksi Kloning

Semua `scripts/...` di bawah relatif terhadap folder skill anti-clone. `LEVEL` = `training`, `clone`, atau `strict`.

## 1. robots.txt

**Statis** (Laravel `public/robots.txt`, Vite `public/robots.txt`, situs HTML):

```bash
bash scripts/ai-bots.sh LEVEL robots >> public/robots.txt
```

Pastikan file tetap punya aturan umum dan sitemap, misalnya:

```text
User-agent: *
Allow: /

Sitemap: https://domainanda.com/sitemap.xml

# --- web-shield: blokir bot AI ... ---
User-agent: GPTBot
...
Disallow: /
```

**Next.js App Router** (`app/robots.ts`):

```bash
bash scripts/ai-bots.sh LEVEL ts > src/lib/ai-bots.ts   # atau lib/ai-bots.ts
```

```ts
// app/robots.ts
import type { MetadataRoute } from 'next'
import { AI_BOTS } from '@/lib/ai-bots'

export default function robots(): MetadataRoute.Robots {
  return {
    rules: [
      { userAgent: '*', allow: '/' },
      { userAgent: AI_BOTS, disallow: '/' },
    ],
    sitemap: 'https://domainanda.com/sitemap.xml',
  }
}
```

## 2. Nginx (VPS)

```bash
bash scripts/ai-bots.sh LEVEL nginx | sudo tee /etc/nginx/conf.d/ai-bots.conf
```

File itu berisi `map` di konteks `http` (Ubuntu sudah meng-include `conf.d/*.conf` di dalam `http {}`). Lalu di setiap `server {}` situs yang dilindungi:

```nginx
set $block_ai $is_ai_bot;
if ($uri = /robots.txt) { set $block_ai 0; }
if ($block_ai) { return 403; }
```

Terapkan: `sudo nginx -t && sudo systemctl reload nginx`.

## 3. Laravel (middleware)

```bash
bash scripts/ai-bots.sh LEVEL php > config/ai-bots.php
```

```php
<?php
// app/Http/Middleware/BlockAiBots.php
namespace App\Http\Middleware;

use Closure;
use Illuminate\Http\Request;
use Symfony\Component\HttpFoundation\Response;

class BlockAiBots
{
    private static ?string $pattern = null;

    public function handle(Request $request, Closure $next): Response
    {
        $ua = (string) $request->userAgent();

        if ($ua !== '' && preg_match(self::pattern(), $ua)) {
            abort(403);
        }

        return $next($request);
    }

    private static function pattern(): string
    {
        if (self::$pattern === null) {
            $bots = array_map(fn (string $b) => preg_quote($b, '/'), config('ai-bots.block', []));
            self::$pattern = $bots ? '/\b(' . implode('|', $bots) . ')\b/i' : '/(?!)/';
        }

        return self::$pattern;
    }
}
```

Daftarkan untuk route web di `bootstrap/app.php` (Laravel 11+):

```php
->withMiddleware(function (Middleware $middleware) {
    $middleware->web(append: [\App\Http\Middleware\BlockAiBots::class]);
})
```

Laravel 10: tambahkan ke `$middlewareGroups['web']` di `app/Http/Kernel.php`. `public/robots.txt` dilayani langsung oleh web server, jadi tidak ikut terblokir. Kalau situs di belakang Nginx yang kamu kelola, blokir di Nginx (bagian 2) lebih hemat karena request tidak sampai ke PHP.

## 4. Next.js (`proxy.ts` / `middleware.ts`)

Next.js 16+: file `proxy.ts` dengan `export function proxy`. Next.js 15 ke bawah: file `middleware.ts` dengan `export function middleware`. Letaknya di root proyek atau di `src/`, sejajar dengan `app/`. Kalau file itu sudah ada (mis. untuk auth), gabungkan logikanya ke fungsi yang sudah ada, jangan buat file kedua.

```ts
// proxy.ts   (Next.js 15 ke bawah: middleware.ts + export function middleware)
import { NextResponse, type NextRequest } from 'next/server'
import { AI_BOTS } from '@/lib/ai-bots'

const escape = (s: string) => s.replace(/[.*+?^${}()|[\]\\/]/g, '\\$&')
const AI_BOT_RE = new RegExp(`\\b(${AI_BOTS.map(escape).join('|')})\\b`, 'i')

export function proxy(request: NextRequest) {
  if (request.nextUrl.pathname === '/robots.txt') return NextResponse.next()

  const ua = request.headers.get('user-agent') ?? ''
  if (AI_BOT_RE.test(ua)) {
    return new NextResponse('Forbidden', { status: 403 })
  }
  return NextResponse.next()
}

export const config = {
  matcher: ['/((?!_next/static|_next/image|favicon.ico).*)'],
}
```

## 5. Vercel Firewall (situs di Vercel)

Dashboard project → **Firewall** → managed ruleset **AI Bots**:
- Level `training`: kategori **AI Crawlers** = Deny, **AI Assistants** = Allow.
- Level `clone`/`strict`: keduanya Deny.
- Tambahan: ruleset **Bot Protection** untuk men-challenge trafik non-browser (uji dulu dengan mode Log agar webhook/API client tidak ikut terblokir), dan **BotID** untuk endpoint sensitif.

Nama menu bisa berubah. Rujukan: vercel.com/docs/vercel-firewall/vercel-waf/managed-rulesets.

## 6. Cloudflare (domain di-proxy, awan oranye)

- **Security → Settings → filter "Bot traffic"**: atur kebijakan bot AI (menu "Configure AI bot policies"; versi lama bernama "Block AI bots") ke blokir di semua halaman.
- **AI Crawl Control → Crawlers**: blokir per crawler, lihat crawler mana yang melanggar robots.txt, dan tegakkan robots.txt lewat aturan WAF.
- **AI Labyrinth** (di pengaturan bot): menjebak bot yang mengabaikan robots.txt ke halaman umpan.
- **Bot Fight Mode**: menantang bot umum. Di paket Free, mode ini tidak bisa dikecualikan per path, jadi uji callback payment (Midtrans/Xendit) dan integrasi API setelah diaktifkan.
- **Scrape Shield → Hotlink Protection** dan **Email Address Obfuscation**.
- **Rate limiting rules** untuk halaman/API yang sering di-scrape. **Turnstile** untuk form.

Nama menu bisa berubah. Rujukan: developers.cloudflare.com/bots dan developers.cloudflare.com/ai-crawl-control.

## 7. Hotlink protection gambar (Nginx)

```nginx
location ~* \.(jpe?g|png|webp|gif|avif)$ {
    valid_referers none blocked server_names *.domainanda.com;
    if ($invalid_referer) { return 403; }
}
```

`none` tetap mengizinkan request tanpa Referer (crawler preview link dan mesin pencari).

## 8. Deteksi kloning

### Script domain-lock

Taruh di `<head>`. Ganti daftar domain dan endpoint. Script ini hanya melapor, tidak mengganggu pengunjung.

```html
<script>
(function () {
  var allowed = ['domainanda.com', 'www.domainanda.com', 'localhost', '127.0.0.1'];
  var preview = /^namaproject(-[a-z0-9-]+)?\.vercel\.app$/; // hapus kalau tidak pakai Vercel
  var h = location.hostname;
  if (allowed.indexOf(h) !== -1 || preview.test(h)) return;
  try {
    navigator.sendBeacon('https://domainanda.com/api/clone-alert',
      JSON.stringify({ host: h, url: location.href, ref: document.referrer }));
  } catch (e) {}
})();
</script>
```

Endpoint penerima, **Laravel** (`routes/api.php`; Laravel 11+ jalankan `php artisan install:api` dulu kalau file itu belum ada; prefix `/api` otomatis):

```php
Route::post('/clone-alert', function (Request $request) {
    $data = json_decode($request->getContent(), true) ?: [];
    Log::warning('Kemungkinan website dikloning', [
        'host' => Str::limit((string) ($data['host'] ?? ''), 255),
        'url'  => Str::limit((string) ($data['url'] ?? ''), 500),
        'ip'   => $request->ip(),
    ]);
    return response()->noContent();
})->middleware('throttle:10,1');
```

**Next.js** (`app/api/clone-alert/route.ts`):

```ts
export async function POST(req: Request) {
  const body = (await req.text()).slice(0, 1000)
  console.warn('[clone-alert]', body, req.headers.get('x-forwarded-for'))
  return new Response(null, { status: 204 })
}
```

Opsional: teruskan laporan ke notifikasi milik user (email, Telegram, atau WA gateway sendiri), dengan rate limit.

### CSS canary

```css
/* di file CSS utama */
.site-footer { background-image: url("https://domainanda.com/c.gif?k=ID-ACAK"); }
```

```nginx
location = /c.gif {
    access_log /var/log/nginx/canary.log combined;
    empty_gif;
}
```

Cek domain asing: `awk -F'"' '{print $4}' /var/log/nginx/canary.log | grep -v domainanda.com | sort | uniq -c`.

### Penanda unik

Tambahkan atribut unik di elemen yang jarang diubah, misalnya `<body data-build="ws-7f3a9c">`. Cari berkala di Google (`"ws-7f3a9c"`) dan GitHub code search. Penanda ini juga jadi bukti kesamaan saat mengajukan takedown.
